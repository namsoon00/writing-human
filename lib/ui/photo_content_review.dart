import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../source/photo_lines.dart';
import 'original_photo.dart';

class PhotoContentRegion {
  const PhotoContentRegion({
    required this.index,
    required this.text,
    required this.corners,
  });
  final int index;
  final String text;
  final List<Offset> corners;
  Rect get bounds => photoCornerBounds(corners);
}

/// Uses the original image and normalized OCR coordinates. Individual folds of
/// selection remain independent, so unrelated text between them stays visible.
class PhotoContentReview extends StatelessWidget {
  const PhotoContentReview({
    super.key,
    required this.photo,
    required this.regions,
    required this.selected,
    required this.onToggle,
  });
  final Uint8List photo;
  final List<PhotoContentRegion> regions;
  final Set<int> selected;
  final ValueChanged<int>? onToggle;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Image.memory(
        photo,
        width: double.infinity,
        fit: BoxFit.fitWidth,
        semanticLabel: '원본 사진',
        errorBuilder: (_, _, _) => const Text('이 사진을 표시할 수 없어요.'),
      ),
      Positioned.fill(
        child: LayoutBuilder(
          builder: (context, box) {
            final size = Size(box.maxWidth, box.maxHeight);
            Rect screenBounds(PhotoContentRegion region) => Rect.fromLTRB(
              region.bounds.left * size.width,
              region.bounds.top * size.height,
              region.bounds.right * size.width,
              region.bounds.bottom * size.height,
            );
            return GestureDetector(
              key: const ValueKey('photo-content-image'),
              behavior: HitTestBehavior.opaque,
              onTapUp: onToggle == null
                  ? null
                  : (details) {
                      final point = details.localPosition;
                      final candidates = regions
                          .where(
                            (region) => screenBounds(
                              region,
                            ).inflate(14).contains(point),
                          )
                          .toList();
                      if (candidates.isEmpty) return;
                      candidates.sort((a, b) {
                        final first = screenBounds(a), second = screenBounds(b);
                        if (first.contains(point) != second.contains(point)) {
                          return first.contains(point) ? -1 : 1;
                        }
                        return (first.center.dy - point.dy).abs().compareTo(
                          (second.center.dy - point.dy).abs(),
                        );
                      });
                      onToggle!(candidates.first.index);
                    },
              child: Stack(
                children: [
                  for (final region in regions)
                    if (selected.contains(region.index))
                      Positioned.fill(
                        child: PhotoRangeMark(
                          region: region.bounds,
                          corners: region.corners,
                        ),
                      ),
                  for (final region in regions)
                    Positioned.fromRect(
                      rect: screenBounds(region),
                      child: Semantics(
                        label: region.text,
                        button: true,
                        selected: selected.contains(region.index),
                        onTap: onToggle == null
                            ? null
                            : () => onToggle!(region.index),
                        child: const SizedBox.expand(),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ],
  );
}
