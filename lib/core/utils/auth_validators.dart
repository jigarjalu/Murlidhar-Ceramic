/// Pure validation helpers for customer and admin authentication forms.
class AuthValidators {
  AuthValidators._();

  static final RegExp _emailRegex =
      RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');

  static String? validateName(String value, {required bool isGu}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return isGu
          ? 'કૃપા કરીને તમારું પૂરું નામ દાખલ કરો'
          : 'Please enter your full name';
    }
    if (trimmed.length < 2) {
      return isGu
          ? 'નામ ઓછામાં ઓછું 2 અક્ષરનું હોવું જોઈએ'
          : 'Name must be at least 2 characters';
    }
    if (trimmed.length > 80) {
      return isGu
          ? 'નામ 80 અક્ષરથી વધુ ન હોવું જોઈએ'
          : 'Name must be 80 characters or fewer';
    }
    return null;
  }

  static String? validateEmail(String value, {required bool isGu}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return isGu
          ? 'કૃપા કરીને તમારું ઇમેઇલ દાખલ કરો'
          : 'Please enter your email address';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return isGu
          ? 'કૃપા કરીને માન્ય ઇમેઇલ સરનામું દાખલ કરો'
          : 'Please enter a valid email address';
    }
    return null;
  }

  static String? validatePassword(
    String value, {
    required bool isGu,
    bool isSignUp = false,
  }) {
    if (value.isEmpty) {
      return isGu
          ? 'કૃપા કરીને પાસવર્ડ દાખલ કરો'
          : 'Please enter your password';
    }
    if (isSignUp) {
      if (value.length < 8) {
        return isGu
            ? 'પાસવર્ડ ઓછામાં ઓછો 8 અક્ષરનો હોવો જોઈએ'
            : 'Password must be at least 8 characters';
      }
      final hasLetter = RegExp(r'[A-Za-z]').hasMatch(value);
      final hasDigit = RegExp(r'\d').hasMatch(value);
      if (!hasLetter || !hasDigit) {
        return isGu
            ? 'પાસવર્ડમાં ઓછામાં ઓછો 1 અક્ષર અને 1 અંક હોવો જોઈએ'
            : 'Password must include at least 1 letter and 1 number';
      }
    }
    return null;
  }

  /// Validates an optional mobile number. Empty input is allowed.
  static String? validateOptionalPhone(String value, {required bool isGu}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final digits = normalizePhone(trimmed);
    if (digits.length < 10 || digits.length > 13) {
      return isGu
          ? 'કૃપા કરીને માન્ય 10 અંકનો મોબાઇલ નંબર દાખલ કરો'
          : 'Please enter a valid 10-digit mobile number';
    }
    return null;
  }

  static String normalizePhone(String value) {
    return value.replaceAll(RegExp(r'\D'), '');
  }
}
