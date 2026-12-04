import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from '@firebase/rules-unit-testing';
import {
  doc,
  getDoc,
  setDoc,
  updateDoc,
} from 'firebase/firestore';
import {
  ref as storageRef,
  uploadString,
  getBytes,
} from 'firebase/storage';

const firestoreRules = fs.readFileSync('firestore.rules', 'utf8');
const storageRules = fs.readFileSync('storage.rules', 'utf8');

let testEnv;

test.before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'diet2dine-security-test',
    firestore: {
      rules: firestoreRules,
      host: '127.0.0.1',
      port: 18080,
    },
    storage: {
      rules: storageRules,
      host: '127.0.0.1',
      port: 19199,
    },
  });

  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users', 'patient_a'), {
      uid: 'patient_a',
      displayName: 'Patient A',
      role: 'user',
      assignedAdminId: 'dietitian_1',
    });
    await setDoc(doc(db, 'users', 'patient_b'), {
      uid: 'patient_b',
      displayName: 'Patient B',
      role: 'user',
      assignedAdminId: 'dietitian_2',
    });
    await setDoc(doc(db, 'careAssignments', 'patient_a'), {
      userId: 'patient_a',
      dietitianId: 'dietitian_1',
    });
    await setDoc(doc(db, 'diet_plans', 'plan_patient_a_v1'), {
      planId: 'plan_patient_a_v1',
      userId: 'patient_a',
      title: 'Care Plan A',
      status: 'published',
      version: 1,
    });
    await setDoc(doc(db, 'invoices', 'inv_a_1'), {
      userId: 'patient_a',
      amount: 1499,
      status: 'Paid',
    });
  });
});

test.after(async () => {
  await testEnv?.cleanup();
});

test('Unauthenticated users are denied everywhere', async () => {
  const unauthDb = testEnv.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(unauthDb, 'users', 'patient_a')));
  await assertFails(getDoc(doc(unauthDb, 'diet_plans', 'plan_patient_a_v1')));
  await assertFails(getDoc(doc(unauthDb, 'invoices', 'inv_a_1')));
});

test('Patients can only read/write own data and cannot escalate role or assignment', async () => {
  const ctxA = testEnv.authenticatedContext('patient_a', { role: 'user' });
  const dbA = ctxA.firestore();

  // Can read own profile, diet plan, and invoice
  await assertSucceeds(getDoc(doc(dbA, 'users', 'patient_a')));
  await assertSucceeds(getDoc(doc(dbA, 'diet_plans', 'plan_patient_a_v1')));
  await assertSucceeds(getDoc(doc(dbA, 'invoices', 'inv_a_1')));

  // Can log own meal and workout
  await assertSucceeds(
    setDoc(doc(dbA, 'users', 'patient_a', 'meal_logs', '2026-12-05_lunch'), {
      userId: 'patient_a',
      mealId: 'lunch',
      completed: true,
    })
  );
  await assertSucceeds(
    setDoc(doc(dbA, 'workout_logs', 'patient_a_w1'), {
      userId: 'patient_a',
      workoutId: 'w1',
      completed: true,
    })
  );

  // Cannot escalate role or tamper with assignedAdminId
  await assertFails(updateDoc(doc(dbA, 'users', 'patient_a'), { role: 'super_admin' }));
  await assertFails(
    updateDoc(doc(dbA, 'users', 'patient_a'), { assignedAdminId: 'dietitian_2' })
  );

  // Cannot read confidential admin_notes or create invoices
  await assertFails(
    setDoc(doc(dbA, 'users', 'patient_a', 'admin_notes', 'n1'), { note: 'fake' })
  );
  await assertFails(getDoc(doc(dbA, 'users', 'patient_a', 'admin_notes', 'n1')));
  await assertFails(
    setDoc(doc(dbA, 'invoices', 'inv_fake'), { userId: 'patient_a', amount: 1 })
  );

  // Cannot access Patient B
  await assertFails(getDoc(doc(dbA, 'users', 'patient_b')));
});

test('Email substring alone never grants staff access', async () => {
  const fakeAdmin = testEnv.authenticatedContext('attacker_1', {
    email: 'ananya.admin@clinic.com',
    role: 'user',
  });
  await assertFails(getDoc(doc(fakeAdmin.firestore(), 'users', 'patient_a')));
  await assertFails(
    setDoc(doc(fakeAdmin.firestore(), 'dietitians', 'd_evil'), { name: 'Evil' })
  );
});

