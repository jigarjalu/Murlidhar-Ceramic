import '../../core/firebase/firebase_service.dart';
import '../models/user_model.dart';
import 'user_repository.dart';

class RtdbUserRepository implements UserRepository {
  final FirebaseService _service;

  RtdbUserRepository({FirebaseService? service})
      : _service = service ?? FirebaseService();

  @override
  Stream<List<UserModel>> watchUsers() {
    final query = _service.refs.users.orderByChild('createdAt');
    return _service.watchValue(query).map((event) {
      final value = event.snapshot.value;
      if (value is! Map) return <UserModel>[];
      final users = <UserModel>[];
      value.forEach((key, raw) {
        if (raw is Map) {
          users.add(
            UserModel.fromMap(
              FirebaseService.normalizeMap(raw),
              key.toString(),
            ),
          );
        }
      });
      users.sort((a, b) {
        final aTime = a.createdAt?.millisecondsSinceEpoch ?? 0;
        final bTime = b.createdAt?.millisecondsSinceEpoch ?? 0;
        return bTime.compareTo(aTime);
      });
      return users;
    });
  }

  @override
  Future<List<UserModel>> getUsers() async {
    await _service.requireAdmin();
    final snap = await _service.get(_service.refs.users.orderByChild('createdAt'));
    final value = snap.value;
    if (value is! Map) return [];
    final users = <UserModel>[];
    value.forEach((key, raw) {
      if (raw is Map) {
        users.add(
          UserModel.fromMap(
            FirebaseService.normalizeMap(raw),
            key.toString(),
          ),
        );
      }
    });
    return users;
  }

  @override
  Future<List<UserModel>> searchUsers(
    String query, {
    String? statusFilter,
  }) async {
    final all = await getUsers();
    final q = query.trim().toLowerCase();
    return all.where((u) {
      final matchesStatus = statusFilter == null ||
          statusFilter.isEmpty ||
          u.status.toLowerCase() == statusFilter.toLowerCase();
      if (!matchesStatus) return false;
      if (q.isEmpty) return true;
      return u.name.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.phone.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Future<void> updateUserStatus(String userId, String status) async {
    await _service.requireAdmin();
    final cleanStatus = status.trim().toLowerCase();
    if (cleanStatus != 'active' && cleanStatus != 'inactive') {
      throw ArgumentError('Invalid user status: $status');
    }
    await _service.update(_service.refs.user(userId), {
      'status': cleanStatus,
      'updatedAt': FirebaseService.serverTimestamp,
    });
  }
}
