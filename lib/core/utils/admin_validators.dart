/// Validates administrator product form inputs before client submission
/// and Firestore persistence.
class AdminProductValidator {
  AdminProductValidator._();

  static String? validateName(String value, {required String fieldLabel}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return '$fieldLabel is required.';
    }
    if (trimmed.length > 120) {
      return '$fieldLabel must be 120 characters or fewer.';
    }
    return null;
  }

  static String? validateHttpsImageUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return 'Image URL is required.';
    }
    if (trimmed.length > 500) {
      return 'Image URL must be 500 characters or fewer.';
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme.toLowerCase() != 'https' || uri.host.isEmpty) {
      return 'Image URL must be a valid https:// URL.';
    }
    return null;
  }

  static String? validateOptionalPrice(
    String value, {
    required bool showPrice,
  }) {
    if (!showPrice) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return 'Enter a price per sq ft or disable Show Price.';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed.isNaN || parsed.isInfinite || parsed < 0) {
      return 'Price must be a valid non-negative number.';
    }
    return null;
  }
}
