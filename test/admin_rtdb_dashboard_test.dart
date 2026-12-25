import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:murlidhar_ceramic/core/firebase/firebase_service.dart';
import 'package:murlidhar_ceramic/data/models/activity_model.dart';
import 'package:murlidhar_ceramic/data/models/dashboard_model.dart';
import 'package:murlidhar_ceramic/data/models/enquiry_model.dart';
import 'package:murlidhar_ceramic/data/models/product_model.dart';
import 'package:murlidhar_ceramic/data/models/user_model.dart';
import 'package:murlidhar_ceramic/data/repositories/auth_repository.dart';
import 'package:murlidhar_ceramic/data/repositories/mock_catalog_repository.dart';
import 'package:murlidhar_ceramic/data/repositories/mock_dashboard_repository.dart';
import 'package:murlidhar_ceramic/data/repositories/mock_enquiry_repository.dart';
import 'package:murlidhar_ceramic/data/repositories/mock_user_repository.dart';
import 'package:murlidhar_ceramic/features/admin/admin_dashboard_screen.dart';
import 'package:murlidhar_ceramic/features/admin/admin_enquiries_screen.dart';
import 'package:murlidhar_ceramic/features/admin/admin_products_screen.dart';
import 'package:murlidhar_ceramic/features/admin/admin_reports_screen.dart';
import 'package:murlidhar_ceramic/features/admin/providers/admin_providers.dart';
import 'package:murlidhar_ceramic/features/common/providers/app_providers.dart';

