/**
 * diet2dine - Admin Bootstrapping Script
 * 
 * Usage:
 *   node scripts/bootstrap_admin.js [email] [password]
 */

const admin = require('firebase-admin');

// Automatically detect or set emulator hosts if in local dev
if (!process.env.GOOGLE_APPLICATION_CREDENTIALS && !process.env.FIREBASE_CONFIG) {
  process.env.FIREBASE_AUTH_EMULATOR_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';
  process.env.FIRESTORE_EMULATOR_HOST = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';
  process.env.GCLOUD_PROJECT = process.env.GCLOUD_PROJECT || 'dietitian-67654';
}

if (admin.apps.length === 0) {
  admin.initializeApp({
    projectId: process.env.GCLOUD_PROJECT || 'dietitian-67654',
  });
}

const auth = admin.auth();
const db = admin.firestore();

async function bootstrapAdmin(email = 'ananya@diet2dine.local', password = 'Diet2Dine@2026') {
  console.log(`[diet2dine] Bootstrapping admin account: ${email}...`);

  let user;
  try {
    user = await auth.getUserByEmail(email);
    console.log(`Found existing user with UID: ${user.uid}`);
  } catch (err) {
    if (err.code === 'auth/user-not-found') {
      console.log(`User not found, creating new account for: ${email}`);
      user = await auth.createUser({
        email,
        password,
        displayName: 'Dr. Ananya Sharma',
        emailVerified: true,
      });
      console.log(`Created user with UID: ${user.uid}`);
    } else {
      throw err;
    }
  }

  // Set trusted custom claims
  await auth.setCustomUserClaims(user.uid, {
    admin: true,
    role: 'admin',
  });
  console.log(`Assigned custom claims { admin: true, role: 'admin' } to UID: ${user.uid}`);

  // Create or update Firestore profile
  await db.collection('users').doc(user.uid).set(
    {
      uid: user.uid,
      email: user.email,
      displayName: user.displayName || 'Dr. Ananya Sharma',
      role: 'admin',
      title: 'Lead Clinical Dietitian, RD',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  // Write server audit log
  await db.collection('audit_logs').add({
    action: 'ADMIN_BOOTSTRAPPED',
    targetUid: user.uid,
    targetEmail: email,
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
  });

  console.log(`[diet2dine] Successfully bootstrapped admin account: ${email}`);
}

const targetEmail = process.argv[2] || 'ananya@diet2dine.local';
const targetPassword = process.argv[3] || 'Diet2Dine@2026';

bootstrapAdmin(targetEmail, targetPassword)
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('Error bootstrapping admin:', err);
    process.exit(1);
  });
