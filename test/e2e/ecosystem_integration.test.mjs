/**
 * Diet2Dine Complete End-to-End Cross-Platform Ecosystem Integration Suite
 * Exercises Firebase Auth, Firestore (real-time listeners), Storage, and Cloud Functions
 * across simulated simultaneous Mobile App + Admin Web Portal + Dietitian Web Portal clients.
 */
import test from 'node:test';
import assert from 'node:assert/strict';
import admin from 'firebase-admin';
import { getFirestore as getAdminFirestore } from 'firebase-admin/firestore';
import { initializeApp, deleteApp } from 'firebase/app';
import {
  getAuth,
  connectAuthEmulator,
  createUserWithEmailAndPassword,
  signInWithEmailAndPassword,
  signOut,
} from 'firebase/auth';
import {
  initializeFirestore,
  connectFirestoreEmulator,
  doc,
  getDoc,
  setDoc,
  updateDoc,
  addDoc,
  collection,
  query,
  where,
  onSnapshot,
  disableNetwork,
  enableNetwork,
  serverTimestamp,
} from 'firebase/firestore';
import {
  getFunctions,
  connectFunctionsEmulator,
  httpsCallable,
} from 'firebase/functions';
import {
  getStorage,
  connectStorageEmulator,
  ref as storageRef,
  uploadString,
  getBytes,
} from 'firebase/storage';

const PROJECT_ID = process.env.GCLOUD_PROJECT || 'dietitian-67654';
const DATABASE_ID = process.env.FIRESTORE_DATABASE_ID || 'default';

process.env.FIREBASE_AUTH_EMULATOR_HOST =
  process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:19099';
process.env.FIRESTORE_EMULATOR_HOST =
  process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:18080';
process.env.FIREBASE_STORAGE_EMULATOR_HOST =
  process.env.FIREBASE_STORAGE_EMULATOR_HOST || '127.0.0.1:19199';

if (admin.apps.length === 0) {
  admin.initializeApp({
    projectId: PROJECT_ID,
    storageBucket: `${PROJECT_ID}.firebasestorage.app`,
  });
}

const adminAuth = admin.auth();
const adminDb = getAdminFirestore(admin.app(), DATABASE_ID);

function createClientBundle(name) {
  const app = initializeApp(
    {
      apiKey: 'fake-api-key-emulator',
      authDomain: `${PROJECT_ID}.firebaseapp.com`,
      projectId: PROJECT_ID,
      storageBucket: `${PROJECT_ID}.firebasestorage.app`,
    },
    name
  );
  const auth = getAuth(app);
  connectAuthEmulator(auth, 'http://127.0.0.1:19099', { disableWarnings: true });

  const db = initializeFirestore(
    app,
    { experimentalForceLongPolling: true },
    DATABASE_ID
  );
  connectFirestoreEmulator(db, '127.0.0.1', 18080);

  const functions = getFunctions(app, 'us-central1');
  connectFunctionsEmulator(functions, '127.0.0.1', 15001);

  const storage = getStorage(app);
  connectStorageEmulator(storage, '127.0.0.1', 19199);

  return { app, auth, db, functions, storage };
}

function waitForCondition(checkFn, timeoutMs = 6000) {
  return new Promise((resolve, reject) => {
    const start = Date.now();
    const timer = setInterval(() => {
      if (checkFn()) {
        clearInterval(timer);
        resolve();
      } else if (Date.now() - start > timeoutMs) {
        clearInterval(timer);
        reject(new Error('Timed out waiting for real-time Firestore condition'));
      }
    }, 50);
  });
}

const mobileClient = createClientBundle('mobile-patient');
const superAdminClient = createClientBundle('web-super-admin');
const dietitianClient = createClientBundle('web-dietitian-1');
const otherDietitianClient = createClientBundle('web-dietitian-2');

let superAdminUid;
let dietitian1Uid;
let dietitian2Uid;
let patientUid;
let patientEmail = `e2e_patient_${Date.now()}@diet2dine.test`;

