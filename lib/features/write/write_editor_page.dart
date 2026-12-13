import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_themed.dart';
import '../../widgets/help_card.dart';
import '../practices/moment_page.dart' show journalBookProvider;
import '../practices/practice_widgets.dart';
import 'draft_store.dart';
import 'look_sheet.dart';
import 'page_actions.dart';
import 'write_style.dart';

/// Where the words go. A new page for a [purpose], or an existing [entry]
/// to read and change. Plain text is saved as the person typed it; a
/// template's boxes are saved as one page with a heading over each answer.
class WriteEditorPage extends ConsumerStatefulWidget {
  const WriteEditorPage({super.key, this.purpose, this.entry, this.spark})
    : assert(purpose != null || entry != null);

  final WritingPurpose? purpose;
  final JournalEntry? entry;

  /// A prompt to write about, shown over the page.
  final String? spark;

  @override
  ConsumerState<WriteEditorPage> createState() => _WriteEditorPageState();
}

class _WriteEditorPageState extends ConsumerState<WriteEditorPage> {
  late final WritingPurpose _p;
  late final DraftStore _drafts;
  late PageStyle _style;
  late final List<TextEditingController> _boxes;
  final _title = TextEditingController();
  final _to = TextEditingController();
  Timer? _autosave;
  Timer? _sprint;
  int _left = 0;
  int _idle = 0;
  bool _sprinting = false;
  bool _sprintDone = false;
  bool _saving = false;
  bool _done = false;
  bool _pickedUp = false;
  String _first = '';

