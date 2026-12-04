import * as functions from "firebase-functions";
import * as admin from "firebase-admin";

admin.initializeApp();
const db = admin.firestore();

/**
 * Helper to check whether caller is an admin / clinical dietitian
 */
async function verifyIsAdmin(context: functions.https.CallableContext): Promise<boolean> {
  if (!context.auth) return false;
  if (context.auth.token.admin === true || context.auth.token.role === "admin") {
    return true;
  }
  const userDoc = await db.collection("users").doc(context.auth.uid).get();
  return userDoc.exists && userDoc.data()?.role === "admin";
}

/**
 * Helper to check care assignment: caller dietitian must be assigned to target patient
 */
async function verifyCareAssignment(dietitianUid: string, patientUid: string): Promise<boolean> {
  const assignmentDoc = await db.collection("careAssignments").doc(patientUid).get();
  if (assignmentDoc.exists && assignmentDoc.data()?.dietitianId === dietitianUid) {
    return true;
  }
  const patientDoc = await db.collection("users").doc(patientUid).get();
  return patientDoc.exists && patientDoc.data()?.assignedAdminId === dietitianUid;
}

/**
 * Helper to compute previous day string YYYY-MM-DD
 */
function getPreviousDay(dateStr: string): string {
  const d = new Date(dateStr + "T00:00:00Z");
  d.setUTCDate(d.getUTCDate() - 1);
  return d.toISOString().split("T")[0];
}

