'use strict';

const ALLOWED_STATUSES = new Set(['pending', 'contacted', 'closed']);

function isNonEmptyString(val, maxLen) {
  return typeof val === 'string' && val.trim().length > 0 && val.trim().length <= maxLen;
}

function isValidHttpsUrl(val) {
  if (typeof val !== 'string') return false;
  try {
    const parsed = new URL(val.trim());
    return parsed.protocol === 'https:';
  } catch (_) {
    return false;
  }
}

function validateEnquiryPayload(data) {
  if (!data || typeof data !== 'object') {
    return 'Invalid enquiry payload.';
  }
  if (!isNonEmptyString(data.customerName, 80)) {
    return 'Customer name must be between 1 and 80 characters.';
  }
  const phone = typeof data.customerPhone === 'string' ? data.customerPhone.trim() : '';
  if (phone.length > 15) {
    return 'Customer phone must be 15 characters or fewer.';
  }
  const isGeneral = Boolean(data.isGeneralInquiry);
  const generalMessage = typeof data.generalMessage === 'string' ? data.generalMessage.trim() : '';
  if (generalMessage.length > 1000) {
    return 'General message must be 1000 characters or fewer.';
  }
  const items = Array.isArray(data.items) ? data.items : [];
  if (items.length > 50) {
    return 'Enquiry cannot exceed 50 items.';
  }
  if (isGeneral && generalMessage.length === 0) {
    return 'General enquiry message is required.';
  }
  if (!isGeneral && items.length === 0) {
    return 'At least one product item is required.';
  }
  for (const item of items) {
    if (!item || typeof item !== 'object' || !isNonEmptyString(item.productId, 80)) {
      return 'Each enquiry item must include a valid productId.';
    }
    if (item.note != null && (typeof item.note !== 'string' || item.note.length > 200)) {
      return 'Item note must be 200 characters or fewer.';
    }
  }
  return null;
}

function validateProductPayload(data) {
  if (!data || typeof data !== 'object') {
    return 'Invalid product payload.';
  }
  if (!isNonEmptyString(data.categoryId, 60)) {
    return 'Valid categoryId is required.';
  }
  if (!isNonEmptyString(data.nameGujarati, 120) || !isNonEmptyString(data.nameEnglish, 120)) {
    return 'Both Gujarati and English product names are required (max 120 chars).';
  }
  if (!Array.isArray(data.images) || data.images.length === 0 || data.images.length > 20) {
    return 'Between 1 and 20 product images are required.';
  }
  for (const img of data.images) {
    if (!isValidHttpsUrl(img)) {
      return 'All product image URLs must use https://.';
    }
  }
  if (typeof data.showPrice !== 'boolean') {
    return 'showPrice must be a boolean.';
  }
  if (data.pricePerSqFt != null && (typeof data.pricePerSqFt !== 'number' || data.pricePerSqFt < 0)) {
    return 'pricePerSqFt must be null or a non-negative number.';
  }
  return null;
}

function validateEnquiryStatusPayload(data) {
  if (!data || typeof data !== 'object') {
    return 'Invalid status payload.';
  }
  if (!isNonEmptyString(data.enquiryId, 100)) {
    return 'enquiryId is required.';
  }
  if (!ALLOWED_STATUSES.has(data.status)) {
    return 'Status must be pending, contacted, or closed.';
  }
  return null;
}

module.exports = {
  isValidHttpsUrl,
  validateEnquiryPayload,
  validateProductPayload,
  validateEnquiryStatusPayload,
};
