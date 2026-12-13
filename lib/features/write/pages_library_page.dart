import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_themed.dart';
import '../practices/moment_page.dart' show journalBookProvider;
import 'page_tile.dart';
import 'page_actions.dart';
import 'write_editor_page.dart';
import 'write_style.dart';

/// All the pages a person has written: search, filter by purpose, pinned
/// first, then newest first and grouped by day.
class PagesLibraryPage extends ConsumerStatefulWidget {
  const PagesLibraryPage({super.key, this.now});

  /// Now, for tests.
  final DateTime? now;

  @override
  ConsumerState<PagesLibraryPage> createState() => _PagesLibraryPageState();
}

class _PagesLibraryPageState extends ConsumerState<PagesLibraryPage> {
  final _search = TextEditingController();
  String? _kind;
  bool _loading = true;

  JournalBook? get _book => ref.read(journalBookProvider);

  Timer? _backup;
  bool _backing = false;

  @override
  void initState() {
    super.initState();
    _load();
    _backup = Timer.periodic(const Duration(seconds: 15), (_) => _backUp());
  }

  /// Quietly sends pages that are still only on the phone.
  Future<void> _backUp() async {
    final book = _book;
    if (_backing || book == null || book.unsynced == 0) return;
    _backing = true;
    try {
      await book.open();
    } catch (_) {
      // Tried again in a few seconds.
    }
    _backing = false;
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    try {
      await _book?.open(
        onEarly: () {
          if (mounted) setState(() => _loading = false);
        },
      );
    } catch (_) {
      // Shown as an empty list; nothing else to do offline.
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _backup?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(JournalEntry e) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => WriteEditorPage(entry: e)),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Another sign-in, or the account arriving a moment after the screen,
    // gives a new journal: load it, or its pages would never show.
    ref.listen<JournalBook?>(journalBookProvider, (before, now) {
      if (now != null && !identical(before, now)) _load();
    });
    return MmThemed(child: Builder(builder: _build));
  }

  Widget _build(BuildContext context) {
    final c = MmColors.of(context);
    final book = _book;
    final now = widget.now ?? DateTime.now();
    final all = book?.entries ?? const <JournalEntry>[];
    final kinds = [
      for (final p in writingPurposes)
        if (all.any((e) => e.kind == p.id)) p,
    ];
    if (_kind != null && !kinds.any((p) => p.id == _kind)) _kind = null;
    final found = book?.find(query: _search.text, kind: _kind) ?? const [];

    final rows = <Widget>[];
    String? group;
    for (final e in found) {
      final g = e.pinned ? 'Pinned' : dayLabel(journalDay(e.createdAt), now);
      if (g != group) {
        group = g;
        rows.add(
          Padding(
            padding: EdgeInsets.fromLTRB(4, rows.isEmpty ? 0 : 18, 0, 8),
            child: Text(
              g,
              style: TextStyle(
                color: c.muted,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        );
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: PageTile(
            entry: e,
            onTap: () => _open(e),
            menu: book == null
                ? null
                : PageMenu(
                    entry: e,
                    book: book,
                    onChanged: () {
                      if (mounted) setState(() {});
                    },
                  ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Your pages')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
              children: [
                TextField(
                  key: const Key('pages-search'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search your pages',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(_search.clear),
                          ),
                  ),
                ),
                if (kinds.length > 1) ...[
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _KindChip(
                          label: 'All',
                          picked: _kind == null,
                          onTap: () => setState(() => _kind = null),
                        ),
                        for (final p in kinds)
                          _KindChip(
                            label: p.title,
                            picked: _kind == p.id,
                            onTap: () => setState(() => _kind = p.id),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                if (all.isEmpty)
                  _Empty(
                    icon: Icons.edit_note_rounded,
                    line: 'No pages yet.',
                    sub: 'Pages you save in Write it down are kept here.',
                  )
                else if (found.isEmpty)
                  _Empty(
                    icon: Icons.search_off_rounded,
                    line: 'Nothing matches.',
                    sub: 'Try fewer words, or pick All.',
                  )
                else
                  ...rows,
              ],
            ),
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({
    required this.label,
    required this.picked,
    required this.onTap,
  });

  final String label;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: picked,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: c.button,
        labelStyle: TextStyle(
          color: picked ? c.onButton : c.text,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        backgroundColor: c.surface2,
        side: BorderSide(color: picked ? c.button : c.line),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.line, required this.sub});

  final IconData icon;
  final String line;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 40, color: c.faint),
          const SizedBox(height: 10),
          Text(line, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(sub, style: TextStyle(color: c.muted), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
