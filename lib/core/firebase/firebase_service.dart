import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'database_references.dart';

/// Typed exception for Firebase Realtime Database and Auth service errors.
class FirebaseServiceException implements Exception {
  final String code;
  final String message;
  final Object? cause;

  const FirebaseServiceException({
    required this.code,
    required this.message,
    this.cause,
  });

  @override
  String toString() => 'FirebaseServiceException($code): $message';
}

/// Centralized Firebase Realtime Database service handling references,
/// CRUD operations, real-time queries, admin verification, and error mapping.
class FirebaseService {
  final FirebaseAuth _auth;
  final FirebaseDatabase _database;
  late final DatabaseReferences refs;

  FirebaseService({
    FirebaseAuth? auth,
    FirebaseDatabase? database,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _database = database ?? FirebaseDatabase.instance {
    refs = DatabaseReferences(database: _database);
  }

  String? get currentUid => _auth.currentUser?.uid;

  static Object get serverTimestamp => ServerValue.timestamp;

  /// Verifies that the current user is authenticated and holds the `admin`
  /// custom claim on their Firebase ID token.
  Future<String> requireAdmin() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const FirebaseServiceException(
        code: 'unauthenticated',
        message: 'Authentication required.',
      );
    }
    try {
      final tokenResult = await user.getIdTokenResult();
      if (tokenResult.claims?['admin'] != true) {
        throw const FirebaseServiceException(
          code: 'permission-denied',
          message: 'Administrator privileges required.',
        );
      }
      return user.uid;
    } on FirebaseException catch (e) {
      throw _mapException(e);
    }
  }

  Future<DataSnapshot> get(Query query) async {
    try {
      return await query.get();
    } on FirebaseException catch (e) {
      throw _mapException(e);
    }
  }

  Future<void> set(DatabaseReference ref, Object? value) async {
    try {
      await ref.set(value);
    } on FirebaseException catch (e) {
      throw _mapException(e);
    }
  }

  Future<void> update(DatabaseReference ref, Map<String, Object?> value) async {
    try {
      await ref.update(value);
    } on FirebaseException catch (e) {
      throw _mapException(e);
    }
  }

  Future<void> remove(DatabaseReference ref) async {
    try {
      await ref.remove();
    } on FirebaseException catch (e) {
      throw _mapException(e);
    }
  }

  Future<String> push(DatabaseReference ref, Object? value) async {
    try {
      final newRef = ref.push();
      await newRef.set(value);
      return newRef.key ?? '';
    } on FirebaseException catch (e) {
      throw _mapException(e);
    }
  }

  Stream<DatabaseEvent> watchValue(Query query) => query.onValue;

  Stream<DatabaseEvent> watchChildAdded(Query query) => query.onChildAdded;

  Stream<DatabaseEvent> watchChildChanged(Query query) => query.onChildChanged;

  Stream<DatabaseEvent> watchChildRemoved(Query query) => query.onChildRemoved;

  /// Safely converts RTDB snapshot values (`Map<Object?, Object?>`) into
  /// `Map<String, dynamic>` recursively.
  static Map<String, dynamic> normalizeMap(Object? raw) {
    if (raw is! Map) return <String, dynamic>{};
    final result = <String, dynamic>{};
    raw.forEach((key, value) {
      if (key == null) return;
      result[key.toString()] = _normalizeValue(value);
    });
    return result;
  }

  static dynamic _normalizeValue(Object? value) {
    if (value is Map) {
      return normalizeMap(value);
    }
    if (value is List) {
      return value.map(_normalizeValue).toList();
    }
    return value;
  }

  /// Parses Firebase RTDB timestamps (epoch milliseconds, DateTime, or ISO string).
  static DateTime parseTimestamp(Object? raw, {DateTime? fallback}) {
    if (raw is DateTime) return raw;
    if (raw is num) {
      return DateTime.fromMillisecondsSinceEpoch(raw.toInt());
    }
    if (raw is String && raw.trim().isNotEmpty) {
      final asInt = int.tryParse(raw.trim());
      if (asInt != null) {
        return DateTime.fromMillisecondsSinceEpoch(asInt);
      }
      final parsed = DateTime.tryParse(raw.trim());
      if (parsed != null) return parsed;
    }
    return fallback ?? DateTime.now();
  }

  static FirebaseServiceException _mapException(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return FirebaseServiceException(
          code: e.code,
          message: 'Permission denied. Verify administrator access.',
          cause: e,
        );
      case 'network-error':
      case 'disconnected':
      case 'unavailable':
        return FirebaseServiceException(
          code: e.code,
          message: 'Network unavailable. Please check your connection.',
          cause: e,
        );
      default:
        return FirebaseServiceException(
          code: e.code,
          message: e.message ?? 'Database operation failed.',
          cause: e,
        );
    }
  }
}
