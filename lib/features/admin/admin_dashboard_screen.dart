import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/activity_model.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/enquiry_model.dart';
import '../../data/models/product_model.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/skeleton_loader.dart';
import '../common/providers/app_providers.dart';
import 'providers/admin_providers.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminDashboardStatsProvider);
    final productsAsync = ref.watch(adminProductsStreamProvider);
    final enquiriesAsync = ref.watch(adminEnquiriesStreamProvider);
    final activitiesAsync = ref.watch(adminRecentActivitiesProvider);

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Sync Dashboard Stats',
            onPressed: () async {
              try {
                await ref
                    .read(dashboardRepositoryProvider)
                    .refreshAggregates();
                ref.invalidate(adminDashboardStatsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Dashboard statistics synced.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to sync stats: $e')),
                  );
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.storefront_outlined),
            onPressed: () => context.go('/home'),
            tooltip: 'View Customer Catalog',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await ref.read(authStateProvider.notifier).logout();
              if (context.mounted) {
                context.go('/login');
              }
            },
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        selectedItemColor: AppColors.goldDark,
        unselectedItemColor: AppColors.textSecondary,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          switch (index) {
            case 0:
              break;
            case 1:
              context.push('/admin/products');
              break;
            case 2:
              context.push('/admin/enquiries');
              break;
            case 3:
              context.push('/admin/reports');
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            activeIcon: Icon(Icons.inventory_2_rounded),
            label: 'Products',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.mail_outline_rounded),
            activeIcon: Icon(Icons.mark_email_read_rounded),
            label: 'Enquiries',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_rounded),
            activeIcon: Icon(Icons.analytics_rounded),
            label: 'Reports',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.goldStart,
        onRefresh: () async {
          ref.invalidate(adminDashboardStatsProvider);
          ref.invalidate(adminRecentActivitiesProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Store Overview',
                    style: AppTypography.heading(fontSize: 20),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.goldStart.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.goldStart.withOpacity(0.4),
                      ),
                    ),
                    child: const Text(
                      AppConfig.isMockMode ? 'MOCK MODE' : 'FIRESTORE LIVE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Dynamic Metrics Grid (live counts from Firestore products & enquiries)
              _buildLiveStatsSection(
                ref: ref,
                productsAsync: productsAsync,
                enquiriesAsync: enquiriesAsync,
                statsAsync: statsAsync,
              ),

              const SizedBox(height: 24),

              // Dynamic Enquiry Trend Line Chart
              Text(
                'Enquiry Trend (Last 6 Months)',
                style: AppTypography.dynamicBody(
                  'Enquiry Trend',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _buildLiveTrendSection(
                enquiriesAsync: enquiriesAsync,
                statsAsync: statsAsync,
              ),

              const SizedBox(height: 24),

              // Recent Activities Feed
              Text(
                'Recent Activities',
                style: AppTypography.dynamicBody(
                  'Recent Activities',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              activitiesAsync.when(
                data: (activities) => _buildActivitiesCard(activities),
                loading: () => const SkeletonLoader(
                  width: double.infinity,
                  height: 140,
                  borderRadius: 18,
                ),
                error: (err, _) => _ErrorBanner(
                  message: 'Unable to load recent activities.',
                  onRetry: () => ref.invalidate(adminRecentActivitiesProvider),
                ),
              ),

              const SizedBox(height: 24),

              // Management Shortcuts
              Text(
                'Management Shortcuts',
                style: AppTypography.dynamicBody(
                  'Shortcuts',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              GlassCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.add_circle_outline_rounded,
                        color: AppColors.goldDark,
                      ),
                      title: const Text('Manage Products / Add New Tile'),
                      subtitle: const Text('Add, edit, remove & toggle prices'),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded,
                          size: 14),
                      onTap: () => context.push('/admin/products'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.category_outlined,
                        color: AppColors.goldDark,
                      ),
                      title: const Text('Manage Categories'),
                      subtitle: const Text(
                          'Add, edit & remove bilingual tile categories'),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded,
                          size: 14),
                      onTap: () => context.push('/admin/categories'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.mark_chat_unread_outlined,
                        color: AppColors.goldDark,
                      ),
                      title: const Text('Customer WhatsApp Enquiries'),
                      subtitle: const Text(
                          'Review Pending, Contacted & Closed status'),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded,
                          size: 14),
                      onTap: () => context.push('/admin/enquiries'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.analytics_outlined,
                        color: AppColors.goldDark,
                      ),
                      title: const Text('Enquiry Reports & Top Tiles'),
                      subtitle: const Text(
                          'Monthly volume bar chart & top categories'),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded,
                          size: 14),
                      onTap: () => context.push('/admin/reports'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveStatsSection({
    required WidgetRef ref,
    required AsyncValue<List<ProductModel>> productsAsync,
    required AsyncValue<List<EnquiryModel>> enquiriesAsync,
    required AsyncValue<DashboardStatsModel> statsAsync,
  }) {
    final isAdmin = ref.watch(authStateProvider)?.isAdmin == true;
    if (isAdmin &&
        productsAsync.isLoading &&
        enquiriesAsync.isLoading &&
        statsAsync.isLoading) {
      return _buildStatsSkeleton();
    }
    if (!isAdmin && statsAsync.isLoading) {
      return _buildStatsSkeleton();
    }

    final liveProducts = isAdmin ? productsAsync.valueOrNull : null;
    final liveEnquiries = isAdmin ? enquiriesAsync.valueOrNull : null;
    final fallbackStats = statsAsync.valueOrNull ?? const DashboardStatsModel();

    final totalProducts = liveProducts?.length ?? fallbackStats.totalProducts;
    final totalEnquiries = liveEnquiries?.length ?? fallbackStats.totalEnquiries;
    final pendingEnquiries = liveEnquiries != null
        ? liveEnquiries.where((e) => e.status == EnquiryStatus.pending).length
        : fallbackStats.pendingEnquiries;

    final enquiryUsers = liveEnquiries != null
        ? liveEnquiries
            .map((e) => e.customerId.isNotEmpty
                ? e.customerId
                : (e.customerPhone.isNotEmpty
                    ? e.customerPhone
                    : e.customerName))
            .where((id) => id.trim().isNotEmpty)
            .toSet()
            .length
        : fallbackStats.totalEnquiries;

    return _buildStatsGrid(
      totalProducts: totalProducts,
      totalEnquiries: totalEnquiries,
      pendingEnquiries: pendingEnquiries,
      enquiryUsers: enquiryUsers,
    );
  }

  Widget _buildLiveTrendSection({
    required AsyncValue<List<EnquiryModel>> enquiriesAsync,
    required AsyncValue<DashboardStatsModel> statsAsync,
  }) {
    final liveEnquiries = enquiriesAsync.valueOrNull;
    if (liveEnquiries != null) {
      final now = DateTime.now();
      final months = <MonthlyEnquiryStat>[];
      for (int i = 5; i >= 0; i--) {
        final target = DateTime(now.year, now.month - i, 1);
        final count = liveEnquiries
            .where((e) =>
                e.createdAt.year == target.year &&
                e.createdAt.month == target.month)
            .length;
        months.add(
          MonthlyEnquiryStat(
            monthKey: DateFormat('yyyy-MM').format(target),
            label: DateFormat('MMM').format(target),
            count: count,
          ),
        );
      }
      return _buildTrendChart(months);
    }

    return statsAsync.when(
      data: (stats) => _buildTrendChart(stats.monthlyEnquiries),
      loading: () => const SkeletonLoader(
        width: double.infinity,
        height: 200,
        borderRadius: 18,
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildStatsGrid({
    required int totalProducts,
    required int totalEnquiries,
    required int pendingEnquiries,
    required int enquiryUsers,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.inventory_2_rounded,
                label: 'Total Products',
                value: '$totalProducts',
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _StatCard(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Total Enquiries',
                value: '$totalEnquiries',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.pending_actions_rounded,
                label: 'Pending Enquiries',
                value: '$pendingEnquiries',
                accentColor: AppColors.statusPending,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _StatCard(
                icon: Icons.people_outline_rounded,
                label: 'Enquiry Users',
                value: '$enquiryUsers',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsSkeleton() {
    return const Column(
      children: [
        Row(
          children: [
            Expanded(
              child: SkeletonLoader(
                width: double.infinity,
                height: 105,
                borderRadius: 18,
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: SkeletonLoader(
                width: double.infinity,
                height: 105,
                borderRadius: 18,
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SkeletonLoader(
                width: double.infinity,
                height: 105,
                borderRadius: 18,
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: SkeletonLoader(
                width: double.infinity,
                height: 105,
                borderRadius: 18,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTrendChart(List<MonthlyEnquiryStat> monthly) {
    if (monthly.isEmpty) {
      return const GlassCard(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'No enquiry trend data available yet.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
      );
    }

    final spots = <FlSpot>[
      for (int i = 0; i < monthly.length; i++)
        FlSpot(i.toDouble(), monthly[i].count.toDouble()),
    ];

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(14, 20, 16, 12),
      child: SizedBox(
        height: 170,
        child: LineChart(
          LineChartData(
            minY: 0,
            gridData: const FlGridData(show: false),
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
                  interval: 1,
                  getTitlesWidget: (val, _) {
                    final idx = val.toInt();
                    if (idx >= 0 && idx < monthly.length) {
                      return Text(
                        monthly[idx].label,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      );
                    }
                    return const SizedBox();
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                preventCurveOverShooting: true,
                color: AppColors.goldStart,
                barWidth: 3,
                dotData: const FlDotData(show: true),
                belowBarData: BarAreaData(
                  show: true,
                  color: AppColors.goldStart.withOpacity(0.18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActivitiesCard(List<ActivityModel> activities) {
    if (activities.isEmpty) {
      return const GlassCard(
        padding: EdgeInsets.all(20),
        child: Center(
          child: Text(
            'No recent activities recorded yet.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
      );
    }

    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (int i = 0; i < activities.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            ListTile(
              dense: true,
              leading: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.goldStart.withOpacity(0.18),
                child: Icon(
                  _activityIcon(activities[i].type),
                  size: 16,
                  color: AppColors.goldDark,
                ),
              ),
              title: Text(
                activities[i].title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: activities[i].description.isNotEmpty
                  ? Text(
                      activities[i].description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    )
                  : null,
              trailing: Text(
                DateFormat('dd MMM').format(activities[i].createdAt),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _activityIcon(ActivityType type) {
    switch (type) {
      case ActivityType.productAdded:
        return Icons.add_box_outlined;
      case ActivityType.productUpdated:
        return Icons.edit_outlined;
      case ActivityType.productDeleted:
        return Icons.delete_outline;
      case ActivityType.enquiryCreated:
        return Icons.mark_chat_unread_outlined;
      case ActivityType.enquiryStatusChanged:
        return Icons.sync_alt_rounded;
      case ActivityType.userRegistered:
        return Icons.person_add_outlined;
      case ActivityType.system:
        return Icons.info_outline;
    }
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? accentColor;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: accentColor ?? AppColors.goldDark,
            size: 26,
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.heading(fontSize: 22),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorBanner({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.errorRed),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12, color: AppColors.errorRed),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
