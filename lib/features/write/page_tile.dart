import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_card.dart';
import 'write_style.dart';

/// One saved page in a list: its title, the start of its words in its own
/// font, and which purpose it was written for.
class PageTile extends StatelessWidget {
  const PageTile({super.key, required this.entry, required this.onTap, this.menu});

  final JournalEntry entry;
  final VoidCallback onTap;

  /// A menu button shown at the end of the title row.
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final c = MmColors.of(context);
    final paper = paperOf(entry.style.paper);
    final purpose = purposeById(entry.kind);
    final center = entry.style.align == 'center';
    // With no title of its own, the first line already is the title.
    var preview = entry.text.trim();
    if (entry.title.trim().isEmpty) {
      final at = preview.indexOf('\n');
      preview = at < 0 ? '' : preview.substring(at + 1).trim();
    }
    preview = preview.replaceAll(RegExp(r'\n{2,}'), '\n');
    final time = _time(entry.createdAt);
    return MmCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: paper.ground,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.faint),
                ),
              ),
              Expanded(
                child: Text(
                  entryTitle(entry),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              if (entry.pinned)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(Icons.push_pin_rounded, size: 16, color: c.accent),
                ),
              menu ?? const SizedBox(width: 10, height: 36),
            ],
          ),
          if (preview.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 10, top: 2),
              child: Text(
                preview,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: center ? TextAlign.center : TextAlign.start,
                style: pageText(entry.style, c.text, scale: 0.88).copyWith(
                  height: 1.4,
                ),
              ),
            ),
          const SizedBox(height: 8),
          // Where this page came from: the kind of writing it was made for.
          Row(
            children: [
              Icon(purposeIcon(purpose.icon), size: 14, color: c.moonLit),
              const SizedBox(width: 6),
              Text(
                purpose.title,
                key: Key('page-source-${entry.id}'),
                style: TextStyle(
                  color: c.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              Expanded(
                child: Text(
                  ' · $time${entry.updatedAt != null ? ' · edited' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c.muted, fontSize: 11.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _time(DateTime t) {
    final l = t.toLocal();
    final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
    final m = l.minute.toString().padLeft(2, '0');
    return '$h:$m ${l.hour < 12 ? 'am' : 'pm'}';
  }
}
