import 'dart:async';
import 'package:intl/intl.dart';
import '../../core/constants/app_config.dart';
import '../mock_catalog.dart';
import '../models/activity_model.dart';
import '../models/dashboard_model.dart';
import '../models/enquiry_model.dart';
import 'dashboard_repository.dart';
import 'enquiry_repository.dart';

class MockDashboardRepository implements DashboardRepository {
  final EnquiryRepository _enquiryRepo;
  final List<ActivityModel> _activities = [
    ActivityModel(
      id: 'act_1',
      type: ActivityType.enquiryCreated,
      title: 'New WhatsApp Enquiry',
      description: 'Rahul Patel requested Premium Vitrified Tile (800x800)',
      actorId: 'user_101',
      targetId: 'enq_101',
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
    ),
    ActivityModel(
      id: 'act_2',
      type: ActivityType.enquiryStatusChanged,
      title: 'Enquiry Contacted',
      description: 'Priya Shah marked as Contacted',
      actorId: 'admin',
      targetId: 'enq_102',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  MockDashboardRepository({required EnquiryRepository enquiryRepository})
      : _enquiryRepo = enquiryRepository;

  @override
  Stream<DashboardStatsModel> watchDashboardStats() async* {
    yield await getDashboardStats();
  }

  @override
  Future<DashboardStatsModel> getDashboardStats() async {
    final enquiries = await _enquiryRepo.getAllEnquiriesForAdmin();
    final pending =
        enquiries.where((e) => e.status == EnquiryStatus.pending).length;
    final contacted =
        enquiries.where((e) => e.status == EnquiryStatus.contacted).length;
    final closed =
        enquiries.where((e) => e.status == EnquiryStatus.closed).length;

    final now = DateTime.now();
    final monthBuckets = <String, MonthlyEnquiryStat>{};
    for (int i = 5; i >= 0; i--) {
      final dt = DateTime(now.year, now.month - i, 1);
      final key = DateFormat('yyyy-MM').format(dt);
      final label = DateFormat('MMM').format(dt);
      monthBuckets[key] = MonthlyEnquiryStat(
        monthKey: key,
        label: label,
        count: 0,
      );
    }

    final catCounts = <String, int>{};
    for (final enq in enquiries) {
      final mKey = DateFormat('yyyy-MM').format(enq.createdAt);
      if (monthBuckets.containsKey(mKey)) {
        final prev = monthBuckets[mKey]!;
        monthBuckets[mKey] = MonthlyEnquiryStat(
          monthKey: prev.monthKey,
          label: prev.label,
          count: prev.count + 1,
        );
      }
      for (final item in enq.items) {
        final name = item.categoryName.isNotEmpty
            ? item.categoryName
            : 'General';
        catCounts[name] = (catCounts[name] ?? 0) + 1;
      }
    }

    final categoryStats = catCounts.entries.map((e) {
      final matched = AppConfig.categories.where(
        (c) => c['en']?.toLowerCase() == e.key.toLowerCase(),
      );
      return CategoryEnquiryStat(
        categoryId: matched.isNotEmpty ? (matched.first['id'] ?? e.key) : e.key,
        nameEnglish: e.key,
        nameGujarati:
            matched.isNotEmpty ? (matched.first['gu'] ?? e.key) : e.key,
        count: e.value,
      );
    }).toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    return DashboardStatsModel(
      totalProducts: MockCatalog.products.length,
      totalCategories: MockCatalog.categories.length,
      totalUsers: 3,
      activeUsers: 3,
      totalEnquiries: enquiries.length,
      pendingEnquiries: pending,
      contactedEnquiries: contacted,
      closedEnquiries: closed,
      monthlyEnquiries: monthBuckets.values.toList(),
      categoryEnquiries: categoryStats,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Stream<List<ActivityModel>> watchRecentActivities({int limit = 15}) async* {
    yield _activities.take(limit).toList();
  }

  @override
  Future<void> logActivity(ActivityModel activity) async {
    _activities.insert(0, activity);
  }

  @override
  Future<DashboardStatsModel> refreshAggregates() => getDashboardStats();
}
