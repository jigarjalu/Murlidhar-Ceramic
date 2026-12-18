import 'package:flutter/foundation.dart';

/// Supported deployment environments for Murlidhar Ceramic.
enum AppFlavor { dev, prod }

/// Compile-time and startup-validated environment configuration.
///
/// Ensures production (`APP_ENV=prod`) and release (`kReleaseMode`) builds
/// can never accidentally run in mock mode.
class AppEnvironment {
  AppEnvironment._();

  static const String rawEnv =
      String.fromEnvironment('APP_ENV', defaultValue: 'dev');

  static const bool requestedMockMode =
      bool.fromEnvironment('USE_MOCK', defaultValue: !kReleaseMode);

  static const bool isProd = rawEnv == 'prod';

  /// Compile-time safe mock flag: always `false` in release or `prod` builds.
  static const bool isMockMode = !kReleaseMode && !isProd && requestedMockMode;

  static AppFlavor get flavor =>
      resolve(
        rawEnv: rawEnv,
        requestedMockMode: requestedMockMode,
        isReleaseMode: kReleaseMode,
      ).flavor;

  /// Validates the active environment at startup and fails closed on
  /// misconfiguration (e.g., requesting mock mode in release or prod).
  static void validate() {
    resolve(
      rawEnv: rawEnv,
      requestedMockMode: requestedMockMode,
      isReleaseMode: kReleaseMode,
    );
  }

  /// Pure resolution helper for environment validation and unit testing.
  static ({AppFlavor flavor, bool isMockMode}) resolve({
    required String rawEnv,
    required bool requestedMockMode,
    required bool isReleaseMode,
  }) {
    final AppFlavor parsedFlavor;
    switch (rawEnv) {
      case 'dev':
        parsedFlavor = AppFlavor.dev;
      case 'prod':
        parsedFlavor = AppFlavor.prod;
      default:
        throw StateError(
          'Invalid APP_ENV "$rawEnv". Expected "dev" or "prod".',
        );
    }

    if (isReleaseMode && requestedMockMode) {
      throw StateError(
        'Security violation: USE_MOCK=true is forbidden in release builds.',
      );
    }

    if (parsedFlavor == AppFlavor.prod && requestedMockMode) {
      throw StateError(
        'Security violation: USE_MOCK=true is forbidden when APP_ENV=prod.',
      );
    }

    return (
      flavor: parsedFlavor,
      isMockMode: !isReleaseMode && parsedFlavor == AppFlavor.dev && requestedMockMode,
    );
  }
}
