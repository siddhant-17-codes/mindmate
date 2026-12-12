import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_themed.dart';
import '../practices/moment_page.dart' show journalBookProvider;
import 'page_tile.dart';
import 'share_card.dart';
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await _book?.open();
    } catch (_) {
      // Shown as an empty list; nothing else to do offline.
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(JournalEntry e) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => WriteEditorPage(entry: e)),
    );
    if (mounted) setState(() {});
  }

  Future<void> _delete(JournalEntry e) async {
    final book = _book;
    if (book == null) return;
    final ok = await book.delete(e.id);
    if (!mounted) return;
    setState(() {});
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? 'Page deleted.' : 'Could not delete that page.'),
        action: ok
            ? SnackBarAction(
                label: 'Undo',
                onPressed: () async {
                  await book.undoDelete();
                  if (mounted) setState(() {});
                },
              )
            : null,
      ),
    );
  }

  Future<void> _pin(JournalEntry e) async {
    final ok = await _book?.setPinned(e.id, !e.pinned) ?? false;
    if (!mounted) return;
    setState(() {});
    if (!ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not pin that page.')));
    }
  }

  Future<void> _sharePicture(JournalEntry e) async {
    final ok = await sharePageImage(context, e);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not make the picture. Share as text instead.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
            menu: _Menu(
              entry: e,
              onPin: () => _pin(e),
              onText: () => sharePageText(e),
              onPicture: () => _sharePicture(e),
              onDelete: () => _delete(e),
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
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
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

class _Menu extends StatelessWidget {
  const _Menu({
    required this.entry,
    required this.onPin,
    required this.onText,
    required this.onPicture,
    required this.onDelete,
  });

  final JournalEntry entry;
  final VoidCallback onPin;
  final VoidCallback onText;
  final VoidCallback onPicture;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      key: Key('page-menu-${entry.id}'),
      tooltip: 'More',
      icon: const Icon(Icons.more_vert_rounded, size: 20),
      onSelected: (v) => switch (v) {
        0 => onPin(),
        1 => onText(),
        2 => onPicture(),
        _ => onDelete(),
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 0, child: Text(entry.pinned ? 'Unpin' : 'Pin to top')),
        const PopupMenuItem(value: 1, child: Text('Share as text')),
        const PopupMenuItem(value: 2, child: Text('Share as picture')),
        const PopupMenuItem(value: 3, child: Text('Delete')),
      ],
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
