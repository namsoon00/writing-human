import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../source/original_scene.dart';
import 'paper.dart';

class TranscriptionSceneNote extends StatelessWidget {
  const TranscriptionSceneNote._({
    required this.scene,
    required this.height,
    required this.pictureWidth,
    required this.showHeading,
    required this.headingStyle,
    required this.descriptionStyle,
  });

  final OriginalScene scene;
  final double height, pictureWidth;
  final bool showHeading;
  final TextStyle headingStyle, descriptionStyle;

  static const _gap = 10.0;
  static const _pictureHeight = 44.0;
  static const _padding = EdgeInsets.only(top: 5, bottom: 6);

  static TranscriptionSceneNote? fit(
    BuildContext context,
    OriginalScene scene, {
    required double width,
    required double maxHeight,
    bool showHeading = true,
  }) {
    if (width <= 0 || maxHeight <= _padding.vertical) return null;
    final base = DefaultTextStyle.of(context).style;
    final heading = base.copyWith(fontSize: 11, height: 1.25, color: muted);
    final description = base.copyWith(fontSize: 13, height: 1.35, color: ink);
    final measure = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    try {
      for (final pictureWidth in [if (width >= 232) 62.0, 0.0]) {
        final textWidth = width - pictureWidth - (pictureWidth > 0 ? _gap : 0);
        var headingHeight = 0.0;
        if (showHeading) {
          measure
            ..maxLines = 1
            ..text = TextSpan(text: scene.heading, style: heading)
            ..layout(maxWidth: textWidth);
          headingHeight = measure.height + 2;
        }
        measure
          ..maxLines = maxHeight.isFinite ? 3 : null
          ..text = TextSpan(text: scene.description, style: description)
          ..layout(maxWidth: textWidth);
        final height =
            math
                .max(
                  headingHeight + measure.height,
                  pictureWidth > 0 ? _pictureHeight : 0.0,
                )
                .ceilToDouble() +
            _padding.vertical;
        if (!measure.didExceedMaxLines && height <= maxHeight) {
          return TranscriptionSceneNote._(
            scene: scene,
            height: height,
            pictureWidth: pictureWidth,
            showHeading: showHeading,
            headingStyle: heading,
            descriptionStyle: description,
          );
        }
      }
    } finally {
      measure.dispose();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Padding(
      padding: _padding,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (showHeading) ...[
                  Text(
                    scene.heading,
                    style: headingStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                ],
                Text(scene.description, style: descriptionStyle),
              ],
            ),
          ),
          if (pictureWidth > 0) ...[
            const SizedBox(width: _gap),
            Image.asset(
              scene.illustration,
              width: pictureWidth,
              height: _pictureHeight,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ],
        ],
      ),
    ),
  );
}