test.before(async () => {
  // Provision 1 Super Admin and 2 Dietitians via Admin Auth + Custom Claims
  const saRec = await adminAuth.createUser({
    email: `sa_${Date.now()}@diet2dine.test`,
    password: 'Password123!',
    displayName: 'E2E Super Admin',
    emailVerified: true,
  });
  superAdminUid = saRec.uid;
  await adminAuth.setCustomUserClaims(superAdminUid, {
    role: 'super_admin',
    super_admin: true,
    admin: true,
  });
  await adminDb.collection('users').doc(superAdminUid).set({
    uid: superAdminUid,
    email: saRec.email,
    displayName: 'E2E Super Admin',
    role: 'super_admin',
    status: 'active',
  });

  const rd1Rec = await adminAuth.createUser({
    email: `rd1_${Date.now()}@diet2dine.test`,
    password: 'Password123!',
    displayName: 'Dr. Ananya E2E',
    emailVerified: true,
  });
  dietitian1Uid = rd1Rec.uid;
  await adminAuth.setCustomUserClaims(dietitian1Uid, {
    role: 'dietitian',
    dietitian: true,
  });
  await adminDb.collection('dietitians').doc(dietitian1Uid).set({
    uid: dietitian1Uid,
    email: rd1Rec.email,
    displayName: 'Dr. Ananya E2E',
    role: 'dietitian',
    status: 'active',
    isAvailable: true,
  });
  await adminDb.collection('users').doc(dietitian1Uid).set({
    uid: dietitian1Uid,
    email: rd1Rec.email,
    displayName: 'Dr. Ananya E2E',
    role: 'dietitian',
    status: 'active',
  });

  const rd2Rec = await adminAuth.createUser({
    email: `rd2_${Date.now()}@diet2dine.test`,
    password: 'Password123!',
    displayName: 'Dr. Other E2E',
    emailVerified: true,
  });
  dietitian2Uid = rd2Rec.uid;
  await adminAuth.setCustomUserClaims(dietitian2Uid, {
    role: 'dietitian',
    dietitian: true,
  });
  await adminDb.collection('dietitians').doc(dietitian2Uid).set({
    uid: dietitian2Uid,
    email: rd2Rec.email,
    displayName: 'Dr. Other E2E',
    role: 'dietitian',
    status: 'active',
    isAvailable: true,
  });
  await adminDb.collection('users').doc(dietitian2Uid).set({
    uid: dietitian2Uid,
    email: rd2Rec.email,
    displayName: 'Dr. Other E2E',
    role: 'dietitian',
    status: 'active',
  });

  await signInWithEmailAndPassword(superAdminClient.auth, saRec.email, 'Password123!');
  await signInWithEmailAndPassword(dietitianClient.auth, rd1Rec.email, 'Password123!');
  await signInWithEmailAndPassword(otherDietitianClient.auth, rd2Rec.email, 'Password123!');
});

test.after(async () => {
  await Promise.allSettled([
    deleteApp(mobileClient.app),
    deleteApp(superAdminClient.app),
    deleteApp(dietitianClient.app),
    deleteApp(otherDietitianClient.app),
  ]);
});

test('TEST 1 & 2: Mobile registration -> Web Super Admin real-time sync -> Dietitian assignment & isolation', async () => {
  const seenBySuperAdmin = new Map();
  const unsubSa = onSnapshot(collection(superAdminClient.db, 'users'), (snap) => {
    for (const d of snap.docs) seenBySuperAdmin.set(d.id, d.data());
  });

  const cred = await createUserWithEmailAndPassword(
    mobileClient.auth,
    patientEmail,
    'Patient123!'
  );
  patientUid = cred.user.uid;

  await setDoc(doc(mobileClient.db, 'users', patientUid), {
    uid: patientUid,
    email: patientEmail,
    displayName: 'Test Mobile Patient',
    role: 'user',
    status: 'pending_approval',
    hasActivePlan: false,
    clinicalIntake: {
      userId: patientUid,
      gender: 'Female',
      age: 34,
      heightCm: 160,
      weightKg: 68,
      primaryGoal: 'Weight loss',
      isCompleted: true,
      status: 'pending_approval',
      hasPendingApproval: true,
    },
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });

  await waitForCondition(() => seenBySuperAdmin.has(patientUid));
  unsubSa();
  assert.equal(seenBySuperAdmin.get(patientUid).displayName, 'Test Mobile Patient');
  assert.equal(seenBySuperAdmin.get(patientUid).status, 'pending_approval');

  // TEST 2: Super Admin assigns patient to dietitian_1 via assignPatientToDietitian Cloud Function
  const assignFn = httpsCallable(superAdminClient.functions, 'assignPatientToDietitian');
  const assignRes = await assignFn({ patientId: patientUid, dietitianId: dietitian1Uid });
  assert.equal(assignRes.data.success, true);

  // Verify assigned dietitian 1 can read patient, while dietitian 2 is denied
  const rd1Doc = await getDoc(doc(dietitianClient.db, 'users', patientUid));
  assert.equal(rd1Doc.exists(), true);
  assert.equal(rd1Doc.data().assignedAdminId, dietitian1Uid);

  await assert.rejects(
    () => getDoc(doc(otherDietitianClient.db, 'users', patientUid)),
    /permission|PERMISSION_DENIED/i
  );
});

