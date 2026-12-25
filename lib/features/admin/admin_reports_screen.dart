import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/enquiry_model.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/skeleton_loader.dart';
import '../common/providers/app_providers.dart';
import 'providers/admin_providers.dart';

enum ReportDateRange { last3Months, last6Months, all }

class AdminReportsScreen extends ConsumerStatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  ConsumerState<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends ConsumerState<AdminReportsScreen> {
  ReportDateRange _range = ReportDateRange.last6Months;

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(authStateProvider)?.isAdmin == true;
    final statsAsync = ref.watch(adminDashboardStatsProvider);
    final enquiriesAsync = ref.watch(adminEnquiriesStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        title: const Text('Enquiry Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Reports',
            onPressed: () {
              ref.invalidate(adminDashboardStatsProvider);
              ref.invalidate(adminEnquiriesStreamProvider);
            },
          ),
        ],
      ),
      body: isAdmin
          ? enquiriesAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    SkeletonLoader(
                      width: double.infinity,
                      height: 240,
                      borderRadius: 18,
                    ),
                    SizedBox(height: 20),
                    SkeletonLoader(
                      width: double.infinity,
                      height: 180,
                      borderRadius: 18,
                    ),
                  ],
                ),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline,
                          size: 40, color: AppColors.errorRed),
                      const SizedBox(height: 12),
                      Text(
                        'Unable to load enquiry reports: $err',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () =>
                            ref.invalidate(adminEnquiriesStreamProvider),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (enquiries) =>
                  _buildContent(_computeStatsFromEnquiries(enquiries)),
            )
          : statsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    SkeletonLoader(
                      width: double.infinity,
                      height: 240,
                      borderRadius: 18,
                    ),
                    SizedBox(height: 20),
                    SkeletonLoader(
                      width: double.infinity,
                      height: 180,
                      borderRadius: 18,
                    ),
                  ],
                ),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline,
                          size: 40, color: AppColors.errorRed),
                      const SizedBox(height: 12),
                      Text(
                        'Unable to load enquiry reports: $err',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () =>
                            ref.invalidate(adminDashboardStatsProvider),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (stats) => _buildContent(stats),
            ),
    );
  }

  DashboardStatsModel _computeStatsFromEnquiries(List<EnquiryModel> enquiries) {
    final now = DateTime.now();
    final monthly = <MonthlyEnquiryStat>[];
    for (int i = 5; i >= 0; i--) {
      final target = DateTime(now.year, now.month - i, 1);
      final count = enquiries
          .where((e) =>
              e.createdAt.year == target.year &&
              e.createdAt.month == target.month)
          .length;
      monthly.add(
        MonthlyEnquiryStat(
          monthKey: DateFormat('yyyy-MM').format(target),
          label: DateFormat('MMM').format(target),
          count: count,
        ),
      );
    }

    final categoryCounts = <String, int>{};
    for (final enq in enquiries) {
      for (final item in enq.items) {
        final name = item.categoryName.trim();
        if (name.isNotEmpty) {
          categoryCounts[name] = (categoryCounts[name] ?? 0) + 1;
        }
      }
    }
    final sortedCategories = categoryCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final categoryEnquiries = sortedCategories
        .take(5)
        .map(
          (e) => CategoryEnquiryStat(
            categoryId: e.key.toLowerCase().replaceAll(' ', '_'),
            nameEnglish: e.key,
            nameGujarati: e.key,
            count: e.value,
          ),
        )
        .toList();

    return DashboardStatsModel(
      totalEnquiries: enquiries.length,
      pendingEnquiries:
          enquiries.where((e) => e.status == EnquiryStatus.pending).length,
      contactedEnquiries:
          enquiries.where((e) => e.status == EnquiryStatus.contacted).length,
      closedEnquiries:
          enquiries.where((e) => e.status == EnquiryStatus.closed).length,
      monthlyEnquiries: monthly,
      categoryEnquiries: categoryEnquiries,
    );
  }

  Widget _buildContent(DashboardStatsModel stats) {
    final filteredMonthly = _filterMonths(stats.monthlyEnquiries);
    final currentMonthCount =
        filteredMonthly.isNotEmpty ? filteredMonthly.last.count : 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Monthly Customer Inquiries',
                  style: AppTypography.heading(fontSize: 18),
                ),
              ),
              DropdownButton<ReportDateRange>(
                value: _range,
                underline: const SizedBox.shrink(),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.goldDark,
                  fontWeight: FontWeight.w600,
                ),
                items: const [
                  DropdownMenuItem(
                    value: ReportDateRange.last3Months,
                    child: Text('Last 3 Months'),
                  ),
                  DropdownMenuItem(
                    value: ReportDateRange.last6Months,
                    child: Text('Last 6 Months'),
                  ),
                  DropdownMenuItem(
                    value: ReportDateRange.all,
                    child: Text('All Available'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _range = val);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Dynamic Bar Chart
          GlassCard(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (filteredMonthly.isEmpty)
                  const SizedBox(
                    height: 140,
                    child: Center(
                      child: Text(
                        'No monthly enquiry data recorded yet.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  SizedBox(
                    height: 180,
                    child: BarChart(
                      BarChartData(
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (val, _) {
                                final idx = val.toInt();
                                if (idx >= 0 && idx < filteredMonthly.length) {
                                  final isLatest =
                                      idx == filteredMonthly.length - 1;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      filteredMonthly[idx].label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: isLatest
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: isLatest
                                            ? AppColors.goldDark
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  );
                                }
                                return const SizedBox();
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          for (int i = 0; i < filteredMonthly.length; i++)
                            _buildBarGroup(
                              i,
                              filteredMonthly[i].count.toDouble(),
                              isCurrent: i == filteredMonthly.length - 1,
                            ),
                        ],
                      ),
                    ),
                  ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Enquiries This Month:',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$currentMonthCount Enquiries',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.goldDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Status Distribution
          Text(
            'Enquiry Status Breakdown',
            style: AppTypography.heading(fontSize: 18),
          ),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatusCountColumn(
                  label: 'Pending',
                  count: stats.pendingEnquiries,
                  color: AppColors.statusPending,
                ),
                _StatusCountColumn(
                  label: 'Contacted',
                  count: stats.contactedEnquiries,
                  color: AppColors.statusContacted,
                ),
                _StatusCountColumn(
                  label: 'Closed',
                  count: stats.closedEnquiries,
                  color: AppColors.statusClosed,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          Text(
            'Most Enquired Tile Categories',
            style: AppTypography.heading(fontSize: 18),
          ),
          const SizedBox(height: 12),
          if (stats.categoryEnquiries.isEmpty)
            const GlassCard(
              padding: EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'No category enquiry data available yet.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            )
          else
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (int i = 0; i < stats.categoryEnquiries.length; i++) ...[
                    if (i > 0) const Divider(height: 16),
                    _CategoryRankRow(
                      rank: i + 1,
                      name: stats.categoryEnquiries[i].nameGujarati.isNotEmpty
                          ? '${stats.categoryEnquiries[i].nameEnglish} (${stats.categoryEnquiries[i].nameGujarati})'
                          : stats.categoryEnquiries[i].nameEnglish,
                      count: '${stats.categoryEnquiries[i].count} enquiries',
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<MonthlyEnquiryStat> _filterMonths(List<MonthlyEnquiryStat> all) {
    if (all.isEmpty) return const [];
    switch (_range) {
      case ReportDateRange.last3Months:
        return all.length > 3 ? all.sublist(all.length - 3) : all;
      case ReportDateRange.last6Months:
        return all.length > 6 ? all.sublist(all.length - 6) : all;
      case ReportDateRange.all:
        return all;
    }
  }

  BarChartGroupData _buildBarGroup(int x, double y, {bool isCurrent = false}) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: isCurrent ? AppColors.goldStart : const Color(0xFFD9C5A3),
          width: 18,
          borderRadius: BorderRadius.circular(6),
        ),
      ],
    );
  }
}

class _StatusCountColumn extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatusCountColumn({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$count',
          style: AppTypography.heading(fontSize: 22, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CategoryRankRow extends StatelessWidget {
  final int rank;
  final String name;
  final String count;

  const _CategoryRankRow({
    required this.rank,
    required this.name,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color:
                rank == 1 ? AppColors.goldStart : AppColors.creamCardBorder,
          ),
          child: Center(
            child: Text(
              '$rank',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: rank == 1
                    ? AppColors.goldButtonText
                    : AppColors.textPrimary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            name,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          count,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
