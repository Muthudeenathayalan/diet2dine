/**
 * diet2dine - Admin Bootstrapping Script
 *
 * Usage:
 *   node scripts/bootstrap_admin.js <email> <password> [super_admin|dietitian]
 */

const admin = require('firebase-admin');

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

async function bootstrapAdmin(email, password, role = 'super_admin') {
  if (!email || !password) {
    throw new Error('Usage: node scripts/bootstrap_admin.js <email> <password> [super_admin|dietitian]');
  }
  const normalizedRole = role === 'dietitian' ? 'dietitian' : 'super_admin';
  console.log(`[diet2dine] Bootstrapping ${normalizedRole} account: ${email}...`);

  let user;
  try {
    user = await auth.getUserByEmail(email);
    console.log(`Found existing user with UID: ${user.uid}`);
  } catch (err) {
    if (err.code === 'auth/user-not-found') {
      user = await auth.createUser({
        email,
        password,
        displayName: normalizedRole === 'super_admin' ? 'Clinic Super Admin' : 'Clinical Dietitian',
        emailVerified: true,
      });
      console.log(`Created user with UID: ${user.uid}`);
    } else {
      throw err;
    }
  }

  const claims =
    normalizedRole === 'super_admin'
      ? { super_admin: true, admin: true, role: 'super_admin' }
      : { dietitian: true, role: 'dietitian' };

  await auth.setCustomUserClaims(user.uid, claims);

  const profile = {
    uid: user.uid,
    email: user.email,
    displayName: user.displayName || (normalizedRole === 'super_admin' ? 'Clinic Super Admin' : 'Clinical Dietitian'),
    role: normalizedRole,
    status: 'active',
    isAvailable: true,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  await db.collection('users').doc(user.uid).set(profile, { merge: true });
  await db.collection('dietitians').doc(user.uid).set(profile, { merge: true });

  await db.collection('audit_logs').add({
    action: 'STAFF_BOOTSTRAPPED',
    targetUid: user.uid,
    role: normalizedRole,
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
  });

  console.log(`[diet2dine] Successfully bootstrapped ${normalizedRole}: ${email}`);
}

const targetEmail = process.argv[2] || process.env.BOOTSTRAP_ADMIN_EMAIL;
const targetPassword = process.argv[3] || process.env.BOOTSTRAP_ADMIN_PASSWORD;
const targetRole = process.argv[4] || 'super_admin';

bootstrapAdmin(targetEmail, targetPassword, targetRole)
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('Error bootstrapping admin:', err.message);
    process.exit(1);
  });
