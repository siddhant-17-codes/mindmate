import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'package:url_launcher/url_launcher.dart';

const _amber = Color(0xFFFFC857);
const _ink = Color(0xFF2A1D00);

/// The helpline card. It is amber in every theme: amber is used only for
/// help, so it is always recognisable, and it is never styled as Irene.
class HelpCard extends StatelessWidget {
  const HelpCard({
    super.key,
    this.line = HelpLine.teleManas,
    this.message = "You don't have to go through this alone.",
  });

  final HelpLine line;

  /// The first line, in bold.
  final String message;

  Future<void> _call(String number, String name) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: number));
    if (!ok) Get.snackbar('Call $name', 'Dial $number from your phone.');
  }

  @override
  Widget build(BuildContext context) {
    final round = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(23),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _amber,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.support_outlined, color: _ink, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${line.name} · ${line.phone}'
            '${line.note.isEmpty ? '' : '\n${line.note}'}',
            style: const TextStyle(color: _ink, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => _call(line.phone, line.name),
                  style: FilledButton.styleFrom(
                    backgroundColor: _ink,
                    foregroundColor: const Color(0xFFFFE7A8),
                    minimumSize: const Size.fromHeight(46),
                    shape: round,
                  ),
                  child: Text(
                    'Call ${line.phone}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _call('112', 'Emergency'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ink,
                    side: const BorderSide(color: _ink, width: 2),
                    minimumSize: const Size.fromHeight(46),
                    shape: round,
                  ),
                  child: const Text(
                    'Emergency 112',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
