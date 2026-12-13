import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import 'share_card.dart';

/// Asks first, then deletes [e] and says so. Returns true when it is gone.
///
/// With [offerUndo] the message carries an Undo button; the list the page
/// came from is refreshed through [onChanged] either way.
Future<bool> deletePageFlow(
  BuildContext context,
  JournalBook book,
  JournalEntry e, {
  required VoidCallback onChanged,
  bool offerUndo = true,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete this page?'),
      content: Text(
        '"${entryTitle(e, max: 40)}" will be removed from this phone and '
        'from your account.',
      ),
      actions: [
        TextButton(
          key: const Key('delete-keep'),
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep it'),
        ),
        TextButton(
          key: const Key('delete-confirm'),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (sure != true) return false;
  final ok = await book.delete(e.id);
  onChanged();
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(ok ? 'Page deleted.' : 'Could not delete that page.'),
      action: ok && offerUndo
          ? SnackBarAction(
              label: 'Undo',
              onPressed: () async {
                await book.undoDelete();
                onChanged();
              },
            )
          : null,
    ),
  );
  return ok;
}

/// Pins or unpins a page and says so when that did not work.
Future<void> pinPageFlow(
  BuildContext context,
  JournalBook book,
  JournalEntry e, {
  required VoidCallback onChanged,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final ok = await book.setPinned(e.id, !_pinned(book, e));
  onChanged();
  if (!ok) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not pin that page.')),
    );
  }
}

bool _pinned(JournalBook book, JournalEntry e) {
  for (final x in book.entries) {
    if (x.id == e.id) return x.pinned;
  }
  return e.pinned;
}

/// The three-dot menu for one saved page: pin, share, delete.
class PageMenu extends StatelessWidget {
  const PageMenu({
    super.key,
    required this.entry,
    required this.book,
    required this.onChanged,
    this.onDeleted,
    this.iconColor,
  });

  /// The page as it should be shared. Its id picks the saved page.
  final JournalEntry entry;
  final JournalBook book;

  /// Called after anything that changed the list.
  final VoidCallback onChanged;

  /// Called after the page was deleted; the editor closes itself here.
  final VoidCallback? onDeleted;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final pinned = _pinned(book, entry);
    return PopupMenuButton<int>(
      key: Key('page-menu-${entry.id}'),
      tooltip: 'More',
      icon: Icon(Icons.more_vert_rounded, size: 20, color: iconColor),
      onSelected: (v) async {
        switch (v) {
          case 0:
            await pinPageFlow(context, book, entry, onChanged: onChanged);
          case 1:
            sharePageText(entry);
          case 2:
            final ok = await sharePageImage(context, entry);
            if (!ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Could not make the picture. Share as text instead.',
                  ),
                ),
              );
            }
          default:
            final gone = await deletePageFlow(
              context,
              book,
              entry,
              onChanged: onChanged,
              offerUndo: onDeleted == null,
            );
            if (gone) onDeleted?.call();
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 0, child: Text(pinned ? 'Unpin' : 'Pin to top')),
        const PopupMenuItem(value: 1, child: Text('Share as text')),
        const PopupMenuItem(value: 2, child: Text('Share as picture')),
        const PopupMenuItem(value: 3, child: Text('Delete')),
      ],
    );
  }
}

/// A notice that some pages are only on this phone so far, with a way to
/// try the backup again. Draws nothing when everything is backed up.
class SyncNotice extends StatefulWidget {
  const SyncNotice({super.key, required this.book, required this.onChanged});

  final JournalBook? book;
  final VoidCallback onChanged;

  @override
  State<SyncNotice> createState() => _SyncNoticeState();
}

class _SyncNoticeState extends State<SyncNotice> {
  bool _trying = false;

  Future<void> _retry() async {
    setState(() => _trying = true);
    try {
      await widget.book?.open();
    } catch (_) {
      // The notice stays; the pages are still on the phone.
    }
    if (!mounted) return;
    setState(() => _trying = false);
    widget.onChanged();
  }

  static String _why(Object? problem) {
    if (problem is FirebaseException && problem.code == 'permission-denied') {
      return 'Your account did not accept them yet (permission denied).';
    }
    return 'Waiting for a connection to your account.';
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final waiting = book?.unsynced ?? 0;
    if (book == null || waiting == 0) return const SizedBox.shrink();
    final c = MmColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        key: const Key('sync-notice'),
        decoration: BoxDecoration(
          color: c.surface2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.line),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(Icons.cloud_off_rounded, size: 20, color: c.muted),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      waiting == 1
                          ? '1 change is only on this phone'
                          : '$waiting changes are only on this phone',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'They are safe here. ${_why(book.syncProblem)}',
                      style: TextStyle(
                        color: c.muted,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                key: const Key('sync-retry'),
                style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: _trying ? null : _retry,
                child: Text(_trying ? 'Trying…' : 'Try again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
