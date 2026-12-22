class AppValidators {
  const AppValidators._();

  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _indianPhoneRegex = RegExp(r'^[6-9]\d{9}$');
  static final RegExp _e164PhoneRegex = RegExp(r'^\+[1-9]\d{7,14}$');

  static String? name(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.length < 2) return 'Enter at least 2 characters.';
    if (trimmed.length > 120) return 'Name is too long.';
    return null;
  }

  static String? email(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Email address is required.';
    if (!_emailRegex.hasMatch(trimmed)) return 'Enter a valid email address.';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required.';
    if (value.length < 8) return 'Use at least 8 characters.';
    return null;
  }

  static String? indianMobile(String? value, {bool required = true}) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty && !required) return null;
    if (!_indianPhoneRegex.hasMatch(digits)) {
      return 'Enter a valid 10-digit Indian mobile number.';
    }
    return null;
  }

  static String normalizePhoneE164(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s()-]'), '');
    if (_e164PhoneRegex.hasMatch(cleaned)) return cleaned;
    final digits = cleaned.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) return '+91$digits';
    return cleaned;
  }

  static String? positiveAmount(String? value, {double? max}) {
    final parsed = double.tryParse((value ?? '').replaceAll(',', '').trim());
    if (parsed == null || parsed <= 0) return 'Enter a valid positive amount.';
    if (max != null && parsed > max) {
      return 'Amount exceeds maximum limit (${max.toStringAsFixed(0)}).';
    }
    return null;
  }

  static String? age(String? value) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null) return 'Enter your age.';
    if (parsed < 18 || parsed > 85) {
      return 'Age must be between 18 and 85 years.';
    }
    return null;
  }
}
