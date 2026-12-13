import 'package:flutter/material.dart';

/// The app's one navigator and messenger. The router owns the navigator, so
/// code outside a widget (services, controllers) can still show a message or
/// a dialog without holding a BuildContext.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> rootMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// A short message at the bottom: a bold [title] and a line under it.
void snack(
  String title,
  String message, {
  Duration duration = const Duration(seconds: 4),
  SnackBarAction? action,
}) {
  final messenger = rootMessengerKey.currentState;
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: duration,
      action: action,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          if (message.isNotEmpty) Text(message),
        ],
      ),
    ),
  );
}

void closeSnacks() => rootMessengerKey.currentState?.clearSnackBars();

/// A dialog above everything, from anywhere. Closes with
/// `Navigator.of(context).pop(result)` inside [builder].
Future<T?> showAppDialog<T>(
  WidgetBuilder builder, {
  bool barrierDismissible = true,
}) {
  final context = rootNavigatorKey.currentContext;
  if (context == null) return Future.value();
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: builder,
  );
}
