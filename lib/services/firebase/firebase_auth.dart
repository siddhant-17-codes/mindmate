import 'package:firebase_auth/firebase_auth.dart';
import 'package:mindmate/ui/notify.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mindmate/utils/error_text.dart';
import 'package:logger/logger.dart';

final Logger _logger = Logger();

class FirebaseAuthentication {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Signs out of Firebase and of Google, so the next person on this phone
  /// can choose a different Google account.
  Future<void> logOut() async {
    try {
      try {
        await GoogleSignIn().signOut();
      } catch (e) {
        _logger.w("Google sign-out skipped", error: e);
      }
      await _auth.signOut();
      _logger.i("User logged out");
      // AuthController sends the user to the welcome page.
    } catch (e) {
      _logger.e("Logout error: ", error: e);
      snack("Error", friendlyError(e));
    }
  }
}