  bool get _editing => widget.entry != null;
  bool get _structured => !_editing && !_p.open;

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _p = e != null ? purposeById(e.kind) : widget.purpose!;
    _drafts = ref.read(draftStoreProvider);
    _style = e?.style ?? _p.style;
    final boxCount = _structured ? _p.sections.length : 1;
    _boxes = List.generate(boxCount, (_) => TextEditingController());
    if (e != null) {
      _boxes.first.text = e.text;
      _title.text = e.title;
    }
    _first = _snapshot();
    for (final c in [..._boxes, _title, _to]) {
      c.addListener(_changed);
    }
    if (!_editing) _loadDraft();
  }

  Future<void> _loadDraft() async {
    final d = await _drafts.load(_p.id);
    if (d == null || !mounted) return;
    // Do not cover words typed while the draft was loading.
    if (_boxes.any((c) => c.text.isNotEmpty)) return;
    for (var i = 0; i < _boxes.length && i < d.answers.length; i++) {
      _boxes[i].text = d.answers[i];
    }
    _title.text = d.title;
    _to.text = d.to;
    _first = _snapshot();
    setState(() {
      if (d.style != null) _style = d.style!;
      _pickedUp = true;
    });
  }

  String _snapshot() =>
      '${_boxes.map((c) => c.text).join('\u0001')}|${_title.text}|${_to.text}';

  bool get _changedFromStart => _snapshot() != _first;

  void _changed() {
    _idle = 0;
    if (!_editing) {
      _autosave?.cancel();
      _autosave = Timer(const Duration(milliseconds: 900), _saveDraft);
    }
    if (mounted) setState(() {});
  }

  void _saveDraft() {
    if (_editing || _done) return;
    _drafts.save(
      _p.id,
      WriteDraft(
        answers: [for (final c in _boxes) c.text],
        title: _title.text,
        to: _to.text,
        style: _style,
      ),
    );
  }

  @override
  void dispose() {
    _autosave?.cancel();
    _sprint?.cancel();
    // Whatever was typed last is kept, even if the screen closes at once.
    _saveDraft();
    for (final c in [..._boxes, _title, _to]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _words => _boxes.fold(0, (n, c) => n + wordCount(c.text));

  String get _text => _structured
      ? composeWriting(_p, [for (final c in _boxes) c.text])
      : _boxes.first.text;

  String get _pageTitle {
    if (_structured) return _p.title;
    if (!_editing && _p.askTo) return letterTitle(_to.text);
    return _title.text;
  }

  void _startSprint() {
    _sprint?.cancel();
    setState(() {
      _left = 300;
      _idle = 0;
      _sprinting = true;
      _sprintDone = false;
    });
    _sprint = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() {
        _left--;
        _idle++;
        if (_left <= 0) {
          _sprinting = false;
          _sprintDone = true;
          t.cancel();
        }
      });
    });
  }

  void _stopSprint() {
    _sprint?.cancel();
    setState(() => _sprinting = false);
  }

  Future<void> _openLook() async {
    final next = await showLookSheet(context, _style);
    if (next != null && mounted) {
      setState(() => _style = next);
      _changed();
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final book = ref.read(journalBookProvider);
    if (book == null) {
      _say('Sign in to save your pages.');
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    _sprint?.cancel();
    final JournalSave result;
    if (_editing) {
      result = await book.update(
        widget.entry!.id,
        text: _text,
        title: _pageTitle,
        style: _style,
      );
    } else {
      result = await book.save(
        _text,
        title: _pageTitle,
        kind: _p.id,
        style: _style,
      );
    }
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result.status) {
      case JournalSaveStatus.empty:
        _say('Write something first.');
        return;
      case JournalSaveStatus.tooLong:
        _say('That is longer than one page holds. Split it in two.');
        return;
      case JournalSaveStatus.failed:
        _say(
          'Could not save on this phone. Your words are still here. '
          'Free up some space and try again.',
        );
        return;
      case JournalSaveStatus.saved:
        break;
    }
    _done = true;
    _autosave?.cancel();
    await _drafts.clear(_p.id);
    if (!mounted) return;
    if (result.risk != RiskLevel.none) {
      await _showHelp();
    } else if (!_editing) {
      await finishPractice(context, ref, 'journal');
    }
    // Said after the screen has closed, so it is the first thing seen on the
    // list the page now belongs to.
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          book.unsynced > 0
              ? 'Saved on this phone. It will back up when it can.'
              : 'Saved to Your pages.',
        ),
      ),
    );
    if (mounted) Navigator.of(context).pop(true);
  }

  /// Clears what was picked up from the draft and starts over.
  Future<void> _startFresh() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start a fresh page?'),
        content: const Text('What you wrote here so far will be cleared.'),
        actions: [
          TextButton(
            key: const Key('fresh-keep'),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          TextButton(
            key: const Key('fresh-clear'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Start fresh'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    for (final c in [..._boxes, _title, _to]) {
      c.clear();
    }
    // Clearing the boxes started an autosave of the empty page: stop it.
    _autosave?.cancel();
    await _drafts.clear(_p.id);
    if (!mounted) return;
    setState(() {
      _pickedUp = false;
      _style = _p.style;
      _first = _snapshot();
    });
  }

  Future<void> _showHelp() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => MmThemed(
      child: Builder(
        builder: (context) => DecoratedBox(
          decoration: BoxDecoration(
            color: MmColors.of(context).surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: const SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: HelpCard(
                message:
                    'Your page is saved. If it feels like too much, you can '
                    'talk to someone right now.',
              ),
            ),
          ),
        ),
      ),
    ),
  );

  void _say(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave without saving?'),
        content: const Text('Your changes to this page will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep writing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return MmThemed(child: Builder(builder: _build));
  }

  Widget _build(BuildContext context) {
    final paper = paperOf(_style.paper);
    final dark = paper.id == 'night';
    final text = pageText(_style, paper.ink);
    final hint = text.copyWith(color: paper.faint);
    final align = _style.align == 'center' ? TextAlign.center : TextAlign.start;
    final label = TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.3,
      color: paper.faint,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: PopScope(
        // Always handled here, so a changed page can ask before it goes.
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final dirty = _editing && _changedFromStart && !_done;
          if (!dirty || await _confirmLeave()) {
            if (context.mounted) Navigator.of(context).pop();
          }
        },
        child: Scaffold(
          backgroundColor: paper.ground,
          resizeToAvoidBottomInset: true,
          body: SafeArea(
            child: Column(
              children: [
                _bar(context, paper),
                if (_sprinting || _sprintDone) _sprintBar(paper),
                Expanded(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(22, 6, 22, 40),
                    children: [
                      if (_pickedUp)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Picked up where you left off.',
                                  textAlign: align,
                                  style: label,
                                ),
                              ),
                              TextButton(
                                key: const Key('write-fresh'),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(0, 36),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  foregroundColor: paper.ink,
                                ),
                                onPressed: _startFresh,
                                child: const Text('Start fresh'),
                              ),
                            ],
                          ),
                        ),
                      if (widget.spark != null && !_editing)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Text(
                            widget.spark!,
                            textAlign: align,
                            style: hint.copyWith(fontStyle: FontStyle.italic),
                          ),
                        ),
                      if (!_editing && _p.askTo) ...[
                        _field(
                          key: const Key('write-to'),
                          controller: _to,
                          style: text,
                          hint: 'To whom?',
                          hintStyle: hint,
                          align: align,
                          lines: 1,
                          paper: paper,
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (!_structured && !(!_editing && _p.askTo)) ...[
                        _field(
                          key: const Key('write-title'),
                          controller: _title,
                          style: text.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: (text.fontSize ?? 17) + 2,
                          ),
                          hint: 'Title (optional)',
                          hintStyle: hint.copyWith(
                            fontSize: (text.fontSize ?? 17) + 2,
                          ),
                          align: align,
                          lines: 1,
                          paper: paper,
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (_structured)
                        for (final (i, s) in _p.sections.indexed) ...[
                          if (i > 0) const SizedBox(height: 22),
                          Text(s.title.toUpperCase(), style: label),
                          const SizedBox(height: 6),
                          _field(
                            key: Key('write-box-$i'),
                            controller: _boxes[i],
                            style: text,
                            hint: s.hint,
                            hintStyle: hint,
                            align: align,
                            lines: 3,
                            paper: paper,
                          ),
                        ]
                      else
                        _field(
                          key: const Key('write-body'),
                          controller: _boxes.first,
                          style: text,
                          hint: _p.hint,
                          hintStyle: hint,
                          align: align,
                          lines: 14,
                          paper: paper,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required Key key,
    required TextEditingController controller,
    required TextStyle style,
    required String hint,
    required TextStyle hintStyle,
    required TextAlign align,
    required int lines,
    required Paper paper,
  }) {
    return TextField(
      key: key,
      controller: controller,
      style: style,
      textAlign: align,
      minLines: lines,
      maxLines: lines == 1 ? 1 : null,
      keyboardType: lines == 1 ? TextInputType.text : TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      cursorColor: paper.ink,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: hintStyle,
        filled: false,
        isCollapsed: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 6),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
      ),
    );
  }

  Widget _bar(BuildContext context, Paper paper) {
    final small = TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontSize: 12.5,
      color: paper.faint,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            icon: Icon(Icons.arrow_back_rounded, color: paper.ink),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _p.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: paper.ink,
                  ),
                ),
                Text(
                  [
                    _words == 1 ? '1 word' : '$_words words',
                    if (_editing)
                      dayLabel(
                        journalDay(widget.entry!.createdAt),
                        DateTime.now(),
                      ),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: small,
                ),
              ],
            ),
          ),
          if (!_editing && _p.sprint && !_sprinting)
            IconButton(
              key: const Key('write-sprint'),
              tooltip: '5-minute sprint',
              icon: Icon(Icons.timer_outlined, color: paper.ink),
              onPressed: _startSprint,
            ),
          IconButton(
            key: const Key('write-look'),
            tooltip: 'Look of the page',
            icon: Icon(Icons.text_fields_rounded, color: paper.ink),
            onPressed: _openLook,
          ),
          if (_editing && ref.read(journalBookProvider) != null)
            PageMenu(
              entry: widget.entry!.copyWith(
                text: _text,
                title: _pageTitle,
                style: _style,
              ),
              book: ref.read(journalBookProvider)!,
              iconColor: paper.ink,
              onChanged: () {
                if (mounted) setState(() {});
              },
              onDeleted: () {
                _done = true;
                if (mounted) Navigator.of(context).pop(true);
              },
            ),
          const SizedBox(width: 2),
          FilledButton(
            key: const Key('write-save'),
            style: FilledButton.styleFrom(
              backgroundColor: paper.ink,
              foregroundColor: paper.ground,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      ),
    );
  }

  Widget _sprintBar(Paper paper) {
    final String line;
    if (_sprintDone) {
      line = 'Time. Finish your line, then save.';
    } else {
      final m = _left ~/ 60;
      final s = (_left % 60).toString().padLeft(2, '0');
      line = _idle >= 6
          ? '$m:$s left. Keep your hand moving. No need to be right.'
          : '$m:$s left. Just keep writing.';
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 12, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              line,
              key: const Key('write-sprint-line'),
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: paper.faint,
              ),
            ),
          ),
          if (_sprinting)
            TextButton(
              onPressed: _stopSprint,
              child: Text('Stop', style: TextStyle(color: paper.faint)),
            ),
        ],
      ),
    );
  }
}
