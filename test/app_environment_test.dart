import 'package:flutter_test/flutter_test.dart';
import 'package:murlidhar_ceramic/core/config/app_environment.dart';

void main() {
  group('AppEnvironment.resolve', () {
    test('allows dev with mock mode in non-release builds', () {
      final result = AppEnvironment.resolve(
        rawEnv: 'dev',
        requestedMockMode: true,
        isReleaseMode: false,
      );

      expect(result.flavor, AppFlavor.dev);
      expect(result.isMockMode, isTrue);
    });

    test('allows dev with live Firebase mode', () {
      final result = AppEnvironment.resolve(
        rawEnv: 'dev',
        requestedMockMode: false,
        isReleaseMode: false,
      );

      expect(result.flavor, AppFlavor.dev);
      expect(result.isMockMode, isFalse);
    });

    test('allows prod with live Firebase mode in release builds', () {
      final result = AppEnvironment.resolve(
        rawEnv: 'prod',
        requestedMockMode: false,
        isReleaseMode: true,
      );

      expect(result.flavor, AppFlavor.prod);
      expect(result.isMockMode, isFalse);
    });

    test('rejects mock mode in prod environment', () {
      expect(
        () => AppEnvironment.resolve(
          rawEnv: 'prod',
          requestedMockMode: true,
          isReleaseMode: false,
        ),
        throwsStateError,
      );
    });

    test('rejects mock mode in release builds even if APP_ENV=dev', () {
      expect(
        () => AppEnvironment.resolve(
          rawEnv: 'dev',
          requestedMockMode: true,
          isReleaseMode: true,
        ),
        throwsStateError,
      );
    });

    test('rejects unknown APP_ENV values', () {
      expect(
        () => AppEnvironment.resolve(
          rawEnv: 'staging',
          requestedMockMode: false,
          isReleaseMode: false,
        ),
        throwsStateError,
      );
    });
  });
}
