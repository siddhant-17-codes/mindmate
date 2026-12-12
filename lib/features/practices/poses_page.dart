import 'package:flutter/material.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../../app/theme/mm_colors.dart';
import '../../ui/mm_card.dart';
import '../../ui/mm_themed.dart';
import 'pose_image.dart';
import 'practices_page.dart';

/// Every yoga pose, two to a row, with its figure.
class PosesPage extends StatelessWidget {
  const PosesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final poses = [
      for (final p in practiceLibrary)
        if (p.kind == PracticeKind.yoga) p,
    ];
    return MmThemed(
      child: Builder(
        builder: (context) {
          final c = MmColors.of(context);
          return Scaffold(
            appBar: AppBar(title: Text('${poses.length} yoga poses')),
            body: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.92,
              ),
              itemCount: poses.length,
              itemBuilder: (context, i) {
                final p = poses[i];
                return MmCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => openPractice(context, p),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [c.skyTop, c.surface2],
                            ),
                          ),
                          child: LayoutBuilder(
                            builder: (context, box) => Center(
                              child: PoseImage(
                                pose: p.id,
                                size: box.maxHeight,
                                playing: false,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        [
                          if (p.otherName != null) p.otherName!,
                          if (p.moves) 'With the breath',
                          p.durationLabel,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: c.muted),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
