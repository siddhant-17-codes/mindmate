import 'package:flutter/material.dart';

import '../app/theme/mm_colors.dart';

/// How MindMate fits different screens.
///
/// The app was drawn for a small phone. Taller phones get a little more
/// room between things, so no empty band is left under the last card.
/// Tablets and other wide windows keep a centred column, and the widest
/// ones are allowed two columns on Today.
abstract final class MmLayout {
  /// The widest a screen grows in a tablet held upright or a narrow window.
  static const double columnWidth = 720;

  /// From this window width the app may use the wide layout.
  static const double wideBreakpoint = 960;

  /// The width of the app in a window at least [wideBreakpoint] wide.
  static const double wideWidth = 960;

  /// A page this wide or wider may place its cards in two columns.
  static const double twoColumnWidth = 900;

  /// The width the app uses inside a window of width [window].
  static double frameWidth(double window) {
    if (window >= wideBreakpoint) return wideWidth;
    return window > columnWidth ? columnWidth : window;
  }

  /// 0 on a small phone, 1 on a tall one, in between on the sizes between.
  static double room(double height) => ((height - 700) / 220).clamp(0.0, 1.0);

  /// [small] on a small phone, [tall] on a tall one.
  static double scale(double height, double small, double tall) =>
      small + (tall - small) * room(height);

  static bool twoColumns(double width) => width >= twoColumnWidth;
}

/// Keeps the whole app in a centred column on tablets and wide windows.
///
/// On a phone the window is narrower than the column, so nothing changes.
/// Sheets and dialogs open inside the column too.
class MmFrame extends StatelessWidget {
  const MmFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = MmLayout.frameWidth(box.maxWidth);
        if (width >= box.maxWidth) return child;
        final theme = Theme.of(context);
        final line = theme.extension<MmColors>()?.line ?? theme.dividerColor;
        final media = MediaQuery.of(context);
        return ColoredBox(
          color: theme.scaffoldBackgroundColor,
          child: Center(
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.symmetric(vertical: BorderSide(color: line)),
              ),
              child: SizedBox(
                width: width,
                child: MediaQuery(
                  data: media.copyWith(size: Size(width, media.size.height)),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
