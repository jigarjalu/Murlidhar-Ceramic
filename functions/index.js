'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { logger } = require('firebase-functions');
const admin = require('firebase-admin');
const {
  validateEnquiryPayload,
  validateProductPayload,
  validateEnquiryStatusPayload,
} = require('./validators');
const { checkRateLimit } = require('./rate_limiter');

admin.initializeApp();
const db = admin.firestore();

// Enable only after verifying legitimate client App Check traffic in Firebase Console.
const enforceAppCheck = process.env.ENFORCE_APP_CHECK === 'true';
const AUDIT_RETENTION_DAYS = 90;

function auditExpirationDate() {
  return admin.firestore.Timestamp.fromDate(
    new Date(Date.now() + AUDIT_RETENTION_DAYS * 24 * 60 * 60 * 1000),
  );
}

async function writeAuditEvent({ action, actorUid, targetId, outcome, metadata = {} }) {
  try {
    await db.collection('audit_logs').add({
      action,
      actorUid: actorUid || 'anonymous',
      targetId: targetId || null,
      outcome,
      metadata,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      expiresAt: auditExpirationDate(),
    });
  } catch (err) {
    logger.error('audit_log_write_failed', { action, actorUid, error: err.message });
  }
}

function requireAuth(request, actionName) {
  if (!request.auth || !request.auth.uid) {
    logger.warn('unauthenticated_call', { action: actionName });
    throw new HttpsError('unauthenticated', 'Authentication is required.');
  }
  return request.auth;
}

function requireAdmin(request, actionName) {
  const auth = requireAuth(request, actionName);
  if (auth.token.admin !== true) {
    logger.warn('unauthorized_admin_attempt', {
      action: actionName,
      actorUid: auth.uid,
    });
    void writeAuditEvent({
      action: `${actionName}_denied`,
      actorUid: auth.uid,
      outcome: 'permission_denied',
    });
    throw new HttpsError('permission-denied', 'Administrator privileges are required.');
  }
  return auth;
}

exports.submitEnquiry = onCall({ enforceAppCheck }, async (request) => {
  const auth = requireAuth(request, 'submit_enquiry');
  const error = validateEnquiryPayload(request.data);
  if (error) {
    logger.warn('invalid_enquiry_payload', { actorUid: auth.uid });
    throw new HttpsError('invalid-argument', error);
  }

  const allowed = await checkRateLimit(db, {
    uid: auth.uid,
    action: 'submit_enquiry',
    maxRequests: 5,
    windowMs: 10 * 60 * 1000, // 5 enquiries per 10 minutes
  });
  if (!allowed) {
    logger.warn('rate_limit_exceeded', {
      action: 'submit_enquiry',
      actorUid: auth.uid,
    });
    await writeAuditEvent({
      action: 'rate_limit_exceeded',
      actorUid: auth.uid,
      outcome: 'blocked',
      metadata: { targetAction: 'submit_enquiry' },
    });
    throw new HttpsError(
      'resource-exhausted',
      'Too many enquiries submitted. Please wait a few minutes before trying again.',
    );
  }

  const docRef = await db.collection('enquiries').add({
    customerId: auth.uid,
    customerName: request.data.customerName.trim(),
    customerPhone: (request.data.customerPhone || '').trim(),
    items: Array.isArray(request.data.items) ? request.data.items : [],
    generalMessage: (request.data.generalMessage || '').trim(),
    status: 'pending',
    isGeneralInquiry: Boolean(request.data.isGeneralInquiry),
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await writeAuditEvent({
    action: 'enquiry_submitted',
    actorUid: auth.uid,
    targetId: docRef.id,
    outcome: 'success',
  });

  return { enquiryId: docRef.id, status: 'pending' };
});

exports.adminUpsertProduct = onCall({ enforceAppCheck }, async (request) => {
  const auth = requireAdmin(request, 'admin_upsert_product');
  const error = validateProductPayload(request.data);
  if (error) {
    logger.warn('invalid_product_payload', { actorUid: auth.uid });
    throw new HttpsError('invalid-argument', error);
  }

  const allowed = await checkRateLimit(db, {
    uid: auth.uid,
    action: 'admin_product_write',
    maxRequests: 60,
    windowMs: 60 * 1000,
  });
  if (!allowed) {
    logger.warn('rate_limit_exceeded', {
      action: 'admin_product_write',
      actorUid: auth.uid,
    });
    throw new HttpsError('resource-exhausted', 'Rate limit exceeded for product updates.');
  }

  const productId =
    typeof request.data.id === 'string' && request.data.id.trim().length > 0
      ? request.data.id.trim()
      : db.collection('products').doc().id;

  await db.collection('products').doc(productId).set(
    {
      categoryId: request.data.categoryId.trim(),
      nameGujarati: request.data.nameGujarati.trim(),
      nameEnglish: request.data.nameEnglish.trim(),
      sizes: Array.isArray(request.data.sizes) ? request.data.sizes : [],
      finishes: Array.isArray(request.data.finishes) ? request.data.finishes : [],
      colors: Array.isArray(request.data.colors) ? request.data.colors : [],
      colorHexes: Array.isArray(request.data.colorHexes) ? request.data.colorHexes : [],
      images: request.data.images.map((u) => u.trim()),
      descriptionGujarati: (request.data.descriptionGujarati || '').trim(),
      descriptionEnglish: (request.data.descriptionEnglish || '').trim(),
      showPrice: Boolean(request.data.showPrice),
      pricePerSqFt: request.data.pricePerSqFt ?? null,
      isPopular: Boolean(request.data.isPopular),
      isFeatured: Boolean(request.data.isFeatured),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  await writeAuditEvent({
    action: 'admin_upsert_product',
    actorUid: auth.uid,
    targetId: productId,
    outcome: 'success',
    metadata: { showPrice: Boolean(request.data.showPrice) },
  });

  return { productId };
});

exports.adminUpdateEnquiryStatus = onCall({ enforceAppCheck }, async (request) => {
  const auth = requireAdmin(request, 'admin_update_enquiry_status');
  const error = validateEnquiryStatusPayload(request.data);
  if (error) {
    logger.warn('invalid_enquiry_status_payload', { actorUid: auth.uid });
    throw new HttpsError('invalid-argument', error);
  }

  const { enquiryId, status } = request.data;
  const docRef = db.collection('enquiries').doc(enquiryId.trim());
  const snap = await docRef.get();
  if (!snap.exists) {
    throw new HttpsError('not-found', 'Enquiry not found.');
  }

  await docRef.update({
    status,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedBy: auth.uid,
  });

  await writeAuditEvent({
    action: 'admin_update_enquiry_status',
    actorUid: auth.uid,
    targetId: enquiryId.trim(),
    outcome: 'success',
    metadata: { newStatus: status },
  });

  return { enquiryId, status };
});
