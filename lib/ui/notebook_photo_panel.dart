import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../data/model.dart';
import 'original_photo.dart';
import 'paper.dart';

/// Personal photo clippings on a writing page. They are independent of the
/// transcription reference and retain an opening into the original photograph.
class NotebookPhotoPanel extends StatelessWidget {
  const NotebookPhotoPanel({
    super.key,
    required this.photo,
    required this.height,
    this.onOpen,
  });
  final NotebookPhoto photo;
  final double height;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) => SizedBox(
    key: const ValueKey('notebook-photo-panel'),
    height: height,
    child: LayoutBuilder(
      builder: (context, box) {
        final regions = photo.displayRegions;
        final previewHeight = math.max(
          40.0,
          box.maxHeight - (onOpen == null ? 0 : 48),
        );
        final multiple = regions.length > 1;
        Widget clipping(List<double>? region) => SizedBox(
          width: multiple ? math.max(40, (box.maxWidth - 8) / 2) : box.maxWidth,
          height: multiple ? math.min(120, previewHeight) : previewHeight,
          child: OriginalPhoto(id: photo.photoId, region: region),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: multiple
                  ? GridView.builder(
                      primary: false,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        mainAxisExtent: math.min(120, previewHeight),
                      ),
                      itemCount: regions.length,
                      itemBuilder: (context, index) => onOpen == null
                          ? clipping(regions[index])
                          : InkWell(
                              onTap: onOpen,
                              child: clipping(regions[index]),
                            ),
                    )
                  : onOpen == null
                  ? clipping(regions.single)
                  : InkWell(onTap: onOpen, child: clipping(regions.single)),
            ),
            if (onOpen != null)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  key: const ValueKey('notebook-open-original-photo'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: onOpen,
                  icon: const Icon(
                    Icons.photo_outlined,
                    size: 16,
                    color: muted,
                  ),
                  label: const Text('원본 사진', style: TextStyle(color: muted)),
                ),
              ),
          ],
        );
      },
    ),
  );
}
