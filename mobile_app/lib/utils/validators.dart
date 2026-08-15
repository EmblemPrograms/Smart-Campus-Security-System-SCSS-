/// Reusable form-field validators.
class Validators {
  Validators._();

  static String? email(String? value) {
    final String v = (value ?? '').trim();
    if (v.isEmpty) return 'Email is required';
    final RegExp re = RegExp(r'^[\w.\-]+@([\w\-]+\.)+[\w\-]{2,}$');
    if (!re.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    final String v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? required(String? value, {String field = 'This field'}) {
    if ((value ?? '').trim().isEmpty) return '$field is required';
    return null;
  }

  /// Names must contain letters only (spaces, hyphens, apostrophes and dots
  /// allowed for names like "O'Brien" or "Ade-Bello"). No digits.
  static String? name(String? value, {String field = 'Full name'}) {
    final String v = (value ?? '').trim();
    if (v.isEmpty) return '$field is required';
    if (v.length < 2) return 'Enter a valid $field';
    if (!RegExp(r"^[A-Za-z][A-Za-z\s'.\-]*$").hasMatch(v)) {
      return '$field can only contain letters';
    }
    return null;
  }

  /// Phone numbers must be exactly 11 digits (Nigerian format, e.g.
  /// 08012345678).
  static String? phone(String? value) {
    final String v = (value ?? '').trim();
    if (v.isEmpty) return 'Phone number is required';
    if (!RegExp(r'^[0-9]{11}$').hasMatch(v)) {
      return 'Phone number must be exactly 11 digits';
    }
    return null;
  }

  static String? matricNumber(String? value) {
    final String v = (value ?? '').trim();
    if (v.isEmpty) return null; // optional
    if (v.length < 4) return 'Enter a valid matric/staff number';
    return null;
  }
}
