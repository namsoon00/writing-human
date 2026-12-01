import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../source/source_recommendations.dart';
import 'catalog_work_row.dart';
import 'paper.dart';

class SourceIntakeHome extends StatelessWidget {
  const SourceIntakeHome({
    super.key,
    required this.enabled,
    required this.onBrowse,
    required this.onWork,
    required this.recommendations,
    this.onCamera,
    required this.onPhoto,
    required this.onPaste,
    required this.onWrite,
  });

  final bool enabled;
  final VoidCallback onBrowse, onPhoto, onPaste, onWrite;
  final VoidCallback? onCamera;
  final ValueChanged<SourceRecommendation> onWork;
  final List<SourceRecommendation> recommendations;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          key: const ValueKey('source-search-direct'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          tileColor: const Color(0xfff4ebdc),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7),
            side: const BorderSide(color: line),
          ),
          title: Text('작품 둘러보기', style: titleStyle),
          subtitle: const Text('앱에 있는 시와 소설 구절'),
          trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
          onTap: enabled ? onBrowse : null,
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text('내 글이나 사진 가져오기', style: titleStyle),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth < 265 ? 1 : 2;
            final width = (constraints.maxWidth - 8 * (columns - 1)) / columns;
            Widget action(
              String key,
              IconData glyph,
              String label,
              VoidCallback onPressed, {
              bool featured = false,
            }) => SizedBox(
              width: width,
              child: OutlinedButton(
                key: ValueKey(key),
                onPressed: enabled ? onPressed : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  foregroundColor: brandInk,
                  backgroundColor: featured
                      ? brandInk.withValues(alpha: .08)
                      : null,
                  side: BorderSide(color: brandInk.withValues(alpha: .24)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(glyph, size: 18),
                    const SizedBox(width: 7),
                    Flexible(child: Text(label, textAlign: TextAlign.center)),
                  ],
                ),
              ),
            );
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onCamera case final camera?)
                  action(
                    'source-camera-direct',
                    CupertinoIcons.camera,
                    '사진 찍기',
                    camera,
                    featured: true,
                  ),
                action(
                  'source-photo-direct',
                  CupertinoIcons.photo,
                  '사진 고르기',
                  onPhoto,
                ),
                action(
                  'source-paste',
                  CupertinoIcons.doc_on_clipboard,
                  '붙여넣기',
                  onPaste,
                ),
                action(
                  'source-write-direct',
                  CupertinoIcons.pencil,
                  '직접 쓰기',
                  onWrite,
                ),
              ],
            );
          },
        ),
        if (recommendations.isNotEmpty) ...[
          const SizedBox(height: 20),
          Semantics(header: true, child: Text('추천 작품', style: titleStyle)),
          const SizedBox(height: 8),
          for (final work in recommendations)
            CatalogWorkRow(
              key: ValueKey('intake-work-${work.key}'),
              title: work.title,
              subtitle: work.author,
              illustration: work.illustration,
              onTap: enabled ? () => onWork(work) : null,
            ),
        ],
      ],
    );
  }
}
