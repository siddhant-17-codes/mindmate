import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mindmate/services/custom_colors.dart';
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
    Get.snackbar(
      'Could not export your data',
      'Check your connection and try again.',
    );
    return;
  }
  Indicator.closeLoading();

  final choice = await Get.dialog<_ExportChoice>(
    AlertDialog(
      title: const Text('Export your data'),
      content: const Text(
        'Your data is ready as a JSON file. Save it on this phone, or share '
        'it with another app.',
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Get.back(result: _ExportChoice.share),
          child: const Text('Share…'),
        ),
        TextButton(
          onPressed: () => Get.back(result: _ExportChoice.save),
          child: const Text('Save to my phone'),
        ),
      ],
    ),
  );
  if (choice == _ExportChoice.save) {
    await _saveExport(json);
  } else if (choice == _ExportChoice.share) {
    await _shareExport(json);
  }
}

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
    Get.snackbar(
      'Saved',
      '$name is on your phone, in the folder you chose.',
    );
  } catch (e) {
    debugPrint('Export save failed: $e');
    Get.snackbar(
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
      Get.snackbar('Shared', 'Your copy was sent where you chose.');
    }
  } catch (_) {
    Get.snackbar('Could not share the file', 'Try Save to my phone instead.');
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
  final confirmation = TextEditingController();
  final password = TextEditingController();
  final needsPassword = service.usesPassword;

  final agreed = await Get.dialog<bool>(
    StatefulBuilder(
      builder: (context, setState) {
        final ready =
            confirmation.text.trim() == _deleteWord &&
            (!needsPassword || password.text.isNotEmpty);
        return AlertDialog(
          title: const Text('Delete your account?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This permanently deletes your account and everything in '
                  'it: check-ins, journal, screenings and chats. It cannot '
                  'be undone. Export your data first if you want a copy.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: confirmation,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Type $_deleteWord to confirm',
                  ),
                ),
                if (needsPassword)
                  TextField(
                    controller: password,
                    obscureText: true,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Your password',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Keep my account'),
            ),
            TextButton(
              onPressed: ready ? () => Get.back(result: true) : null,
              child: const Text(
                'Delete everything',
                style: TextStyle(color: Color(0xFFB4513F)),
              ),
            ),
          ],
        );
      },
    ),
  );

  // The controllers are left for the garbage collector on purpose: the
  // dialog is still fading out and would trip over a disposed controller.
  if (agreed != true) return;
  final typedPassword = password.text;

  Indicator.showLoading();
  try {
    await service.confirmIdentity(password: typedPassword);
    await service.deleteAccount();
    Indicator.closeLoading();
    Get.snackbar('Account deleted', 'Everything has been removed.');
  } on ReauthCancelled {
    Indicator.closeLoading();
  } on FirebaseAuthException catch (e) {
    Indicator.closeLoading();
    final wrongPassword =
        e.code == 'wrong-password' ||
        e.code == 'invalid-credential' ||
        e.code == 'missing-password';
    Get.snackbar(
      'Nothing was deleted',
      wrongPassword
          ? 'That password did not match. Try again.'
          : 'Could not confirm it is you. Try again.',
    );
  } catch (_) {
    Indicator.closeLoading();
    Get.snackbar(
      'Something went wrong',
      'Check your connection and try again. If your data was already '
          'removed, deleting again will finish the job.',
    );
  }
}

/// The two buttons shown at the bottom of the profile page.
class AccountDataSection extends StatelessWidget {
  const AccountDataSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        children: [
          OutlinedButton.icon(
            onPressed: exportMyData,
            icon: Icon(Icons.download_outlined, color: CustomColors.appGreen),
            label: const Text('Export my data'),
          ),
          TextButton(
            onPressed: deleteMyAccount,
            child: const Text(
              'Delete my account',
              style: TextStyle(color: Color(0xFFB4513F)),
            ),
          ),
        ],
      ),
    );
  }
}
