import '../models/activity_model.dart';
import '../models/dashboard_model.dart';

abstract class DashboardRepository {
  Stream<DashboardStatsModel> watchDashboardStats();
  Future<DashboardStatsModel> getDashboardStats();
  Stream<List<ActivityModel>> watchRecentActivities({int limit = 15});
  Future<void> logActivity(ActivityModel activity);
  Future<DashboardStatsModel> refreshAggregates();
}
