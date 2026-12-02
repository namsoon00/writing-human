import 'package:flutter/material.dart';

import '../cafe/cafe_home.dart';
import '../source/cafe_recommended_books.dart';
import 'cafe_desk.dart';
import 'catalog_full_work_page.dart';
import 'paper.dart';
import 'paper_panel.dart';

Future<CafeSentence?> openCafeRecommendedBook(
  BuildContext context,
  CafeRecommendedBook book, {
  required String backLabel,
}) async {
  final route = paperPanelRoute<CafeSentence>(
    (readerContext) => CatalogFullWorkPage(
      title: book.title,
      author: book.author,
      work: book.edition,
      cafeCover: book.cover,
      backLabel: backLabel,
      collectLabel: '책상에 펼치기',
      onCollect: (text, citation) async {
        if (!readerContext.mounted ||
            ModalRoute.isCurrentOf(readerContext) != true) {
          return null;
        }
        Navigator.of(readerContext).pop(
          CafeSentence(book.key, book.title, text, sourceCitation: citation),
        );
        return true;
      },
    ),
  );
  final chosen = await Navigator.of(context).push(route);
  await route.completed;
  return chosen;
}

Future<CafeSentence?> showCafeRecommendationShelf(BuildContext context) async {
  final route = paperPanelRoute<CafeSentence>(
    (_) => const _CafeRecommendationShelf(),
  );
  final chosen = await Navigator.of(context).push(route);
  await route.completed;
  return chosen;
}

class _CafeRecommendationShelf extends StatelessWidget {
  const _CafeRecommendationShelf();

  @override
  Widget build(BuildContext context) => PaperPanel(
    header: const PaperPanelHeader(
      '추천 서가',
      backLabel: '카페로 돌아가기',
      allowWritingReturn: false,
    ),
    child: CafeDesk(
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
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  key: ValueKey('cafe-recommended-${book.key}'),
                  borderRadius: BorderRadius.circular(4),
                  onTap: () async {
                    final choice = await openCafeRecommendedBook(
                      context,
                      book,
                      backLabel: '추천 서가',
                    );
                    if (choice != null &&
                        context.mounted &&
                        ModalRoute.isCurrentOf(context) == true) {
                      Navigator.of(context).pop(choice);
                    }
                  },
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
                                  book.key == 'seo-si' || book.key == 'azaleas'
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
              );
            },
          );
        },
      ),
    ),
  );
}
