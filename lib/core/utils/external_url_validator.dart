/// Validates and sanitizes external URIs, phone numbers, and outbound
/// WhatsApp message content before invoking `url_launcher`.
class ExternalUrlValidator {
  ExternalUrlValidator._();

  static final RegExp _controlChars = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');

  /// Validates that an outbound URI uses an explicitly permitted scheme.
  static bool isAllowedExternalUri(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    switch (scheme) {
      case 'https':
        return uri.host.isNotEmpty;
      case 'whatsapp':
        return uri.host.toLowerCase() == 'send' &&
            sanitizeWhatsAppPhone(uri.queryParameters['phone'] ?? '') != null;
      case 'tel':
        return sanitizePhoneForDialer(uri.path) != null;
      default:
        return false;
    }
  }

  /// Extracts digits for WhatsApp `wa.me/<digits>` / `phone=` links.
  /// Returns `null` if the phone number does not have 10-15 digits.
  static String? sanitizeWhatsAppPhone(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 15) {
      return null;
    }
    return digits;
  }

  /// Normalizes a phone number for `tel:` links (optional leading `+` + 10-15 digits).
  static String? sanitizePhoneForDialer(String rawPhone) {
    final trimmed = rawPhone.trim();
    final hasPlus = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 15) {
      return null;
    }
    return hasPlus ? '+$digits' : digits;
  }

  /// Removes unsafe control characters and bounds outbound text length.
  static String sanitizeMessageText(String input, {int maxLength = 1000}) {
    final cleaned = input.replaceAll(_controlChars, '').trim();
    if (cleaned.length <= maxLength) {
      return cleaned;
    }
    return cleaned.substring(0, maxLength);
  }
}
