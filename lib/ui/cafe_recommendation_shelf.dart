import 'package:flutter/material.dart';

import '../cafe/cafe_home.dart';
import '../source/cafe_recommended_books.dart';
import '../source/catalog_full_work.dart';
import 'cafe_reading.dart';
import 'catalog_full_work_page.dart';
import 'paper.dart';
import 'paper_panel.dart';
import 'source_search.dart' show CatalogTranscription;

Future<CafeSentence?> openCafeRecommendedBook(
  BuildContext context,
  CafeRecommendedBook book, {
  required String backLabel,
  bool showRoom = false,
  CatalogTranscription? onSavePassage,
}) async {
  final initial = book.edition;
  final original = CatalogFullWork.original(book.key);
  final route = cafeReadingRoute<CafeSentence>((readerContext) {
    Future<bool?> openAtDesk(String text, String citation) async {
      if (!readerContext.mounted ||
          ModalRoute.isCurrentOf(readerContext) != true) {
        return null;
      }
      Navigator.of(
        readerContext,
      ).pop(CafeSentence(book.key, book.title, text, sourceCitation: citation));
      return true;
    }

    Widget reader(CatalogFullWork work, [Widget Function(bool)? controls]) =>
        CatalogFullWorkPage(
          title: book.title,
          author: book.author,
          work: work,
          editionControls: controls,
          cafeCover: book.cover,
          showCafeRoom: showRoom,
          backLabel: backLabel,
          collectLabel: onSavePassage == null ? '책상에 펼치기' : '원문 담기',
          onCollect: onSavePassage ?? openAtDesk,
          onOpenAtDesk: onSavePassage == null ? null : openAtDesk,
        );
    if (original == null || original.bookmarkKey == initial.bookmarkKey) {
      return reader(initial);
    }
    return CatalogEditionReader(
      initial: initial,
      alternate: original,
      reader: reader,
    );
  }, showRoom: showRoom);
  final chosen = await Navigator.of(context).push(route);
  await route.completed;
  return chosen;
}

Future<CafeSentence?> showCafeRecommendationShelf(
  BuildContext context, {
  CatalogTranscription? onSavePassage,
}) async {
  final route = paperPanelRoute<CafeSentence>(
    (_) => _CafeRecommendationShelf(onSavePassage: onSavePassage),
  );
  final chosen = await Navigator.of(context).push(route);
  await route.completed;
  return chosen;
}

class _CafeRecommendationShelf extends StatelessWidget {
  const _CafeRecommendationShelf({this.onSavePassage});

  final CatalogTranscription? onSavePassage;

  Future<void> _openBook(BuildContext context, CafeRecommendedBook book) async {
    final choice = await openCafeRecommendedBook(
      context,
      book,
      backLabel: '추천 서가',
      onSavePassage: onSavePassage,
    );
    if (choice != null &&
        context.mounted &&
        ModalRoute.isCurrentOf(context) == true) {
      Navigator.of(context).pop(choice);
    }
  }

  @override
  Widget build(BuildContext context) => PaperPanel(
    header: const PaperPanelHeader(
      '추천 서가',
      backLabel: '카페로 돌아가기',
      allowWritingReturn: false,
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xff402b20),
        image: DecorationImage(
          image: AssetImage('assets/images/cafe-walnut-longgrain.jpg'),
          fit: BoxFit.cover,
          opacity: .5,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final columns = bounds.maxWidth < 345
              ? 2
              : bounds.maxWidth < 540
              ? 3
              : 4;
          return GridView.builder(
            key: const ValueKey('cafe-recommendation-shelf'),
            padding: const EdgeInsets.fromLTRB(12, 18, 12, 18),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              childAspectRatio: .64,
              mainAxisSpacing: 12,
              crossAxisSpacing: 8,
            ),
            itemCount: cafeRecommendedBooks.length,
            itemBuilder: (_, index) {
              final book = cafeRecommendedBooks[index];
              return Semantics(
                button: true,
                label: '${book.title} · ${book.editionLabel}',
                excludeSemantics: true,
                onTap: () => _openBook(context, book),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: ValueKey('cafe-recommended-${book.key}'),
                    borderRadius: BorderRadius.circular(4),
                    onTap: () => _openBook(context, book),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: BookCover(
                                title: book.title,
                                variant: book.cover,
                                pageCount:
                                    book.key == 'seo-si' ||
                                        book.key == 'azaleas'
                                    ? 6
                                    : 160,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 5, bottom: 7),
                          child: Text(
                            book.editionLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xfffbefd9),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    ),
  );
}
