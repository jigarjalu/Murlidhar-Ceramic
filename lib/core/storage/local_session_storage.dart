import 'package:shared_preferences/shared_preferences.dart';

/// Manages cleanup of sensitive/session-scoped SharedPreferences keys.
///
/// Non-sensitive UX preferences (language, theme, onboarding) are intentionally
/// preserved across logouts and account switches.
class LocalSessionStorage {
  LocalSessionStorage._();

  static const String enquiryCartKey = 'mc_enquiry_cart_items';
  static const String mySentEnquiriesKey = 'mc_my_sent_enquiries';

  static const List<String> _legacyAuthKeys = [
    'mc_logged_in_is_admin',
    'mc_logged_in_user_id',
    'mc_logged_in_user_name',
    'mc_logged_in_user_email',
    'mc_logged_in_user_phone',
    'mc_logged_in_is_guest',
  ];

  /// Removes legacy client-side auth/admin flags so upgraded devices cannot
  /// retain stale authorization state.
  static Future<void> scrubLegacyAuthFlags() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _legacyAuthKeys) {
      await prefs.remove(key);
    }
  }

  /// Clears user-scoped local caches on logout or account switch while
  /// preserving language, theme, and onboarding preferences.
  static Future<void> clearUserSessionCaches() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(enquiryCartKey);
    await prefs.remove(mySentEnquiriesKey);
  }
}
