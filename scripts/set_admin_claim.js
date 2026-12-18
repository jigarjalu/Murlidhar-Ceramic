/**
 * Trusted Administrator Provisioning Script (Firebase Admin SDK)
 *
 * Usage (run outside the Flutter app with a local service-account key):
 *   GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json node scripts/set_admin_claim.js <uid> grant
 *   GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json node scripts/set_admin_claim.js <uid> revoke
 *
 * Never commit service-account JSON files into this repository.
 */
const admin = require('firebase-admin');

async function main() {
  const [, , uid, action] = process.argv;
  if (!uid || (action !== 'grant' && action !== 'revoke')) {
    console.error('Usage: node scripts/set_admin_claim.js <uid> <grant|revoke>');
    process.exit(1);
  }

  admin.initializeApp({
    credential: admin.credential.applicationDefault(),
  });

  const isAdmin = action === 'grant';
  await admin.auth().setCustomUserClaims(uid, { admin: isAdmin });

  if (!isAdmin) {
    // Revoke refresh tokens so disabled/demoted admin loses access immediately.
    await admin.auth().revokeRefreshTokens(uid);
  }

  console.log(`Successfully ${isAdmin ? 'granted' : 'revoked'} admin claim for UID: ${uid}`);
}

main().catch((err) => {
  console.error('Failed to update admin claim:', err.message);
  process.exit(1);
});
