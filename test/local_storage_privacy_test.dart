import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:murlidhar_ceramic/core/storage/local_session_storage.dart';

void main() {
  group('LocalSessionStorage', () {
    test('scrubLegacyAuthFlags removes legacy admin and auth flags', () async {
      SharedPreferences.setMockInitialValues({
        'mc_logged_in_is_admin': true,
        'mc_logged_in_user_id': 'admin_master',
        'mc_logged_in_user_name': 'Admin',
        'mc_selected_language': 'gu',
      });

      await LocalSessionStorage.scrubLegacyAuthFlags();
      final prefs = await SharedPreferences.getInstance();

      expect(prefs.containsKey('mc_logged_in_is_admin'), isFalse);
      expect(prefs.containsKey('mc_logged_in_user_id'), isFalse);
      expect(prefs.containsKey('mc_logged_in_user_name'), isFalse);
      expect(prefs.getString('mc_selected_language'), 'gu');
    });

    test('clearUserSessionCaches clears enquiry caches and preserves UX prefs',
        () async {
      SharedPreferences.setMockInitialValues({
        LocalSessionStorage.enquiryCartKey: '[{"productId":"p1"}]',
        LocalSessionStorage.mySentEnquiriesKey: '[{"id":"enq_1"}]',
        'mc_selected_language': 'en',
        'mc_selected_theme_mode': 'dark',
        'mc_onboarding_completed': true,
      });

      await LocalSessionStorage.clearUserSessionCaches();
      final prefs = await SharedPreferences.getInstance();

      expect(prefs.containsKey(LocalSessionStorage.enquiryCartKey), isFalse);
      expect(
        prefs.containsKey(LocalSessionStorage.mySentEnquiriesKey),
        isFalse,
      );
      expect(prefs.getString('mc_selected_language'), 'en');
      expect(prefs.getString('mc_selected_theme_mode'), 'dark');
      expect(prefs.getBool('mc_onboarding_completed'), isTrue);
    });
  });
}
