/// Shared DēGlitch password policy used by Sign Up and Change Password.
/// Keep the requirements in one place so the two flows cannot drift apart.
class DgPasswordStrength {
  DgPasswordStrength.evaluate(this.password);

  final String password;

  bool get hasMinLength => password.length >= 12;
  bool get hasUppercase => RegExp(r'[A-Z]').hasMatch(password);
  bool get hasLowercase => RegExp(r'[a-z]').hasMatch(password);
  bool get hasNumber => RegExp(r'\d').hasMatch(password);
  bool get hasSpecialCharacter =>
      RegExp(r'[^A-Za-z0-9]').hasMatch(password);

  int get score => [
    hasMinLength,
    hasUppercase,
    hasLowercase,
    hasNumber,
    hasSpecialCharacter,
  ].where((rulePassed) => rulePassed).length;

  bool get isStrong => score == 5;
}
