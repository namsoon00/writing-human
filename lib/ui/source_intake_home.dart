import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../source/source_recommendations.dart';
import '../data/library_controller.dart';
import '../source/shelf_source_catalog.dart';
import 'paper.dart';

class SourceIntakeHome extends StatelessWidget {
  const SourceIntakeHome({
    super.key,
    required this.enabled,
    required this.onBrowse,
    required this.onWork,
    required this.shelfLibrary,
    this.onCamera,
    required this.onPhoto,
    required this.onPaste,
    required this.onWrite,
  });

  final bool enabled;
  final VoidCallback onBrowse, onPhoto, onPaste, onWrite;
  final VoidCallback? onCamera;
  final ValueChanged<SourceRecommendation> onWork;
  final LibraryController? shelfLibrary;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (shelfLibrary case final owner?)
          ListenableBuilder(
            listenable: owner,
            builder: (context, _) {
              final books = worksOnShelf(owner.library);
              if (books.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text('내 책장에서', style: titleStyle),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 134,
                    child: ListView.separated(
                      key: const PageStorageKey('intake-shelf'),
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(3, 4, 4, 10),
                      itemCount: books.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (context, index) {
                        final work = books[index];
                        final artwork = sourceBookArtwork(
                          work.shelfKey,
                          cover: true,
                        );
                        return Semantics(
                          label: '${work.title} · ${work.author}',
                          button: true,
                          excludeSemantics: true,
                          onTap: enabled ? () => onWork(work) : null,
                          child: InkWell(
                            key: ValueKey('intake-shelf-${work.shelfKey}'),
                            onTap: enabled ? () => onWork(work) : null,
                            child: BookCover(
                              title: work.title,
                              width: 88,
                              materialPreview: true,
                              variant: sourceBookCover(work.shelfKey),
                              illustration: artwork == null
                                  ? null
                                  : Image.asset(artwork, fit: BoxFit.contain),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        Semantics(
          container: true,
          child: ListTile(
            key: const ValueKey('source-search-direct'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            tileColor: const Color(0xfff4ebdc),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
              side: const BorderSide(color: line),
            ),
            title: Text('작품 둘러보기', style: titleStyle),
            subtitle: const Text('시와 소설, 고전의 구절'),
            trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
            onTap: enabled ? onBrowse : null,
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          container: true,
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
      ],
    );
  }
}
