'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');
const {
  validateEnquiryPayload,
  validateProductPayload,
  validateEnquiryStatusPayload,
} = require('./validators');
const { checkRateLimit } = require('./rate_limiter');

admin.initializeApp();
const db = admin.firestore();

function requireAuth(request) {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError('unauthenticated', 'Authentication is required.');
  }
  return request.auth;
}

function requireAdmin(request) {
  const auth = requireAuth(request);
  if (auth.token.admin !== true) {
    throw new HttpsError('permission-denied', 'Administrator privileges are required.');
  }
  return auth;
}

exports.submitEnquiry = onCall(async (request) => {
  const auth = requireAuth(request);
  const error = validateEnquiryPayload(request.data);
  if (error) {
    throw new HttpsError('invalid-argument', error);
  }

  const allowed = await checkRateLimit(db, {
    uid: auth.uid,
    action: 'submit_enquiry',
    maxRequests: 5,
    windowMs: 10 * 60 * 1000, // 5 enquiries per 10 minutes
  });
  if (!allowed) {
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

  return { enquiryId: docRef.id, status: 'pending' };
});

exports.adminUpsertProduct = onCall(async (request) => {
  const auth = requireAdmin(request);
  const error = validateProductPayload(request.data);
  if (error) {
    throw new HttpsError('invalid-argument', error);
  }

  const allowed = await checkRateLimit(db, {
    uid: auth.uid,
    action: 'admin_product_write',
    maxRequests: 60,
    windowMs: 60 * 1000,
  });
  if (!allowed) {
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

  return { productId };
});

exports.adminUpdateEnquiryStatus = onCall(async (request) => {
  const auth = requireAdmin(request);
  const error = validateEnquiryStatusPayload(request.data);
  if (error) {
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

  return { enquiryId, status };
});
