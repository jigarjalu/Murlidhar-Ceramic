import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/storage/local_session_storage.dart';
import '../../core/utils/auth_validators.dart';
import '../models/user_model.dart';
import 'auth_repository.dart';

/// Live Firebase Authentication + Firestore customer profile repository.
///
/// Passwords are never stored in Firestore or SharedPreferences.
/// Admin status is read only from verified Firebase ID token Custom Claims.
class FirebaseAuthRepository implements AuthRepository {
  static const String _prefOnboardingDone = 'mc_onboarding_completed';
  static const String _usersCollection = 'users';

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<UserModel?> authStateChanges() {
    return _auth.authStateChanges().asyncMap((firebaseUser) async {
      if (firebaseUser == null) return null;
      return _buildUserModel(firebaseUser);
    });
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    await LocalSessionStorage.scrubLegacyAuthFlags();
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;
    return _buildUserModel(firebaseUser);
  }

  @override
  Future<UserModel> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure(
          messageEn: 'Unable to sign in right now. Please try again.',
          messageGu: 'હાલમાં લોગિન થઈ શક્યું નથી. કૃપા કરીને ફરી પ્રયાસ કરો.',
        );
      }
      return await _buildUserModel(user);
    } on FirebaseAuthException catch (e) {
      throw _mapAuthException(e);
    }
  }

  @override
  Future<UserModel> registerWithEmailPassword({
    required String fullName,
    required String email,
    required String password,
    String? mobileNumber,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPhone = mobileNumber == null
        ? ''
        : AuthValidators.normalizePhone(mobileNumber);

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure(
          messageEn: 'Unable to create account right now. Please try again.',
          messageGu: 'હાલમાં એકાઉન્ટ બનાવી શકાયું નથી. ફરી પ્રયાસ કરો.',
        );
      }

      await user.updateDisplayName(cleanName);

      // Never store passwords or admin role flags in customer-writable profile data.
      await _firestore.collection(_usersCollection).doc(user.uid).set({
        'name': cleanName,
        'email': cleanEmail,
        'phone': cleanPhone,
        'isGuest': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return UserModel(
        id: user.uid,
        name: cleanName,
        email: cleanEmail,
        phone: cleanPhone,
        isGuest: false,
        isAdmin: false,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapAuthException(e);
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    } on FirebaseAuthException catch (e) {
      throw _mapAuthException(e);
    }
  }

  @override
  Future<UserModel> continueAsGuest() async {
    if (_auth.currentUser != null) {
      await _auth.signOut();
    }
    return UserModel.guest();
  }

  @override
  Future<bool> adminLogin({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user;
      if (user == null) return false;

      final tokenResult = await user.getIdTokenResult(true);
      final isAdmin = tokenResult.claims?['admin'] == true;
      if (!isAdmin) {
        await _auth.signOut();
        return false;
      }
      return true;
    } on FirebaseAuthException {
      return false;
    }
  }

  @override
  Future<void> deleteAccount({required String currentPassword}) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw const AuthFailure(
        messageEn: 'Please sign in again before deleting your account.',
        messageGu: 'એકાઉન્ટ ડિલીટ કરતા પહેલા ફરી લોગિન કરો.',
      );
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await _firestore.collection(_usersCollection).doc(user.uid).delete();
      await user.delete();
      await LocalSessionStorage.scrubLegacyAuthFlags();
      await LocalSessionStorage.clearUserSessionCaches();
    } on FirebaseAuthException catch (e) {
      throw _mapAuthException(e);
    }
  }

  @override
  Future<void> logout() async {
    await _auth.signOut();
    await LocalSessionStorage.scrubLegacyAuthFlags();
    await LocalSessionStorage.clearUserSessionCaches();
  }

  @override
  Future<bool> isAuthenticated() async {
    return _auth.currentUser != null;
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

  Future<UserModel> _buildUserModel(User firebaseUser) async {
    bool isAdmin = false;
    try {
      final tokenResult = await firebaseUser.getIdTokenResult();
      isAdmin = tokenResult.claims?['admin'] == true;
    } catch (_) {
      isAdmin = false;
    }

    String name = firebaseUser.displayName ?? 'Customer';
    String email = firebaseUser.email ?? '';
    String phone = firebaseUser.phoneNumber ?? '';

    try {
      final doc = await _firestore
          .collection(_usersCollection)
          .doc(firebaseUser.uid)
          .get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        final docName = data['name'] as String?;
        final docEmail = data['email'] as String?;
        final docPhone = data['phone'] as String?;
        if (docName != null && docName.trim().isNotEmpty) {
          name = docName.trim();
        }
        if (docEmail != null && docEmail.trim().isNotEmpty) {
          email = docEmail.trim();
        }
        if (docPhone != null) {
          phone = docPhone.trim();
        }
      }
    } catch (_) {
      // Fall back to FirebaseUser claims if profile read is temporarily unavailable.
    }

    return UserModel(
      id: firebaseUser.uid,
      name: name,
      email: email,
      phone: phone,
      isGuest: false,
      isAdmin: isAdmin,
    );
  }

  static AuthFailure _mapAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return const AuthFailure(
          messageEn: 'Please enter a valid email address.',
          messageGu: 'કૃપા કરીને માન્ય ઇમેઇલ સરનામું દાખલ કરો.',
        );
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return const AuthFailure(
          messageEn: 'Invalid email or password.',
          messageGu: 'અમાન્ય ઇમેઇલ અથવા પાસવર્ડ.',
        );
      case 'email-already-in-use':
        return const AuthFailure(
          messageEn: 'An account with this email already exists.',
          messageGu: 'આ ઇમેઇલ સાથેનું એકાઉન્ટ પહેલેથી અસ્તિત્વમાં છે.',
        );
      case 'weak-password':
        return const AuthFailure(
          messageEn: 'Please choose a stronger password (at least 8 characters).',
          messageGu: 'કૃપા કરીને વધુ મજબૂત પાસવર્ડ પસંદ કરો (ઓછામાં ઓછા 8 અક્ષર).',
        );
      case 'user-disabled':
        return const AuthFailure(
          messageEn: 'This account has been disabled. Please contact support.',
          messageGu: 'આ એકાઉન્ટ નિષ્ક્રિય કરવામાં આવ્યું છે. કૃપા કરીને સંપર્ક કરો.',
        );
      case 'too-many-requests':
        return const AuthFailure(
          messageEn: 'Too many attempts. Please wait a moment and try again.',
          messageGu: 'ઘણા બધા પ્રયાસો થયા છે. થોડી વાર પછી ફરી પ્રયાસ કરો.',
        );
      case 'network-request-failed':
        return const AuthFailure(
          messageEn: 'Network error. Please check your internet connection.',
          messageGu: 'નેટવર્ક સમસ્યા. કૃપા કરીને ઇન્ટરનેટ કનેક્શન તપાસો.',
        );
      default:
        return const AuthFailure(
          messageEn: 'Authentication failed. Please try again.',
          messageGu: 'પ્રમાણીકરણ નિષ્ફળ ગયું. કૃપા કરીને ફરી પ્રયાસ કરો.',
        );
    }
  }
}
