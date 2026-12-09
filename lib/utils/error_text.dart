import 'package:firebase_auth/firebase_auth.dart';
import 'package:mindmate_core/mindmate_core.dart';

/// Text safe to show a person for any error: no codes, no stack traces.
String friendlyError(Object e) {
  if (e is FirebaseAuthException) return authErrorMessage(e.code);
  return genericAuthError;
}
