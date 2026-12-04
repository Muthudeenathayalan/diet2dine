/**
 * diet2dine - Local Emulator Seed Script
 * 
 * Seeds local Firebase Emulator Suite with:
 * 1. One Clinical Dietitian: Dr. Ananya Sharma (ananya@diet2dine.local)
 * 2. User A: Martha Jenkins (martha@diet2dine.local) - has active published diet plan & streak
 * 3. User B: David Vance (david@diet2dine.local) - isolated user with submitted intake awaiting review
 * 4. Standard Food Library: Idli, Rice & Dal Tadka, Chapati & Sabzi
 * 5. Intake Templates and care assignments
 *
 * Usage:
 *   node scripts/seed_emulator.js
 */

const admin = require('firebase-admin');

process.env.FIREBASE_AUTH_EMULATOR_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';
process.env.FIRESTORE_EMULATOR_HOST = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';
process.env.GCLOUD_PROJECT = process.env.GCLOUD_PROJECT || 'dietitian-67654';

if (admin.apps.length === 0) {
  admin.initializeApp({
    projectId: process.env.GCLOUD_PROJECT || 'dietitian-67654',
  });
}

const auth = admin.auth();
const db = admin.firestore();

async function getOrCreateUser(email, password, displayName, role = 'user') {
  let user;
  try {
    user = await auth.getUserByEmail(email);
  } catch (err) {
    if (err.code === 'auth/user-not-found') {
      user = await auth.createUser({
        email,
        password,
        displayName,
        emailVerified: true,
      });
    } else {
      throw err;
    }
  }

  if (role === 'admin') {
    await auth.setCustomUserClaims(user.uid, { admin: true, role: 'admin' });
  } else {
    await auth.setCustomUserClaims(user.uid, { admin: false, role: 'user' });
  }

  return user;
}

function formatDate(d) {
  return d.toISOString().split('T')[0];
}

