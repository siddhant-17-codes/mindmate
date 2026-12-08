import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mindmate/services/custom_colors.dart';
import 'package:mindmate/services/firebase/account_service.dart';
import 'package:mindmate/utils/indicator.dart';

const _deleteWord = 'DELETE';

/// Copies everything MindMate holds about the person to the clipboard as
/// JSON, so they can paste it into Notes or an email and keep a copy.
Future<void> exportMyData() async {
  Indicator.showLoading();
  try {
    final json = await AccountService().exportJson();
    await Clipboard.setData(ClipboardData(text: json));
    Indicator.closeLoading();
    Get.snackbar(
      'Your data is copied',
      'Paste it into Notes or an email to keep a copy.',
    );
  } catch (_) {
    Indicator.closeLoading();
    Get.snackbar(
      'Could not export your data',
      'Check your connection and try again.',
    );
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
