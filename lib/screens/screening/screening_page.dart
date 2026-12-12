import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../services/screening_store.dart';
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
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.instrument.title),
          leading: BackButton(onPressed: _back),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
              LinearProgressIndicator(value: (_index + 1) / _count),
              const SizedBox(height: 8),
              Text('Question ${_index + 1} of $_count'),
              const SizedBox(height: 24),
              Text(widget.instrument.stem),
              const SizedBox(height: 12),
              Text(
                question,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              for (var i = 0; i < answerOptions.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OutlinedButton(
                    key: ValueKey('answer-$i'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: _answers[_index] == i
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                    ),
                    onPressed: () => _answer(i),
                    child: Text(answerOptions[i]),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
