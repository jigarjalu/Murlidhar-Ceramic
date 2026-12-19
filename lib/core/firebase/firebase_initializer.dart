import 'package:firebase_core/firebase_core.dart';
import '../config/app_environment.dart';
import 'app_check_initializer.dart';

/// Initializes Firebase for non-mock environments using build-time
/// `--dart-define` options (or generated `FirebaseOptions` once configured).
class FirebaseInitializer {
  FirebaseInitializer._();

  static const String _apiKey =
      String.fromEnvironment('FIREBASE_API_KEY', defaultValue: '');
  static const String _appId =
      String.fromEnvironment('FIREBASE_APP_ID', defaultValue: '');
  static const String _messagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID', defaultValue: '');
  static const String _projectId =
      String.fromEnvironment('FIREBASE_PROJECT_ID', defaultValue: '');
  static const String _storageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET', defaultValue: '');
  static const String _iosBundleId =
      String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID', defaultValue: '');

  /// Initializes Firebase when running outside mock mode.
  ///
  /// Throws a [StateError] if live mode is active without valid Firebase
  /// configuration, preventing silent fallback to mock services.
  static Future<void> initializeIfNeeded() async {
    if (AppEnvironment.isMockMode) {
      return;
    }

    if (Firebase.apps.isNotEmpty) {
      await AppCheckInitializer.initializeIfNeeded();
      return;
    }

    final options = _optionsFromDefines();
    if (options != null) {
      await Firebase.initializeApp(options: options);
      await AppCheckInitializer.initializeIfNeeded();
      return;
    }

    // Fallback to platform-native config (google-services.json / GoogleService-Info.plist)
    // when available on mobile; throws if neither native config nor defines exist.
    try {
      await Firebase.initializeApp();
      await AppCheckInitializer.initializeIfNeeded();
    } catch (e) {
      throw StateError(
        'Firebase is not configured for APP_ENV=${AppEnvironment.rawEnv}. '
        'Run `flutterfire configure` or supply FIREBASE_* --dart-define values. '
        'Underlying error: $e',
      );
    }
  }

  static FirebaseOptions? _optionsFromDefines() {
    if (_apiKey.isEmpty ||
        _appId.isEmpty ||
        _messagingSenderId.isEmpty ||
        _projectId.isEmpty) {
      return null;
    }

    return FirebaseOptions(
      apiKey: _apiKey,
      appId: _appId,
      messagingSenderId: _messagingSenderId,
      projectId: _projectId,
      storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
      iosBundleId: _iosBundleId.isEmpty ? null : _iosBundleId,
    );
  }
}
