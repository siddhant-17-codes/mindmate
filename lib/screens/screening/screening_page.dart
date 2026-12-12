import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../services/screening_store.dart';
import '../../ui/mm_themed.dart';
import 'screening_choice_page.dart';
import 'screening_result_page.dart';

/// Asks the questions of one screening, one per screen.
class ScreeningPage extends StatefulWidget {
  const ScreeningPage({
    super.key,
    required this.instrument,
    this.save = saveScreeningToAccount,
  });

  final Instrument instrument;
  final SaveScreening save;

  @override
  State<ScreeningPage> createState() => _ScreeningPageState();
}

class _ScreeningPageState extends State<ScreeningPage> {
  late final List<int?> _answers =
      List<int?>.filled(widget.instrument.items.length, null);
  int _index = 0;

  int get _count => widget.instrument.items.length;

  void _answer(int value) {
    setState(() => _answers[_index] = value);
    if (_index < _count - 1) {
      setState(() => _index++);
      return;
    }
    final result = ScreeningResult(
      widget.instrument,
      _answers.map((a) => a!).toList(),
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ScreeningResultPage(
          result: result,
          saved: widget.save(result),
        ),
      ),
    );
  }

  void _back() {
    if (_index == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() => _index--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.instrument.items[_index];
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          final text = Theme.of(context).textTheme;
          return PopScope(
            canPop: _index == 0,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _back();
            },
            child: Scaffold(
              body: ScreeningBackdrop(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
                  children: [
                    ScreeningTopBar(
                      title: screeningName(widget.instrument),
                      detail: widget.instrument.title,
                      onBack: _back,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: (_index + 1) / _count,
                              minHeight: 6,
                              color: c.accent,
                              backgroundColor: c.surface2,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Question ${_index + 1} of $_count',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: c.muted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            screeningFullName(widget.instrument),
                            style: TextStyle(fontSize: 12, color: c.faint),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            widget.instrument.stem,
                            style: TextStyle(color: c.muted, height: 1.45),
                          ),
                          const SizedBox(height: 10),
                          Text(question, style: text.headlineSmall),
                          const SizedBox(height: 24),
                          for (var i = 0; i < answerOptions.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _Answer(
                                key: ValueKey('answer-$i'),
                                label: answerOptions[i],
                                selected: _answers[_index] == i,
                                onTap: () => _answer(i),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Material(
      color: selected ? c.accent.withValues(alpha: 0.16) : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? c.accent : c.line,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