test('TEST 3 & 16 & Phase 4: Web Dietitian publishes plan -> Mobile real-time sync + Meal check-in + Completed-meal protection + v2 update', async () => {
  const todayStr = new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Kolkata' });

  const mobilePlans = [];
  const unsubPlan = onSnapshot(
    query(
      collection(mobileClient.db, 'diet_plans'),
      where('userId', '==', patientUid),
      where('status', '==', 'published')
    ),
    (snap) => {
      mobilePlans.length = 0;
      for (const d of snap.docs) mobilePlans.push(d.data());
    }
  );

  // Publish v1 from Web Dietitian via Cloud Function
  const publishFn = httpsCallable(dietitianClient.functions, 'publishDietPlan');
  const pubV1 = await publishFn({
    userId: patientUid,
    title: 'Phase 1 Clinical Protocol',
    effectiveStartDate: todayStr,
    meals: [
      { mealId: 'breakfast', slotId: 'breakfast', name: 'Steamed Idli & Sambar', mealType: 'breakfast', time: '08:30 AM', portion: '2 idlis' },
      { mealId: 'lunch', slotId: 'lunch', name: 'Quinoa Khichdi', mealType: 'lunch', time: '01:00 PM', portion: '1 bowl' },
      { mealId: 'snacks', slotId: 'snacks', name: 'Roasted Makhana', mealType: 'snacks', time: '05:00 PM', portion: '30g' },
      { mealId: 'dinner', slotId: 'dinner', name: 'Moong Dal Soup', mealType: 'dinner', time: '08:00 PM', portion: '1 bowl' },
    ],
  });
  assert.equal(pubV1.data.version, 1);

  await waitForCondition(() => mobilePlans.some((p) => p.version === 1));
  assert.equal(mobilePlans[0].meals.length, 4);

  // Patient checks in Breakfast on Mobile via recordMealCheckIn CF
  const checkInFn = httpsCallable(mobileClient.functions, 'recordMealCheckIn');
  const bCheckIn = await checkInFn({
    userId: patientUid,
    localDate: todayStr,
    slotId: 'breakfast',
    mealId: 'breakfast',
    mealName: 'Steamed Idli & Sambar',
    completed: true,
    photoUrl: `https://example.com/${patientUid}/breakfast.jpg`,
  });
  assert.equal(bCheckIn.data.completed, true);
  assert.equal(bCheckIn.data.currentStreak, 1);
  assert.equal(bCheckIn.data.celebrationType, 'first_meal');

  // Verify Web Dietitian immediately observes completed meal in daily_logs & meal_logs
  const webMealLog = await getDoc(
    doc(dietitianClient.db, 'users', patientUid, 'meal_logs', `${todayStr}_breakfast`)
  );
  assert.equal(webMealLog.exists(), true);
  assert.equal(webMealLog.data().completed, true);

  // Publish v2 trying to overwrite already-completed Breakfast -> Completed Meal Protection must preserve v1 breakfast!
  const pubV2 = await publishFn({
    userId: patientUid,
    title: 'Phase 2 Protocol',
    effectiveStartDate: todayStr,
    meals: [
      { mealId: 'breakfast', slotId: 'breakfast', name: 'CHANGED OVERWRITE OATS', mealType: 'breakfast', time: '08:30 AM', portion: '1 bowl' },
      { mealId: 'lunch', slotId: 'lunch', name: 'Millet Vegetable Pulao', mealType: 'lunch', time: '01:00 PM', portion: '1 bowl' },
      { mealId: 'snacks', slotId: 'snacks', name: 'Green Tea', mealType: 'snacks', time: '05:00 PM', portion: '1 cup' },
      { mealId: 'dinner', slotId: 'dinner', name: 'Grilled Paneer', mealType: 'dinner', time: '08:00 PM', portion: '100g' },
    ],
  });
  assert.equal(pubV2.data.version, 2);

  await waitForCondition(() => mobilePlans.some((p) => p.version === 2));
  const v2Plan = mobilePlans.find((p) => p.version === 2);
  const protectedBreakfast = v2Plan.meals.find((m) => m.slotId === 'breakfast');
  assert.equal(protectedBreakfast.name, 'Steamed Idli & Sambar');
  assert.equal(protectedBreakfast.lockedCompletedToday, true);
  const updatedLunch = v2Plan.meals.find((m) => m.slotId === 'lunch');
  assert.equal(updatedLunch.name, 'Millet Vegetable Pulao');

  unsubPlan();
});

test('TEST 4 & 5: Meal photo upload + Dietitian review & feedback -> Mobile real-time view', async () => {
  const todayStr = new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Kolkata' });

  // Patient uploads food photo to Storage
  const photoRef = storageRef(mobileClient.storage, `users/${patientUid}/meal_photos/lunch_test.jpg`);
  await uploadString(photoRef, 'fake-jpeg-data', 'raw', { contentType: 'image/jpeg' });
  const bytesByRd1 = await getBytes(
    storageRef(dietitianClient.storage, `users/${patientUid}/meal_photos/lunch_test.jpg`)
  );
  assert.ok(bytesByRd1.byteLength > 0);

  // Unauthorized Dietitian 2 MUST be denied reading Patient's photo in Storage
  await assert.rejects(
    () => getBytes(storageRef(otherDietitianClient.storage, `users/${patientUid}/meal_photos/lunch_test.jpg`))
  );

  // Patient watches meal log in real time; Dietitian reviews via Cloud Function
  let feedbackSeenOnMobile = null;
  const unsubMeal = onSnapshot(
    doc(mobileClient.db, 'users', patientUid, 'meal_logs', `${todayStr}_breakfast`),
    (snap) => {
      if (snap.exists()) feedbackSeenOnMobile = snap.data();
    }
  );

  const reviewFn = httpsCallable(dietitianClient.functions, 'reviewMealEntry');
  await reviewFn({
    userId: patientUid,
    mealLogId: `${todayStr}_breakfast`,
    feedback: 'Balanced sambar portion! Keep it up.',
    reviewed: true,
  });

  await waitForCondition(() => feedbackSeenOnMobile?.reviewed === true);
  assert.equal(feedbackSeenOnMobile.dietitianFeedback, 'Balanced sambar portion! Keep it up.');
  unsubMeal();
});

