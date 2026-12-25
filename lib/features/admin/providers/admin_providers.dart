import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_config.dart';
import '../../../data/models/activity_model.dart';
import '../../../data/models/dashboard_model.dart';
import '../../../data/models/enquiry_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/catalog_repository.dart';
import '../../../data/repositories/dashboard_repository.dart';
import '../../../data/repositories/enquiry_repository.dart';
import '../../../data/repositories/mock_dashboard_repository.dart';
import '../../../data/repositories/mock_user_repository.dart';
import '../../../data/repositories/rtdb_dashboard_repository.dart';
import '../../../data/repositories/rtdb_user_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../common/providers/app_providers.dart';

/// Admin Firestore-backed repositories (falling back to Mock in dev mock mode).
final adminCatalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return ref.watch(catalogRepositoryProvider);
});

final adminEnquiryRepositoryProvider = Provider<EnquiryRepository>((ref) {
  return ref.watch(enquiryRepositoryProvider);
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  const dbUrl = String.fromEnvironment('FIREBASE_DATABASE_URL', defaultValue: '');
  if (AppConfig.isMockMode || dbUrl.isEmpty) {
    return MockDashboardRepository(
      enquiryRepository: ref.watch(adminEnquiryRepositoryProvider),
    );
  }
  return RtdbDashboardRepository();
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  const dbUrl = String.fromEnvironment('FIREBASE_DATABASE_URL', defaultValue: '');
  return (AppConfig.isMockMode || dbUrl.isEmpty)
      ? MockUserRepository()
      : RtdbUserRepository();
});

/// Real-time stream providers for the Admin Dashboard.
final adminDashboardStatsProvider =
    StreamProvider.autoDispose<DashboardStatsModel>((ref) {
  final user = ref.watch(authStateProvider);
  if (user == null || !user.isAdmin) {
    return Stream.value(const DashboardStatsModel());
  }
  return ref.watch(dashboardRepositoryProvider).watchDashboardStats();
});

final adminRecentActivitiesProvider =
    StreamProvider.autoDispose<List<ActivityModel>>((ref) {
  final user = ref.watch(authStateProvider);
  if (user == null || !user.isAdmin) {
    return Stream.value(const []);
  }
  return ref.watch(dashboardRepositoryProvider).watchRecentActivities(limit: 15);
});

final adminProductsStreamProvider =
    StreamProvider.autoDispose<List<ProductModel>>((ref) {
  final user = ref.watch(authStateProvider);
  if (user == null || !user.isAdmin) {
    return Stream.value(const []);
  }
  return ref.watch(adminCatalogRepositoryProvider).watchProducts();
});

final adminEnquiriesStreamProvider =
    StreamProvider.autoDispose<List<EnquiryModel>>((ref) {
  final user = ref.watch(authStateProvider);
  if (user == null || !user.isAdmin) {
    return Stream.value(const []);
  }
  return ref.watch(adminEnquiryRepositoryProvider).watchAllEnquiriesForAdmin();
});

final adminUsersStreamProvider =
    StreamProvider.autoDispose<List<UserModel>>((ref) {
  final user = ref.watch(authStateProvider);
  if (user == null || !user.isAdmin) {
    return Stream.value(const []);
  }
  return ref.watch(userRepositoryProvider).watchUsers();
});
