import '../../core/firebase/firebase_service.dart';

/// Monthly enquiry aggregation entry for trend and bar charts.
class MonthlyEnquiryStat {
  final String monthKey; // e.g. '2026-11'
  final String label; // e.g. 'Nov'
  final int count;

  const MonthlyEnquiryStat({
    required this.monthKey,
    required this.label,
    required this.count,
  });

  factory MonthlyEnquiryStat.fromMap(Map<String, dynamic> map, {String? key}) {
    final rawKey = (map['monthKey'] as String?) ?? key ?? '';
    return MonthlyEnquiryStat(
      monthKey: rawKey,
      label: map['label']?.toString() ?? rawKey,
      count: _toInt(map['count']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'monthKey': monthKey,
      'label': label,
      'count': count,
    };
  }
}

/// Category-level enquiry breakdown for analytics reports.
class CategoryEnquiryStat {
  final String categoryId;
  final String nameEnglish;
  final String nameGujarati;
  final int count;

  const CategoryEnquiryStat({
    required this.categoryId,
    required this.nameEnglish,
    required this.nameGujarati,
    required this.count,
  });

  factory CategoryEnquiryStat.fromMap(Map<String, dynamic> map, {String? key}) {
    return CategoryEnquiryStat(
      categoryId: (map['categoryId'] as String?) ?? key ?? '',
      nameEnglish: map['nameEnglish']?.toString() ?? '',
      nameGujarati: map['nameGujarati']?.toString() ?? '',
      count: _toInt(map['count']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'categoryId': categoryId,
      'nameEnglish': nameEnglish,
      'nameGujarati': nameGujarati,
      'count': count,
    };
  }
}

/// Aggregated admin dashboard statistics stored in RTDB `dashboard_stats`.
class DashboardStatsModel {
  final int totalProducts;
  final int totalCategories;
  final int totalUsers;
  final int activeUsers;
  final int totalEnquiries;
  final int pendingEnquiries;
  final int contactedEnquiries;
  final int closedEnquiries;
  final List<MonthlyEnquiryStat> monthlyEnquiries;
  final List<CategoryEnquiryStat> categoryEnquiries;
  final DateTime? updatedAt;

  const DashboardStatsModel({
    this.totalProducts = 0,
    this.totalCategories = 0,
    this.totalUsers = 0,
    this.activeUsers = 0,
    this.totalEnquiries = 0,
    this.pendingEnquiries = 0,
    this.contactedEnquiries = 0,
    this.closedEnquiries = 0,
    this.monthlyEnquiries = const [],
    this.categoryEnquiries = const [],
    this.updatedAt,
  });

  bool get isEmpty =>
      totalProducts == 0 &&
      totalEnquiries == 0 &&
      totalUsers == 0 &&
      monthlyEnquiries.isEmpty &&
      categoryEnquiries.isEmpty;

  factory DashboardStatsModel.fromMap(Map<String, dynamic> rawMap) {
    final map = FirebaseService.normalizeMap(rawMap);

    final monthlyList = <MonthlyEnquiryStat>[];
    final rawMonthly = map['monthlyEnquiries'];
    if (rawMonthly is Map) {
      rawMonthly.forEach((k, v) {
        if (v is Map) {
          monthlyList.add(
            MonthlyEnquiryStat.fromMap(
              FirebaseService.normalizeMap(v),
              key: k.toString(),
            ),
          );
        } else if (v is num) {
          monthlyList.add(
            MonthlyEnquiryStat(
              monthKey: k.toString(),
              label: k.toString(),
              count: v.toInt(),
            ),
          );
        }
      });
    } else if (rawMonthly is List) {
      for (final item in rawMonthly) {
        if (item is Map) {
          monthlyList.add(
            MonthlyEnquiryStat.fromMap(FirebaseService.normalizeMap(item)),
          );
        }
      }
    }
    monthlyList.sort((a, b) => a.monthKey.compareTo(b.monthKey));

    final categoryList = <CategoryEnquiryStat>[];
    final rawCategories = map['categoryEnquiries'];
    if (rawCategories is Map) {
      rawCategories.forEach((k, v) {
        if (v is Map) {
          categoryList.add(
            CategoryEnquiryStat.fromMap(
              FirebaseService.normalizeMap(v),
              key: k.toString(),
            ),
          );
        }
      });
    } else if (rawCategories is List) {
      for (final item in rawCategories) {
        if (item is Map) {
          categoryList.add(
            CategoryEnquiryStat.fromMap(FirebaseService.normalizeMap(item)),
          );
        }
      }
    }
    categoryList.sort((a, b) => b.count.compareTo(a.count));

    return DashboardStatsModel(
      totalProducts: _toInt(map['totalProducts']),
      totalCategories: _toInt(map['totalCategories']),
      totalUsers: _toInt(map['totalUsers']),
      activeUsers: _toInt(map['activeUsers']),
      totalEnquiries: _toInt(map['totalEnquiries']),
      pendingEnquiries: _toInt(map['pendingEnquiries']),
      contactedEnquiries: _toInt(map['contactedEnquiries']),
      closedEnquiries: _toInt(map['closedEnquiries']),
      monthlyEnquiries: monthlyList,
      categoryEnquiries: categoryList,
      updatedAt: map['updatedAt'] != null
          ? FirebaseService.parseTimestamp(map['updatedAt'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'totalProducts': totalProducts,
      'totalCategories': totalCategories,
      'totalUsers': totalUsers,
      'activeUsers': activeUsers,
      'totalEnquiries': totalEnquiries,
      'pendingEnquiries': pendingEnquiries,
      'contactedEnquiries': contactedEnquiries,
      'closedEnquiries': closedEnquiries,
      'monthlyEnquiries': {
        for (final m in monthlyEnquiries) m.monthKey: m.toMap(),
      },
      'categoryEnquiries': {
        for (final c in categoryEnquiries) c.categoryId: c.toMap(),
      },
      'updatedAt': updatedAt?.millisecondsSinceEpoch ??
          FirebaseService.serverTimestamp,
    };
  }
}

int _toInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? 0;
  return 0;
}
