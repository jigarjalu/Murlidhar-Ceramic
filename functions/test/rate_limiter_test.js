'use strict';

const assert = require('assert');
const { checkRateLimit } = require('../rate_limiter');

function createMockFirestore() {
  const store = new Map();
  return {
    collection(name) {
      return {
        doc(id) {
          const key = `${name}/${id}`;
          return { key };
        },
      };
    },
    async runTransaction(fn) {
      const tx = {
        async get(ref) {
          const data = store.get(ref.key);
          return {
            exists: data !== undefined,
            data: () => (data ? { ...data } : undefined),
          };
        },
        set(ref, value) {
          store.set(ref.key, { ...value });
        },
        update(ref, patch) {
          const prev = store.get(ref.key) || {};
          store.set(ref.key, { ...prev, ...patch });
        },
      };
      return fn(tx);
    },
  };
}

async function run() {
  const db = createMockFirestore();
  const baseTime = 1_700_000_000_000;
  const windowMs = 10 * 60 * 1000;

  // Allows up to 5 requests in the window
  for (let i = 0; i < 5; i++) {
    const allowed = await checkRateLimit(db, {
      uid: 'cust_1',
      action: 'submit_enquiry',
      maxRequests: 5,
      windowMs,
      nowMs: baseTime + i * 1000,
    });
    assert.strictEqual(allowed, true, `Request ${i + 1} should be allowed`);
  }

  // 6th request in the same window must be blocked
  const blocked = await checkRateLimit(db, {
    uid: 'cust_1',
    action: 'submit_enquiry',
    maxRequests: 5,
    windowMs,
    nowMs: baseTime + 6000,
  });
  assert.strictEqual(blocked, false, '6th request within window must be blocked');

  // Separate user has independent quota
  const otherUserAllowed = await checkRateLimit(db, {
    uid: 'cust_2',
    action: 'submit_enquiry',
    maxRequests: 5,
    windowMs,
    nowMs: baseTime + 6000,
  });
  assert.strictEqual(otherUserAllowed, true, 'Other user should not be blocked');

  // After window expires, quota resets
  const afterReset = await checkRateLimit(db, {
    uid: 'cust_1',
    action: 'submit_enquiry',
    maxRequests: 5,
    windowMs,
    nowMs: baseTime + windowMs + 1,
  });
  assert.strictEqual(afterReset, true, 'Request after window reset should be allowed');

  console.log('All Cloud Functions rate limiter tests passed!');
}

run().catch((err) => {
  console.error(err);
  process.exit(1);
});
