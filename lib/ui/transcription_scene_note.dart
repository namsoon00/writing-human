import 'package:flutter/material.dart';

import '../source/original_scene.dart';
import 'paper.dart';

/// Context and illustration shown while reading the original.
class TranscriptionSceneNote extends StatelessWidget {
  const TranscriptionSceneNote({
    super.key,
    required this.scene,
    this.showHeading = true,
  });

  final OriginalScene scene;
  final bool showHeading;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 5, bottom: 6),
    child: LayoutBuilder(
      builder: (context, bounds) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showHeading) ...[
                  Text(
                    scene.heading,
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
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
          if (bounds.maxWidth >= 232) ...[
            const SizedBox(width: 10),
            Image.asset(
              scene.illustration,
              width: 62,
              height: 44,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ],
        ],
      ),
    ),
  );
}
