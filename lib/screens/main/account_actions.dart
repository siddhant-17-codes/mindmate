import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mindmate/features/reminders/reminders.dart';
import 'package:mindmate/ui/mm_button.dart';
import 'package:mindmate/ui/mm_text_field.dart';
import 'package:mindmate/ui/notify.dart';
import 'package:mindmate/services/firebase/account_service.dart';
import 'package:mindmate/utils/indicator.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const _deleteWord = 'DELETE';

enum _ExportChoice { save, share }

/// Collects everything MindMate holds about the person as JSON, then lets
/// them either save it to their phone (the system "Save as" screen, so it can
/// go to Downloads) or share it. The clipboard was used before, but any app
/// can read it, and a share sheet alone is no help on a phone with few apps.
Future<void> exportMyData() async {
  Indicator.showLoading();
  final String json;
  try {
    json = await AccountService().exportJson();
  } catch (_) {
    Indicator.closeLoading();
    snack(
      'Could not export your data',
      'Check your connection and try again.',
    );
    return;
  }
  Indicator.closeLoading();

  final choice = await showAppDialog<_ExportChoice>(exportChoiceDialog);
  if (choice == _ExportChoice.save) {
    await _saveExport(json);
  } else if (choice == _ExportChoice.share) {
    await _shareExport(json);
  }
}

/// The choice shown once the export is ready: save, share, or cancel.
Widget exportChoiceDialog(BuildContext dialogContext) => AlertDialog(
  title: const Text('Export your data'),
  content: const Text(
    'Your data is ready as a JSON file. Save it on this phone, or share it '
    'with another app.',
  ),
  actionsAlignment: MainAxisAlignment.center,
  actionsOverflowDirection: VerticalDirection.down,
  actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
  actions: [
    SizedBox(
      width: double.infinity,
      child: MmButton.primary(
        label: 'Save to my phone',
        onPressed: () => Navigator.of(dialogContext).pop(_ExportChoice.save),
      ),
    ),
    const SizedBox(height: 8),
    SizedBox(
      width: double.infinity,
      child: MmButton.secondary(
        label: 'Share…',
        onPressed: () => Navigator.of(dialogContext).pop(_ExportChoice.share),
      ),
    ),
    TextButton(
      onPressed: () => Navigator.of(dialogContext).pop(),
      child: const Text('Cancel'),
    ),
  ],
);

/// Opens the system "Save as" screen. A result means the system wrote the
/// file; no result means the person backed out, so nothing is claimed.
Future<void> _saveExport(String json) async {
  final name = exportFileName(DateTime.now());
  try {
    final Object? saved = await FilePicker.platform.saveFile(
      dialogTitle: 'Save your MindMate data',
      fileName: name,
      bytes: Uint8List.fromList(utf8.encode(json)),
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (saved == null) return;
    snack(
      'Saved',
      '$name is on your phone, in the folder you chose.',
    );
  } catch (e) {
    debugPrint('Export save failed: $e');
    snack(
      'Could not save the file',
      'Try again, or use Share instead. (${e.runtimeType})',
    );
  }
}

/// Writes the JSON to a private temporary file and opens the share sheet.
Future<void> _shareExport(String json) async {
  File? file;
  try {
    final folder = await getTemporaryDirectory();
    file = File('${folder.path}/${exportFileName(DateTime.now())}');
    await file.writeAsString(json, flush: true);
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'My MindMate data',
      ),
    );
    if (result.status == ShareResultStatus.success) {
      snack('Shared', 'Your copy was sent where you chose.');
    }
  } catch (_) {
    snack('Could not share the file', 'Try Save to my phone instead.');
  } finally {
    // The share sheet works on its own copy; do not leave ours behind.
    try {
      if (file != null && await file.exists()) await file.delete();
    } catch (_) {}
  }
}

/// Asks for confirmation, checks identity again, then deletes the data and
/// the account. The auth listener sends the person back to the welcome page.
Future<void> deleteMyAccount() async {
  final service = AccountService();

  // The dialog answers with the typed password (empty for a Google
  // account), or null when the person keeps their account.
  final typedPassword = await showAppDialog<String>(
    (_) => DeleteAccountDialog(needsPassword: service.usesPassword),
  );
  if (typedPassword == null) return;

  Indicator.showLoading();
  try {
    await service.confirmIdentity(password: typedPassword);
    await service.deleteAccount();
    await clearReminder();
    Indicator.closeLoading();
    snack('Account deleted', 'Everything has been removed.');
  } on ReauthCancelled {
    Indicator.closeLoading();
  } on FirebaseAuthException catch (e) {
    Indicator.closeLoading();
    final wrongPassword =
        e.code == 'wrong-password' ||
        e.code == 'invalid-credential' ||
        e.code == 'missing-password';
    snack(
      'Nothing was deleted',
      wrongPassword
          ? 'That password did not match. Try again.'
          : 'Could not confirm it is you. Try again.',
    );
  } catch (_) {
    Indicator.closeLoading();
    snack(
      'Something went wrong',
      'Check your connection and try again. If your data was already '
          'removed, deleting again will finish the job.',
    );
  }
}

/// Asks the person to type DELETE (and their password) before anything is
/// removed. Closes with the password, or with nothing to keep the account.
class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key, required this.needsPassword});

  final bool needsPassword;

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final _confirmation = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _confirmation.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready =
        _confirmation.text.trim() == _deleteWord &&
        (!widget.needsPassword || _password.text.isNotEmpty);
    return AlertDialog(
      title: const Text('Delete your account?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This permanently deletes your account and everything in it: '
              'check-ins, journal, screenings and chats. It cannot be undone. '
              'Export your data first if you want a copy.',
            ),
            const SizedBox(height: 20),
            MmTextField(
              label: 'Type $_deleteWord to confirm',
              controller: _confirmation,
              onChanged: (_) => setState(() {}),
            ),
            if (widget.needsPassword) ...[
              const SizedBox(height: 16),
              MmTextField(
                label: 'Your password',
                controller: _password,
                password: true,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowDirection: VerticalDirection.down,
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      actions: [
        SizedBox(
          width: double.infinity,
          child: MmButton.primary(
            label: 'Keep my account',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: MmButton.danger(
            label: 'Delete everything',
            onPressed: ready
                ? () => Navigator.of(context).pop(_password.text)
                : null,
          ),
        ),
      ],
    );
  }
}
