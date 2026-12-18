/**
 * Firestore Security Rules Emulator Test Suite
 *
 * Prerequisites:
 *   npm install --no-save @firebase/rules-unit-testing firebase
 *   firebase emulators:exec --only firestore "node test/firestore_rules_test.js"
 */
const fs = require('fs');
const assert = require('assert');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');

async function run() {
  const testEnv = await initializeTestEnvironment({
    projectId: 'murlidhar-ceramic-rules-test',
    firestore: {
      rules: fs.readFileSync('firestore.rules', 'utf8'),
    },
  });

  try {
    const unauth = testEnv.unauthenticatedContext().firestore();
    const custA = testEnv.authenticatedContext('cust_a', { email: 'a@example.com' }).firestore();
    const custB = testEnv.authenticatedContext('cust_b', { email: 'b@example.com' }).firestore();
    const admin = testEnv.authenticatedContext('admin_1', { admin: true }).firestore();

    // 1. Public catalog read allowed; unauthenticated write denied
    await assertSucceeds(unauth.collection('products').get());
    await assertSucceeds(unauth.collection('categories').get());
    await assertFails(
      unauth.collection('products').doc('p1').set({ nameEnglish: 'Hack' }),
    );
    await assertFails(
      custA.collection('products').doc('p1').set({ nameEnglish: 'Hack' }),
    );

    // 2. Customer profile ownership & protected role injection blocked
    await assertSucceeds(
      custA.collection('users').doc('cust_a').set({
        name: 'Rahul Patel',
        email: 'a@example.com',
        phone: '9876543210',
        isGuest: false,
        createdAt: new Date(),
        updatedAt: new Date(),
      }),
    );
    await assertFails(
      custA.collection('users').doc('cust_a').update({ isAdmin: true }),
    );
    await assertFails(custB.collection('users').doc('cust_a').get());

    // 3. Enquiry ownership & status restrictions
    await assertSucceeds(
      custA.collection('enquiries').doc('enq_1').set({
        customerId: 'cust_a',
        customerName: 'Rahul Patel',
        customerPhone: '9876543210',
        items: [],
        generalMessage: 'Need 600x1200 tiles',
        status: 'pending',
        createdAt: new Date(),
        isGeneralInquiry: true,
      }),
    );
    await assertFails(custB.collection('enquiries').doc('enq_1').get());
    await assertFails(
      custA.collection('enquiries').doc('enq_1').update({ status: 'closed' }),
    );
    await assertSucceeds(
      admin.collection('enquiries').doc('enq_1').update({ status: 'contacted' }),
    );

    console.log('All Firestore Security Rules assertions passed!');
  } finally {
    await testEnv.cleanup();
  }
}

run().catch((err) => {
  console.error(err);
  process.exit(1);
});
