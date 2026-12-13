import 'package:email_validator/email_validator.dart';

/// Form checks for the auth screens. Each returns a message to show, or null
/// when the input is fine.
abstract final class AuthValidation {
  static const minPasswordLength = 8;

  static String? email(String email) {
    if (email.trim().isEmpty) return 'Enter your email.';
    if (!EmailValidator.validate(email.trim())) return 'Enter a valid email.';
    return null;
  }

  static String? signIn(String email, String password) {
    final mail = AuthValidation.email(email);
    if (mail != null) return mail;
    if (password.isEmpty) return 'Enter your password.';
    return null;
  }

  static String? signUp(String email, String password, String confirm) {
    final mail = AuthValidation.email(email);
    if (mail != null) return mail;
    if (password.length < minPasswordLength) {
      return 'Use at least $minPasswordLength characters for your password.';
    }
    if (password != confirm) return 'The two passwords are different.';
    return null;
  }

  static const maxNameLength = 40;

  /// The name to be called by. A nickname is fine; it only has to exist.
  static String? displayName(String name) {
    final n = name.trim();
    if (n.isEmpty) return 'Tell us what to call you. A nickname is fine.';
    if (n.length > maxNameLength) {
      return 'Keep it to $maxNameLength characters or fewer.';
    }
    return null;
  }
}
