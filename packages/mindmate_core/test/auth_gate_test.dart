import 'package:mindmate_core/mindmate_core.dart';
import 'package:test/test.dart';

void main() {
  group('needsEmailVerification', () {
    test('password account, not verified: yes', () {
      expect(
        needsEmailVerification(providerIds: ['password'], emailVerified: false),
        isTrue,
      );
    });

    test('password account, verified: no', () {
      expect(
        needsEmailVerification(providerIds: ['password'], emailVerified: true),
        isFalse,
      );
    });

    test('Google account is never held back', () {
      expect(
        needsEmailVerification(
          providerIds: ['google.com'],
          emailVerified: false,
        ),
        isFalse,
      );
    });
  });

  group('landingFor', () {
    test('an unverified email always lands on the verify screen first', () {
      for (final complete in [true, false]) {
        expect(
          landingFor(emailVerificationPending: true, profileComplete: complete),
          Landing.verifyEmail,
        );
      }
    });

    test('verified: home when the profile is complete, else onboarding', () {
      expect(
        landingFor(emailVerificationPending: false, profileComplete: true),
        Landing.home,
      );
      expect(
        landingFor(emailVerificationPending: false, profileComplete: false),
        Landing.onboarding,
      );
    });
  });

  group('authErrorMessage', () {
    test('known codes become plain sentences', () {
      expect(
        authErrorMessage('email-already-in-use'),
        contains('already has an account'),
      );
      expect(authErrorMessage('too-many-requests'), contains('Wait'));
    });

    test('the firebase_auth/ prefix is ignored', () {
      expect(
        authErrorMessage('firebase_auth/invalid-credential'),
        authErrorMessage('invalid-credential'),
      );
    });

    test('wrong password and unknown user say the same thing', () {
      expect(
        authErrorMessage('wrong-password'),
        authErrorMessage('user-not-found'),
      );
    });

    test('unknown codes fall back and never leak the code', () {
      final m = authErrorMessage('something-new');
      expect(m, genericAuthError);
      expect(m, isNot(contains('something-new')));
    });
  });
}
