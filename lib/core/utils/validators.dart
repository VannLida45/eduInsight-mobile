/// Form validators matching EduInsight backend rules.
class Validators {
  Validators._();

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required';
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(value.trim())) return 'Enter a valid email address';
    return null;
  }

  static String? loginIdentifier(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Student email is required';
    }
    return null;
  }

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    return null;
  }

  /// Backend password rules: 8+ chars with upper, lower, number, and symbol.
  static String? strongPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Must be at least 8 characters';
    if (!hasUpperCase(value)) return 'Include an uppercase letter';
    if (!hasLowerCase(value)) return 'Include a lowercase letter';
    if (!hasNumberOrSymbol(value)) return 'Include a number and a symbol';
    if (!hasNumber(value) || !hasSymbol(value)) {
      return 'Include both a number and a symbol';
    }
    return null;
  }

  static bool hasMinLength(String value) => value.length >= 8;
  static bool hasUpperCase(String value) => RegExp(r'[A-Z]').hasMatch(value);
  static bool hasLowerCase(String value) => RegExp(r'[a-z]').hasMatch(value);
  static bool hasNumber(String value) => RegExp(r'[0-9]').hasMatch(value);
  static bool hasSymbol(String value) =>
      RegExp(r'[!@#$%^&*(),.?":{}|<>\-_=+\[\]\\/;~`]').hasMatch(value);
  static bool hasNumberOrSymbol(String value) =>
      hasNumber(value) && hasSymbol(value);

  static int passwordStrengthScore(String value) {
    if (value.isEmpty) return 0;
    var score = 0;
    if (hasMinLength(value)) score++;
    if (hasUpperCase(value) && hasLowerCase(value)) score++;
    if (hasNumber(value)) score++;
    if (hasSymbol(value)) score++;
    return score;
  }

  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }
}
