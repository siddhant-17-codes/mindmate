import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/irene_moon.dart';
import '../practices/practice_widgets.dart' show lastFinishedProvider;
import '../practices/practices_page.dart' show openMoment, openPractice;
import 'irene_chat.dart';

/// Irene's moon, breathing slowly while she is writing. With [breaths], it
/// breathes that many times when it appears, then rests.
class BreathingMoon extends StatefulWidget {
  const BreathingMoon({
    super.key,
    required this.size,
    this.active = false,
    this.breaths,
  });

  final double size;
  final bool active;
  final int? breaths;

  @override
  State<BreathingMoon> createState() => _BreathingMoonState();
}

class _BreathingMoonState extends State<BreathingMoon>
    with SingleTickerProviderStateMixin {
  late final _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void initState() {
    super.initState();
    if (widget.breaths != null) {
      _breathe(widget.breaths!);
    } else if (widget.active) {
      _t.repeat(reverse: true);
    }
  }

  Future<void> _breathe(int times) async {
    for (var i = 0; i < times && mounted; i++) {
      await _t.forward(from: 0).orCancel.catchError((_) {});
      if (!mounted) return;
      await _t.reverse().orCancel.catchError((_) {});
    }
  }

  @override
  void didUpdateWidget(BreathingMoon old) {
    super.didUpdateWidget(old);
    if (widget.breaths != null) return;
    if (widget.active && !_t.isAnimating) {
      _t.repeat(reverse: true);
    } else if (!widget.active && _t.isAnimating) {
      _t.animateTo(0, duration: const Duration(milliseconds: 400));
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (_, child) {
        final v = Curves.easeInOut.transform(_t.value);
        return Transform.scale(scale: 1 + 0.07 * v, child: child);
      },
      child: IreneMoon(size: widget.size, listening: widget.active),
    );
  }
}

/// The label between days: Today · 13 Dec, Friday · 11 Dec, Tue, 1 Dec.
class DayDivider extends StatelessWidget {
  const DayDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(child: Divider(color: c.line, height: 1)),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: c.surface2,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.line),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
                color: c.muted,
              ),
            ),
          ),
          Expanded(child: Divider(color: c.line, height: 1)),
        ],
      ),
    );
  }
}

/// One message. Tap shows its date and time; a long press offers actions.
class IreneBubble extends StatefulWidget {
  const IreneBubble({
    super.key,
    required this.message,
    required this.showAvatar,
    required this.tight,
    required this.today,
    required this.onActions,
    required this.onStepBack,
  });

  final IreneMessage message;

  /// Called on a long press, to offer copy, edit and delete.
  final void Function(IreneMessage message) onActions;

  /// Called when the person comes back from the step on this reply.
  final void Function(IreneMessage message, {required bool finished, MoodChange? feel})
  onStepBack;

  /// The day it is now, so a tapped time can leave out this year.
  final DateTime today;

  /// Irene's moon beside the last of her messages in a row.
  final bool showAvatar;

  /// Less space above, when the same person wrote just before.
  final bool tight;

  @override
  State<IreneBubble> createState() => _IreneBubbleState();
}

class _IreneBubbleState extends State<IreneBubble> {
  bool _showTime = false;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final m = widget.message;
    final user = m.isUser;
    final waiting = !m.done && m.text.trim().isEmpty;
    final width = MediaQuery.sizeOf(context).width;
    const r = Radius.circular(20);
    const tail = Radius.circular(6);

    if (m.deleted) {
      // Only a marker is left, so the conversation keeps its order.
      return Padding(
        padding: EdgeInsets.only(top: widget.tight ? 3 : 12, left: user ? 0 : 40),
        child: Align(
          alignment: user ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            key: const Key('irene-deleted'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.block_rounded, size: 14, color: c.faint),
                const SizedBox(width: 6),
                Text(
                  'You deleted this message',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                    color: c.faint,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final bubble = GestureDetector(
      onTap: () => setState(() => _showTime = !_showTime),
      onLongPress: waiting ? null : () => widget.onActions(m),
      child: Container(
        constraints: BoxConstraints(maxWidth: width * (user ? 0.76 : 0.78)),
        padding: EdgeInsets.symmetric(
          horizontal: 15,
          vertical: waiting ? 14 : 11,
        ),
        decoration: BoxDecoration(
          color: user ? c.button : c.surface,
          border: user || c.shadow.isNotEmpty ? null : Border.all(color: c.line),
          boxShadow: user ? null : _soft(c),
          borderRadius: BorderRadius.only(
            topLeft: r,
            topRight: r,
            bottomLeft: user || !widget.showAvatar ? r : tail,
            bottomRight: user ? tail : r,
          ),
        ),
        child:
            waiting
                ? const _Typing(key: Key('irene-typing'))
                : user
                ? Text(
                  m.text,
                  style: TextStyle(
                    color: c.onButton,
                    fontSize: 15,
                    height: 1.42,
                  ),
                )
                : IreneRichText(text: m.text),
      ),
    );

    final time = AnimatedSize(
      duration: const Duration(milliseconds: 180),
      child:
          _showTime
              ? Padding(
                padding: EdgeInsets.only(
                  top: 4,
                  left: user ? 0 : 40,
                  right: user ? 4 : 0,
                ),
                child: Text(
                  ireneStamp(m.at, widget.today),
                  style: TextStyle(fontSize: 11, color: c.faint),
                ),
              )
              : const SizedBox(width: double.infinity),
    );

    return Padding(
      padding: EdgeInsets.only(top: widget.tight ? 3 : 12),
      child: Column(
        crossAxisAlignment:
            user ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (user)
            bubble
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(
                  width: 32,
                  child:
                      widget.showAvatar
                          ? const IreneMoon(size: 28)
                          : const SizedBox.shrink(),
                ),
                const SizedBox(width: 8),
                Flexible(child: bubble),
              ],
            ),
          if (!user && m.done && m.suggestion != null)
            Padding(
              padding: const EdgeInsets.only(left: 40, top: 8),
              child: StepCard(
                id: m.suggestion!,
                tried: m.outcome != null,
                onBack: ({required finished, feel}) =>
                    widget.onStepBack(m, finished: finished, feel: feel),
              ),
            ),
          time,
        ],
      ),
    );
  }

