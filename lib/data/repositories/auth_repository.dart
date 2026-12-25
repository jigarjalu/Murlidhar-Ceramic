import '../models/user_model.dart';

/// Safe, user-facing authentication error with bilingual messages.
class AuthFailure implements Exception {
  final String messageEn;
  final String messageGu;

  const AuthFailure({
    required this.messageEn,
    required this.messageGu,
  });

  String localizedMessage(bool isGu) => isGu ? messageGu : messageEn;

  @override
  String toString() => messageEn;
}

abstract class AuthRepository {
  Stream<UserModel?> authStateChanges();
  Future<UserModel?> getCurrentUser();
  Future<UserModel> signInWithEmailPassword({
    required String email,
    required String password,
  });
  Future<UserModel> registerWithEmailPassword({
    required String fullName,
    required String email,
    required String password,
    String? mobileNumber,
  });
  Future<void> sendPasswordResetEmail(String email);
  Future<UserModel> continueAsGuest();
  Future<bool> adminLogin({required String email, required String password});
  Future<void> deleteAccount({required String currentPassword});
  Future<void> logout();
  Future<bool> isAuthenticated();
  Future<bool> hasCompletedOnboarding();
  Future<void> setOnboardingCompleted();
}
