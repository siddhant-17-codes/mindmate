import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';

/// The colours of one page paper.
class Paper {
  const Paper(this.id, this.name, this.ground, this.ink, this.faint);

  final String id;
  final String name;
  final Color ground;
  final Color ink;

  /// Hints, counters and rules on this paper.
  final Color faint;
}

const _papers = <String, Paper>{
  'night': Paper(
    'night',
    'Night',
    Color(0xFF14152E),
    Color(0xFFF1F0FA),
    Color(0xFF8E92BA),
  ),
  'day': Paper(
    'day',
    'Day',
    Color(0xFFFBFAFF),
    Color(0xFF15162E),
    Color(0xFF6E7196),
  ),
  'parchment': Paper(
    'parchment',
    'Parchment',
    Color(0xFFF2E8D0),
    Color(0xFF3A2E1C),
    Color(0xFF8A7A5C),
  ),
  'moon': Paper(
    'moon',
    'Moon',
    Color(0xFFDCE2FA),
    Color(0xFF1A1D45),
    Color(0xFF5F658F),
  ),
};

Paper paperOf(String id) => _papers[id] ?? _papers['night']!;

/// What each font is called on screen.
const fontNames = <String, String>{
  'serif': 'Serif',
  'clean': 'Clean',
  'hand': 'Handwriting',
  'hindi': 'Hindi hand',
  'type': 'Typewriter',
  'poem': 'Poem',
};

/// Sizes in points, small to very large.
const _sizes = [15.0, 17.5, 20.0, 24.0];
const _poemBoost = 2.0;

/// Line heights, tight to airy.
const _spacings = [1.3, 1.6, 1.95];

/// The text style of a page.
TextStyle pageText(PageStyle s, Color ink, {double scale = 1}) {
  final (family, italic, boost) = switch (s.font) {
    'clean' => ('PlusJakartaSans', false, 0.0),
    'hand' => ('Caveat', false, 3.0),
    'hindi' => ('Kalam', false, 1.0),
    'type' => ('SpecialElite', false, -1.0),
    'poem' => ('CormorantGaramond', true, _poemBoost),
    _ => ('Fraunces', false, 0.0),
  };
  return TextStyle(
    fontFamily: family,
    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
    fontSize: (_sizes[s.size.clamp(0, 3)] + boost) * scale,
    height: _spacings[s.spacing.clamp(0, 2)],
    color: ink,
    fontWeight: FontWeight.w400,
  );
}

/// The icon for a purpose's `icon` name.
IconData purposeIcon(String name) => switch (name) {
  'bolt' => Icons.bolt_rounded,
  'swap' => Icons.swap_horiz_rounded,
  'sun' => Icons.wb_sunny_outlined,
  'mail' => Icons.mail_outline_rounded,
  'feather' => Icons.auto_stories_outlined,
  'heart' => Icons.favorite_border_rounded,
  'sunrise' => Icons.wb_twilight_rounded,
  'star' => Icons.star_outline_rounded,
  'hourglass' => Icons.hourglass_empty_rounded,
  _ => Icons.edit_outlined,
};

/// "3 words", "1 word".
int wordCount(String text) =>
    text.trim().isEmpty ? 0 : text.trim().split(RegExp(r'\s+')).length;

/// A short date for a page: "Today", "Yesterday" or "12 Dec".
String dayLabel(String day, DateTime now) {
  final today = journalDay(now);
  if (day == today) return 'Today';
  if (day == journalDay(now.subtract(const Duration(days: 1)))) {
    return 'Yesterday';
  }
  final p = day.split('-');
  if (p.length != 3) return day;
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final m = int.tryParse(p[1]) ?? 1;
  final d = int.tryParse(p[2]) ?? 1;
  final year = p[0] == '${now.year}' ? '' : ' ${p[0]}';
  return '$d ${months[(m - 1).clamp(0, 11)]}$year';
}

/// The colour of a paper swatch outline in the look sheet.
Color swatchRing(MmColors c, bool picked) => picked ? c.accent : c.line;
