import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:murlidhar_ceramic/core/utils/auth_validators.dart';
import 'package:murlidhar_ceramic/data/repositories/auth_repository.dart';
import 'package:murlidhar_ceramic/data/repositories/mock_auth_repository.dart';

void main() {
  group('AuthValidators', () {
    test('validates full name length bounds', () {
      expect(AuthValidators.validateName('', isGu: false), isNotNull);
      expect(AuthValidators.validateName('A', isGu: false), isNotNull);
      expect(AuthValidators.validateName('Rahul Patel', isGu: false), isNull);
    });

    test('validates email format', () {
      expect(AuthValidators.validateEmail('', isGu: false), isNotNull);
      expect(AuthValidators.validateEmail('not-an-email', isGu: false), isNotNull);
      expect(AuthValidators.validateEmail('rahul@example.com', isGu: false), isNull);
    });

    test('enforces password strength on sign-up', () {
      expect(
        AuthValidators.validatePassword('short1', isGu: false, isSignUp: true),
        isNotNull,
      );
      expect(
        AuthValidators.validatePassword('onlyletters', isGu: false, isSignUp: true),
        isNotNull,
      );
      expect(
        AuthValidators.validatePassword('12345678', isGu: false, isSignUp: true),
        isNotNull,
      );
      expect(
        AuthValidators.validatePassword('SecurePass1', isGu: false, isSignUp: true),
        isNull,
      );
    });

    test('allows empty optional mobile number and validates non-empty', () {
      expect(AuthValidators.validateOptionalPhone('', isGu: false), isNull);
      expect(AuthValidators.validateOptionalPhone('12345', isGu: false), isNotNull);
      expect(AuthValidators.validateOptionalPhone('9876543210', isGu: false), isNull);
    });
  });

  group('MockAuthRepository (dev-only)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('registers, signs out, and signs in with email and password', () async {
      final repo = MockAuthRepository();

      final registered = await repo.registerWithEmailPassword(
        fullName: 'Rahul Patel',
        email: 'rahul@example.com',
        password: 'Password1',
      );
      expect(registered.name, 'Rahul Patel');
      expect(registered.email, 'rahul@example.com');
      expect(registered.phone, '');
      expect(registered.isAdmin, isFalse);

      await repo.logout();
      expect(await repo.getCurrentUser(), isNull);

      final signedIn = await repo.signInWithEmailPassword(
        email: 'rahul@example.com',
        password: 'Password1',
      );
      expect(signedIn.email, 'rahul@example.com');
      expect(signedIn.isAdmin, isFalse);
    });

    test('rejects wrong password and duplicate email', () async {
      final repo = MockAuthRepository();
      await repo.registerWithEmailPassword(
        fullName: 'Priya Shah',
        email: 'priya@example.com',
        password: 'Password1',
        mobileNumber: '9876543210',
      );

      await expectLater(
        () => repo.registerWithEmailPassword(
          fullName: 'Priya Shah',
          email: 'priya@example.com',
          password: 'Password1',
        ),
        throwsA(isA<AuthFailure>()),
      );

      await expectLater(
        () => repo.signInWithEmailPassword(
          email: 'priya@example.com',
          password: 'WrongPassword1',
        ),
        throwsA(isA<AuthFailure>()),
      );
    });

    test('denies hardcoded admin login in mock mode', () async {
      final repo = MockAuthRepository();
      final ok = await repo.adminLogin(
        email: 'admin@murlidhar.com',
        password: 'admin123',
      );
      expect(ok, isFalse);
    });

    test('deletes account only after verifying current password', () async {
      final repo = MockAuthRepository();
      await repo.registerWithEmailPassword(
        fullName: 'Delete Test',
        email: 'delete@example.com',
        password: 'Password1',
      );

      await expectLater(
        () => repo.deleteAccount(currentPassword: 'WrongPassword1'),
        throwsA(isA<AuthFailure>()),
      );
      expect(await repo.getCurrentUser(), isNotNull);

      await repo.deleteAccount(currentPassword: 'Password1');
      expect(await repo.getCurrentUser(), isNull);
    });
  });
}