test('TEST 6-10: Weight (+edit), Water, Steps, Sleep, BGL, Medications cross-platform sync', async () => {
  const todayStr = new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Kolkata' });

  // TEST 6: Weight add & edit
  const wRef = await addDoc(collection(mobileClient.db, 'weight_logs'), {
    userId: patientUid,
    weightKg: 68.5,
    date: todayStr,
    timestamp: serverTimestamp(),
  });
  await updateDoc(wRef, { weightKg: 67.9, updatedAt: serverTimestamp() });
  const wSnap = await getDoc(doc(dietitianClient.db, 'weight_logs', wRef.id));
  assert.equal(wSnap.data().weightKg, 67.9);

  // TEST 7: Water
  await setDoc(doc(mobileClient.db, 'water_logs', `${patientUid}_${todayStr}`), {
    userId: patientUid,
    date: todayStr,
    glasses: 5,
    targetGlasses: 8,
    updatedAt: serverTimestamp(),
  });
  const waterWeb = await getDoc(doc(dietitianClient.db, 'water_logs', `${patientUid}_${todayStr}`));
  assert.equal(waterWeb.data().glasses, 5);

  // TEST 8: Sleep & Steps
  await setDoc(doc(mobileClient.db, 'sleep_logs', `${patientUid}_${todayStr}`), {
    userId: patientUid,
    date: todayStr,
    hours: 7.5,
    quality: 'Good',
  });
  await setDoc(doc(mobileClient.db, 'step_logs', `${patientUid}_${todayStr}`), {
    userId: patientUid,
    date: todayStr,
    steps: 4500,
    goalSteps: 6000,
  });
  const sleepWeb = await getDoc(doc(dietitianClient.db, 'sleep_logs', `${patientUid}_${todayStr}`));
  const stepWeb = await getDoc(doc(dietitianClient.db, 'step_logs', `${patientUid}_${todayStr}`));
  assert.equal(sleepWeb.data().hours, 7.5);
  assert.equal(stepWeb.data().steps, 4500);

  // TEST 9: Blood Glucose
  const bglRef = await addDoc(collection(mobileClient.db, 'bgl_logs'), {
    userId: patientUid,
    date: todayStr,
    levelMgDl: 98,
    context: 'Fasting',
    timestamp: serverTimestamp(),
  });
  const bglWeb = await getDoc(doc(dietitianClient.db, 'bgl_logs', bglRef.id));
  assert.equal(bglWeb.data().levelMgDl, 98);
  assert.equal(bglWeb.data().context, 'Fasting');

  // TEST 10: Medications & Workouts
  const medRef = await addDoc(collection(mobileClient.db, 'medications'), {
    userId: patientUid,
    name: 'Vitamin D3',
    dosage: '60000 IU weekly',
    timing: 'Morning',
    isTakenToday: false,
  });
  await updateDoc(medRef, { isTakenToday: true });
  const medWeb = await getDoc(doc(dietitianClient.db, 'medications', medRef.id));
  assert.equal(medWeb.data().isTakenToday, true);
});

