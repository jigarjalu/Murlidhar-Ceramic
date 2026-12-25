import '../models/user_model.dart';

abstract class UserRepository {
  Stream<List<UserModel>> watchUsers();
  Future<List<UserModel>> getUsers();
  Future<List<UserModel>> searchUsers(String query, {String? statusFilter});
  Future<void> updateUserStatus(String userId, String status);
}
