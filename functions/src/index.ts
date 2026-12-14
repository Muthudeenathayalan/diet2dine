import * as functions from "firebase-functions";
import { initializeApp, getApps } from "firebase-admin/app";
import { getAuth, UserRecord } from "firebase-admin/auth";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { getStorage } from "firebase-admin/storage";

const app = getApps().length > 0 ? getApps()[0] : initializeApp();
const databaseId = process.env.FIRESTORE_DATABASE_ID || "default";
const db = getFirestore(app, databaseId);
const auth = getAuth(app);

/**
 * Trusted role verification strictly via Firebase Auth custom claims.
 */
function getCallerRole(context: functions.https.CallableContext): "super_admin" | "dietitian" | "user" | null {
  if (!context.auth) return null;
  const token = context.auth.token;
  const role = typeof token.role === "string" ? token.role : "";
  if (token.super_admin === true || role === "super_admin" || token.admin === true || role === "admin") {
    return "super_admin";
  }
  if (token.dietitian === true || role === "dietitian") {
    return "dietitian";
  }
  return "user";
}

function isStaffCaller(context: functions.https.CallableContext): boolean {
  const role = getCallerRole(context);
  return role === "super_admin" || role === "dietitian";
}

/**
 * Care assignment check: Super Admin has full access; Dietitian only to assigned patients.
 */
async function verifyCareAssignment(
  callerRole: "super_admin" | "dietitian" | "user" | null,
  callerUid: string,
  patientUid: string
): Promise<boolean> {
  if (callerRole === "super_admin") return true;
  if (callerRole !== "dietitian") return false;

  const assignmentDoc = await db.collection("careAssignments").doc(patientUid).get();
  if (assignmentDoc.exists && assignmentDoc.data()?.dietitianId === callerUid) {
    return true;
  }
  const patientDoc = await db.collection("users").doc(patientUid).get();
  return patientDoc.exists && patientDoc.data()?.assignedAdminId === callerUid;
}

function getPreviousDay(dateStr: string): string {
  const d = new Date(dateStr + "T00:00:00Z");
  d.setUTCDate(d.getUTCDate() - 1);
  return d.toISOString().split("T")[0];
}

function calculateAuthoritativeStreak(
  activeDatesSet: Set<string>,
  todayDate: string
): { currentStreak: number; longestStreak: number } {
  const sortedDates = Array.from(activeDatesSet).sort();
  const yesterdayDate = getPreviousDay(todayDate);

  let checkInAnchor: string | null = null;
  if (activeDatesSet.has(todayDate)) {
    checkInAnchor = todayDate;
  } else if (activeDatesSet.has(yesterdayDate)) {
    checkInAnchor = yesterdayDate;
  }

  let currentStreak = 0;
  if (checkInAnchor) {
    let curr: string | null = checkInAnchor;
    while (curr && activeDatesSet.has(curr)) {
      currentStreak++;
      curr = getPreviousDay(curr);
    }
  }

  let longestStreak = 0;
  let tempStreak = 0;
  for (let i = 0; i < sortedDates.length; i++) {
    if (i === 0) {
      tempStreak = 1;
    } else {
      const prevExpected = getPreviousDay(sortedDates[i]);
      tempStreak = sortedDates[i - 1] === prevExpected ? tempStreak + 1 : 1;
    }
    if (tempStreak > longestStreak) {
      longestStreak = tempStreak;
    }
  }

  if (currentStreak > longestStreak) {
    longestStreak = currentStreak;
  }

  return { currentStreak, longestStreak };
}

/**
 * 1. Secure initial Super Admin bootstrap (only permitted if zero staff admins exist
 * OR if caller is already an authenticated Super Admin). No hardcoded secrets!
 */
