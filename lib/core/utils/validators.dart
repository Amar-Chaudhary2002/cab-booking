/// Pure input rules for instant form feedback. The server stays the
/// authority: its errors are shown under the same fields. Each returns a
/// user-facing message, or null when valid.
abstract final class Validators {
  static final RegExp _digits = RegExp(r'^\d+$');
  static final RegExp _email = RegExp(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$",
  );
  static final RegExp _name = RegExp(r"^[\p{L}][\p{L} .'-]*$", unicode: true);

  /// [expectedLength] is the national number length (10 for India).
  static String? phoneNumber(String? value, {int expectedLength = 10}) {
    final phone = (value ?? '').trim();
    if (phone.isEmpty) return 'Enter your mobile number';
    if (!_digits.hasMatch(phone)) return 'Use digits only';
    if (phone.length != expectedLength) {
      return 'Mobile number must be $expectedLength digits';
    }
    if (RegExp(r'^0+$').hasMatch(phone)) return 'Enter a valid mobile number';
    return null;
  }

  static String? fullName(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) return 'Enter your name';
    if (name.length < 2) return 'Name is too short';
    if (name.length > 60) return 'Name is too long';
    if (!_name.hasMatch(name)) return 'Use letters only';
    return null;
  }

  static String? email(String? value, {bool required = true}) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return required ? 'Enter your email address' : null;
    if (email.length > 254 || !_email.hasMatch(email)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static const int minPasswordLength = 8;

  static String? password(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Enter your password';
    if (password.length < minPasswordLength) {
      return 'Use at least $minPasswordLength characters';
    }
    return null;
  }

  /// Login accepts either an email address or a mobile number.
  static String? emailOrPhone(String? value) {
    final input = (value ?? '').trim();
    if (input.isEmpty) return 'Enter your email or mobile number';
    return input.contains('@') ? email(input) : phoneNumber(input);
  }

  /// Driving licence / registration style codes: 3+ letters, digits,
  /// spaces or dashes.
  static String? licenseNumber(String? value) =>
      _code(value, 'Enter your licence number');

  static String? registrationNumber(String? value) =>
      _code(value, 'Enter the registration number');

  static String? _code(String? value, String emptyMessage) {
    final code = (value ?? '').trim();
    if (code.isEmpty) return emptyMessage;
    if (code.length < 3) return 'Too short';
    if (!RegExp(r'^[A-Za-z0-9 -]+$').hasMatch(code)) {
      return 'Use letters, digits, spaces or dashes';
    }
    return null;
  }

  /// Required free text (vehicle make, model, colour).
  static String? requiredText(String? value, String label) =>
      (value ?? '').trim().isEmpty ? 'Enter the $label' : null;
}
