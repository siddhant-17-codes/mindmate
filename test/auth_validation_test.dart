import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/features/auth/auth_validation.dart';

void main() {
  test('email must be present and valid', () {
    expect(AuthValidation.email(''), 'Enter your email.');
    expect(AuthValidation.email('nope'), 'Enter a valid email.');
    expect(AuthValidation.email(' a@b.co '), isNull);
  });

  test('sign-in needs an email and a password', () {
    expect(AuthValidation.signIn('a@b.co', ''), 'Enter your password.');
    expect(AuthValidation.signIn('a@b.co', 'x'), isNull);
  });

  test('sign-up checks length and that both passwords match', () {
    expect(AuthValidation.signUp('a@b.co', 'short', 'short'), contains('8'));
    expect(
      AuthValidation.signUp('a@b.co', 'longenough', 'different'),
      'The two passwords are different.',
    );
    expect(AuthValidation.signUp('a@b.co', 'longenough', 'longenough'), isNull);
  });

  test('the name to be called by must exist and stay short', () {
    expect(AuthValidation.displayName('   '), contains('nickname'));
    expect(AuthValidation.displayName('x' * 41), contains('40'));
    expect(AuthValidation.displayName(' Sid '), isNull);
  });
}