export const bootstrapAdmin = functions.https.onCall(async (data, context) => {
  const { targetEmail } = data || {};
  if (!targetEmail || typeof targetEmail !== "string") {
    throw new functions.https.HttpsError("invalid-argument", "Target email is required.");
  }

  const existingSuperAdmins = await db
    .collection("users")
    .where("role", "in", ["super_admin", "admin"])
    .limit(1)
    .get();

  const callerRole = getCallerRole(context);
  if (!existingSuperAdmins.empty && callerRole !== "super_admin") {
    throw new functions.https.HttpsError(
      "permission-denied",
      "Only an existing Super Admin can promote another admin."
    );
  }

  try {
    const user = await auth.getUserByEmail(targetEmail.trim());
    await auth.setCustomUserClaims(user.uid, {
      super_admin: true,
      admin: true,
      role: "super_admin",
    });

    await db.collection("users").doc(user.uid).set(
      {
        uid: user.uid,
        email: user.email,
        displayName: user.displayName || "Clinic Super Admin",
        role: "super_admin",
        status: "active",
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    await db.collection("audit_logs").add({
      action: "BOOTSTRAP_SUPER_ADMIN",
      targetUid: user.uid,
      targetEmail: user.email,
      performedBy: context.auth?.uid || "initial_bootstrap",
      timestamp: FieldValue.serverTimestamp(),
    });

    return { success: true, uid: user.uid, role: "super_admin" };
  } catch (error: any) {
    throw new functions.https.HttpsError("not-found", `Unable to resolve user: ${error.message}`);
  }
});

/**
 * 2. Super Admin: Create or update privileged Dietitian / Super Admin account with server-side claims.
 */
export const upsertStaffAccount = functions.https.onCall(async (data, context) => {
  if (getCallerRole(context) !== "super_admin") {
    throw new functions.https.HttpsError("permission-denied", "Only Super Admins can manage privileged staff accounts.");
  }

  const {
    email,
    password,
    displayName,
    role = "dietitian",
    specialization = "Clinical Nutrition",
    phone = "",
    status = "active",
    isAvailable = true,
  } = data || {};

  if (!email || !displayName) {
    throw new functions.https.HttpsError("invalid-argument", "Email and displayName are required.");
  }
  if (role !== "dietitian" && role !== "super_admin") {
    throw new functions.https.HttpsError("invalid-argument", "Role must be 'dietitian' or 'super_admin'.");
  }

  let userRecord: UserRecord;
  try {
    userRecord = await auth.getUserByEmail(String(email).trim());
    await auth.updateUser(userRecord.uid, {
      displayName: String(displayName).trim(),
      disabled: status !== "active",
    });
  } catch (err: any) {
    if (err.code === "auth/user-not-found") {
      if (!password || String(password).length < 6) {
        throw new functions.https.HttpsError("invalid-argument", "Password (min 6 chars) is required for a new staff account.");
      }
      userRecord = await auth.createUser({
        email: String(email).trim(),
        password: String(password),
        displayName: String(displayName).trim(),
        emailVerified: true,
        disabled: status !== "active",
      });
    } else {
      throw new functions.https.HttpsError("internal", err.message || "Auth provisioning error");
    }
  }

  const claims =
    status !== "active"
      ? { role: "user", super_admin: false, dietitian: false, admin: false }
      : role === "super_admin"
      ? { role: "super_admin", super_admin: true, admin: true, dietitian: false }
      : { role: "dietitian", dietitian: true, super_admin: false, admin: false };

  await auth.setCustomUserClaims(userRecord.uid, claims);

  const staffProfile = {
    uid: userRecord.uid,
    email: userRecord.email || String(email).trim(),
    displayName: String(displayName).trim(),
    role,
    specialization: String(specialization),
    phone: String(phone),
    status: String(status),
    isAvailable: Boolean(isAvailable),
    updatedAt: FieldValue.serverTimestamp(),
  };

  await db.collection("users").doc(userRecord.uid).set(staffProfile, { merge: true });
  await db.collection("dietitians").doc(userRecord.uid).set(staffProfile, { merge: true });

  await db.collection("audit_logs").add({
    action: "UPSERT_STAFF_ACCOUNT",
    targetUid: userRecord.uid,
    role,
    status,
    performedBy: context.auth!.uid,
    timestamp: FieldValue.serverTimestamp(),
  });

  return { success: true, uid: userRecord.uid, role };
});

/**
 * 3. Super Admin: Assign patient to a specific dietitian.
 */
export const assignPatientToDietitian = functions.https.onCall(async (data, context) => {
  if (getCallerRole(context) !== "super_admin") {
    throw new functions.https.HttpsError("permission-denied", "Only Super Admins can assign patients to dietitians.");
  }

  const { patientId, dietitianId } = data || {};
  if (!patientId || !dietitianId) {
    throw new functions.https.HttpsError("invalid-argument", "patientId and dietitianId are required.");
  }

  const dietitianDoc = await db.collection("dietitians").doc(String(dietitianId)).get();
  const dietitianUserDoc = await db.collection("users").doc(String(dietitianId)).get();
  const dietitianName =
    dietitianDoc.data()?.displayName || dietitianUserDoc.data()?.displayName || "Assigned Dietitian";

  const batch = db.batch();
  batch.set(
    db.collection("careAssignments").doc(String(patientId)),
    {
      patientId: String(patientId),
      dietitianId: String(dietitianId),
      dietitianName,
      assignedBy: context.auth!.uid,
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  batch.set(
    db.collection("users").doc(String(patientId)),
    {
      assignedAdminId: String(dietitianId),
      assignedAdminName: dietitianName,
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  await batch.commit();

  await db.collection("audit_logs").add({
    action: "ASSIGN_PATIENT",
    patientId,
    dietitianId,
    dietitianName,
    performedBy: context.auth!.uid,
    timestamp: FieldValue.serverTimestamp(),
  });

  return { success: true, patientId, dietitianId, dietitianName };
});

/**
 * 4. Publish Diet Plan with immutable versioning & completed-meal protection.
 */
export const publishDietPlan = functions.https.onCall(async (data, context) => {
  const callerRole = getCallerRole(context);
  if (!isStaffCaller(context) || !context.auth) {
    throw new functions.https.HttpsError("permission-denied", "Only authorized staff can publish diet plans.");
  }

  const {
    planId,
    userId,
    title = "Personalized Clinical Nutrition Plan",
    notes = "",
    effectiveStartDate,
    effectiveEndDate = null,
    durationDays = 14,
    selectedComboIds = {},
    date, // optional legacy param
    meals,
    status = "published",
    reviewedIntakeRevision = 1,
    timezone = "Asia/Kolkata",
  } = data || {};

  const startDate = effectiveStartDate || date || new Date().toLocaleDateString("en-CA", { timeZone: timezone });
  if (!userId || !meals || !Array.isArray(meals) || meals.length === 0) {
    throw new functions.https.HttpsError("invalid-argument", "Missing required diet plan userId or meals.");
  }

  const hasAccess = await verifyCareAssignment(callerRole, context.auth.uid, String(userId));
  if (!hasAccess) {
    throw new functions.https.HttpsError("permission-denied", "Dietitian is not assigned to this patient.");
  }

  // Determine next version number across patient plans
  const existingPlansSnap = await db
    .collection("diet_plans")
    .where("userId", "==", String(userId))
    .get();
  let maxVersion = 0;
  existingPlansSnap.forEach((doc) => {
    const v = Number(doc.data()?.version || 0);
    if (v > maxVersion) maxVersion = v;
  });
  const nextVersion = maxVersion + 1;

  // Enforce completed-meal protection for today's active date
  const todayStr = new Date().toLocaleDateString("en-CA", { timeZone: timezone });
  const existingLogsSnap = await db
    .collection("users")
    .doc(String(userId))
    .collection("meal_logs")
    .where("localDate", "==", todayStr)
    .where("completed", "==", true)
    .get();

  const completedLogsBySlot = new Map<string, any>();
  existingLogsSnap.forEach((doc) => {
    const d = doc.data();
    const key = String(d.slotId || d.mealId || "").toLowerCase();
    if (key) completedLogsBySlot.set(key, d);
  });

  // Preserve previous active plan's meal details for any already-completed slot today
  let currentActiveMeals: any[] = [];
  if (completedLogsBySlot.size > 0 && status === "published") {
    const prevPlanSnap = await db.collection("diet_plans").doc(`plan_${userId}`).get();
    if (prevPlanSnap.exists && Array.isArray(prevPlanSnap.data()?.meals)) {
      currentActiveMeals = prevPlanSnap.data()!.meals;
    }
  }

  const formattedMeals = meals.map((m: any, index: number) => {
    const slotId = String(m.slotId || m.mealId || m.mealType || `slot_${index}`);
    const norm = slotId.toLowerCase();
    if (completedLogsBySlot.has(norm) && status === "published") {
      const lockedOriginal = currentActiveMeals.find(
        (prev) =>
          String(prev.slotId || prev.mealId || "").toLowerCase() === norm
      );
      if (lockedOriginal) {
        return {
          ...lockedOriginal,
          order: index,
          lockedCompletedToday: true,
        };
      }
    }
    const rawFoodItems = Array.isArray(m.foodItems) ? m.foodItems : [];
    const normalizedFoodItems = rawFoodItems.map((fi: any, fiIdx: number) => ({
      itemId: String(fi.itemId || `item_${fiIdx}`),
      foodId: String(fi.foodId || fi.id || ""),
      name: String(fi.name || "Food Item"),
      quantity: Number(fi.quantity ?? 1),
      unit: String(fi.unit || "servings"),
      calories: Number(fi.calories ?? 0),
      proteinGrams: Number(fi.proteinGrams ?? 0),
      carbsGrams: Number(fi.carbsGrams ?? 0),
      fatsGrams: Number(fi.fatsGrams ?? 0),
      hasVerifiedNutrition: fi.hasVerifiedNutrition !== false,
      referenceQuantity: Number(fi.referenceQuantity ?? 100),
      referenceUnit: String(fi.referenceUnit || "g"),
      caloriesPerRef: Number(fi.caloriesPerRef ?? fi.calories ?? 0),
      proteinPerRef: Number(fi.proteinPerRef ?? fi.proteinGrams ?? 0),
      carbsPerRef: Number(fi.carbsPerRef ?? fi.carbsGrams ?? 0),
      fatsPerRef: Number(fi.fatsPerRef ?? fi.fatsGrams ?? 0),
      unitConversions:
        fi.unitConversions && typeof fi.unitConversions === "object"
          ? fi.unitConversions
          : {},
      imageUrl: fi.imageUrl || null,
    }));

    return {
      mealId: m.mealId || slotId,
      slotId,
      name: m.name || "Prescribed Meal",
      mealType: m.mealType || slotId,
      time: m.time || "08:30 AM",
      portion: m.portion || "1 serving",
      description: m.description || "",
      dietitianNote: m.dietitianNote || m.instructions || "",
      imageUrl: m.imageUrl || null,
      videoUrl: m.videoUrl || null,
      calories: m.calories ?? null,
      proteinGrams: m.proteinGrams ?? null,
      carbsGrams: m.carbsGrams ?? null,
      fatsGrams: m.fatsGrams ?? null,
      foodItems: normalizedFoodItems,
      status: String(m.status || (status === "draft" ? "draft" : "published")),
      version: Number(m.version ?? nextVersion),
      hasVerifiedNutrition: m.hasVerifiedNutrition !== false,
      customSlotName: m.customSlotName || null,
      order: index,
    };
  });

  // Immutable historical version document ID
  const versionedPlanId =
    status === "draft" && planId
      ? String(planId)
      : `plan_${userId}_v${nextVersion}`;

  const planPayload = {
    planId: versionedPlanId,
    userId: String(userId),
    title: String(title),
    notes: String(notes),
    version: nextVersion,
    reviewedIntakeRevision,
    timezone,
    effectiveStartDate: startDate,
    effectiveEndDate: effectiveEndDate || null,
    durationDays: Number(durationDays || 14),
    selectedComboIds:
      selectedComboIds && typeof selectedComboIds === "object"
        ? selectedComboIds
        : {},
    meals: formattedMeals,
    status: status === "draft" ? "draft" : "published",
    publishedBy: context.auth.uid,
    updatedAt: FieldValue.serverTimestamp(),
    ...(status !== "draft"
      ? { publishedAt: FieldValue.serverTimestamp() }
      : {}),
  };

  const batch = db.batch();
  batch.set(db.collection("diet_plans").doc(versionedPlanId), planPayload, {
    merge: true,
  });

  if (status !== "draft") {
    // Active pointer doc for immediate mobile app reads
    batch.set(db.collection("diet_plans").doc(`plan_${userId}`), {
      ...planPayload,
      planId: `plan_${userId}`,
      sourceVersionId: versionedPlanId,
    });

    // Versioned daily plan pointer
    batch.set(
      db
        .collection("patients")
        .doc(String(userId))
        .collection("planDays")
        .doc(startDate)
        .collection("versions")
        .doc(String(nextVersion)),
      planPayload
    );

    batch.set(
      db.collection("patients").doc(String(userId)).collection("planDays").doc(startDate),
      {
        activeVersion: nextVersion,
        currentPlan: planPayload,
        updatedAt: FieldValue.serverTimestamp(),
      }
    );

    batch.set(
      db.collection("users").doc(String(userId)),
      {
        hasActivePlan: true,
        currentPlanId: versionedPlanId,
        currentPlanVersion: nextVersion,
        dietitianApproved: true,
        hasPendingApproval: false,
        status: "active",
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
  }

  await batch.commit();

  await db.collection("audit_logs").add({
    action: status === "draft" ? "SAVE_PLAN_DRAFT" : "PUBLISH_DIET_PLAN",
    userId: String(userId),
    planId: versionedPlanId,
    version: nextVersion,
    performedBy: context.auth.uid,
    timestamp: FieldValue.serverTimestamp(),
  });

  return { success: true, planId: versionedPlanId, version: nextVersion, status: planPayload.status };
});

/**
 * 5. Authoritative Meal Check-In / Undo with dynamic assigned meal count & photo support.
 */
export const recordMealCheckIn = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "User must be authenticated.");
  }

  const {
    userId,
    date,
    localDate,
    slotId,
    mealId,
    mealName,
    completed,
    status = "completed",
    actualQuantity = null,
    skipReason = null,
    photoUrl = null,
    patientNote = null,
    timezone = "Asia/Kolkata",
  } = data || {};

  const targetDate = String(localDate || date || "");
  const targetSlot = String(slotId || mealId || "");
  if (!userId || !targetDate || !targetSlot || completed === undefined) {
    throw new functions.https.HttpsError("invalid-argument", "Missing required parameters.");
  }

  const callerUid = context.auth.uid;
  const callerRole = getCallerRole(context);
  const isOwner = callerUid === userId;
  const hasStaffAccess = await verifyCareAssignment(callerRole, callerUid, String(userId));
  if (!isOwner && !hasStaffAccess) {
    throw new functions.https.HttpsError("permission-denied", "Unauthorized to update this patient's meal log.");
  }

  if (!/^\d{4}-\d{2}-\d{2}$/.test(targetDate)) {
    throw new functions.https.HttpsError("invalid-argument", "Invalid localDate format. Expected YYYY-MM-DD.");
  }

  const currentFormatted = new Date().toLocaleDateString("en-CA", { timeZone: timezone });
  if (targetDate > currentFormatted) {
    throw new functions.https.HttpsError("invalid-argument", "Future-dated check-ins are view-only and not permitted.");
  }

  const todayMs = Date.parse(`${currentFormatted}T00:00:00Z`);
  const targetMs = Date.parse(`${targetDate}T00:00:00Z`);
  const maxPastMs = 30 * 24 * 60 * 60 * 1000;
  if (!Number.isNaN(todayMs) && !Number.isNaN(targetMs) && (todayMs - targetMs) > maxPastMs) {
    throw new functions.https.HttpsError("invalid-argument", "Meals older than 30 days are view-only and cannot be modified.");
  }

  // Determine assigned meals & meal name dynamically from active plan
  let mealSnapshotName = String(mealName || targetSlot);
  let totalAssignedMeals = 4;
  const activePlanDoc = await db.collection("diet_plans").doc(`plan_${userId}`).get();
  if (activePlanDoc.exists && Array.isArray(activePlanDoc.data()?.meals)) {
    const planMeals = activePlanDoc.data()!.meals as any[];
    if (planMeals.length > 0) totalAssignedMeals = planMeals.length;
    const found = planMeals.find(
      (m) => m.mealId === targetSlot || m.slotId === targetSlot
    );
    if (found?.name && !mealName) {
      mealSnapshotName = found.name;
    }
  }

  const mealDocId = `${targetDate}_${targetSlot}`;
  const userMealLogRef = db.collection("users").doc(String(userId)).collection("meal_logs").doc(mealDocId);
  const dailyLogRef = db.collection("daily_logs").doc(`${userId}_${targetDate}`);
  const streakStatsRef = db.collection("users").doc(String(userId)).collection("streak_stats").doc("current");

  const isPartialOrSkipped = status === "partial" || status === "skipped";
  const batch = db.batch();
  if (completed || isPartialOrSkipped) {
    const logData: Record<string, any> = {
      id: mealDocId,
      userId: String(userId),
      slotId: targetSlot,
      mealId: targetSlot,
      mealName: mealSnapshotName,
      localDate: targetDate,
      completed: Boolean(completed && status === "completed"),
      status: String(status),
      reviewed: false,
      completedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    };
    if (actualQuantity) logData.actualQuantity = String(actualQuantity);
    if (skipReason) logData.skipReason = String(skipReason);
    if (photoUrl) logData.photoUrl = photoUrl;
    if (patientNote) logData.patientNote = patientNote;

    batch.set(userMealLogRef, logData, { merge: true });
    batch.set(
      dailyLogRef,
      {
        userId: String(userId),
        date: targetDate,
        totalMealCount: totalAssignedMeals,
        meals: {
          [targetSlot]: {
            mealId: targetSlot,
            mealName: mealSnapshotName,
            completed: Boolean(completed && status === "completed"),
            status: String(status),
            actualQuantity: actualQuantity || null,
            skipReason: skipReason || null,
            isCompleted: Boolean(completed && status === "completed"),
            photoUrl: photoUrl || null,
            completedAt: FieldValue.serverTimestamp(),
          },
        },
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
  } else {
    batch.delete(userMealLogRef);
    batch.set(
      dailyLogRef,
      {
        userId: String(userId),
        date: targetDate,
        meals: { [targetSlot]: FieldValue.delete() },
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
  }

  await batch.commit();

  // Authoritative streak recalculation
  const allLogsSnapshot = await db
    .collection("users")
    .doc(String(userId))
    .collection("meal_logs")
    .where("completed", "==", true)
    .get();

  const activeDatesSet = new Set<string>();
  const todayMealsCompleted: string[] = [];

  allLogsSnapshot.forEach((doc) => {
    if (doc.id.includes("_diary_") || doc.id.startsWith("diary_")) return;
    const d = doc.data();
    if (d.localDate) {
      activeDatesSet.add(d.localDate);
      if (d.localDate === targetDate) {
        todayMealsCompleted.push(d.slotId || d.mealId);
      }
    }
  });

  await dailyLogRef.set(
    { completedMealCount: todayMealsCompleted.length },
    { merge: true }
  );

  const { currentStreak, longestStreak } = calculateAuthoritativeStreak(activeDatesSet, currentFormatted);
  await streakStatsRef.set(
    {
      userId: String(userId),
      currentStreak,
      longestStreak,
      lastCheckInDate: activeDatesSet.size > 0 ? Array.from(activeDatesSet).sort().pop() : null,
      recentActiveDates: Array.from(activeDatesSet).sort().slice(-30),
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  let celebrationType: "none" | "first_meal" | "another_meal" | "all_meals_completed" = "none";
  let supportiveTitle = "";
  let supportiveMessage = "";

  if (completed) {
    const count = todayMealsCompleted.length;
    if (count >= totalAssignedMeals || totalAssignedMeals <= 1) {
      celebrationType = "all_meals_completed";
      supportiveTitle = "Superb!";
      supportiveMessage = "All your meals are checked in.";
    } else if (count === 1) {
      celebrationType = "first_meal";
      supportiveTitle = "Excellent!";
      supportiveMessage = "You showed up for yourself today.";
    } else {
      celebrationType = "another_meal";
      supportiveTitle = "Great job!";
      supportiveMessage = "You're on a great path, one meal at a time.";
    }
  }

  return {
    success: true,
    mealId: targetSlot,
    slotId: targetSlot,
    completed: Boolean(completed),
    localDate: targetDate,
    currentStreak,
    todayCompletedCount: todayMealsCompleted.length,
    totalAssignedMeals,
    celebrationType,
    supportiveTitle,
    supportiveMessage,
  };
});

/**
 * 6. Dietitian/Admin Meal Entry Review & Feedback.
 */
export const reviewMealEntry = functions.https.onCall(async (data, context) => {
  const callerRole = getCallerRole(context);
  if (!isStaffCaller(context) || !context.auth) {
    throw new functions.https.HttpsError("permission-denied", "Only authorized staff can review meal submissions.");
  }

  const { userId, mealLogId, feedback = "", reviewed = true } = data || {};
  if (!userId || !mealLogId) {
    throw new functions.https.HttpsError("invalid-argument", "userId and mealLogId are required.");
  }

  const hasAccess = await verifyCareAssignment(callerRole, context.auth.uid, String(userId));
  if (!hasAccess) {
    throw new functions.https.HttpsError("permission-denied", "Dietitian is not assigned to this patient.");
  }

  await db
    .collection("users")
    .doc(String(userId))
    .collection("meal_logs")
    .doc(String(mealLogId))
    .set(
      {
        reviewed: Boolean(reviewed),
        dietitianFeedback: String(feedback),
        reviewedBy: context.auth.uid,
        reviewedAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

  if (String(feedback).trim().length > 0) {
    await db
      .collection("users")
      .doc(String(userId))
      .collection("notifications")
      .add({
        title: "Meal Feedback from Your Dietitian",
        body: String(feedback).trim(),
        type: "meal_feedback",
        read: false,
        createdAt: FieldValue.serverTimestamp(),
      });
  }

  return { success: true, mealLogId };
});

/**
 * 7. Submit & Review Intake Revisions.
 */
export const submitIntakeRevision = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "User must be authenticated.");
  }

  const { userId, intakeData } = data || {};
  if (!userId || !intakeData) {
    throw new functions.https.HttpsError("invalid-argument", "Missing userId or intakeData.");
  }

  const callerRole = getCallerRole(context);
  if (context.auth.uid !== userId && !(await verifyCareAssignment(callerRole, context.auth.uid, String(userId)))) {
    throw new functions.https.HttpsError("permission-denied", "Unauthorized intake submission.");
  }

  const intakesColl = db.collection("patients").doc(String(userId)).collection("intakes");
  const existing = await intakesColl.orderBy("revision", "desc").limit(1).get();
  const nextRevision = existing.empty ? 1 : (Number(existing.docs[0].data().revision || 0) + 1);

  const payload = {
    ...intakeData,
    userId: String(userId),
    revision: nextRevision,
    status: "submitted",
    submittedAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  };

  await intakesColl.doc(String(nextRevision)).set(payload);
  await db.collection("users").doc(String(userId)).set(
    {
      status: "submitted",
      hasPendingApproval: true,
      currentIntakeRevision: nextRevision,
      intakeData: payload,
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  return { success: true, revision: nextRevision };
});

export const reviewIntake = functions.https.onCall(async (data, context) => {
  const callerRole = getCallerRole(context);
  if (!isStaffCaller(context) || !context.auth) {
    throw new functions.https.HttpsError("permission-denied", "Only authorized staff can review intakes.");
  }

  const { userId, revision = 1, status, clarificationNote } = data || {};
  if (!userId || !status) {
    throw new functions.https.HttpsError("invalid-argument", "Missing required parameters.");
  }

  if (!(await verifyCareAssignment(callerRole, context.auth.uid, String(userId)))) {
    throw new functions.https.HttpsError("permission-denied", "Dietitian is not assigned to this patient.");
  }

  const intakeDocRef = db.collection("patients").doc(String(userId)).collection("intakes").doc(String(revision));
  const updatePayload: Record<string, any> = {
    status,
    reviewedBy: context.auth.uid,
    reviewedAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  };

  if (clarificationNote) {
    updatePayload.clarificationNote = clarificationNote;
  }

  await intakeDocRef.set(updatePayload, { merge: true });
  await db.collection("users").doc(String(userId)).set(
    {
      status,
      hasPendingApproval: status === "submitted" || status === "needs-information",
      dietitianApproved: status === "approved" || status === "reviewed",
      intakeClarificationNote: clarificationNote || null,
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  return { success: true };
});

/**
 * 8. Respond to Patient Help Request (dedicated callable + notification).
 */
export const respondHelpRequest = functions.https.onCall(async (data, context) => {
  const callerRole = getCallerRole(context);
  if (!isStaffCaller(context) || !context.auth) {
    throw new functions.https.HttpsError("permission-denied", "Only authorized staff can respond to help requests.");
  }

  const { requestId, adminResponse, status = "resolved" } = data || {};
  if (!requestId || !adminResponse) {
    throw new functions.https.HttpsError("invalid-argument", "requestId and adminResponse are required.");
  }

  const reqRef = db.collection("help_requests").doc(String(requestId));
  const reqDoc = await reqRef.get();
  if (!reqDoc.exists) {
    throw new functions.https.HttpsError("not-found", "Help request not found.");
  }

  const targetUserId = String(reqDoc.data()?.userId || "");
  if (targetUserId && !(await verifyCareAssignment(callerRole, context.auth.uid, targetUserId))) {
    throw new functions.https.HttpsError("permission-denied", "Dietitian is not assigned to this patient.");
  }

  await reqRef.update({
    adminResponse: String(adminResponse).trim(),
    status: String(status),
    respondedBy: context.auth.uid,
    respondedAt: FieldValue.serverTimestamp(),
    unreadByAdmin: false,
    unreadByPatient: true,
    updatedAt: FieldValue.serverTimestamp(),
  });

  if (targetUserId) {
    await db
      .collection("users")
      .doc(targetUserId)
      .collection("notifications")
      .add({
        title: "New Dietitian Reply",
        body: String(adminResponse).trim(),
        type: "help_response",
        requestId: String(requestId),
        read: false,
        createdAt: FieldValue.serverTimestamp(),
      });
  }

  return { success: true, requestId };
});

/**
 * 9. Persisted Care Message Thread.
 */
export const sendCareMessage = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "User must be authenticated.");
  }

  const { userId, messageText, mealContext } = data || {};
  if (!userId || !messageText) {
    throw new functions.https.HttpsError("invalid-argument", "Missing userId or messageText.");
  }

  const callerUid = context.auth.uid;
  const callerRole = getCallerRole(context);
  const isOwner = callerUid === userId;
  const hasStaffAccess = await verifyCareAssignment(callerRole, callerUid, String(userId));
  if (!isOwner && !hasStaffAccess) {
    throw new functions.https.HttpsError("permission-denied", "Unauthorized to participate in this care thread.");
  }

  const senderRole = isOwner ? "user" : "dietitian";
  const docRef = await db.collection("patients").doc(String(userId)).collection("careMessages").add({
    userId: String(userId),
    senderId: callerUid,
    senderRole,
    messageText: String(messageText).trim(),
    mealContext: mealContext || null,
    createdAt: FieldValue.serverTimestamp(),
  });

  return { success: true, messageId: docRef.id };
});

/**
 * Legacy callable aliases kept compatible with repaired signatures.
 */
export const publishDailyPlan = publishDietPlan;

/**
 * 10. Delete Patient Account & Entire Data (Self-Service or Super Admin).
 */
export const deletePatientAccount = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Authentication required.");
  }

  const targetUid = String(data?.userId || context.auth.uid);
  const callerRole = getCallerRole(context);
  const isSelf = context.auth.uid === targetUid;
  if (!isSelf && callerRole !== "super_admin") {
    throw new functions.https.HttpsError("permission-denied", "Only the patient or a Super Admin can delete an account.");
  }

  const subcollections = [
    "clinical_intake",
    "meal_logs",
    "daily_logs",
    "streak_stats",
    "water_logs",
    "step_logs",
    "weight_logs",
    "sleep_logs",
    "bgl_logs",
    "vitals_logs",
    "audit_logs",
    "notifications",
    "admin_notes",
    "medications",
  ];
  for (const sub of subcollections) {
    const snap = await db.collection("users").doc(targetUid).collection(sub).get();
    for (const d of snap.docs) {
      await d.ref.delete();
    }
  }

  const topCollections = [
    "diet_plans",
    "meal_combos",
    "daily_logs",
    "meal_swaps",
    "consultation_bookings",
    "help_requests",
    "water_logs",
    "weight_logs",
    "step_logs",
    "sleep_logs",
    "bgl_logs",
    "medications",
    "workout_logs",
    "medical_reports",
    "questionnaire_submissions",
    "questionnaire_assignments",
    "vitals_logs",
    "invoices",
  ];
  for (const col of topCollections) {
    const snap = await db.collection(col).where("userId", "==", targetUid).get();
    for (const d of snap.docs) {
      await d.ref.delete();
    }
  }

  const patientRef = db.collection("patients").doc(targetUid);
  const planDaysSnap = await patientRef.collection("planDays").get().catch(() => null);
  if (planDaysSnap) {
    for (const dayDoc of planDaysSnap.docs) {
      const versionsSnap = await dayDoc.ref.collection("versions").get().catch(() => null);
      if (versionsSnap) {
        for (const v of versionsSnap.docs) {
          await v.ref.delete();
        }
      }
      await dayDoc.ref.delete();
    }
  }
  const patientMirrorSubs = [
    "circadianSchedule",
    "clinicalIntakes",
    "intakes",
    "careThread",
    "careMessages",
  ];
  for (const sub of patientMirrorSubs) {
    const subSnap = await patientRef.collection(sub).get().catch(() => null);
    if (subSnap) {
      for (const d of subSnap.docs) {
        await d.ref.delete();
      }
    }
  }

  await getStorage(app).bucket().deleteFiles({ prefix: `users/${targetUid}/` }).catch(() => undefined);

  await db.collection("careAssignments").doc(targetUid).delete().catch(() => undefined);
  await patientRef.delete().catch(() => undefined);
  await db.collection("users").doc(targetUid).delete().catch(() => undefined);

  try {
    await auth.deleteUser(targetUid);
  } catch (e: any) {
    if (e?.code !== "auth/user-not-found") {
      functions.logger.warn(`Auth user delete warning for ${targetUid}: ${e?.message}`);
    }
  }

  await db.collection("audit_logs").add({
    action: "DELETE_USER_ACCOUNT",
    targetUserId: targetUid,
    performedBy: context.auth.uid,
    timestamp: FieldValue.serverTimestamp(),
  });

  return { success: true, deletedUid: targetUid };
});
export const setMealCompletion = recordMealCheckIn;
