import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../ui/mm_logo.dart';
import '../../app/theme/mm_colors.dart';
import 'write_style.dart';

/// A page as a picture: its words in its own font on its own paper, with
/// the name of the app small at the bottom. Drawn off screen to share.
class PageCard extends StatelessWidget {
  const PageCard({super.key, required this.entry, this.width = 360});

  final JournalEntry entry;
  final double width;

  @override
  Widget build(BuildContext context) {
    final paper = paperOf(entry.style.paper);
    final title = entryTitle(entry);
    final body = entry.text;
    final center = entry.style.align == 'center';
    // Long pages are cut so the picture stays a postcard, not a scroll.
    final shown = body.length > 900 ? '${body.substring(0, 900).trimRight()}…' : body;
    final style = pageText(entry.style, paper.ink, scale: 0.92);
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(26, 30, 26, 22),
      color: paper.ground,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: center
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          if (entry.title.trim().isNotEmpty) ...[
            Text(
              title,
              textAlign: center ? TextAlign.center : TextAlign.start,
              style: style.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: (style.fontSize ?? 17) + 2,
              ),
            ),
            const SizedBox(height: 14),
          ],
          Text(
            shown,
            textAlign: center ? TextAlign.center : TextAlign.start,
            style: style,
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MmLogo(size: 18, colors: _logoColors(paper)),
              const SizedBox(width: 6),
              Text(
                'MindMate',
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                  color: paper.faint,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  MmColors _logoColors(Paper paper) =>
      paper.id == 'night' ? MmColors.night : MmColors.day;
}

/// Shares the words of [e] as plain text.
Future<void> sharePageText(JournalEntry e) async {
  final title = e.title.trim();
  final text = title.isEmpty ? e.text : '$title\n\n${e.text}';
  await SharePlus.instance.share(ShareParams(text: text));
}

/// Draws [e] as a picture and shares it. Returns false if it could not.
Future<bool> sharePageImage(BuildContext context, JournalEntry e) async {
  File? file;
  final overlay = Overlay.of(context, rootOverlay: true);
  final key = GlobalKey();
  late OverlayEntry hidden;
  hidden = OverlayEntry(
    builder: (_) => Positioned(
      left: -4000,
      top: 0,
      child: Material(
        type: MaterialType.transparency,
        child: RepaintBoundary(
          key: key,
          child: Theme(
            data: Theme.of(context),
            child: PageCard(entry: e),
          ),
        ),
      ),
    ),
  );
  try {
    overlay.insert(hidden);
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return false;
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return false;
    final folder = await getTemporaryDirectory();
    file = File('${folder.path}/mindmate-page-${e.id}.png');
    await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: 'image/png')]),
    );
    return true;
  } catch (_) {
    return false;
  } finally {
    hidden.remove();
    try {
      if (file != null && await file.exists()) await file.delete();
    } catch (_) {}
  }
}
