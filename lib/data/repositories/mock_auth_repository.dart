import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/storage/local_session_storage.dart';
import '../../core/utils/auth_validators.dart';
import '../models/user_model.dart';
import 'auth_repository.dart';

/// Development-only mock authentication repository.
///
/// Blocked from release and production builds by `AppEnvironment`.
/// Contains no hardcoded admin credentials or OTP bypasses.
class MockAuthRepository implements AuthRepository {
  static const String _prefUserKey = 'mc_logged_in_user_id';
  static const String _prefUserName = 'mc_logged_in_user_name';
  static const String _prefUserEmail = 'mc_logged_in_user_email';
  static const String _prefUserPhone = 'mc_logged_in_user_phone';
  static const String _prefIsGuest = 'mc_logged_in_is_guest';
  static const String _prefOnboardingDone = 'mc_onboarding_completed';

  final StreamController<UserModel?> _authController =
      StreamController<UserModel?>.broadcast();

  final Map<String, ({UserModel user, String password})> _devUsers = {};
  UserModel? _cachedUser;

  @override
  Stream<UserModel?> authStateChanges() => _authController.stream;

  @override
  Future<UserModel?> getCurrentUser() async {
    if (_cachedUser != null) return _cachedUser;
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString(_prefUserKey);
    if (userId == null) return null;

    final name = prefs.getString(_prefUserName) ?? 'Customer';
    final email = prefs.getString(_prefUserEmail) ?? '';
    final phone = prefs.getString(_prefUserPhone) ?? '';
    final isGuest = prefs.getBool(_prefIsGuest) ?? false;

    _cachedUser = UserModel(
      id: userId,
      name: name,
      email: email,
      phone: phone,
      isGuest: isGuest,
      isAdmin: false,
    );
    return _cachedUser;
  }

  @override
  Future<UserModel> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final key = email.trim().toLowerCase();
    final record = _devUsers[key];
    if (record == null || record.password != password) {
      throw const AuthFailure(
        messageEn: 'Invalid email or password.',
        messageGu: 'અમાન્ય ઇમેઇલ અથવા પાસવર્ડ.',
      );
    }
    await _persistUser(record.user);
    _cachedUser = record.user;
    _authController.add(record.user);
    return record.user;
  }

  @override
  Future<UserModel> registerWithEmailPassword({
    required String fullName,
    required String email,
    required String password,
    String? mobileNumber,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final key = email.trim().toLowerCase();
    if (_devUsers.containsKey(key)) {
      throw const AuthFailure(
        messageEn: 'An account with this email already exists.',
        messageGu: 'આ ઇમેઇલ સાથેનું એકાઉન્ટ પહેલેથી અસ્તિત્વમાં છે.',
      );
    }

    final user = UserModel(
      id: 'dev_${DateTime.now().millisecondsSinceEpoch}',
      name: fullName.trim(),
      email: key,
      phone: mobileNumber == null
          ? ''
          : AuthValidators.normalizePhone(mobileNumber),
      isGuest: false,
      isAdmin: false,
    );
    _devUsers[key] = (user: user, password: password);
    await _persistUser(user);
    _cachedUser = user;
    _authController.add(user);
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }

  @override
  Future<UserModel> continueAsGuest() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final guest = UserModel.guest();
    await _persistUser(guest);
    _cachedUser = guest;
    _authController.add(guest);
    return guest;
  }

  @override
  Future<bool> adminLogin({
    required String email,
    required String password,
  }) async {
    // Admin login requires live Firebase Authentication + Custom Claims (Phase 3).
    return false;
  }

  @override
  Future<void> deleteAccount({required String currentPassword}) async {
    final user = await getCurrentUser();
    if (user == null || user.isGuest) {
      throw const AuthFailure(
        messageEn: 'Please sign in again before deleting your account.',
        messageGu: 'એકાઉન્ટ ડિલીટ કરતા પહેલા ફરી લોગિન કરો.',
      );
    }
    final record = _devUsers[user.email.toLowerCase()];
    if (record == null || record.password != currentPassword) {
      throw const AuthFailure(
        messageEn: 'Invalid email or password.',
        messageGu: 'અમાન્ય ઇમેઇલ અથવા પાસવર્ડ.',
      );
    }
    _devUsers.remove(user.email.toLowerCase());
    await logout();
  }

  @override
  Future<void> logout() async {
    await LocalSessionStorage.scrubLegacyAuthFlags();
    await LocalSessionStorage.clearUserSessionCaches();
    _cachedUser = null;
    _authController.add(null);
  }

  @override
  Future<bool> isAuthenticated() async {
    final user = await getCurrentUser();
    return user != null && !user.isGuest;
  }

  @override
  Future<bool> hasCompletedOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefOnboardingDone) ?? false;
  }

  @override
  Future<void> setOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefOnboardingDone, true);
  }

  Future<void> _persistUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefUserKey, user.id);
    await prefs.setString(_prefUserName, user.name);
    await prefs.setString(_prefUserEmail, user.email);
    await prefs.setString(_prefUserPhone, user.phone);
    await prefs.setBool(_prefIsGuest, user.isGuest);
  }
}
