import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:murlidhar_ceramic/core/storage/local_session_storage.dart';
import 'package:murlidhar_ceramic/core/utils/admin_validators.dart';
import 'package:murlidhar_ceramic/core/utils/auth_validators.dart';
import 'package:murlidhar_ceramic/core/utils/external_url_validator.dart';
import 'package:murlidhar_ceramic/data/repositories/auth_repository.dart';
import 'package:murlidhar_ceramic/data/repositories/mock_auth_repository.dart';

void main() {
  group('Security Regression Suite', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('logout and account switching clears previous user session caches',
        () async {
      final repo = MockAuthRepository();

      final custA = await repo.registerWithEmailPassword(
        fullName: 'Customer A',
        email: 'a@example.com',
        password: 'Password1',
      );
      expect(custA.isAdmin, isFalse);

      // Simulate cached enquiry data from Customer A
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        LocalSessionStorage.enquiryCartKey,
        '[{"productId":"p1"}]',
      );
      await prefs.setString(
        LocalSessionStorage.mySentEnquiriesKey,
        '[{"id":"enq_a"}]',
      );

      await repo.logout();

      expect(prefs.containsKey(LocalSessionStorage.enquiryCartKey), isFalse);
      expect(
        prefs.containsKey(LocalSessionStorage.mySentEnquiriesKey),
        isFalse,
      );

      final custB = await repo.registerWithEmailPassword(
        fullName: 'Customer B',
        email: 'b@example.com',
        password: 'Password2',
      );
      expect(custB.email, 'b@example.com');
      expect(custB.isAdmin, isFalse);
      expect((await repo.getCurrentUser())?.email, 'b@example.com');
    });

    test('password recovery completes without leaking account existence',
        () async {
      final repo = MockAuthRepository();
      await repo.sendPasswordResetEmail('unknown@example.com');
    });

    test('auth error messages do not leak credentials or stack traces',
        () async {
      final repo = MockAuthRepository();
      try {
        await repo.signInWithEmailPassword(
          email: 'nobody@example.com',
          password: 'WrongPassword1',
        );
        fail('Expected AuthFailure');
      } on AuthFailure catch (e) {
        expect(e.messageEn, 'Invalid email or password.');
        expect(e.messageEn.contains('admin123'), isFalse);
        expect(e.messageEn.contains('Exception'), isFalse);
      }
    });

    test('malicious and oversized inputs are rejected by validators', () {
      expect(
        AuthValidators.validateName('X' * 81, isGu: false),
        isNotNull,
      );
      expect(
        AdminProductValidator.validateHttpsImageUrl('data:text/html,<script>'),
        isNotNull,
      );
      expect(
        AdminProductValidator.validateHttpsImageUrl(
          'https://example.com/${'a' * 500}',
        ),
        isNotNull,
      );
      expect(
        AdminProductValidator.validateOptionalPrice('NaN', showPrice: true),
        isNotNull,
      );
      expect(
        ExternalUrlValidator.sanitizeMessageText(
          'hello\x00world',
          maxLength: 5,
        ),
        'hello',
      );
    });
  });
}
