/// Plain-language text for sign-in and sign-up failures, so people never see
/// codes like "[firebase_auth/invalid-credential]".
library;

const String genericAuthError = 'Something went wrong. Please try again.';

const String _badLogin = 'Email or password is incorrect.';

const Map<String, String> _messages = {
  'email-already-in-use': 'This email already has an account. Try logging in.',
  'invalid-email': "That email address doesn't look right.",
  'weak-password': 'Choose a stronger password (8 or more characters).',
  'user-not-found': _badLogin,
  'wrong-password': _badLogin,
  'invalid-credential': _badLogin,
  'invalid-login-credentials': _badLogin,
  'user-disabled': 'This account has been disabled.',
  'too-many-requests': 'Too many attempts. Wait a few minutes and retry.',
  'network-request-failed': 'No connection. Check your internet and retry.',
  'requires-recent-login': 'For your security, sign in again and retry.',
  'account-exists-with-different-credential':
      'This email uses a different sign-in method.',
};

/// Maps a Firebase Auth error code (with or without the "firebase_auth/"
/// prefix) to a message a person can act on.
String authErrorMessage(String code) {
  final c = code.replaceFirst('firebase_auth/', '').toLowerCase();
  return _messages[c] ?? genericAuthError;
}
