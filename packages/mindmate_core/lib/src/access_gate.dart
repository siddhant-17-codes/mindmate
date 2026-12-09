/// Who may use the app: a rule shared by the screens and (as the same idea)
/// by the Worker, which also refuses unverified email accounts.
library;

enum Landing { verifyEmail, onboarding, home }

/// True for accounts that sign in with a password and have not yet clicked
/// the link in their verification email. Google accounts arrive verified.
bool needsEmailVerification({
  required Iterable<String> providerIds,
  required bool emailVerified,
}) {
  return providerIds.contains('password') && !emailVerified;
}

/// Where a signed-in person goes next.
Landing landingFor({
  required bool emailVerificationPending,
  required bool profileComplete,
}) {
  if (emailVerificationPending) return Landing.verifyEmail;
  return profileComplete ? Landing.home : Landing.onboarding;
}
