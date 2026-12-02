import 'package:flutter/material.dart';

import 'catalog_work_row.dart';
import 'original_photo.dart';

class OriginalListItem extends StatelessWidget {
  const OriginalListItem({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.statusLabel,
    this.photoId,
    this.illustration,
  });

  final String title;
  final String? subtitle, statusLabel, photoId, illustration;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => CatalogWorkRow(
    title: title,
    subtitle: subtitle,
    statusLabel: statusLabel,
    illustration: illustration,
    thumbnail: switch (photoId) {
      final id? => SizedBox(
        width: 54,
        height: 45,
        child: OriginalPhoto(
          id: id,
          compact: true,
          thumbnailSize: const Size(54, 45),
        ),
      ),
      null => null,
    },
    onTap: onTap,
  );
}