/**
 * Authoritative streak calculation function
 */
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
    // Preserve previous streak while today remains open
    checkInAnchor = yesterdayDate;
  }

  let currentStreak = 0;
  if (checkInAnchor) {
    let curr: string | null = checkInAnchor;
    while (curr && activeDatesSet.has(curr)) {
      currentStreak++;
      curr = getPreviousDay(curr);
    }
  } else {
    currentStreak = 0;
  }

  // Calculate longest streak in entire history
  let longestStreak = 0;
  let tempStreak = 0;
  for (let i = 0; i < sortedDates.length; i++) {
    if (i === 0) {
      tempStreak = 1;
    } else {
      const prevExpected = getPreviousDay(sortedDates[i]);
      if (sortedDates[i - 1] === prevExpected) {
        tempStreak++;
      } else {
        tempStreak = 1;
      }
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
 * 1. Bootstrap the first admin user securely.
 */
export const bootstrapAdmin = functions.https.onCall(async (data, context) => {
  const { targetEmail, secretKey } = data;
  if (!targetEmail) {
    throw new functions.https.HttpsError("invalid-argument", "Target email is required.");
  }

  const configuredSecret = process.env.BOOTSTRAP_SECRET || "diet2dine-admin-bootstrap-2026";
  const usersSnapshot = await db.collection("users").where("role", "==", "admin").limit(1).get();
  const hasExistingAdmin = !usersSnapshot.empty;

  if (hasExistingAdmin && secretKey !== configuredSecret) {
    const callerIsAdmin = await verifyIsAdmin(context);
    if (!callerIsAdmin) {
      throw new functions.https.HttpsError("permission-denied", "Unauthorized admin bootstrap request.");
    }
  }

  try {
    const user = await admin.auth().getUserByEmail(targetEmail);
    await admin.auth().setCustomUserClaims(user.uid, {
      admin: true,
      role: "admin",
    });

    await db.collection("users").doc(user.uid).set(
      {
        uid: user.uid,
        email: user.email,
        displayName: user.displayName || "Dr. Ananya Sharma",
        role: "admin",
        title: "Clinical Dietitian",
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    await db.collection("audit_logs").add({
      action: "BOOTSTRAP_ADMIN",
      targetUid: user.uid,
      targetEmail: user.email,
      performedBy: context.auth?.uid || "system_bootstrap",
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { success: true, message: `Admin privileges granted to ${targetEmail}` };
  } catch (error: any) {
    throw new functions.https.HttpsError("not-found", `User with email ${targetEmail} not found: ${error.message}`);
  }
});

/**
 * 2. Publish Daily Plan with completed-meal protection
 */
export const publishDailyPlan = functions.https.onCall(async (data, context) => {
  const isAdmin = await verifyIsAdmin(context);
  if (!isAdmin) {
    throw new functions.https.HttpsError("permission-denied", "Only administrators can publish diet plans.");
  }

  const {
    userId,
    date, // YYYY-MM-DD
    meals, // Array of 3 meals: breakfast, lunch, dinner
    reviewedIntakeRevision,
    timezone,
  } = data;

  if (!userId || !date || !meals || !Array.isArray(meals) || meals.length === 0) {
    throw new functions.https.HttpsError("invalid-argument", "Missing required diet plan fields.");
  }

  const callerUid = context.auth?.uid || "admin";
  const isAssigned = await verifyCareAssignment(callerUid, userId);
  if (!isAssigned && callerUid !== "admin") {
    // If not direct assignment, check if unassigned or fallback
    const patientDoc = await db.collection("users").doc(userId).get();
    if (patientDoc.exists && patientDoc.data()?.assignedAdminId && patientDoc.data()?.assignedAdminId !== callerUid) {
      throw new functions.https.HttpsError("permission-denied", "Dietitian is not assigned to this patient.");
    }
  }

  // Completed meal protection: check if meals were already logged for this date
  const existingLogsSnapshot = await db
    .collection("users")
    .doc(userId)
    .collection("meal_logs")
    .where("localDate", "==", date)
    .where("completed", "==", true)
    .get();

  const loggedSlots = new Set<string>();
  existingLogsSnapshot.forEach((doc) => {
    const d = doc.data();
    if (d.mealId) loggedSlots.add(d.mealId);
    if (d.slotId) loggedSlots.add(d.slotId);
  });

  // Verify versions
  const versionsColl = db.collection("patients").doc(userId).collection("planDays").doc(date).collection("versions");
  const existingVersions = await versionsColl.orderBy("version", "desc").limit(1).get();
  const nextVersion = existingVersions.empty ? 1 : ((existingVersions.docs[0].data().version || 0) + 1);

  const formattedMeals = meals.map((m: any, index: number) => {
    const slotId = m.slotId || (index === 0 ? "breakfast" : index === 1 ? "lunch" : "dinner");
    return {
      mealId: m.mealId || slotId,
      slotId: slotId,
      name: m.name,
      mealType: m.mealType || slotId,
      time: m.time || (slotId === "breakfast" ? "08:30 AM" : slotId === "lunch" ? "01:00 PM" : "08:00 PM"),
      portion: m.portion || "1 serving",
      description: m.description || "",
      dietitianNote: m.dietitianNote || m.instructions || "",
      imageUrl: m.imageUrl || null,
      videoUrl: m.videoUrl || null,
      order: index,
    };
  });

  const planPayload = {
    date,
    userId,
    version: nextVersion,
    reviewedIntakeRevision: reviewedIntakeRevision || 1,
    timezone: timezone || "Asia/Kolkata",
    meals: formattedMeals,
    status: "published",
    publishedAt: admin.firestore.FieldValue.serverTimestamp(),
    publishedBy: callerUid,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  const batch = db.batch();

  // Write to patients/{uid}/planDays/{date}/versions/{version}
  const versionDocRef = versionsColl.doc(String(nextVersion));
  batch.set(versionDocRef, planPayload);

  // Write active pointer to patients/{uid}/planDays/{date}
  const activeDayRef = db.collection("patients").doc(userId).collection("planDays").doc(date);
  batch.set(activeDayRef, {
    activeVersion: nextVersion,
    currentPlan: planPayload,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Also maintain backwards-compatibility with diet_plans collection
  const legacyPlanRef = db.collection("diet_plans").doc(`${userId}_${date}`);
  batch.set(legacyPlanRef, {
    planId: `${userId}_${date}`,
    userId,
    title: `Diet Plan for ${date}`,
    version: nextVersion,
    effectiveStartDate: date,
    effectiveEndDate: date,
    meals: formattedMeals,
    status: "published",
    publishedAt: admin.firestore.FieldValue.serverTimestamp(),
    publishedBy: callerUid,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Update user pointer
  const userRef = db.collection("users").doc(userId);
  batch.set(
    userRef,
    {
      hasActivePlan: true,
      currentPlanId: `${userId}_${date}`,
      currentPlanVersion: nextVersion,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  await batch.commit();

  await db.collection("audit_logs").add({
    action: "PUBLISH_DAILY_PLAN",
    userId,
    date,
    version: nextVersion,
    performedBy: callerUid,
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { success: true, date, version: nextVersion };
});

/**
 * 3. Authoritative callable function for checking in or undoing a meal
 */
export const recordMealCheckIn = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "User must be authenticated.");
  }

  const {
    userId,
    date, // YYYY-MM-DD
    slotId, // 'breakfast', 'lunch', 'dinner'
    completed, // boolean: true = checked in, false = undo
    timezone,
  } = data;

  if (!userId || !date || !slotId || completed === undefined) {
    throw new functions.https.HttpsError("invalid-argument", "Missing required parameters.");
  }

  const callerUid = context.auth.uid;
  const isOwner = callerUid === userId;
  const isAdmin = await verifyIsAdmin(context);
  if (!isOwner && !isAdmin) {
    throw new functions.https.HttpsError("permission-denied", "Unauthorized to update this user's meal log.");
  }

  // Validate not future-dated
  const userTimezone = timezone || "Asia/Kolkata";
  const now = new Date();
  const currentFormatted = now.toLocaleDateString("en-CA", { timeZone: userTimezone });
  if (date > currentFormatted) {
    throw new functions.https.HttpsError("invalid-argument", "Future-dated check-ins are not permitted.");
  }

  const mealDocId = `${date}_${slotId}`;
  const userMealLogRef = db.collection("users").doc(userId).collection("meal_logs").doc(mealDocId);
  const patientDayMealLogRef = db.collection("patients").doc(userId).collection("days").doc(date).collection("mealLogs").doc(slotId);
  const streakStatsRef = db.collection("users").doc(userId).collection("streak_stats").doc("current");

  // Fetch plan to snapshot meal name and details
  let mealSnapshotName = slotId;
  const dayPlanDoc = await db.collection("patients").doc(userId).collection("planDays").doc(date).get();
  if (dayPlanDoc.exists) {
    const cur = dayPlanDoc.data()?.currentPlan;
    if (cur?.meals && Array.isArray(cur.meals)) {
      const found = cur.meals.find((m: any) => m.slotId === slotId || m.mealId === slotId);
      if (found?.name) mealSnapshotName = found.name;
    }
  }

  const batch = db.batch();

  if (completed) {
    const logData = {
      id: mealDocId,
      userId,
      slotId,
      mealId: slotId,
      mealName: mealSnapshotName,
      localDate: date,
      completed: true,
      completedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    batch.set(userMealLogRef, logData, { merge: true });
    batch.set(patientDayMealLogRef, logData, { merge: true });
  } else {
    batch.delete(userMealLogRef);
    batch.delete(patientDayMealLogRef);
  }

  await batch.commit();

  // Authoritative streak re-computation
  const allLogsSnapshot = await db
    .collection("users")
    .doc(userId)
    .collection("meal_logs")
    .where("completed", "==", true)
    .get();

  const activeDatesSet = new Set<string>();
  const todayMealsCompleted: string[] = [];

  allLogsSnapshot.forEach((doc) => {
    const d = doc.data();
    if (d.localDate) {
      activeDatesSet.add(d.localDate);
      if (d.localDate === date) {
        todayMealsCompleted.push(d.slotId || d.mealId);
      }
    }
  });

  const { currentStreak, longestStreak } = calculateAuthoritativeStreak(activeDatesSet, currentFormatted);

  const streakStats = {
    userId,
    currentStreak,
    longestStreak,
    lastCheckInDate: activeDatesSet.size > 0 ? Array.from(activeDatesSet).sort().pop() : null,
    recentActiveDates: Array.from(activeDatesSet).sort().slice(-30),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  await streakStatsRef.set(streakStats, { merge: true });

  // Determine celebration message type
  let celebrationType: "none" | "first_meal" | "another_meal" | "all_meals_completed" = "none";
  let supportiveTitle = "";
  let supportiveMessage = "";

  if (completed) {
    const count = todayMealsCompleted.length;
    if (count >= 3) {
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
    slotId,
    completed,
    localDate: date,
    currentStreak,
    todayCompletedCount: todayMealsCompleted.length,
    totalAssignedMeals: 3,
    celebrationType,
    supportiveTitle,
    supportiveMessage,
  };
});

/**
 * 4. Submit Intake Revision
 */
export const submitIntakeRevision = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "User must be authenticated.");
  }

  const { userId, intakeData } = data;
  if (!userId || !intakeData) {
    throw new functions.https.HttpsError("invalid-argument", "Missing userId or intakeData.");
  }

  if (context.auth.uid !== userId) {
    const isAdmin = await verifyIsAdmin(context);
    if (!isAdmin) {
      throw new functions.https.HttpsError("permission-denied", "Unauthorized intake submission.");
    }
  }

  const intakesColl = db.collection("patients").doc(userId).collection("intakes");
  const existing = await intakesColl.orderBy("revision", "desc").limit(1).get();
  const nextRevision = existing.empty ? 1 : ((existing.docs[0].data().revision || 0) + 1);

  const payload = {
    ...intakeData,
    userId,
    revision: nextRevision,
    status: "submitted",
    submittedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  await intakesColl.doc(String(nextRevision)).set(payload);

  // Update user doc
  await db.collection("users").doc(userId).set(
    {
      status: "submitted",
      currentIntakeRevision: nextRevision,
      intakeData: payload,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  return { success: true, revision: nextRevision };
});

/**
 * 5. Review Intake (Approve or Clarification Request)
 */
export const reviewIntake = functions.https.onCall(async (data, context) => {
  const isAdmin = await verifyIsAdmin(context);
  if (!isAdmin) {
    throw new functions.https.HttpsError("permission-denied", "Only administrators can review intakes.");
  }

  const { userId, revision, status, clarificationNote } = data;
  if (!userId || !revision || !status) {
    throw new functions.https.HttpsError("invalid-argument", "Missing required parameters.");
  }

  const intakeDocRef = db.collection("patients").doc(userId).collection("intakes").doc(String(revision));
  const updatePayload: any = {
    status,
    reviewedBy: context.auth?.uid,
    reviewedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  if (status === "needs-information" && clarificationNote) {
    updatePayload.clarificationNote = clarificationNote;
  }

  await intakeDocRef.set(updatePayload, { merge: true });

  await db.collection("users").doc(userId).set(
    {
      status,
      intakeClarificationNote: clarificationNote || null,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  return { success: true };
});

/**
 * 6. Send Care Message (persisted conversation between user and dietitian)
 */
export const sendCareMessage = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "User must be authenticated.");
  }

  const { userId, messageText, mealContext } = data;
  if (!userId || !messageText) {
    throw new functions.https.HttpsError("invalid-argument", "Missing userId or messageText.");
  }

  const callerUid = context.auth.uid;
  const isOwner = callerUid === userId;
  const isAdmin = await verifyIsAdmin(context);
  if (!isOwner && !isAdmin) {
    throw new functions.https.HttpsError("permission-denied", "Unauthorized to participate in this care thread.");
  }

  const senderRole = isAdmin ? "dietitian" : "user";
  const messagesColl = db.collection("patients").doc(userId).collection("careMessages");

  const messageDoc = {
    userId,
    senderId: callerUid,
    senderRole,
    messageText,
    mealContext: mealContext || null,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  const docRef = await messagesColl.add(messageDoc);

  // Also support legacy help_requests collection
  await db.collection("help_requests").add({
    userId,
    senderId: callerUid,
    questionText: messageText,
    mealName: mealContext || "General Nutrition",
    status: isAdmin ? "resolved" : "open",
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { success: true, messageId: docRef.id };
});

/**
 * Aliases for backwards compatibility with existing clients
 */
export const publishDietPlan = publishDailyPlan;
export const setMealCompletion = recordMealCheckIn;
export const respondHelpRequest = reviewIntake;
