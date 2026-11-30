import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'paper.dart';
import 'work_illustration.dart';

class CatalogWorkRow extends StatelessWidget {
  const CatalogWorkRow({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.illustration,
  });

  final String title;
  final String? subtitle, illustration;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        minTileHeight: kMinInteractiveDimension,
        minVerticalPadding: 8,
        visualDensity: VisualDensity.standard,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: subtitle == null
            ? null
            : Text(subtitle!, style: const TextStyle(color: muted)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (illustration case final asset?) ...[
              WorkIllustration(asset, width: 54, height: 45),
              const SizedBox(width: 6),
            ],
            const Icon(CupertinoIcons.chevron_right, size: 15),
          ],
        ),
        onTap: onTap,
      ),
      const Divider(height: 1, color: line),
    ],
  );
}
