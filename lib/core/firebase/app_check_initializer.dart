import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import '../config/app_environment.dart';

/// Resolved App Check strategy for the current build/platform.
enum AppCheckProviderMode { debug, production }

class AppCheckConfig {
  AppCheckConfig._();

  static const bool enabled = bool.fromEnvironment(
    'APP_CHECK_ENABLED',
    defaultValue: kReleaseMode || AppEnvironment.isProd,
  );

  static const String recaptchaSiteKey =
      String.fromEnvironment('RECAPTCHA_SITE_KEY', defaultValue: '');

  /// Pure helper for resolving App Check policy across dev/prod and platforms.
  static ({bool shouldActivate, AppCheckProviderMode mode}) resolve({
    required bool isMockMode,
    required bool isProd,
    required bool isReleaseMode,
    required bool isWeb,
    required bool appCheckEnabled,
    required String recaptchaSiteKey,
  }) {
    if (isMockMode || !appCheckEnabled) {
      return (shouldActivate: false, mode: AppCheckProviderMode.debug);
    }

    final useProdProviders = isProd || isReleaseMode;
    if (useProdProviders && isWeb && recaptchaSiteKey.trim().isEmpty) {
      throw StateError(
        'Security configuration error: RECAPTCHA_SITE_KEY must be set for '
        'production/release Web builds when App Check is enabled.',
      );
    }

    return (
      shouldActivate: true,
      mode: useProdProviders
          ? AppCheckProviderMode.production
          : AppCheckProviderMode.debug,
    );
  }
}

/// Initializes Firebase App Check using the strongest practical attestation
/// provider per platform in production, and debug providers in development.
class AppCheckInitializer {
  AppCheckInitializer._();

  static Future<void> initializeIfNeeded() async {
    final resolved = AppCheckConfig.resolve(
      isMockMode: AppEnvironment.isMockMode,
      isProd: AppEnvironment.isProd,
      isReleaseMode: kReleaseMode,
      isWeb: kIsWeb,
      appCheckEnabled: AppCheckConfig.enabled,
      recaptchaSiteKey: AppCheckConfig.recaptchaSiteKey,
    );

    if (!resolved.shouldActivate) {
      return;
    }

    final isProdMode = resolved.mode == AppCheckProviderMode.production;
    final siteKey = AppCheckConfig.recaptchaSiteKey.trim();

    final WebProvider? webProvider = siteKey.isNotEmpty
        ? ReCaptchaV3Provider(siteKey)
        : (isProdMode ? null : WebDebugProvider());

    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: isProdMode
            ? const AndroidPlayIntegrityProvider()
            : const AndroidDebugProvider(),
        providerApple: isProdMode
            ? const AppleAppAttestWithDeviceCheckFallbackProvider()
            : const AppleDebugProvider(),
        providerWeb: webProvider,
        providerWindows: const WindowsDebugProvider(),
      );
    } catch (e) {
      // In production, fail closed so unattested builds do not run silently.
      if (isProdMode) {
        rethrow;
      }
      debugPrint('App Check dev activation skipped/failed: $e');
    }
  }
}
