import '../models/user_model.dart';
import 'user_repository.dart';

class MockUserRepository implements UserRepository {
  final List<UserModel> _users = [
    UserModel(
      id: 'user_001',
      name: 'Rahul Patel',
      email: 'rahul.patel@example.com',
      phone: '+91 9876543210',
      status: 'active',
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
    ),
    UserModel(
      id: 'user_002',
      name: 'Priya Shah',
      email: 'priya.shah@example.com',
      phone: '+91 9822012345',
      status: 'active',
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    ),
    UserModel(
      id: 'user_003',
      name: 'Meet Desai',
      email: 'meet.desai@example.com',
      phone: '+91 9909099090',
      status: 'inactive',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  @override
  Stream<List<UserModel>> watchUsers() async* {
    yield List.unmodifiable(_users);
  }

  @override
  Future<List<UserModel>> getUsers() async {
    return List.unmodifiable(_users);
  }

  @override
  Future<List<UserModel>> searchUsers(
    String query, {
    String? statusFilter,
  }) async {
    final q = query.trim().toLowerCase();
    return _users.where((u) {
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
    final idx = _users.indexWhere((u) => u.id == userId);
    if (idx != -1) {
      final old = _users[idx];
      _users[idx] = UserModel(
        id: old.id,
        name: old.name,
        email: old.email,
        phone: old.phone,
        isGuest: old.isGuest,
        isAdmin: old.isAdmin,
        status: status,
        createdAt: old.createdAt,
      );
    }
  }
}
