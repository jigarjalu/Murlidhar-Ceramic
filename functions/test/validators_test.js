'use strict';

const assert = require('assert');
const {
  isValidHttpsUrl,
  validateEnquiryPayload,
  validateProductPayload,
  validateEnquiryStatusPayload,
} = require('../validators');

// URL validation
assert.strictEqual(isValidHttpsUrl('https://images.unsplash.com/photo-1'), true);
assert.strictEqual(isValidHttpsUrl('http://insecure.example.com/a.jpg'), false);
assert.strictEqual(isValidHttpsUrl('javascript:alert(1)'), false);

// Enquiry validation
assert.strictEqual(
  validateEnquiryPayload({
    customerName: 'Rahul Patel',
    customerPhone: '9876543210',
    isGeneralInquiry: true,
    generalMessage: 'Need 600x1200 tiles',
    items: [],
  }),
  null,
);
assert.notStrictEqual(
  validateEnquiryPayload({
    customerName: 'Rahul',
    isGeneralInquiry: false,
    items: new Array(51).fill({ productId: 'p1' }),
  }),
  null,
);

// Product validation
assert.strictEqual(
  validateProductPayload({
    categoryId: 'cat_vitrified',
    nameGujarati: 'ટાઈલ',
    nameEnglish: 'Tile',
    images: ['https://example.com/tile.jpg'],
    showPrice: false,
    pricePerSqFt: null,
  }),
  null,
);
assert.notStrictEqual(
  validateProductPayload({
    categoryId: 'cat_vitrified',
    nameGujarati: 'ટાઈલ',
    nameEnglish: 'Tile',
    images: ['http://example.com/tile.jpg'],
    showPrice: false,
  }),
  null,
);

// Status validation
assert.strictEqual(
  validateEnquiryStatusPayload({ enquiryId: 'enq_1', status: 'contacted' }),
  null,
);
assert.notStrictEqual(
  validateEnquiryStatusPayload({ enquiryId: 'enq_1', status: 'paid' }),
  null,
);

console.log('All Cloud Functions validator tests passed!');