test('TEST 11-15: Clinical reports Storage isolation, Consultations, Help requests, Recipes, and Offline/Reconnect', async () => {
  // TEST 11: Clinical medical report upload & strict assigned-dietitian isolation
  const repRef = storageRef(mobileClient.storage, `users/${patientUid}/reports/thyroid_panel.pdf`);
  await uploadString(repRef, 'pdf-content-test', 'raw', { contentType: 'application/pdf' });
  await addDoc(collection(mobileClient.db, 'medical_reports'), {
    userId: patientUid,
    title: 'Thyroid Panel',
    fileName: 'thyroid_panel.pdf',
    storagePath: `users/${patientUid}/reports/thyroid_panel.pdf`,
    status: 'Submitted',
    createdAt: serverTimestamp(),
  });
  const rd1Bytes = await getBytes(
    storageRef(dietitianClient.storage, `users/${patientUid}/reports/thyroid_panel.pdf`)
  );
  assert.ok(rd1Bytes.byteLength > 0);
  await assert.rejects(
    () => getBytes(storageRef(otherDietitianClient.storage, `users/${patientUid}/reports/thyroid_panel.pdf`))
  );

  // TEST 12: Consultation Booking -> Web confirms timing -> Mobile sees update
  const bookRef = await addDoc(collection(mobileClient.db, 'consultation_bookings'), {
    userId: patientUid,
    patientName: 'Test Mobile Patient',
    preferredDate: '2026-12-10',
    preferredTimeSlot: '10:00 AM - 10:45 AM',
    status: 'Pending',
    createdAt: serverTimestamp(),
  });
  await updateDoc(doc(dietitianClient.db, 'consultation_bookings', bookRef.id), {
    status: 'Confirmed',
    preferredTimeSlot: '11:30 AM - 12:15 PM',
    assignedDietitianId: dietitian1Uid,
  });
  const confirmedBooking = await getDoc(doc(mobileClient.db, 'consultation_bookings', bookRef.id));
  assert.equal(confirmedBooking.data().status, 'Confirmed');
  assert.equal(confirmedBooking.data().preferredTimeSlot, '11:30 AM - 12:15 PM');

  // TEST 13: Help Request -> Web replies via CF -> Mobile reads reply
  const helpId = `req_${Date.now()}`;
  await setDoc(doc(mobileClient.db, 'help_requests', helpId), {
    id: helpId,
    userId: patientUid,
    userName: 'Test Mobile Patient',
    userEmail: patientEmail,
    subject: 'Rice swap question',
    message: 'Can I swap rice with millets?',
    status: 'open',
    unreadByAdmin: true,
    unreadByPatient: false,
    createdAt: serverTimestamp(),
  });
  const respondFn = httpsCallable(dietitianClient.functions, 'respondHelpRequest');
  await respondFn({
    requestId: helpId,
    adminResponse: 'Yes, 1 cup cooked foxtail millet works great.',
    status: 'resolved',
  });
  const helpMobile = await getDoc(doc(mobileClient.db, 'help_requests', helpId));
  assert.equal(helpMobile.data().status, 'resolved');
  assert.equal(helpMobile.data().unreadByPatient, true);

  // TEST 15: Admin creates recipe -> Mobile sees master_recipes update
  await setDoc(doc(dietitianClient.db, 'master_recipes', 'recipe_e2e_1'), {
    id: 'recipe_e2e_1',
    name: 'E2E Millet Pongal',
    category: 'Tiffin Items',
    dietType: 'Veg',
    calories: 240,
  });
  const mobileRecipe = await getDoc(doc(mobileClient.db, 'master_recipes', 'recipe_e2e_1'));
  assert.equal(mobileRecipe.data().name, 'E2E Millet Pongal');

  // Phase 4: Offline queue & reconnect persistence
  await disableNetwork(mobileClient.db);
  const offlineWritePromise = setDoc(doc(mobileClient.db, 'step_logs', `${patientUid}_offline`), {
    userId: patientUid,
    date: 'offline',
    steps: 1200,
    goalSteps: 6000,
  });
  await enableNetwork(mobileClient.db);
  await offlineWritePromise;
  const syncedOffline = await getDoc(doc(dietitianClient.db, 'step_logs', `${patientUid}_offline`));
  assert.equal(syncedOffline.data().steps, 1200);

  // TEST 17: Web SKS/Follow-Up update + Concurrent Mobile/Web updates without data corruption
  await Promise.all([
    updateDoc(doc(dietitianClient.db, 'users', patientUid), {
      sksPrescription: {
        startText: 'Warm water in morning (300 ml)',
        keepText: '40 min brisk walk',
        stopText: 'Late dinner after 9 PM',
      },
      followUpPlan: {
        nextReviewDate: '2026-12-12',
        summary: 'Review fasting glucose and lunch portions',
      },
      updatedAt: serverTimestamp(),
    }),
    setDoc(
      doc(mobileClient.db, 'users', patientUid),
      {
        preferredCallTime: '06:00 PM',
        updatedAt: serverTimestamp(),
      },
      { merge: true },
    ),
  ]);

  const mergedProfile = await getDoc(doc(mobileClient.db, 'users', patientUid));
  assert.equal(mergedProfile.data().sksPrescription.startText, 'Warm water in morning (300 ml)');
  assert.equal(mergedProfile.data().followUpPlan.nextReviewDate, '2026-12-12');
  assert.equal(mergedProfile.data().preferredCallTime, '06:00 PM');
  assert.equal(mergedProfile.data().displayName, 'Test Mobile Patient');
});

