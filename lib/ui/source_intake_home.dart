import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../source/wikisource_preview.dart';
import '../source/work_illustrations.dart';
import 'paper.dart';
import 'work_illustration.dart';

class SourceIntakeHome extends StatelessWidget {
  const SourceIntakeHome({
    super.key,
    required this.enabled,
    required this.onBrowse,
    required this.onWork,
    this.onCamera,
    required this.onPhoto,
    required this.onPaste,
    required this.onWrite,
  });

  final bool enabled;
  final VoidCallback onBrowse, onPhoto, onPaste, onWrite;
  final VoidCallback? onCamera;
  final ValueChanged<WikisourceWork> onWork;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    final featured = WikisourceWork.reviewed[featuredSourcePageId]!;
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
        const SizedBox(height: 20),
        Semantics(header: true, child: Text('추천 작품', style: titleStyle)),
        const SizedBox(height: 8),
        _FeaturedWork(
          work: featured,
          onPressed: enabled ? () => onWork(featured) : null,
        ),
        const SizedBox(height: 8),
        for (final id in sourceIntakeWorkIds.skip(1))
          if (WikisourceWork.reviewed[id] case final work?) ...[
            ListTile(
              key: ValueKey('intake-work-${work.pageId}'),
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              title: Text(work.title, style: titleStyle),
              subtitle: Text(work.author, style: const TextStyle(color: muted)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (reviewedWorkIllustration(work) case final artwork?)
                    WorkIllustration(artwork, width: 54, height: 45),
                  const SizedBox(width: 6),
                  const Icon(CupertinoIcons.chevron_right, size: 15),
                ],
              ),
              onTap: enabled ? () => onWork(work) : null,
            ),
            const Divider(height: 1, color: line),
          ],
      ],
    );
  }
}

class _FeaturedWork extends StatelessWidget {
  const _FeaturedWork({required this.work, required this.onPressed});

  final WikisourceWork work;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    const tone = Color(0xfff4ebdc);
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(7)),
      side: BorderSide(color: line),
    );
    return Material(
      color: tone,
      shape: shape,
      elevation: 1,
      shadowColor: brandInk.withValues(alpha: .18),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(image: paperGrain(tone, panelGrainOpacity)),
        child: InkWell(
          key: ValueKey('intake-work-${work.pageId}'),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            work.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            work.author,
                            style: const TextStyle(color: muted),
                          ),
                        ],
                      ),
                    ),
                    if (reviewedWorkIllustration(work) case final artwork?)
                      WorkIllustration(artwork, width: 82, height: 54),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        featuredSourceStanzas.first,
                        style: const TextStyle(color: ink, height: 1.5),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      CupertinoIcons.chevron_right,
                      size: 15,
                      color: brandInk,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
