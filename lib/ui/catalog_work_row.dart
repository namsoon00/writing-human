import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'paper.dart';
import 'paper_word_text.dart';
import 'work_illustration.dart';

class CatalogWorkRow extends StatelessWidget {
  const CatalogWorkRow({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.statusLabel,
    this.illustration,
    this.thumbnail,
    this.leading,
    this.onShelf = false,
  });

  final String title;
  final bool onShelf;
  final String? subtitle, statusLabel, illustration;
  final VoidCallback? onTap;
  final Widget? thumbnail, leading;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        minTileHeight: kMinInteractiveDimension,
        minVerticalPadding: 8,
        visualDensity: VisualDensity.standard,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        leading: leading,
        title: PaperWordText(
          title,
          maxLines: leading == null ? 2 : null,
          overflow: leading == null
              ? TextOverflow.ellipsis
              : TextOverflow.visible,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: _metadata(context),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onShelf)
              const Padding(
                padding: EdgeInsets.only(right: 6),
                child: Icon(
                  CupertinoIcons.bookmark_fill,
                  size: 14,
                  color: burgundy,
                  semanticLabel: '책장에 꽂은 작품',
                ),
              ),
            if (thumbnail case final photo?) ...[
              photo,
              const SizedBox(width: 6),
            ] else if (illustration case final asset?) ...[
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

  Widget? _metadata(BuildContext context) {
    final credit = subtitle;
    final creditText = credit == null
        ? null
        : Text(
            credit,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: muted),
          );
    final status = statusLabel;
    if (status == null) return creditText;
    return Wrap(
      spacing: 8,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const InkMark(size: 7, color: brandInk),
            const SizedBox(width: 4),
            Text(
              status,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: brandInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        ?creditText,
      ],
    );
  }
}
