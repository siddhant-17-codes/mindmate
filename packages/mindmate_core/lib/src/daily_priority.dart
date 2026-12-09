/// When to ask for today's priority task.
library;

/// True when the person is signed in and last opened the app on an earlier
/// calendar day (in their own time zone).
///
/// Nobody signed in, or no recorded visit, means no: there is nothing to
/// continue, and a signed-out person must never be sent into the app.
/// Compares the whole date. The old check compared only the day of the month,
/// so coming back exactly a month later looked like "same day".
bool shouldAskDailyPriority({
  required bool signedIn,
  required String? lastSeenIso,
  required DateTime now,
}) {
  if (!signedIn || lastSeenIso == null) return false;
  final seen = DateTime.tryParse(lastSeenIso)?.toLocal();
  if (seen == null) return false;
  final today = now.toLocal();
  return seen.year != today.year ||
      seen.month != today.month ||
      seen.day != today.day;
}
