import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_themed.dart';
import 'irene_history_store.dart';

/// Earlier conversations with Irene, newest first. Returns the id of the
/// one the person chose to open, or null.
Future<String?> showPastChats(BuildContext context, {String? openId}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => MmThemed(child: PastChatsSheet(openId: openId)),
  );
}

class PastChatsSheet extends ConsumerWidget {
  const PastChatsSheet({super.key, this.openId});

  /// The conversation already on screen; not listed.
  final String? openId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = MmColors.of(context);
    final history = ref.watch(ireneHistoryProvider).valueOrNull;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).bottomSheetTheme.backgroundColor ?? c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.8,
          ),
          child:
              history == null
                  ? const SizedBox(
                    height: 160,
                    child: Center(child: CircularProgressIndicator()),
                  )
                  : ListenableBuilder(
                    listenable: history,
                    builder: (context, _) => _list(context, c, history),
                  ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, MmColors c, IreneHistory history) {
    final past = history.archive.past(exceptId: openId);
    final today = history.now();
    return Column(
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
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 4),
          child: Text(
            'Past chats',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
          child: Text(
            'Open one to read it or carry on where you left off.',
            style: TextStyle(color: c.muted, fontSize: 13),
          ),
        ),
        if (past.isEmpty)
          Padding(
            key: const Key('irene-past-empty'),
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
            child: Text(
              'Nothing here yet. When you start fresh, your earlier chat is '
              'kept here.',
              style: TextStyle(color: c.faint, fontSize: 14, height: 1.45),
            ),
          )
        else
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              itemCount: past.length,
              itemBuilder:
                  (context, i) => _Row(
                    key: Key('irene-past-$i'),
                    conversation: past[i],
                    today: today,
                    onOpen: () => Navigator.pop(context, past[i].id),
                    onDelete: () => _delete(context, history, past[i]),
                  ),
            ),
          ),
      ],
    );
  }

  Future<void> _delete(
    BuildContext context,
    IreneHistory history,
    IreneConversation conversation,
  ) async {
    final yes = await confirmIreneDelete(
      context,
      title: 'Delete this chat?',
      body:
          'It is removed from this phone and from your account. This cannot '
          'be undone.',
    );
    if (yes) history.remove(conversation.id);
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.conversation,
    required this.today,
    required this.onOpen,
    required this.onDelete,
  });

  final IreneConversation conversation;
  final DateTime today;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final page = conversation.topicTitle;
    final count = conversation.entries.where((e) => !e.deleted).length;
    final when = ireneWhen(conversation.updatedAt, today);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 0, 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: c.surface2,
                shape: BoxShape.circle,
                border: Border.all(color: c.line),
              ),
              child: Icon(
                page != null
                    ? Icons.description_outlined
                    : Icons.chat_bubble_outline_rounded,
                size: 18,
                color: c.moonLit,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    page != null && page.isNotEmpty
                        ? 'About "$page"'
                        : conversation.preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$when · $count message${count == 1 ? '' : 's'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.muted, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Delete this chat',
              onPressed: onDelete,
              icon: Icon(Icons.delete_outline_rounded, color: c.faint),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks before deleting; true when the person confirms.
Future<bool> confirmIreneDelete(
  BuildContext context, {
  required String title,
  required String body,
  String action = 'Delete',
}) async {
  final c = MmColors.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder:
        (_) => MmThemed(
          child: AlertDialog(
            backgroundColor: c.surface,
            title: Text(title),
            content: Text(body, style: TextStyle(color: c.muted, height: 1.45)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep'),
              ),
              TextButton(
                key: const Key('irene-confirm-delete'),
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFE5484D),
                ),
                child: Text(action),
              ),
            ],
          ),
        ),
  );
  return yes ?? false;
}