test('Custom Meal Combo Builder: Publish immutable foodItems + real-time Mobile sync without erasing meal_logs', async () => {
  const todayStr = new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Kolkata' });

  // Save draft combo record first
  await setDoc(doc(dietitianClient.db, 'meal_combos', `combo_${patientUid}_preworkout`), {
    comboId: `combo_${patientUid}_preworkout`,
    userId: patientUid,
    mealId: 'pre_workout',
    mealType: 'pre_workout',
    name: 'Almond Banana Pre-Workout Combo',
    status: 'draft',
    calories: 185,
    proteinGrams: 5.5,
    carbsGrams: 27.0,
    fatsGrams: 6.5,
  });

  // Publish combo into diet plan via Cloud Function
  const publishFn = httpsCallable(dietitianClient.functions, 'publishDietPlan');
  const pubRes = await publishFn({
    userId: patientUid,
    title: 'Phase 2 Custom Combo Plan',
    effectiveStartDate: todayStr,
    meals: [
      {
        mealId: 'pre_workout',
        slotId: 'pre_workout',
        mealType: 'pre_workout',
        name: 'Almond Banana Pre-Workout Combo',
        time: '06:00 AM',
        portion: 'Almonds (10 pcs) + Milk (200 ml)',
        calories: 190,
        proteinGrams: 8.6,
        carbsGrams: 12.4,
        fatsGrams: 11.2,
        hasVerifiedNutrition: true,
        foodItems: [
          {
            itemId: 'item_almonds',
            foodId: 'food_almonds',
            name: 'Soaked Almonds',
            quantity: 10,
            unit: 'pieces',
            calories: 70,
            proteinGrams: 2.6,
            carbsGrams: 2.4,
            fatsGrams: 6.0,
            hasVerifiedNutrition: true,
            referenceQuantity: 10,
            referenceUnit: 'pieces',
          },
          {
            itemId: 'item_milk',
            foodId: 'food_milk',
            name: 'Skimmed Milk',
            quantity: 200,
            unit: 'ml',
            calories: 120,
            proteinGrams: 6.0,
            carbsGrams: 10.0,
            fatsGrams: 5.2,
            hasVerifiedNutrition: true,
            referenceQuantity: 100,
            referenceUnit: 'ml',
          },
        ],
      },
    ],
  });
  assert.equal(pubRes.data.success, true);

  // Mobile reads active pointer and verifies full immutable foodItems breakdown
  const mobileActivePlan = await getDoc(doc(mobileClient.db, 'diet_plans', `plan_${patientUid}`));
  assert.equal(mobileActivePlan.exists(), true);
  const preWorkout = mobileActivePlan.data().meals.find((m) => m.mealType === 'pre_workout');
  assert.ok(preWorkout, 'Pre-workout combo must sync to mobile diet_plans');
  assert.equal(preWorkout.calories, 190);
  assert.equal(preWorkout.foodItems.length, 2);
  assert.equal(preWorkout.foodItems[0].name, 'Soaked Almonds');
  assert.equal(preWorkout.foodItems[0].quantity, 10);
  assert.equal(preWorkout.foodItems[1].unit, 'ml');

  // Verify previously checked-in Breakfast meal log was NOT erased by v+1 combo update
  const existingLog = await getDoc(
    doc(mobileClient.db, 'users', patientUid, 'meal_logs', `${todayStr}_breakfast`)
  );
  assert.equal(existingLog.exists(), true);
  assert.equal(existingLog.data().completed, true);
});

