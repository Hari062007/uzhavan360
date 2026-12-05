/// Centralized form and domain input validators for UZHAVAN360.
class Validators {
  Validators._();

  static bool isValidIndianPhone(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    return digits.length == 10 && RegExp(r'^[6-9]\d{9}$').hasMatch(digits);
  }

  static bool isValidOtp(String input) {
    final digits = input.trim();
    return RegExp(r'^\d{6}$').hasMatch(digits);
  }

  static bool isValidEmail(String input) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(input.trim());
  }

  static bool isValidPositiveNumber(String input) {
    final value = double.tryParse(input.trim());
    return value != null && value > 0;
  }

  static bool isValidPositiveInt(String input) {
    final value = int.tryParse(input.trim());
    return value != null && value > 0;
  }

  static bool isValidAge(String input) {
    final age = int.tryParse(input.trim());
    return age != null && age >= 14 && age <= 110;
  }
}
