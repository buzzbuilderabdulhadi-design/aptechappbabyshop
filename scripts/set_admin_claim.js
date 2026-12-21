/**
 * BabyShopHub - Admin role setup script (Firebase Admin SDK)
 *
 * This script assigns an admin custom claim to a user so they can access
 * the admin panel and pass Firestore/Storage security rules.
 *
 * PREREQUISITES
 * 1. Node.js 18+ installed.
 * 2. In Firebase Console > Project settings > Service accounts, click
 *    "Generate new private key" and save the JSON file securely.
 *    DO NOT commit this file to source control.
 * 3. Install dependency in this folder:
 *      npm init -y
 *      npm install firebase-admin
 *
 * USAGE
 *   node set_admin_claim.js <path-to-service-account.json> <user-uid>
 *
 * EXAMPLE
 *   node set_admin_claim.js ./serviceAccountKey.json abc123UID
 *
 * AFTER RUNNING
 * - The target user must sign out and sign back in to refresh their token.
 * - The app also checks the Firestore users/{uid}.role field for convenience,
 *   but the SECURITY RULES rely on the custom claim (request.auth.token.admin).
 */
const admin = require('firebase-admin');

async function main() {
  const [,, serviceAccountPath, uid] = process.argv;
  if (!serviceAccountPath || !uid) {
    console.error('Usage: node set_admin_claim.js <serviceAccount.json> <user-uid>');
    process.exit(1);
  }

  const serviceAccount = require(serviceAccountPath);
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
  });

  await admin.auth().setCustomUserClaims(uid, { admin: true });

  // Also set role in Firestore for UI convenience
  const db = admin.firestore();
  await db.collection('users').doc(uid).set({
    role: 'admin',
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  console.log(`Success: admin claim set for user ${uid}`);
  console.log('The user must sign out and sign back in for the claim to take effect.');
  process.exit(0);
}

main().catch((err) => {
  console.error('Error setting admin claim:', err);
  process.exit(1);
});
