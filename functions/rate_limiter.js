'use strict';

/**
 * Persistent Firestore-backed fixed-window rate limiter.
 *
 * Returns true if the request is allowed, false if the limit is exceeded.
 */
async function checkRateLimit(db, { uid, action, maxRequests, windowMs, nowMs = Date.now() }) {
  const docRef = db.collection('rate_limits').doc(`${uid}_${action}`);

  return db.runTransaction(async (tx) => {
    const snap = await tx.get(docRef);
    if (!snap.exists) {
      tx.set(docRef, {
        uid,
        action,
        count: 1,
        windowStartMs: nowMs,
      });
      return true;
    }

    const data = snap.data() || {};
    const windowStartMs = typeof data.windowStartMs === 'number' ? data.windowStartMs : 0;
    const count = typeof data.count === 'number' ? data.count : 0;

    if (nowMs - windowStartMs >= windowMs) {
      tx.set(docRef, {
        uid,
        action,
        count: 1,
        windowStartMs: nowMs,
      });
      return true;
    }

    if (count >= maxRequests) {
      return false;
    }

    tx.update(docRef, { count: count + 1 });
    return true;
  });
}

module.exports = { checkRateLimit };
