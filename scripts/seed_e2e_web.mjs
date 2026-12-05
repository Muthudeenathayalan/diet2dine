import admin from 'firebase-admin';
import { getFirestore } from 'firebase-admin/firestore';

const PROJECT_ID = 'dietitian-67654';
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:19099';
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:18080';

if (admin.apps.length === 0) {
  admin.initializeApp({ projectId: PROJECT_ID });
}

const auth = admin.auth();
const db = getFirestore(admin.app(), 'default');

async function ensureUser(email, password, displayName, claims, profileExtra = {}) {
  let rec;
  try {
    rec = await auth.getUserByEmail(email);
  } catch (e) {
    rec = await auth.createUser({ email, password, displayName, emailVerified: true });
  }
  await auth.setCustomUserClaims(rec.uid, claims);
  await db.collection('users').doc(rec.uid).set({
    uid: rec.uid,
    email,
    displayName,
    status: 'active',
    ...profileExtra,
  }, { merge: true });
  return rec;
}

const sa = await ensureUser('sa@diet2dine.test', 'Admin123!', 'Dr. Super Admin', {
  role: 'super_admin',
  super_admin: true,
  admin: true,
}, { role: 'super_admin' });

const rd = await ensureUser('rd@diet2dine.test', 'Diet123!', 'Dr. Ananya Sharma', {
  role: 'dietitian',
  dietitian: true,
}, { role: 'dietitian', specialization: 'Clinical Nutrition', isAvailable: true });

await db.collection('dietitians').doc(rd.uid).set({
  uid: rd.uid,
  email: 'rd@diet2dine.test',
  displayName: 'Dr. Ananya Sharma',
  role: 'dietitian',
  specialization: 'Clinical Nutrition',
  status: 'active',
  isAvailable: true,
}, { merge: true });

const patA = await ensureUser('patienta@diet2dine.test', 'Patient123!', 'Dr. Kayal Test', {
  role: 'user',
}, {
  role: 'user',
  age: 37,
  assignedAdminId: rd.uid,
  assignedAdminName: 'Dr. Ananya Sharma',
  hasActivePlan: true,
  currentPlanId: 'plan_patienta_v1',
  currentPlanVersion: 1,
  preferredCallTime: '11:00 AM - 01:00 PM',
  clinicalIntake: {
    userId: 'patienta',
    gender: 'Female',
    age: 37,
    heightCm: 154,
    weightKg: 65,
    primaryGoal: 'Weight loss',
    dietPreference: 'Non-Vegetarian',
    medicalConditions: ['Hypothyroidism'],
    isCompleted: true,
    status: 'approved',
    hasPendingApproval: false,
  },
  sksPrescription: {
    start: 'Warm water 300ml upon waking',
    keep: '40 min brisk walk daily',
    stop: 'Coffee on empty stomach',
    updatedBy: 'Dr. Ananya Sharma',
  },
  followUpPlan: {
    nextDate: '2026-12-12',
    focus: 'Weight loss',
    instructions: 'Track fasting glucose & morning weight.',
    status: 'scheduled',
    updatedBy: 'Dr. Ananya Sharma',
  },
});

await db.collection('careAssignments').doc(patA.uid).set({
  userId: patA.uid,
  patientId: patA.uid,
  dietitianId: rd.uid,
  dietitianName: 'Dr. Ananya Sharma',
});

const todayStr = new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Kolkata' });
await db.collection('workout_logs').doc(`${patA.uid}_${todayStr}_w1`).set({
  userId: patA.uid,
  workoutId: 'w1',
  title: 'Gentle Morning Joint Mobility',
  duration: '10 Mins',
  intensity: 'Low',
  date: todayStr,
  completed: true,
  timestamp: admin.firestore.FieldValue.serverTimestamp(),
});

console.log('SEEDED_E2E_WEB_OK', sa.uid, rd.uid, patA.uid);
