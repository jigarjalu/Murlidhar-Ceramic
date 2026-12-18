import 'package:flutter_test/flutter_test.dart';
import 'package:murlidhar_ceramic/data/models/enquiry_model.dart';

void main() {
  group('EnquiryModel ownership', () {
    test('serializes and deserializes customerId', () {
      final enq = EnquiryModel(
        id: 'enq_1',
        customerId: 'uid_abc',
        customerName: 'Rahul Patel',
        customerPhone: '9876543210',
        items: const [],
        generalMessage: 'Test enquiry',
        createdAt: DateTime(2026, 1, 1),
        isGeneralInquiry: true,
      );

      final map = enq.toMap();
      expect(map['customerId'], 'uid_abc');

      final restored = EnquiryModel.fromMap(map, 'enq_1');
      expect(restored.customerId, 'uid_abc');
      expect(restored.customerName, 'Rahul Patel');
    });

    test('copyWith updates customerId cleanly', () {
      final enq = EnquiryModel(
        id: 'enq_2',
        customerId: 'uid_1',
        customerName: 'Priya',
        customerPhone: '',
        items: const [],
        createdAt: DateTime(2026, 1, 1),
      );
      final updated = enq.copyWith(customerId: 'uid_2');
      expect(updated.customerId, 'uid_2');
    });
  });
}
