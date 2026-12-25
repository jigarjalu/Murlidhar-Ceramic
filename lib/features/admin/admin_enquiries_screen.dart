import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/external_url_validator.dart';
import '../../data/models/enquiry_model.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/status_chip.dart';
import '../common/providers/app_providers.dart';
import 'providers/admin_providers.dart';

class AdminEnquiriesScreen extends ConsumerStatefulWidget {
  const AdminEnquiriesScreen({super.key});

  @override
  ConsumerState<AdminEnquiriesScreen> createState() =>
      _AdminEnquiriesScreenState();
}

class _AdminEnquiriesScreenState extends ConsumerState<AdminEnquiriesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _searchQuery = '';
  bool _newestFirst = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() => _searchQuery = value.trim().toLowerCase());
      }
    });
  }

  void _callCustomer(String phone) async {
    final clean = ExternalUrlValidator.sanitizePhoneForDialer(phone);
    if (clean == null) return;
    final uri = Uri.parse('tel:$clean');
    if (ExternalUrlValidator.isAllowedExternalUri(uri) &&
        await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _whatsappCustomer(String phone, String customerName) async {
    final clean = ExternalUrlValidator.sanitizeWhatsAppPhone(phone);
    if (clean == null) return;
    final safeName = ExternalUrlValidator.sanitizeMessageText(
      customerName,
      maxLength: 80,
    );
    final message = Uri.encodeComponent(
      'Hello $safeName, thank you for your enquiry with Murlidhar Ceramic. How can we help you?',
    );
    final uri = Uri.parse('https://wa.me/$clean?text=$message');
    if (ExternalUrlValidator.isAllowedExternalUri(uri) &&
        await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _confirmDeleteEnquiry(EnquiryModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.creamCard,
        title: const Text('Delete Enquiry'),
        content: Text(
          'Are you sure you want to delete the enquiry from "${item.customerName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.errorRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(adminEnquiryRepositoryProvider).deleteEnquiry(item.id);
      ref.invalidate(adminDashboardStatsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enquiry deleted.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete enquiry: $e')),
        );
      }
    }
  }

  Future<void> _changeStatus(
    EnquiryModel item,
    EnquiryStatus newStatus,
  ) async {
    try {
      await ref
          .read(adminEnquiryRepositoryProvider)
          .updateEnquiryStatus(item.id, newStatus);
      ref.invalidate(adminDashboardStatsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status updated to ${newStatus.name.toUpperCase()}'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
          ),
        );
      }
    }
  }

  List<EnquiryModel> _filterAndSort(List<EnquiryModel> source) {
    final filtered = source.where((e) {
      if (_searchQuery.isEmpty) return true;
      return e.customerName.toLowerCase().contains(_searchQuery) ||
          e.customerPhone.toLowerCase().contains(_searchQuery) ||
          e.generalMessage.toLowerCase().contains(_searchQuery) ||
          e.items.any(
            (it) =>
                it.productNameEnglish.toLowerCase().contains(_searchQuery) ||
                it.productNameGujarati.toLowerCase().contains(_searchQuery),
          );
    }).toList();

    filtered.sort(
      (a, b) => _newestFirst
          ? b.createdAt.compareTo(a.createdAt)
          : a.createdAt.compareTo(b.createdAt),
    );
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authStateProvider);
    if (currentUser == null || !currentUser.isAdmin) {
      return const Scaffold(
        body: Center(
          child: Text('Administrator authorization required.'),
        ),
      );
    }

    final enquiriesAsync = ref.watch(adminEnquiriesStreamProvider);
    final allEnquiries = enquiriesAsync.valueOrNull ?? const <EnquiryModel>[];
    final enquiries = _filterAndSort(allEnquiries);

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        title: const Text('Enquiry Management'),
        actions: [
          IconButton(
            tooltip: _newestFirst ? 'Sort: Newest First' : 'Sort: Oldest First',
            icon: Icon(
              _newestFirst ? Icons.arrow_downward : Icons.arrow_upward,
            ),
            onPressed: () => setState(() => _newestFirst = !_newestFirst),
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(adminEnquiriesStreamProvider),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.goldDark,
          indicatorColor: AppColors.goldStart,
          isScrollable: true,
          tabs: [
            Tab(text: 'All (${enquiries.length})'),
            Tab(
              text:
                  'Pending (${enquiries.where((e) => e.status == EnquiryStatus.pending).length})',
            ),
            Tab(
              text:
                  'Contacted (${enquiries.where((e) => e.status == EnquiryStatus.contacted).length})',
            ),
            Tab(
              text:
                  'Closed (${enquiries.where((e) => e.status == EnquiryStatus.closed).length})',
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search by customer, phone, or tile...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.creamCard,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: AppColors.creamCardBorder),
                ),
              ),
            ),
          ),
          Expanded(
            child: enquiriesAsync.when(
              loading: () => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: 4,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, __) => const SkeletonLoader(
                  width: double.infinity,
                  height: 130,
                  borderRadius: 16,
                ),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.errorRed,
                        size: 40,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Unable to load enquiries: $err',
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
              data: (_) => TabBarView(
                controller: _tabController,
                children: [
                  _buildList(enquiries),
                  _buildList(
                    enquiries
                        .where((e) => e.status == EnquiryStatus.pending)
                        .toList(),
                  ),
                  _buildList(
                    enquiries
                        .where((e) => e.status == EnquiryStatus.contacted)
                        .toList(),
                  ),
                  _buildList(
                    enquiries
                        .where((e) => e.status == EnquiryStatus.closed)
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<EnquiryModel> list) {
    if (list.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.mail_outline_rounded,
              size: 44,
              color: AppColors.textSecondary,
            ),
            SizedBox(height: 10),
            Text(
              'No enquiries in this section.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = list[index];
        final dateStr =
            DateFormat('dd MMM yyyy, hh:mm a').format(item.createdAt);

        return GlassCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.goldStart,
                        child: Icon(
                          Icons.person,
                          size: 20,
                          color: AppColors.goldButtonText,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.customerName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            item.customerPhone,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  StatusChip(status: item.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                dateStr,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const Divider(height: 16),
              if (item.isGeneralInquiry)
                Text(
                  item.generalMessage,
                  style: const TextStyle(fontSize: 13),
                )
              else
                ...item.items.map(
                  (it) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• ${it.productNameEnglish} (${it.selectedSize}, ${it.selectedFinish})',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  PopupMenuButton<EnquiryStatus>(
                    onSelected: (st) => _changeStatus(item, st),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: EnquiryStatus.pending,
                        child: Text('Mark as Pending'),
                      ),
                      PopupMenuItem(
                        value: EnquiryStatus.contacted,
                        child: Text('Mark as Contacted'),
                      ),
                      PopupMenuItem(
                        value: EnquiryStatus.closed,
                        child: Text('Mark as Closed'),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.creamBackground,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.creamCardBorder),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_note, size: 16),
                          SizedBox(width: 4),
                          Text('Update Status', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Call Customer',
                        icon: const Icon(
                          Icons.phone,
                          size: 20,
                          color: AppColors.goldDark,
                        ),
                        onPressed: () => _callCustomer(item.customerPhone),
                      ),
                      IconButton(
                        tooltip: 'WhatsApp Customer',
                        icon: const Icon(
                          Icons.chat,
                          size: 20,
                          color: AppColors.statusContacted,
                        ),
                        onPressed: () => _whatsappCustomer(
                          item.customerPhone,
                          item.customerName,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete Enquiry',
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: AppColors.errorRed,
                        ),
                        onPressed: () => _confirmDeleteEnquiry(item),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
