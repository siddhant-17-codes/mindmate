import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app/theme/mm_colors.dart';

enum _Kind { primary, secondary, danger, google }

/// The app's buttons: one filled main action, outline for the rest, and the
/// Google sign-in button.
class MmButton extends StatelessWidget {
  const MmButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  }) : _kind = _Kind.primary;

  const MmButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  }) : _kind = _Kind.secondary;

  /// For an action that cannot be undone.
  const MmButton.danger({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  }) : icon = null,
       _kind = _Kind.danger;

  const MmButton.google({
    super.key,
    this.label = 'Continue with Google',
    required this.onPressed,
    this.busy = false,
  }) : icon = null,
       _kind = _Kind.google;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Shows a spinner and ignores taps while an action runs.
  final bool busy;
  final _Kind _kind;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final filled = _kind == _Kind.primary;
    final danger = Theme.of(context).colorScheme.error;
    final fg = filled ? c.onButton : c.text;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    const minSize = Size.fromHeight(54);
    const textStyle = TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontSize: 16,
      fontWeight: FontWeight.w600,
    );

    final Widget leading = busy
        ? SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : _kind == _Kind.google
        ? SvgPicture.string(_googleG, width: 20, height: 20)
        : icon != null
        ? Icon(icon, size: 20)
        : const SizedBox.shrink();
    final hasLeading = busy || _kind == _Kind.google || icon != null;

    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasLeading) ...[leading, const SizedBox(width: 10)],
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );
    final tap = busy ? null : onPressed;

    if (filled) {
      return FilledButton(
        onPressed: tap,
        style: FilledButton.styleFrom(
          backgroundColor: c.button,
          foregroundColor: c.onButton,
          disabledBackgroundColor: c.button.withValues(alpha: 0.45),
          disabledForegroundColor: c.onButton.withValues(alpha: 0.8),
          minimumSize: minSize,
          shape: shape,
          textStyle: textStyle,
        ),
        child: child,
      );
    }
    return OutlinedButton(
      onPressed: tap,
      style: OutlinedButton.styleFrom(
        foregroundColor: _kind == _Kind.danger ? danger : c.text,
        backgroundColor: _kind == _Kind.google ? c.surface : null,
        minimumSize: minSize,
        shape: shape,
        side: BorderSide(
          color: _kind == _Kind.google
              ? c.googleRing
              : _kind == _Kind.danger
              ? danger.withValues(alpha: 0.6)
              : c.line,
          width: 1.2,
        ),
        textStyle: textStyle,
      ),
      child: child,
    );
  }
}

const _googleG = '''
<svg viewBox="0 0 48 48" xmlns="http://www.w3.org/2000/svg">
<path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>
<path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>
<path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/>
<path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>
</svg>
''';