test('14-day reusable combo assignment, independent daily statuses (completed/partial/skipped), and version isolation', async () => {
  const now = new Date();
  const fmt = (d) => d.toLocaleDateString('en-CA', { timeZone: 'Asia/Kolkata' });
  const day1 = fmt(now);
  const day2 = fmt(new Date(now.getTime() - 1 * 86400000));
  const day3 = fmt(new Date(now.getTime() - 2 * 86400000));
  const day14 = fmt(new Date(now.getTime() + 13 * 86400000));

  const patientUid = 'e2e_14day_patient';
  const rdEmail = 'e2e_rd14@diet2dine.app';
  const patientEmail = 'e2e_pat14@diet2dine.app';
  const pw = 'TestPass@1234';

  await adminAuth.createUser({ uid: 'e2e_rd14', email: rdEmail, password: pw });
  await adminAuth.setCustomUserClaims('e2e_rd14', { role: 'dietitian', dietitian: true });
  await adminAuth.createUser({ uid: patientUid, email: patientEmail, password: pw });
  await adminAuth.setCustomUserClaims(patientUid, { role: 'user' });

  await adminDb.doc('users/e2e_rd14').set({ uid: 'e2e_rd14', role: 'dietitian', email: rdEmail });
  await adminDb.doc(`users/${patientUid}`).set({
    uid: patientUid,
    role: 'user',
    email: patientEmail,
    assignedAdminId: 'e2e_rd14',
  });
  await adminDb.doc(`careAssignments/${patientUid}`).set({
    userId: patientUid,
    dietitianId: 'e2e_rd14',
  });

  const rd = createClientBundle('rd14');
  const pat = createClientBundle('pat14');
  try {
    await signInWithEmailAndPassword(rd.auth, rdEmail, pw);
    await signInWithEmailAndPassword(pat.auth, patientEmail, pw);

    // 1. Dietitian saves reusable templates into /meal_combo_templates
    await setDoc(doc(rd.db, 'meal_combo_templates', 'e2e_bf_1'), {
      templateId: 'e2e_bf_1',
      category: 'breakfast',
      name: 'Breakfast Combo 1',
      totalCalories: 300,
    });

    // 2. Dietitian assigns 14-day Breakfast + Lunch + Dinner plan via Cloud Function
    const publishFn = httpsCallable(rd.functions, 'publishDietPlan');
    const pub1 = await publishFn({
      userId: patientUid,
      title: '14-Day Fixed Combo Regimen',
      effectiveStartDate: day1,
      effectiveEndDate: day14,
      durationDays: 14,
      selectedComboIds: {
        breakfast: 'e2e_bf_1',
        lunch: 'e2e_ln_1',
        dinner: 'e2e_dn_1',
      },
      meals: [
        { mealId: 'breakfast', slotId: 'breakfast', mealType: 'breakfast', name: 'Breakfast Combo 1', time: '08:30 AM', calories: 300 },
        { mealId: 'lunch', slotId: 'lunch', mealType: 'lunch', name: 'Lunch Combo 1', time: '01:00 PM', calories: 450 },
        { mealId: 'dinner', slotId: 'dinner', mealType: 'dinner', name: 'Dinner Combo 1', time: '08:00 PM', calories: 360 },
      ],
    });
    assert.equal(pub1.data.success, true);

    const activeDoc = await getDoc(doc(pat.db, 'diet_plans', `plan_${patientUid}`));
    assert.equal(activeDoc.exists(), true);
    assert.equal(activeDoc.data().durationDays, 14);
    assert.equal(activeDoc.data().effectiveStartDate, day1);
    assert.equal(activeDoc.data().effectiveEndDate, day14);
    assert.equal(activeDoc.data().selectedComboIds.breakfast, 'e2e_bf_1');

    // 3. Patient logs independent activity across multiple dates (Completed, Partial, Skipped) without photos
    const checkInFn = httpsCallable(pat.functions, 'recordMealCheckIn');
    await checkInFn({
      userId: patientUid,
      planId: activeDoc.data().planId,
      planVersion: 1,
      mealId: 'breakfast',
      mealName: 'Breakfast Combo 1',
      localDate: day1,
      completed: true,
      status: 'completed',
      patientNote: 'Felt great',
    });
    await checkInFn({
      userId: patientUid,
      planId: activeDoc.data().planId,
      planVersion: 1,
      mealId: 'lunch',
      mealName: 'Lunch Combo 1',
      localDate: day2,
      completed: false,
      status: 'partial',
      actualQuantity: 'Half rice bowl only',
    });
    await checkInFn({
      userId: patientUid,
      planId: activeDoc.data().planId,
      planVersion: 1,
      mealId: 'dinner',
      mealName: 'Dinner Combo 1',
      localDate: day3,
      completed: false,
      status: 'skipped',
      skipReason: 'Late travel',
    });

    const day2Log = await getDoc(doc(pat.db, 'users', patientUid, 'meal_logs', `${day2}_lunch`));
    const day3Log = await getDoc(doc(pat.db, 'users', patientUid, 'meal_logs', `${day3}_dinner`));
    assert.equal(day2Log.data().status, 'partial');
    assert.equal(day2Log.data().actualQuantity, 'Half rice bowl only');
    assert.equal(day3Log.data().status, 'skipped');
    assert.equal(day3Log.data().skipReason, 'Late travel');

    // 4. Replacing plan creates new version without erasing previous version or patient logs
    const pub2 = await publishFn({
      userId: patientUid,
      title: '14-Day Phase 2 Plan',
      effectiveStartDate: day1,
      effectiveEndDate: day14,
      durationDays: 14,
      meals: [
        { mealId: 'breakfast', slotId: 'breakfast', mealType: 'breakfast', name: 'Breakfast Combo 2', time: '08:30 AM', calories: 340 },
        { mealId: 'lunch', slotId: 'lunch', mealType: 'lunch', name: 'Lunch Combo 1', time: '01:00 PM', calories: 450 },
        { mealId: 'dinner', slotId: 'dinner', mealType: 'dinner', name: 'Dinner Combo 1', time: '08:00 PM', calories: 360 },
      ],
    });
    assert.equal(pub2.data.version, 2);

    const v1Preserved = await getDoc(doc(pat.db, 'diet_plans', `plan_${patientUid}_v1`));
    const v2Created = await getDoc(doc(pat.db, 'diet_plans', `plan_${patientUid}_v2`));
    const logAfterReplace = await getDoc(doc(pat.db, 'users', patientUid, 'meal_logs', `${day1}_breakfast`));
    assert.equal(v1Preserved.exists(), true);
    assert.equal(v2Created.exists(), true);
    assert.equal(logAfterReplace.exists(), true);
    assert.equal(logAfterReplace.data().completed, true);
  } finally {
    await deleteApp(rd.app);
    await deleteApp(pat.app);
  }
});

