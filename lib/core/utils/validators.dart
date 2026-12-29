class Validators {
  Validators._();

  static final RegExp _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email is required';
    if (!_emailRe.hasMatch(v)) return 'Invalid email format';
    return null;
  }

  static String? password(String? value, {int minLength = 8}) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < minLength) return 'Minimum $minLength characters';
    return null;
  }

  static String? requiredText(String? value, {String label = 'Field', int minLength = 1}) {
    final v = value?.trim() ?? '';
    if (v.length < minLength) return '$label must be at least $minLength characters';
    return null;
  }

  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.length < 6) return 'Enter a valid phone number';
    return null;
  }

  static String? positiveNumber(String? value, {String label = 'Value'}) {
    final n = double.tryParse(value?.trim() ?? '');
    if (n == null || n <= 0) return '$label must be greater than 0';
    return null;
  }
}
