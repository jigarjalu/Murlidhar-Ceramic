import 'package:flutter_test/flutter_test.dart';
import 'package:murlidhar_ceramic/core/firebase/app_check_initializer.dart';

void main() {
  group('AppCheckConfig.resolve', () {
    test('skips activation in mock mode', () {
      final result = AppCheckConfig.resolve(
        isMockMode: true,
        isProd: false,
        isReleaseMode: false,
        isWeb: false,
        appCheckEnabled: true,
        recaptchaSiteKey: '',
      );

      expect(result.shouldActivate, isFalse);
    });

    test('skips activation when APP_CHECK_ENABLED=false', () {
      final result = AppCheckConfig.resolve(
        isMockMode: false,
        isProd: true,
        isReleaseMode: true,
        isWeb: false,
        appCheckEnabled: false,
        recaptchaSiteKey: '',
      );

      expect(result.shouldActivate, isFalse);
    });

    test('uses debug providers in dev live mode', () {
      final result = AppCheckConfig.resolve(
        isMockMode: false,
        isProd: false,
        isReleaseMode: false,
        isWeb: true,
        appCheckEnabled: true,
        recaptchaSiteKey: '',
      );

      expect(result.shouldActivate, isTrue);
      expect(result.mode, AppCheckProviderMode.debug);
    });

    test('uses production providers in prod mobile builds', () {
      final result = AppCheckConfig.resolve(
        isMockMode: false,
        isProd: true,
        isReleaseMode: true,
        isWeb: false,
        appCheckEnabled: true,
        recaptchaSiteKey: '',
      );

      expect(result.shouldActivate, isTrue);
      expect(result.mode, AppCheckProviderMode.production);
    });

    test('requires RECAPTCHA_SITE_KEY for prod Web builds', () {
      expect(
        () => AppCheckConfig.resolve(
          isMockMode: false,
          isProd: true,
          isReleaseMode: true,
          isWeb: true,
          appCheckEnabled: true,
          recaptchaSiteKey: '',
        ),
        throwsStateError,
      );
    });

    test('allows prod Web builds when RECAPTCHA_SITE_KEY is provided', () {
      final result = AppCheckConfig.resolve(
        isMockMode: false,
        isProd: true,
        isReleaseMode: true,
        isWeb: true,
        appCheckEnabled: true,
        recaptchaSiteKey: '6LeIxAcTAAAAAJcZVRqyHh71UMIEGNQ_MXjiZKhI',
      );

      expect(result.shouldActivate, isTrue);
      expect(result.mode, AppCheckProviderMode.production);
    });
  });
}