void main() {
  group('FirebaseService & RTDB Model Parsing', () {
    test('FirebaseService.normalizeMap converts nested Map<Object?, Object?>', () {
      final raw = <Object?, Object?>{
        'totalProducts': 12,
        'nested': <Object?, Object?>{'key': 'value'},
        'items': [
          <Object?, Object?>{'id': '1'}
        ],
      };

      final normalized = FirebaseService.normalizeMap(raw);
      expect(normalized['totalProducts'], 12);
      expect(normalized['nested'], isA<Map<String, dynamic>>());
      expect((normalized['nested'] as Map<String, dynamic>)['key'], 'value');
      expect((normalized['items'] as List).first, isA<Map<String, dynamic>>());
    });

    test('FirebaseService.parseTimestamp handles millis, ISO string, DateTime', () {
      const millis = 1760000000000;
      expect(
        FirebaseService.parseTimestamp(millis).millisecondsSinceEpoch,
        millis,
      );
      expect(
        FirebaseService.parseTimestamp('$millis').millisecondsSinceEpoch,
        millis,
      );
      final dt = DateTime.utc(2026, 10, 1);
      expect(FirebaseService.parseTimestamp(dt), dt);
    });

    test('DashboardStatsModel.fromMap handles empty and string-typed values', () {
      final empty = DashboardStatsModel.fromMap({});
      expect(empty.isEmpty, isTrue);
      expect(empty.totalProducts, 0);
      expect(empty.monthlyEnquiries, isEmpty);

      final parsed = DashboardStatsModel.fromMap({
        'totalProducts': '18',
        'totalEnquiries': 7,
        'pendingEnquiries': 3,
        'contactedEnquiries': 2,
        'closedEnquiries': 2,
        'totalUsers': 10,
        'activeUsers': 8,
        'monthlyEnquiries': {
          '2026-11': {'label': 'Nov', 'count': 5},
          '2026-10': {'label': 'Oct', 'count': 2},
        },
        'categoryEnquiries': {
          'cat_a': {'nameEnglish': 'Parking', 'nameGujarati': 'પાર્કિંગ', 'count': 2},
          'cat_b': {'nameEnglish': 'Vitrified', 'nameGujarati': 'વિટ્રીફાઈડ', 'count': 5},
        },
      });

      expect(parsed.totalProducts, 18);
      expect(parsed.totalEnquiries, 7);
      expect(parsed.monthlyEnquiries.map((m) => m.label).toList(), ['Oct', 'Nov']);
      expect(parsed.categoryEnquiries.first.nameEnglish, 'Vitrified');
    });

    test('ActivityModel.fromMap handles unknown type and numeric timestamp', () {
      final activity = ActivityModel.fromMap({
        'type': 'unknownFutureType',
        'title': 'System Event',
        'createdAt': 1760000000000,
      }, 'act_1');

      expect(activity.id, 'act_1');
      expect(activity.type, ActivityType.system);
      expect(activity.createdAt.millisecondsSinceEpoch, 1760000000000);
    });

    test('EnquiryModel.fromMap parses RTDB numeric createdAt', () {
      final enquiry = EnquiryModel.fromMap({
        'customerId': 'u_1',
        'customerName': 'Test User',
        'customerPhone': '9999999999',
        'status': 'contacted',
        'createdAt': 1760000000000,
        'items': <Object>[],
      }, 'enq_1');

      expect(enquiry.status, EnquiryStatus.contacted);
      expect(enquiry.createdAt.millisecondsSinceEpoch, 1760000000000);
    });

    test('UserModel.fromMap parses status and numeric createdAt', () {
      final user = UserModel.fromMap({
        'name': 'Admin User',
        'email': 'admin@example.com',
        'phone': '1234567890',
        'status': 'inactive',
        'createdAt': 1760000000000,
      }, 'u_1');

      expect(user.isActive, isFalse);
      expect(user.createdAt?.millisecondsSinceEpoch, 1760000000000);
    });
  });

  group('Admin Repository Streams & Mutations', () {
    test('MockDashboardRepository computes real enquiry and product stats', () async {
      final enqRepo = MockEnquiryRepository();
      final dashRepo = MockDashboardRepository(enquiryRepository: enqRepo);

      final stats = await dashRepo.getDashboardStats();
      final allEnquiries = await enqRepo.getAllEnquiriesForAdmin();

      expect(stats.totalEnquiries, allEnquiries.length);
      expect(
        stats.pendingEnquiries + stats.contactedEnquiries + stats.closedEnquiries,
        allEnquiries.length,
      );
      expect(stats.monthlyEnquiries.length, 6);
    });

    test('MockUserRepository searches, filters, and updates status', () async {
      final userRepo = MockUserRepository();
      final activeOnly = await userRepo.searchUsers('', statusFilter: 'active');
      expect(activeOnly.every((u) => u.isActive), isTrue);

      await userRepo.updateUserStatus('user_001', 'inactive');
      final updated = await userRepo.searchUsers('Rahul');
      expect(updated.first.isActive, isFalse);
    });

    test('MockCatalogRepository.watchProducts emits on add and delete', () async {
      final catalogRepo = MockCatalogRepository();
      final emissions = <int>[];
      final sub = catalogRepo.watchProducts().listen((list) {
        emissions.add(list.length);
      });

      await Future<void>.delayed(const Duration(milliseconds: 350));
      final initialCount = emissions.last;

      const testProduct = ProductModel(
        id: 'prod_test_1',
        categoryId: 'cat_vitrified',
        nameGujarati: 'ટેસ્ટ ટાઈલ',
        nameEnglish: 'Test Tile',
        sizes: ['600x600'],
        finishes: ['Glossy'],
        colors: ['White'],
        images: ['https://example.com/tile.jpg'],
        descriptionGujarati: 'Test',
        descriptionEnglish: 'Test',
      );
      await catalogRepo.addProduct(testProduct);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(emissions.last, initialCount + 1);

      await catalogRepo.deleteProduct('prod_test_1');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(emissions.last, initialCount);

      await sub.cancel();
    });

    test('MockEnquiryRepository.watchAllEnquiriesForAdmin emits on status update', () async {
      final enqRepo = MockEnquiryRepository();
      final emissions = <List<EnquiryModel>>[];
      final sub = enqRepo.watchAllEnquiriesForAdmin().listen(emissions.add);

      await Future<void>.delayed(const Duration(milliseconds: 50));
      final first = emissions.last.first;
      await enqRepo.updateEnquiryStatus(first.id, EnquiryStatus.closed);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        emissions.last.firstWhere((e) => e.id == first.id).status,
        EnquiryStatus.closed,
      );
      await sub.cancel();
    });
  });

  group('Admin UI Widget Tests', () {
    testWidgets('AdminDashboardScreen displays dynamic stats and activities', (tester) async {
      const stats = DashboardStatsModel(
        totalProducts: 24,
        totalEnquiries: 11,
        pendingEnquiries: 4,
        contactedEnquiries: 5,
        closedEnquiries: 2,
        totalUsers: 15,
        activeUsers: 12,
        monthlyEnquiries: [
          MonthlyEnquiryStat(monthKey: '2026-11', label: 'Nov', count: 4),
          MonthlyEnquiryStat(monthKey: '2026-12', label: 'Dec', count: 7),
        ],
      );

      final activities = [
        ActivityModel(
          id: 'a1',
          type: ActivityType.productAdded,
          title: 'Product Added',
          description: 'Royal Ivory Vitrified',
          createdAt: DateTime(2026, 12, 20),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminDashboardStatsProvider.overrideWith((_) => Stream.value(stats)),
            adminRecentActivitiesProvider
                .overrideWith((_) => Stream.value(activities)),
          ],
          child: const MaterialApp(home: AdminDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('24'), findsOneWidget);
      expect(find.text('11'), findsNWidgets(2));
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Enquiry Users'), findsOneWidget);
      expect(find.text('12 / 15'), findsNothing);
      expect(find.text('Product Added'), findsOneWidget);
      expect(find.text('Royal Ivory Vitrified'), findsOneWidget);
    });

    testWidgets('AdminReportsScreen displays empty state cleanly', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminDashboardStatsProvider.overrideWith(
              (_) => Stream.value(const DashboardStatsModel()),
            ),
          ],
          child: const MaterialApp(home: AdminReportsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No monthly enquiry data recorded yet.'), findsOneWidget);
      expect(find.text('No category enquiry data available yet.'), findsOneWidget);
    });

    testWidgets('AdminProductsScreen renders empty state when no products exist', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminProductsStreamProvider.overrideWith((_) => Stream.value([])),
          ],
          child: const MaterialApp(home: AdminProductsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No products added yet.'), findsOneWidget);
    });

    testWidgets('AdminEnquiriesScreen denies non-admin user', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => _FakeAuthNotifier(
                const UserModel(
                  id: 'cust_1',
                  name: 'Customer',
                  phone: '9999999999',
                  isAdmin: false,
                ),
                ref,
              ),
            ),
          ],
          child: const MaterialApp(home: AdminEnquiriesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Administrator authorization required.'), findsOneWidget);
    });
  });
}

class _FakeAuthNotifier extends AuthStateNotifier {
  _FakeAuthNotifier(UserModel? initial, Ref ref)
      : super(_NoopAuthRepo(initial), ref) {
    state = initial;
  }
}

class _NoopAuthRepo extends Fake implements AuthRepository {
  final UserModel? _user;
  _NoopAuthRepo(this._user);

  @override
  Stream<UserModel?> authStateChanges() => Stream.value(_user);

  @override
  Future<UserModel?> getCurrentUser() async => _user;
}