test('Dietitian can manage assigned patient A but is blocked from unassigned patient B', async () => {
  const rd1 = testEnv.authenticatedContext('dietitian_1', {
    role: 'dietitian',
    dietitian: true,
  });
  const dbRd1 = rd1.firestore();

  // Assigned patient A allowed
  await assertSucceeds(getDoc(doc(dbRd1, 'users', 'patient_a')));
  await assertSucceeds(
    setDoc(doc(dbRd1, 'diet_plans', 'plan_patient_a_v2'), {
      planId: 'plan_patient_a_v2',
      userId: 'patient_a',
      status: 'published',
      version: 2,
    })
  );
  await assertSucceeds(
    setDoc(doc(dbRd1, 'users', 'patient_a', 'admin_notes', 'note_1'), {
      text: 'Monitor post-meal BGL',
    })
  );

  // Unassigned patient B denied
  await assertFails(getDoc(doc(dbRd1, 'users', 'patient_b')));
  await assertFails(
    setDoc(doc(dbRd1, 'diet_plans', 'plan_patient_b_v2'), {
      userId: 'patient_b',
      status: 'published',
    })
  );
  await assertFails(
    setDoc(doc(dbRd1, 'users', 'patient_b', 'admin_notes', 'n2'), { text: 'no' })
  );

  // Dietitian cannot provision dietitians or issue billing invoices
  await assertFails(
    setDoc(doc(dbRd1, 'dietitians', 'rd_new'), { displayName: 'New RD' })
  );
  await assertFails(
    setDoc(doc(dbRd1, 'invoices', 'inv_unauthorized'), {
      userId: 'patient_a',
      amount: 500,
    })
  );
});

test('Super Admin has full dietitian provisioning, billing, and cross-patient oversight', async () => {
  const sa = testEnv.authenticatedContext('super_admin_1', {
    role: 'super_admin',
    super_admin: true,
  });
  const dbSa = sa.firestore();

  await assertSucceeds(getDoc(doc(dbSa, 'users', 'patient_b')));
  await assertSucceeds(
    setDoc(doc(dbSa, 'dietitians', 'dietitian_3'), {
      uid: 'dietitian_3',
      displayName: 'Dr. Priya RD',
      role: 'dietitian',
    })
  );
  await assertSucceeds(
    setDoc(doc(dbSa, 'careAssignments', 'patient_b'), {
      userId: 'patient_b',
      dietitianId: 'dietitian_1',
    })
  );
  await assertSucceeds(
    setDoc(doc(dbSa, 'invoices', 'inv_sa_1'), {
      userId: 'patient_b',
      amount: 1499,
      status: 'Pending',
    })
  );
});

test('Storage rules enforce private patient report/photo ownership and content types', async () => {
  const stA = testEnv.authenticatedContext('patient_a', { role: 'user' }).storage();
  const stB = testEnv.authenticatedContext('patient_b', { role: 'user' }).storage();
  const stRd = testEnv
    .authenticatedContext('dietitian_1', { role: 'dietitian', dietitian: true })
    .storage();

  // Patient A can upload PDF medical report & JPEG meal photo
  await assertSucceeds(
    uploadString(
      storageRef(stA, 'users/patient_a/reports/lab1.pdf'),
      'pdf-bytes',
      'raw',
      { contentType: 'application/pdf' }
    )
  );
  await assertSucceeds(
    uploadString(
      storageRef(stA, 'users/patient_a/meal_photos/lunch.jpg'),
      'jpg-bytes',
      'raw',
      { contentType: 'image/jpeg' }
    )
  );

  // Disallowed content type rejected
  await assertFails(
    uploadString(
      storageRef(stA, 'users/patient_a/reports/script.exe'),
      'bad',
      'raw',
      { contentType: 'application/x-msdownload' }
    )
  );

  // Staff can read Patient A's report, Patient B is denied
  await assertSucceeds(getBytes(storageRef(stRd, 'users/patient_a/reports/lab1.pdf')));
  await assertFails(getBytes(storageRef(stB, 'users/patient_a/reports/lab1.pdf')));
  await assertFails(
    uploadString(
      storageRef(stB, 'users/patient_a/reports/tamper.pdf'),
      'bad',
      'raw',
      { contentType: 'application/pdf' }
    )
  );
});
