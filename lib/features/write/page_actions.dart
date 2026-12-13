import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/nav.dart';
import '../irene/irene_chat.dart' show IreneTopic;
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

/// The three-dot menu for one saved page: talk to Irene, pin, share, delete.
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
          case 4:
            Nav.push(
              '/chat',
              extra: IreneTopic(title: entry.title, text: entry.text),
            );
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
        const PopupMenuItem(value: 4, child: Text('Talk to Irene about this')),
        PopupMenuItem(value: 0, child: Text(pinned ? 'Unpin' : 'Pin to top')),
        const PopupMenuItem(value: 1, child: Text('Share as text')),
        const PopupMenuItem(value: 2, child: Text('Share as picture')),
        const PopupMenuItem(value: 3, child: Text('Delete')),
      ],
    );
  }
}
