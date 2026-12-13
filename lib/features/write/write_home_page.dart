import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_button.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import '../../ui/sky_header.dart';
import '../practices/moment_page.dart' show journalBookProvider;
import '../practices/practice_widgets.dart';
import 'draft_store.dart';
import 'page_actions.dart';
import 'page_tile.dart';
import 'pages_library_page.dart';
import 'write_editor_page.dart';
import 'write_style.dart';

/// "Write it down": choose what to write (a blank page, a worry to
/// reframe, a poem, a letter you will not send…), get a spark, or go back
/// to a page you wrote.
class WriteHomePage extends ConsumerStatefulWidget {
  const WriteHomePage({super.key, this.now});

  /// Now, for tests.
  final DateTime? now;

  @override
  ConsumerState<WriteHomePage> createState() => _WriteHomePageState();
}

class _WriteHomePageState extends ConsumerState<WriteHomePage> {
  late String _spark = sparkForDay(widget.now ?? DateTime.now());
  bool _loading = true;

  /// Purposes with words written but not saved yet.
  Set<String> _drafts = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await ref
          .read(journalBookProvider)
          ?.open(
            onEarly: () {
              if (mounted) setState(() => _loading = false);
            },
          );
    } catch (_) {
      // The list stays empty; writing still works.
    }
    await _loadDrafts();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadDrafts() async {
    try {
      final kinds = await ref.read(draftStoreProvider).kinds();
      if (mounted) setState(() => _drafts = kinds);
    } catch (_) {
      // No draft marks; writing still works.
    }
  }

  Future<void> _write(WritingPurpose p, {String? spark}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WriteEditorPage(purpose: p, spark: spark),
      ),
    );
    if (mounted) setState(() {});
    await _loadDrafts();
  }

  Future<void> _library() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => PagesLibraryPage(now: widget.now)),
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
    final text = Theme.of(context).textTheme;
    final book = ref.watch(journalBookProvider);
    final pages = book?.entries ?? const <JournalEntry>[];
    final recent = book?.find().take(3).toList() ?? const <JournalEntry>[];
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 48),
        children: [
          SkyHeader(
            padding: const EdgeInsets.fromLTRB(8, 4, 20, 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Write it down', style: text.headlineMedium),
                      const SizedBox(height: 6),
                      Text(
                        'Poems, worries, letters, lists. Whatever is on your '
                        'mind, in your own page.',
                        style: TextStyle(color: c.muted, fontSize: 14, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -26),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SparkCard(
                    spark: _spark,
                    onAnother: () => setState(
                      () => _spark = nextSpark(
                        _spark,
                        DateTime.now().microsecondsSinceEpoch,
                      ),
                    ),
                    onWrite: () =>
                        _write(purposeById('free'), spark: _spark),
                  ),
                  const SectionHeading(
                    title: 'What do you want to write?',
                    subtitle: 'Each one is a gentle shape for the page.',
                  ),
                  LayoutBuilder(
                    builder: (context, box) {
                      final w = (box.maxWidth - 10) / 2;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final p in writingPurposes)
                            SizedBox(
                              width: w,
                              child: _PurposeTile(
                                purpose: p,
                                hasDraft: _drafts.contains(p.id),
                                onTap: () => _write(p),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  SectionHeading(
                    title: 'Your pages',
                    subtitle: _loading
                        ? 'Opening…'
                        : pages.isEmpty
                        ? 'Nothing here yet.'
                        : pages.length == 1
                        ? '1 page'
                        : '${pages.length} pages',
                    onSeeAll: pages.isEmpty ? null : _library,
                  ),
                  SyncNotice(
                    book: book,
                    onChanged: () {
                      if (mounted) setState(() {});
                    },
                  ),
                  for (final e in recent) ...[
                    PageTile(
                      entry: e,
                      menu: book == null
                          ? null
                          : PageMenu(
                              entry: e,
                              book: book,
                              onChanged: () {
                                if (mounted) setState(() {});
                              },
                            ),
                      onTap: () async {
                        await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => WriteEditorPage(entry: e),
                          ),
                        );
                        if (mounted) setState(() {});
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (!_loading && pages.isEmpty)
                    MmCard(
                      child: Row(
                        children: [
                          Icon(Icons.edit_note_rounded, color: c.accent),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Your first page will appear here.',
                              style: TextStyle(color: c.muted, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (pages.length > 3)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: MmButton.secondary(
                        label: 'All pages',
                        onPressed: _library,
                      ),
                    ),
                  const SizedBox(height: 22),
                  const _PrivacyNote(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SparkCard extends StatelessWidget {
  const _SparkCard({
    required this.spark,
    required this.onAnother,
    required this.onWrite,
  });

  final String spark;
  final VoidCallback onAnother;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return MmCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'NEED A SPARK?',
            style: TextStyle(
              color: c.muted,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            spark,
            key: const Key('spark-text'),
            style: const TextStyle(
              fontFamily: 'Fraunces',
              fontSize: 19,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 4,
            children: [
              TextButton.icon(
                key: const Key('spark-another'),
                style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: onAnother,
                icon: const Icon(Icons.shuffle_rounded, size: 18),
                label: const Text('Another'),
              ),
              FilledButton(
                key: const Key('spark-write'),
                style: FilledButton.styleFrom(
                  backgroundColor: c.button,
                  foregroundColor: c.onButton,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                onPressed: onWrite,
                child: const Text('Write about this'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PurposeTile extends StatelessWidget {
  const _PurposeTile({
    required this.purpose,
    required this.onTap,
    this.hasDraft = false,
  });

  final WritingPurpose purpose;
  final VoidCallback onTap;

  /// Words were started here and not saved yet.
  final bool hasDraft;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return Semantics(
      button: true,
      label: '${purpose.title}. ${purpose.blurb}',
      excludeSemantics: true,
      child: Material(
        color: c.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: c.line),
        ),
        child: InkWell(
          key: Key('purpose-${purpose.id}'),
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          // Every tile the same height, whatever the words.
          child: Container(
            height: 118,
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(purposeIcon(purpose.icon), color: c.moonLit, size: 22),
                    const Spacer(),
                    if (hasDraft)
                      Container(
                        key: Key('draft-${purpose.id}'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: c.line),
                        ),
                        child: Text(
                          'Draft',
                          style: TextStyle(
                            color: c.muted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  purpose.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                // Two lines tall for every tile, so the titles line up.
                SizedBox(
                  height: 31,
                  child: Text(
                    purpose.blurb,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.muted, fontSize: 11.5, height: 1.3),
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

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  void _explain(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('How your pages are kept'),
        content: const Text(
          'They are saved on this phone first, then backed up to your '
          'MindMate account.\n\n'
          'Only you can open them. They are not end-to-end encrypted, so '
          'leave passwords and card numbers out.\n\n'
          'Delete a page any time. Deleting your account removes them all.\n\n'
          'To speak instead of type, tap the microphone on your keyboard.',
          style: TextStyle(height: 1.45),
        ),
        actions: [
          TextButton(
            key: const Key('privacy-close'),
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return InkWell(
      key: const Key('privacy-note'),
      borderRadius: BorderRadius.circular(12),
      onTap: () => _explain(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.lock_outline_rounded, size: 16, color: c.faint),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Private to you. See how your pages are kept.',
                style: TextStyle(
                  color: c.faint,
                  fontSize: 12.5,
                  decoration: TextDecoration.underline,
                  decorationColor: c.faint,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
