import 'router.dart';

/// App navigation by path. Works from widgets and from controllers.
abstract final class Nav {
  /// Opens [path] on top of the current screen.
  static void push(String path, {Object? extra}) {
    appRouter.push(path, extra: extra);
  }

  /// Replaces the current screen with [path].
  static void replace(String path, {Object? extra}) {
    appRouter.pushReplacement(path, extra: extra);
  }

  /// Clears the history and shows [path] (sign-in, sign-out, finish flows).
  static void clearTo(String path, {Object? extra}) {
    appRouter.go(path, extra: extra);
  }
}
