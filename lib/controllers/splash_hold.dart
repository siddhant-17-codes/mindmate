/// The shortest time the moonrise splash stays on screen.
///
/// On a fast phone the first sign-in answer arrives in about a second, which
/// cuts the animation short. The splash plays for 1.6 seconds, so holding it
/// a little longer lets the name sit on screen before the next screen opens.
const splashMinimum = Duration(milliseconds: 2200);

/// How much longer to keep the splash, [elapsed] after the app started.
///
/// People who asked their phone to reduce animations are not made to wait.
Duration splashWait(Duration elapsed, {required bool reduceMotion}) {
  if (reduceMotion) return Duration.zero;
  final left = splashMinimum - elapsed;
  return left.isNegative ? Duration.zero : left;
}