  static List<BoxShadow>? _soft(MmColors c) =>
      c.shadow.isEmpty
          ? null
          : const [
            BoxShadow(
              color: Color(0x141C1D45),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ];
}

/// A reply from Irene, cleaned of markdown marks and laid out as
/// paragraphs, list items and quotes.
class IreneRichText extends StatelessWidget {
  const IreneRichText({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final base = TextStyle(color: c.text, fontSize: 15, height: 1.45);
    final blocks = ireneBlocks(text);
    if (blocks.isEmpty) return Text('', style: base);

    InlineSpan spans(IreneBlock b, TextStyle style) => TextSpan(
      style: style,
      children: [
        for (final s in b.spans)
          TextSpan(
            text: s.text,
            style: TextStyle(
              fontWeight: s.bold ? FontWeight.w700 : null,
              fontStyle: s.italic ? FontStyle.italic : null,
            ),
          ),
      ],
    );

    final children = <Widget>[];
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      final gap = i == 0
          ? 0.0
          : (b.kind == IreneBlockKind.bullet ||
                  b.kind == IreneBlockKind.numbered) &&
              (blocks[i - 1].kind == b.kind)
          ? 4.0
          : 9.0;
      final Widget child = switch (b.kind) {
        IreneBlockKind.paragraph => Text.rich(spans(b, base)),
        IreneBlockKind.bullet || IreneBlockKind.numbered => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: b.kind == IreneBlockKind.bullet ? 16 : 22,
              child: Text(
                b.kind == IreneBlockKind.bullet ? '•' : b.marker!,
                style: base.copyWith(
                  color: c.moonLit,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(child: Text.rich(spans(b, base))),
          ],
        ),
        IreneBlockKind.quote => Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: BoxDecoration(
            color: c.accent.withValues(alpha: c.shadow.isEmpty ? 0.10 : 0.08),
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(4),
              right: Radius.circular(14),
            ),
            border: Border(left: BorderSide(color: c.accent, width: 3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '\u201C',
                style: TextStyle(
                  color: c.accent.withValues(alpha: 0.7),
                  fontSize: 30,
                  height: 0.6,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text.rich(
                spans(
                  b,
                  base.copyWith(
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w500,
                    fontSize: 15.5,
                    height: 1.55,
                  ),
                ),
              ),
              if (b.source != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '\u2014 ${b.source}',
                    style: TextStyle(
                      color: c.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      };
      children.add(Padding(padding: EdgeInsets.only(top: gap), child: child));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}

/// Three soft dots while Irene is answering.
class _Typing extends StatefulWidget {
  const _Typing({super.key});

  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return SizedBox(
      width: 38,
      height: 10,
      child: AnimatedBuilder(
        animation: _t,
        builder:
            (_, _) => Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 3; i++)
                  Transform.translate(
                    offset: Offset(
                      0,
                      -2.5 * _pulse((_t.value - i * 0.16) % 1),
                    ),
                    child: Opacity(
                      opacity: 0.4 + 0.6 * _pulse((_t.value - i * 0.16) % 1),
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: c.moonLit,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      ),
    );
  }

  static double _pulse(double x) => x < 0.5 ? x * 2 : (1 - x) * 2;
}

/// The one small step Irene offered, from the app itself. One tap starts it.
class StepCard extends ConsumerWidget {
  const StepCard({
    super.key,
    required this.id,
    required this.onBack,
    this.tried = false,
  });

  final String id;

  /// They already did it once; the button says so.
  final bool tried;

  /// Called when they come back: whether they finished, and how they felt.
  final void Function({required bool finished, MoodChange? feel}) onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final moment = momentById(id);
    final practice = moment == null ? practiceById(id) : null;
    if (moment == null && practice == null) return const SizedBox.shrink();
    final title = moment?.title ?? practice!.name;
    final length = moment?.durationLabel ?? practice!.durationLabel;
    final icon = switch (practice?.kind) {
      PracticeKind.breathing => Icons.air_rounded,
      PracticeKind.yoga || PracticeKind.flow => Icons.self_improvement_rounded,
      PracticeKind.quiet => Icons.spa_outlined,
      PracticeKind.journal => Icons.edit_note_rounded,
      null => Icons.nights_stay_outlined,
    };
    final width = MediaQuery.sizeOf(context).width;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width * 0.78),
      child: Material(
        color: c.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: c.accent.withValues(alpha: 0.45)),
        ),
        child: InkWell(
          key: const Key('irene-step'),
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            final started = DateTime.now();
            final opened =
                moment != null
                    ? openMoment(context, moment)
                    : openPractice(context, practice!);
            final done = await opened;
            final last = ref.read(lastFinishedProvider);
            final mine =
                last != null &&
                !last.at.isBefore(started) &&
                last.tool == (moment?.sessionId ?? id);
            onBack(finished: done == true, feel: mine ? last.change : null);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: c.accent.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 20, color: c.moonLit),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'A small step · $length',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: c.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: c.text,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: c.button,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tried ? 'Again' : 'Start',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: c.onButton,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