test('TEST 10: Food Image Snapshot Mapping, 30d Past Logging, Future Date Rejection & deletePatientAccount E2E', async () => {
  const rd = createClientBundle('rd_phase10_e2e');
  const pat = createClientBundle('pat_phase10_e2e');

  try {
    const rdEmail = `rd_p10_${Date.now()}@diet2dine.test`;
    const rdRec = await adminAuth.createUser({ email: rdEmail, password: 'Password123!' });
    await adminAuth.setCustomUserClaims(rdRec.uid, { role: 'dietitian', dietitian: true });
    await adminDb.collection('users').doc(rdRec.uid).set({
      uid: rdRec.uid,
      email: rdEmail,
      role: 'dietitian',
      status: 'active',
    });

    const patEmail = `pat_p10_${Date.now()}@diet2dine.test`;
    const patRec = await adminAuth.createUser({ email: patEmail, password: 'Password123!' });
    const pUid = patRec.uid;
    await adminDb.collection('users').doc(pUid).set({
      uid: pUid,
      email: patEmail,
      displayName: 'Phase10 E2E Patient',
      role: 'user',
      status: 'approved',
      assignedAdminId: rdRec.uid,
    });
    await adminDb.collection('careAssignments').doc(pUid).set({
      userId: pUid,
      dietitianId: rdRec.uid,
    });

    await signInWithEmailAndPassword(rd.auth, rdEmail, 'Password123!');
    await signInWithEmailAndPassword(pat.auth, patEmail, 'Password123!');

    const fmtIst = (offsetDays) => {
      const istMs = Date.now() + 330 * 60 * 1000 + offsetDays * 86400 * 1000;
      return new Date(istMs).toISOString().slice(0, 10);
    };

    const todayStr = fmtIst(0);
    const past10Str = fmtIst(-10);
    const past35Str = fmtIst(-35);
    const tomorrowStr = fmtIst(1);

    // 1. Publish diet plan containing per-item food images
    const publishFn = httpsCallable(rd.functions, 'publishDietPlan');
    await publishFn({
      userId: pUid,
      title: 'South Indian Image Verified Plan',
      effectiveStartDate: todayStr,
      effectiveEndDate: fmtIst(13),
      durationDays: 14,
      meals: [
        {
          mealId: 'breakfast',
          slotId: 'breakfast',
          mealType: 'breakfast',
          name: 'Idli with Sambar & Chutney',
          time: '08:30 AM',
          calories: 320,
          imageUrl: 'assets/images/idli.jpg',
          foodItems: [
            {
              foodId: 'std_idli',
              name: 'Idli',
              quantity: 2,
              unit: 'pieces',
              calories: 140,
              imageUrl: 'assets/images/idli.jpg',
            },
            {
              foodId: 'std_sambar',
              name: 'Sambar',
              quantity: 150,
              unit: 'ml',
              calories: 90,
              imageUrl: 'assets/images/foods/sambar.jpg',
            },
            {
              foodId: 'std_chutney',
              name: 'Coconut Chutney',
              quantity: 2,
              unit: 'tablespoons',
              calories: 90,
              imageUrl: 'assets/images/foods/coconut_chutney.jpg',
            },
          ],
        },
      ],
    });

    const planSnap = await getDoc(doc(pat.db, 'diet_plans', `plan_${pUid}`));
    assert.equal(planSnap.exists(), true);
    assert.equal(planSnap.data().meals[0].foodItems[0].imageUrl, 'assets/images/idli.jpg');
    assert.equal(planSnap.data().meals[0].foodItems[1].imageUrl, 'assets/images/foods/sambar.jpg');
    assert.equal(planSnap.data().meals[0].foodItems[2].imageUrl, 'assets/images/foods/coconut_chutney.jpg');

    // 2. Date policy enforcement in recordMealCheckIn Cloud Function
    const checkInFn = httpsCallable(pat.functions, 'recordMealCheckIn');
    await checkInFn({
      userId: pUid,
      mealId: 'breakfast',
      mealName: 'Idli with Sambar & Chutney',
      localDate: todayStr,
      completed: true,
      status: 'completed',
    });
    await checkInFn({
      userId: pUid,
      mealId: 'breakfast',
      mealName: 'Idli with Sambar & Chutney',
      localDate: past10Str,
      completed: true,
      status: 'completed',
    });
    const past10Doc = await getDoc(doc(pat.db, 'users', pUid, 'meal_logs', `${past10Str}_breakfast`));
    assert.equal(past10Doc.exists(), true);

    await assert.rejects(
      () =>
        checkInFn({
          userId: pUid,
          mealId: 'breakfast',
          mealName: 'Future Meal',
          localDate: tomorrowStr,
          completed: true,
          status: 'completed',
        }),
      (err) => err.code === 'functions/invalid-argument'
    );

    await assert.rejects(
      () =>
        checkInFn({
          userId: pUid,
          mealId: 'breakfast',
          mealName: 'Expired Past Meal',
          localDate: past35Str,
          completed: true,
          status: 'completed',
        }),
      (err) => err.code === 'functions/invalid-argument'
    );

    // 3. Delete Patient Account enforces least-privilege & clears Auth + Firestore footprint
    const dietitianDeleteFn = httpsCallable(rd.functions, 'deletePatientAccount');
    await assert.rejects(
      () => dietitianDeleteFn({ userId: pUid }),
      (err) => err.code === 'functions/permission-denied'
    );

    const selfDeleteFn = httpsCallable(pat.functions, 'deletePatientAccount');
    const delRes = await selfDeleteFn({ userId: pUid });
    assert.equal(delRes.data.success, true);

    const deletedProfile = await adminDb.collection('users').doc(pUid).get();
    const deletedPlan = await adminDb.collection('diet_plans').doc(`plan_${pUid}`).get();
    assert.equal(deletedProfile.exists, false);
    assert.equal(deletedPlan.exists, false);
    await assert.rejects(
      () => adminAuth.getUser(pUid),
      (err) => err.code === 'auth/user-not-found'
    );
  } finally {
    await deleteApp(rd.app);
    await deleteApp(pat.app);
  }
});
