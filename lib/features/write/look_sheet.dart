import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_themed.dart';
import 'write_style.dart';

/// Opens the look controls (font, size, alignment, spacing, paper) and
/// completes with the new style when the sheet is closed, or null if it
/// did not change.
Future<PageStyle?> showLookSheet(BuildContext context, PageStyle style) async {
  var current = style;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => MmThemed(
      child: _LookSheet(style: style, onChanged: (s) => current = s),
    ),
  );
  return current == style ? null : current;
}

class _LookSheet extends StatefulWidget {
  const _LookSheet({required this.style, required this.onChanged});

  final PageStyle style;
  final ValueChanged<PageStyle> onChanged;

  @override
  State<_LookSheet> createState() => _LookSheetState();
}

class _LookSheetState extends State<_LookSheet> {
  late PageStyle _s = widget.style;

  void _set(PageStyle next) {
    setState(() => _s = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final head = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.4,
      color: c.muted,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).bottomSheetTheme.backgroundColor ?? c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 32,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: c.faint,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text('FONT', style: head),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in writingFonts)
                    _FontChip(
                      font: f,
                      picked: _s.font == f,
                      onTap: () => _set(_s.copyWith(font: f)),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Caveat, Poem and Typewriter show Hindi in your phone\'s font. '
                'Hindi hand shows it in handwriting.',
                style: TextStyle(color: c.faint, fontSize: 11.5, height: 1.4),
              ),
              const SizedBox(height: 18),
              Text('SIZE', style: head),
              Row(
                children: [
                  Icon(Icons.text_fields_rounded, size: 16, color: c.muted),
                  Expanded(
                    child: Slider(
                      key: const Key('look-size'),
                      value: _s.size.toDouble(),
                      min: 0,
                      max: 3,
                      divisions: 3,
                      onChanged: (v) => _set(_s.copyWith(size: v.round())),
                    ),
                  ),
                  Icon(Icons.text_fields_rounded, size: 26, color: c.muted),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _Seg(
                      label: 'Align',
                      children: [
                        _SegItem(
                          key: const Key('look-left'),
                          icon: Icons.format_align_left_rounded,
                          tip: 'Left',
                          picked: _s.align == 'left',
                          onTap: () => _set(_s.copyWith(align: 'left')),
                        ),
                        _SegItem(
                          key: const Key('look-center'),
                          icon: Icons.format_align_center_rounded,
                          tip: 'Centre',
                          picked: _s.align == 'center',
                          onTap: () => _set(_s.copyWith(align: 'center')),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _Seg(
                      label: 'Line space',
                      children: [
                        for (final (i, tip) in const [
                          'Tight',
                          'Normal',
                          'Airy',
                        ].indexed)
                          _SegItem(
                            key: Key('look-space-$i'),
                            icon: switch (i) {
                              0 => Icons.density_small_rounded,
                              1 => Icons.density_medium_rounded,
                              _ => Icons.density_large_rounded,
                            },
                            tip: tip,
                            picked: _s.spacing == i,
                            onTap: () => _set(_s.copyWith(spacing: i)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('PAPER', style: head),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final id in writingPapers) ...[
                    Expanded(
                      child: _PaperChip(
                        paper: paperOf(id),
                        picked: _s.paper == id,
                        onTap: () => _set(_s.copyWith(paper: id)),
                      ),
                    ),
                    if (id != writingPapers.last) const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'The look belongs to the whole page, not single words.',
                style: TextStyle(color: c.faint, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FontChip extends StatelessWidget {
  const _FontChip({
    required this.font,
    required this.picked,
    required this.onTap,
  });

  final String font;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final sample = pageText(PageStyle(font: font, size: 1), c.text);
    return Semantics(
      button: true,
      selected: picked,
      label: fontNames[font],
      excludeSemantics: true,
      child: InkWell(
        key: Key('look-font-$font'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: picked ? c.surface2 : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: swatchRing(c, picked),
              width: picked ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                font == 'hindi' ? 'Aa कख' : 'Aa',
                style: sample.copyWith(height: 1.15),
              ),
              Text(
                fontNames[font] ?? font,
                style: TextStyle(fontSize: 10.5, color: c.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Seg extends StatelessWidget {
  const _Seg({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
            color: c.muted,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: c.surface2,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [for (final x in children) Expanded(child: x)]),
        ),
      ],
    );
  }
}

class _SegItem extends StatelessWidget {
  const _SegItem({
    super.key,
    required this.icon,
    required this.tip,
    required this.picked,
    required this.onTap,
  });

  final IconData icon;
  final String tip;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Tooltip(
      message: tip,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: picked ? c.button : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, size: 20, color: picked ? c.onButton : c.muted),
        ),
      ),
    );
  }
}

class _PaperChip extends StatelessWidget {
  const _PaperChip({
    required this.paper,
    required this.picked,
    required this.onTap,
  });

  final Paper paper;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Semantics(
      button: true,
      selected: picked,
      label: '${paper.name} paper',
      excludeSemantics: true,
      child: InkWell(
        key: Key('look-paper-${paper.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: paper.ground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: swatchRing(c, picked),
              width: picked ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Aa',
                style: TextStyle(
                  fontFamily: 'Fraunces',
                  fontSize: 18,
                  color: paper.ink,
                ),
              ),
              Text(
                paper.name,
                style: TextStyle(fontSize: 10.5, color: paper.faint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
