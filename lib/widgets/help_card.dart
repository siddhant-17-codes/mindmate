import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'package:url_launcher/url_launcher.dart';

const _ember = Color(0xFFB4513F);

/// The helpline card shown when something a person wrote suggests a crisis.
class HelpCard extends StatelessWidget {
  const HelpCard({super.key, this.line = HelpLine.teleManas});

  final HelpLine line;

  Future<void> _call() async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: line.phone));
    if (!ok) {
      Get.snackbar('Call ${line.name}', 'Dial ${line.phone} from your phone.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _ember,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "You don't have to go through this alone.",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${line.name} · ${line.phone}'
            '${line.note.isEmpty ? '' : '\n${line.note}'}',
            style: const TextStyle(color: Colors.white, height: 1.4),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _call,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _ember,
            ),
            icon: const Icon(Icons.call),
            label: Text('Call ${line.phone}'),
          ),
        ],
      ),
    );
  }
}
