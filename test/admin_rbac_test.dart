import 'package:flutter_test/flutter_test.dart';
import 'package:murlidhar_ceramic/core/router/app_router.dart';
import 'package:murlidhar_ceramic/data/models/user_model.dart';

void main() {
  group('adminRouteRedirect', () {
    test('redirects unauthenticated users from /admin/* to unified /login', () {
      expect(adminRouteRedirect(null, '/admin/dashboard'), '/login');
      expect(adminRouteRedirect(null, '/admin/products'), '/login');
      expect(adminRouteRedirect(null, '/admin/categories'), '/login');
      expect(adminRouteRedirect(null, '/admin/enquiries'), '/login');
      expect(adminRouteRedirect(null, '/admin/reports'), '/login');
      expect(adminRouteRedirect(null, '/admin/login'), '/login');
    });

    test('redirects non-admin customers from /admin/* to unified /login', () {
      const customer = UserModel(
        id: 'cust_1',
        name: 'Rahul Patel',
        email: 'rahul@example.com',
        phone: '',
        isGuest: false,
        isAdmin: false,
      );
      expect(adminRouteRedirect(customer, '/admin/dashboard'), '/login');
      expect(adminRouteRedirect(customer, '/admin/products'), '/login');
      expect(adminRouteRedirect(customer, '/admin/login'), '/login');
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

    test('redirects already-authenticated admin away from /login and /admin/login', () {
      const admin = UserModel(
        id: 'admin_1',
        name: 'Murlidhar Admin',
        email: 'owner@murlidhar.com',
        phone: '',
        isGuest: false,
        isAdmin: true,
      );
      expect(adminRouteRedirect(admin, '/admin/login'), '/admin/dashboard');
      expect(adminRouteRedirect(admin, '/login'), '/admin/dashboard');
    });

    test('does not block public customer routes', () {
      expect(adminRouteRedirect(null, '/home'), isNull);
      expect(adminRouteRedirect(null, '/login'), isNull);
    });
  });
}
