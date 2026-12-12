import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_card.dart';
import '../circle/check_on_me.dart';
import '../pattern/pattern_data.dart';

/// What the person can do next, for each kind of signal.
String signalSuggestion(Signal s) => switch (s.kind) {
  SignalKind.drift =>
    s.level == SignalLevel.suggestCircle
        ? 'It might help to let someone you trust know.'
        : 'A small step or a short practice today could help.',
  SignalKind.drop => 'Go gently today. Talking to someone can help.',
  SignalKind.missed => 'No pressure. A 15-second check-in is enough.',
  SignalKind.screeningRise =>
    s.level == SignalLevel.suggestCircle
        ? 'Please talk to someone you trust, or a doctor, this week.'
        : "We'll keep an eye on it with you.",
};

/// An Early Signal card: what was noticed, from the person's own data, and
/// what they can do.
class SignalCard extends ConsumerWidget {
  const SignalCard({
    super.key,
    required this.shown,
    this.onSeeWhy,
    this.showWhy = false,
    this.usual,
  });

  final ShownSignal shown;

  /// "See why" (on Today, opens Pattern).
  final VoidCallback? onSeeWhy;

  /// Shows how the signal is worked out (on Pattern).
  final bool showWhy;

  /// The person's usual mood (median), for the explanation.
  final double? usual;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final s = shown.signal;
    Widget link(String label, VoidCallback onTap) => InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: TextStyle(
            color: c.accent,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
    return MmCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.show_chart, color: c.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EARLY SIGNAL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                    color: c.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${s.reason} ${signalSuggestion(s)}',
                  style: const TextStyle(fontSize: 14, height: 1.5),
                ),
                if (showWhy) ...[
                  const SizedBox(height: 8),
                  Text(
                    _why(s),
                    style: TextStyle(fontSize: 12, height: 1.5, color: c.muted),
                  ),
                ],
                Wrap(
                  spacing: 20,
                  children: [
                    if (onSeeWhy != null) link('See why', onSeeWhy!),
                    link(
                      'Check on me',
                      () => showCheckOnMe(context, ref, signalId: shown.id),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Dismiss',
            visualDensity: VisualDensity.compact,
            onPressed: () => ref
                .read(signalStoreProvider)
                .respond(shown.id, 'dismissed')
                .ignore(),
            icon: Icon(Icons.close, size: 18, color: c.faint),
          ),
        ],
      ),
    );
  }

  String _why(Signal s) {
    final u = usual;
    final usualName = u == null ? null : moodNames[(u.round() - 1).clamp(0, 4)];
    return switch (s.kind) {
      SignalKind.drift || SignalKind.drop =>
        'Early Signal compares your last 7 days with the 4 weeks before'
            '${usualName == null ? '' : ', when your usual was $usualName'}. '
            'It only uses your own check-ins.',
      SignalKind.missed =>
        'You checked in on most days in the last 4 weeks, so a quiet spell '
            'stands out.',
      SignalKind.screeningRise =>
        'A rise of 5 or more points between two PHQ-9 checks is the change '
            'doctors treat as meaningful.',
    };
  }
}
