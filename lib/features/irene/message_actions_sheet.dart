import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_themed.dart';
import 'irene_chat.dart';
import 'past_chats_sheet.dart';

/// What the person chose to do with one message.
enum MessageAction { copy, edit, delete }

/// The actions for one message, from a long press. [canChange] is false
/// while Irene is still writing, when only copying makes sense.
Future<MessageAction?> showMessageActions(
  BuildContext context, {
  required IreneMessage message,
  required bool canChange,
}) {
  return showModalBottomSheet<MessageAction>(
    context: context,
    backgroundColor: Colors.transparent,
    builder:
        (_) => MmThemed(
          child: _MessageActions(message: message, canChange: canChange),
        ),
  );
}

/// Asks before a message is deleted; true when the person confirms.
Future<bool> confirmDeleteMessage(BuildContext context) {
  return confirmIreneDelete(
    context,
    title: 'Delete this message?',
    body:
        'It is removed from this phone and from your account, and Irene '
        'will no longer see it. This cannot be undone.',
    action: 'Delete',
  );
}

/// Copies a message as clean text.
Future<void> copyIreneMessage(BuildContext context, IreneMessage m) async {
  if (m.text.trim().isEmpty) return;
  await Clipboard.setData(
    ClipboardData(text: m.isUser ? m.text : ireneTextPlain(m.text)),
  );
  HapticFeedback.selectionClick();
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text('Copied'),
        duration: Duration(milliseconds: 1400),
      ),
    );
}

class _MessageActions extends StatelessWidget {
  const _MessageActions({required this.message, required this.canChange});

  final IreneMessage message;
  final bool canChange;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final preview = ireneTextPlain(message.text).replaceAll(RegExp(r'\s+'), ' ');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).bottomSheetTheme.backgroundColor ?? c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: c.surface2,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.line),
                ),
                child: Row(
                  children: [
                    Icon(
                      message.isUser
                          ? Icons.person_outline_rounded
                          : Icons.auto_awesome_outlined,
                      size: 16,
                      color: c.moonLit,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.muted,
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _Tile(
                key: const Key('msg-copy'),
                icon: Icons.copy_rounded,
                label: 'Copy',
                onTap: () => Navigator.pop(context, MessageAction.copy),
              ),
              if (message.isUser && canChange)
                _Tile(
                  key: const Key('msg-edit'),
                  icon: Icons.edit_outlined,
                  label: 'Edit and resend',
                  hint: 'Irene answers again from here',
                  onTap: () => Navigator.pop(context, MessageAction.edit),
                ),
              if (canChange)
                _Tile(
                  key: const Key('msg-delete'),
                  icon: Icons.delete_outline_rounded,
                  label: 'Delete message',
                  hint: 'Removed for you and for Irene',
                  color: const Color(0xFFE5484D),
                  onTap: () => Navigator.pop(context, MessageAction.delete),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.hint,
    this.color,
  });

  final IconData icon;
  final String label;
  final String? hint;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 21, color: color ?? c.text),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: color ?? c.text,
                    ),
                  ),
                  if (hint != null)
                    Text(
                      hint!,
                      style: TextStyle(fontSize: 12.5, color: c.muted),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
