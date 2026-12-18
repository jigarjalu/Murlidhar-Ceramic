import 'package:flutter_test/flutter_test.dart';
import 'package:murlidhar_ceramic/core/router/app_router.dart';
import 'package:murlidhar_ceramic/data/models/user_model.dart';

void main() {
  group('adminRouteRedirect', () {
    test('redirects unauthenticated users from /admin/dashboard to /admin/login', () {
      expect(adminRouteRedirect(null, '/admin/dashboard'), '/admin/login');
      expect(adminRouteRedirect(null, '/admin/products'), '/admin/login');
      expect(adminRouteRedirect(null, '/admin/enquiries'), '/admin/login');
      expect(adminRouteRedirect(null, '/admin/reports'), '/admin/login');
    });

    test('redirects non-admin customers from /admin/* to /admin/login', () {
      const customer = UserModel(
        id: 'cust_1',
        name: 'Rahul Patel',
        email: 'rahul@example.com',
        phone: '',
        isGuest: false,
        isAdmin: false,
      );
      expect(adminRouteRedirect(customer, '/admin/dashboard'), '/admin/login');
      expect(adminRouteRedirect(customer, '/admin/products'), '/admin/login');
    });

    test('allows verified admin users to access /admin/* routes', () {
      const admin = UserModel(
        id: 'admin_1',
        name: 'Murlidhar Admin',
        email: 'owner@murlidhar.com',
        phone: '',
        isGuest: false,
        isAdmin: true,
      );
      expect(adminRouteRedirect(admin, '/admin/dashboard'), isNull);
      expect(adminRouteRedirect(admin, '/admin/products'), isNull);
      expect(adminRouteRedirect(admin, '/admin/enquiries'), isNull);
      expect(adminRouteRedirect(admin, '/admin/reports'), isNull);
    });

    test('redirects already-authenticated admin away from /admin/login', () {
      const admin = UserModel(
        id: 'admin_1',
        name: 'Murlidhar Admin',
        email: 'owner@murlidhar.com',
        phone: '',
        isGuest: false,
        isAdmin: true,
      );
      expect(adminRouteRedirect(admin, '/admin/login'), '/admin/dashboard');
    });

    test('does not block public customer routes', () {
      expect(adminRouteRedirect(null, '/home'), isNull);
      expect(adminRouteRedirect(null, '/login'), isNull);
      expect(adminRouteRedirect(null, '/admin/login'), isNull);
    });
  });
}
