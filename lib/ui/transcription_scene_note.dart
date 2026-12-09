import 'package:flutter/material.dart';

import '../source/original_scene.dart';
import 'paper.dart';
import 'work_illustration.dart';

/// Context and the single illustration selected for this passage.
class TranscriptionSceneNote extends StatelessWidget {
  const TranscriptionSceneNote({
    super.key,
    required this.scene,
    this.showHeading = true,
    this.heading,
  });

  final OriginalScene scene;
  final bool showHeading;
  final String? heading;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 5, bottom: 6),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final description = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showHeading) ...[
              Text(
                heading ?? scene.heading,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.25,
                  color: muted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
            ],
            Text(
              scene.description,
              style: const TextStyle(fontSize: 13, height: 1.35, color: ink),
            ),
          ],
        );
        final asset = scene.illustration;
        if (asset == null) return description;
        final picture = WorkIllustration(asset, width: 76, height: 54);
        if (!scene.hasContext) {
          return Align(
            alignment: AlignmentDirectional.centerEnd,
            child: picture,
          );
        }
        if (bounds.maxWidth < 232) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              description,
              const SizedBox(height: 8),
              Align(alignment: AlignmentDirectional.centerEnd, child: picture),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: description),
            const SizedBox(width: 10),
            picture,
          ],
        );
      },
    ),
  );
}