async function seed() {
  console.log('[diet2dine] Starting emulator seed...');

  const today = new Date();
  const todayStr = formatDate(today);

  const yesterday = new Date(today);
  yesterday.setDate(yesterday.getDate() - 1);
  const yesterdayStr = formatDate(yesterday);

  const twoDaysAgo = new Date(today);
  twoDaysAgo.setDate(twoDaysAgo.getDate() - 2);
  const twoDaysAgoStr = formatDate(twoDaysAgo);

  // 1. Food Library
  const foods = [
    {
      id: 'food_idli',
      name: 'Steamed Idli with Sambar & Chutney',
      portion: '3 fluffy idlis with 1 cup warm sambar & fresh coconut chutney',
      time: '08:30 AM',
      mealType: 'breakfast',
      description: 'Gentle, fermented rice & lentil cakes that are easy to digest and rich in natural gut-friendly cultures.',
      dietitianNote: 'Steamed with care: high bio-availability of nutrients, soft on the stomach.',
      imageUrl: 'assets/images/idli.jpg',
      videoUrl: null,
    },
    {
      id: 'food_rice_dal',
      name: 'Steamed Basmati Rice with Golden Dal Tadka',
      portion: '1 medium bowl rice with 1 cup yellow dal tadka & greens',
      time: '01:00 PM',
      mealType: 'lunch',
      description: 'Heart-healthy yellow lentils simmered with cumin and turmeric, paired with fluffy, easy-to-chew grains.',
      dietitianNote: 'Prepared for your everyday: wholesome plant proteins and soothing turmeric.',
      imageUrl: 'assets/images/rice_dal.jpg',
      videoUrl: null,
    },
    {
      id: 'food_chapati',
      name: 'Whole Wheat Soft Chapati with Sabzi & Raita',
      portion: '2 warm, soft chapatis with mixed vegetable curry & cucumber raita',
      time: '08:00 PM',
      mealType: 'dinner',
      description: 'Wholesome fiber-rich wheat rotis lightly brushed with ghee, promoting steady evening blood sugar and calm rest.',
      dietitianNote: 'Light evening meal: supports restful digestion without heavy oil.',
      imageUrl: 'assets/images/chapati.jpg',
      videoUrl: null,
    },
  ];

  for (const food of foods) {
    await db.collection('foods').doc(food.id).set(food, { merge: true });
  }
  console.log('[diet2dine] Seeded food library: Idli, Rice & Dal, Chapati');

  // 2. Clinical Dietitian (Dr. Ananya Sharma)
  const dietitian = await getOrCreateUser(
    'ananya@diet2dine.local',
    'Diet2Dine@2026',
    'Dr. Ananya Sharma',
    'admin'
  );

  await db.collection('users').doc(dietitian.uid).set({
    uid: dietitian.uid,
    email: 'ananya@diet2dine.local',
    displayName: 'Dr. Ananya Sharma',
    role: 'admin',
    title: 'Lead Clinical Dietitian, RD',
    timezone: 'Asia/Kolkata',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  console.log(`[diet2dine] Dietitian ready: ${dietitian.email} (${dietitian.uid})`);

  // 3. User A: Martha Jenkins (72yo older adult, active plan & streak)
  const martha = await getOrCreateUser(
    'martha@diet2dine.local',
    'Martha@2026',
    'Martha Jenkins',
    'user'
  );

  const marthaIntake = {
    name: 'Martha Jenkins',
    age: 72,
    foodPreference: 'Vegetarian',
    mealtimeSupport: 'A family member helps',
    allergies: ['None'],
    explicitNoAllergies: true,
    texturePreference: 'Soft / easy to chew',
    healthNotes: 'Mild hypertension, low sodium preferred. Loves warm foods.',
    goals: ['Better Digestion', 'Heart Health & BP', 'Higher Daily Energy'],
    additionalDietitianNotes: 'Prefers lighter dinners before 8:30 PM.',
    consentGiven: true,
    status: 'reviewed',
    revision: 1,
  };

  await db.collection('users').doc(martha.uid).set({
    uid: martha.uid,
    email: 'martha@diet2dine.local',
    displayName: 'Martha Jenkins',
    role: 'user',
    age: 72,
    timezone: 'Asia/Kolkata',
    assignedAdminId: dietitian.uid,
    status: 'active',
    hasActivePlan: true,
    currentPlanId: `${martha.uid}_${todayStr}`,
    currentPlanVersion: 1,
    intakeData: marthaIntake,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  // Care assignment
  await db.collection('careAssignments').doc(martha.uid).set({
    patientId: martha.uid,
    patientName: 'Martha Jenkins',
    dietitianId: dietitian.uid,
    dietitianName: 'Dr. Ananya Sharma',
    assignedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  // Patient intake
  await db.collection('patients').doc(martha.uid).collection('intakes').doc('1').set({
    ...marthaIntake,
    userId: martha.uid,
    reviewedBy: dietitian.uid,
    reviewedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  // Published Daily Plan for Martha (Today)
  const marthaMeals = [
    {
      mealId: 'breakfast',
      slotId: 'breakfast',
      name: foods[0].name,
      mealType: 'breakfast',
      time: '08:30 AM',
      portion: foods[0].portion,
      description: foods[0].description,
      dietitianNote: foods[0].dietitianNote,
      imageUrl: foods[0].imageUrl,
      videoUrl: foods[0].videoUrl,
      order: 0,
    },
    {
      mealId: 'lunch',
      slotId: 'lunch',
      name: foods[1].name,
      mealType: 'lunch',
      time: '01:00 PM',
      portion: foods[1].portion,
      description: foods[1].description,
      dietitianNote: foods[1].dietitianNote,
      imageUrl: foods[1].imageUrl,
      videoUrl: foods[1].videoUrl,
      order: 1,
    },
    {
      mealId: 'dinner',
      slotId: 'dinner',
      name: foods[2].name,
      mealType: 'dinner',
      time: '08:00 PM',
      portion: foods[2].portion,
      description: foods[2].description,
      dietitianNote: foods[2].dietitianNote,
      imageUrl: foods[2].imageUrl,
      videoUrl: foods[2].videoUrl,
      order: 2,
    },
  ];

  const planPayload = {
    date: todayStr,
    userId: martha.uid,
    version: 1,
    reviewedIntakeRevision: 1,
    timezone: 'Asia/Kolkata',
    meals: marthaMeals,
    status: 'published',
    publishedAt: admin.firestore.FieldValue.serverTimestamp(),
    publishedBy: dietitian.uid,
  };

  await db.collection('patients').doc(martha.uid).collection('planDays').doc(todayStr).collection('versions').doc('1').set(planPayload);
  await db.collection('patients').doc(martha.uid).collection('planDays').doc(todayStr).set({
    activeVersion: 1,
    currentPlan: planPayload,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Legacy plan compatibility
  await db.collection('diet_plans').doc(`${martha.uid}_${todayStr}`).set({
    planId: `${martha.uid}_${todayStr}`,
    userId: martha.uid,
    title: `Diet Plan for ${todayStr}`,
    version: 1,
    effectiveStartDate: todayStr,
    effectiveEndDate: todayStr,
    meals: marthaMeals,
    status: 'published',
    publishedAt: admin.firestore.FieldValue.serverTimestamp(),
    publishedBy: dietitian.uid,
  });

  // Seed 2-day streak history for Martha:
  // - twoDaysAgo: lunch completed
  // - yesterday: dinner completed
  // - today: breakfast completed
  const logMeal = async (dateStr, slotId, mealName) => {
    const docId = `${dateStr}_${slotId}`;
    const logData = {
      id: docId,
      userId: martha.uid,
      slotId,
      mealId: slotId,
      mealName,
      localDate: dateStr,
      completed: true,
      completedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    await db.collection('users').doc(martha.uid).collection('meal_logs').doc(docId).set(logData);
    await db.collection('patients').doc(martha.uid).collection('days').doc(dateStr).collection('mealLogs').doc(slotId).set(logData);
  };

  await logMeal(twoDaysAgoStr, 'lunch', foods[1].name);
  await logMeal(yesterdayStr, 'dinner', foods[2].name);
  await logMeal(todayStr, 'breakfast', foods[0].name);

  // Authoritative streak doc
  await db.collection('users').doc(martha.uid).collection('streak_stats').doc('current').set({
    userId: martha.uid,
    currentStreak: 3,
    longestStreak: 5,
    lastCheckInDate: todayStr,
    recentActiveDates: [twoDaysAgoStr, yesterdayStr, todayStr],
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  console.log(`[diet2dine] User A (Martha) ready with active plan & 3-day streak: ${martha.email}`);

  // 4. User B: David Vance (45yo busy parent, submitted intake awaiting review)
  const david = await getOrCreateUser(
    'david@diet2dine.local',
    'David@2026',
    'David Vance',
    'user'
  );

  const davidIntake = {
    name: 'David Vance',
    age: 45,
    foodPreference: 'Eggetarian',
    mealtimeSupport: 'I cook myself',
    allergies: ['Peanuts / Tree nuts'],
    explicitNoAllergies: false,
    texturePreference: 'Regular',
    healthNotes: 'Elevated fasting blood sugar, wants healthy lunch ideas.',
    goals: ['Blood Sugar Management', 'Higher Daily Energy'],
    additionalDietitianNotes: 'Busy work schedule, quick prep is essential.',
    consentGiven: true,
    status: 'submitted',
    revision: 1,
  };

  await db.collection('users').doc(david.uid).set({
    uid: david.uid,
    email: 'david@diet2dine.local',
    displayName: 'David Vance',
    role: 'user',
    age: 45,
    timezone: 'Asia/Kolkata',
    assignedAdminId: dietitian.uid,
    status: 'submitted',
    hasActivePlan: false,
    intakeData: davidIntake,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  await db.collection('careAssignments').doc(david.uid).set({
    patientId: david.uid,
    patientName: 'David Vance',
    dietitianId: dietitian.uid,
    dietitianName: 'Dr. Ananya Sharma',
    assignedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  await db.collection('patients').doc(david.uid).collection('intakes').doc('1').set({
    ...davidIntake,
    userId: david.uid,
  }, { merge: true });

  console.log(`[diet2dine] User B (David) ready with pending intake: ${david.email}`);

  // 5. Seed care messages between Martha and Ananya
  await db.collection('patients').doc(martha.uid).collection('careMessages').add({
    userId: martha.uid,
    senderId: martha.uid,
    senderRole: 'user',
    messageText: 'Good morning Dr. Ananya, should I have coconut water before or after breakfast?',
    mealContext: 'Breakfast',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await db.collection('patients').doc(martha.uid).collection('careMessages').add({
    userId: martha.uid,
    senderId: dietitian.uid,
    senderRole: 'dietitian',
    messageText: 'Hello Martha! Having it 20 minutes before breakfast will hydrate you gently and help with morning digestion.',
    mealContext: 'Breakfast',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  console.log('[diet2dine] Emulator seed completed successfully!');
}

seed()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('[diet2dine] Seed error:', err);
    process.exit(1);
  });
