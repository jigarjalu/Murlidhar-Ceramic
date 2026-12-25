import 'dart:async';
import 'package:intl/intl.dart';
import '../../core/constants/app_config.dart';
import '../../core/firebase/firebase_service.dart';
import '../models/activity_model.dart';
import '../models/dashboard_model.dart';
import '../models/enquiry_model.dart';
import 'dashboard_repository.dart';

/// Firebase Realtime Database implementation of [DashboardRepository].
///
/// Streams pre-aggregated statistics from `dashboard_stats` and recent
/// activity items from `activities` using indexed queries.
class RtdbDashboardRepository implements DashboardRepository {
  final FirebaseService _service;

  RtdbDashboardRepository({FirebaseService? service})
      : _service = service ?? FirebaseService();

  @override
  Stream<DashboardStatsModel> watchDashboardStats() {
    return _service.watchValue(_service.refs.dashboardStats).asyncMap((event) async {
      final value = event.snapshot.value;
      if (value is Map && value.isNotEmpty) {
        return DashboardStatsModel.fromMap(
          FirebaseService.normalizeMap(value),
        );
      }
      // If `dashboard_stats` node is empty, compute from actual RTDB nodes once.
      return _computeFromLiveNodes();
    });
  }

  @override
  Future<DashboardStatsModel> getDashboardStats() async {
    await _service.requireAdmin();
    final snap = await _service.get(_service.refs.dashboardStats);
    final value = snap.value;
    if (value is Map && value.isNotEmpty) {
      return DashboardStatsModel.fromMap(
        FirebaseService.normalizeMap(value),
      );
    }
    return _computeFromLiveNodes();
  }

  @override
  Stream<List<ActivityModel>> watchRecentActivities({int limit = 15}) {
    final query = _service.refs.activities
        .orderByChild('createdAt')
        .limitToLast(limit);

    return _service.watchValue(query).map((event) {
      final value = event.snapshot.value;
      if (value is! Map) return <ActivityModel>[];

      final list = <ActivityModel>[];
      value.forEach((key, rawItem) {
        if (rawItem is Map) {
          list.add(
            ActivityModel.fromMap(
              FirebaseService.normalizeMap(rawItem),
              key.toString(),
            ),
          );
        }
      });

      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  @override
  Future<void> logActivity(ActivityModel activity) async {
    await _service.requireAdmin();
    await _service.push(
      _service.refs.activities,
      activity.toMap(useServerTimestamp: true),
    );
  }

  @override
  Future<DashboardStatsModel> refreshAggregates() async {
    await _service.requireAdmin();
    final computed = await _computeFromLiveNodes();
    await _service.set(_service.refs.dashboardStats, computed.toMap());
    return computed;
  }

  Future<DashboardStatsModel> _computeFromLiveNodes() async {
    final results = await Future.wait([
      _service.get(_service.refs.products),
      _service.get(_service.refs.categories),
      _service.get(_service.refs.users),
      _service.get(_service.refs.enquiries),
    ]);

    final productsMap = FirebaseService.normalizeMap(results[0].value);
    final categoriesMap = FirebaseService.normalizeMap(results[1].value);
    final usersMap = FirebaseService.normalizeMap(results[2].value);
    final enquiriesMap = FirebaseService.normalizeMap(results[3].value);

    int activeUsers = 0;
    usersMap.forEach((_, v) {
      if (v is Map) {
        final status = v['status']?.toString().toLowerCase() ?? 'active';
        if (status == 'active') activeUsers++;
      }
    });

    int pendingCount = 0;
    int contactedCount = 0;
    int closedCount = 0;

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

    final categoryCounts = <String, int>{};

    enquiriesMap.forEach((id, raw) {
      if (raw is! Map) return;
      final enq = EnquiryModel.fromMap(
        FirebaseService.normalizeMap(raw),
        id,
      );

      switch (enq.status) {
        case EnquiryStatus.pending:
          pendingCount++;
        case EnquiryStatus.contacted:
          contactedCount++;
        case EnquiryStatus.closed:
          closedCount++;
      }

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
        final catName = item.categoryName.trim().isNotEmpty
            ? item.categoryName.trim()
            : 'General';
        categoryCounts[catName] = (categoryCounts[catName] ?? 0) + 1;
      }
    });

    final categoryStats = categoryCounts.entries.map((e) {
      final matched = AppConfig.categories.where(
        (c) =>
            c['en']?.toLowerCase() == e.key.toLowerCase() ||
            c['id']?.toLowerCase() == e.key.toLowerCase(),
      );
      final gu = matched.isNotEmpty ? (matched.first['gu'] ?? e.key) : e.key;
      final en = matched.isNotEmpty ? (matched.first['en'] ?? e.key) : e.key;
      final cid = matched.isNotEmpty
          ? (matched.first['id'] ?? e.key.toLowerCase().replaceAll(' ', '_'))
          : e.key.toLowerCase().replaceAll(' ', '_');
      return CategoryEnquiryStat(
        categoryId: cid,
        nameEnglish: en,
        nameGujarati: gu,
        count: e.value,
      );
    }).toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    return DashboardStatsModel(
      totalProducts: productsMap.length,
      totalCategories: categoriesMap.isNotEmpty
          ? categoriesMap.length
          : AppConfig.categories.length,
      totalUsers: usersMap.length,
      activeUsers: activeUsers,
      totalEnquiries: enquiriesMap.length,
      pendingEnquiries: pendingCount,
      contactedEnquiries: contactedCount,
      closedEnquiries: closedCount,
      monthlyEnquiries: monthBuckets.values.toList(),
      categoryEnquiries: categoryStats,
      updatedAt: DateTime.now(),
    );
  }
}
