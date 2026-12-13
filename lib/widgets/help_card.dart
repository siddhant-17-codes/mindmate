import 'package:flutter/material.dart';
import 'package:mindmate/ui/notify.dart';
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
    this.heading = false,
  });

  final HelpLine line;

  /// The first line, in bold.
  final String message;

  /// Shows [message] as a section heading (on Me) instead of a sentence.
  final bool heading;

  Future<void> _call(String number, String name) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: number));
    if (!ok) snack('Call $name', 'Dial $number from your phone.');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: _amber,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment:
                heading ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              const Icon(Icons.support_outlined, color: _ink, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: heading
                      ? const TextStyle(
                          color: _ink,
                          fontFamily: 'Fraunces',
                          fontSize: 21,
                          height: 1.2,
                        )
                      : const TextStyle(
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
            '${line.name} ${line.phone}'
            '${line.note.isEmpty ? '' : ' · ${line.note}'}',
            style: const TextStyle(color: _ink, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _CallButton(
                  label: 'Call ${line.phone}',
                  filled: true,
                  onPressed: () => _call(line.phone, line.name),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CallButton(
                  label: 'Emergency 112',
                  filled: false,
                  onPressed: () => _call('112', 'Emergency'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One of the two call buttons. Both have the same size and shape; the label
/// stays on one line and shrinks a little on narrow phones instead of
/// wrapping.
class _CallButton extends StatelessWidget {
  const _CallButton({
    required this.label,
    required this.filled,
    required this.onPressed,
  });

  final String label;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    return SizedBox(
      height: 48,
      child: Material(
        color: filled ? _ink : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: _ink, width: 2),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: filled ? const Color(0xFFFFE7A8) : _ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
