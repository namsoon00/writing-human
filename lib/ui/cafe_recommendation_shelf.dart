import 'package:flutter/material.dart';

import '../cafe/cafe_home.dart';
import '../cafe/cafe_checkpoint.dart';
import '../data/model.dart';
import '../data/library_controller.dart';
import '../source/cafe_recommended_books.dart';
import '../source/catalog_full_work.dart';
import '../source/shelf_source_catalog.dart';
import '../source/wikisource_preview.dart';
import 'bookshelf.dart';
import 'cafe_reading.dart';
import 'cafe_shelf.dart';
import 'catalog_full_work_page.dart';
import 'paper.dart';
import 'paper_panel.dart';
import 'source_search.dart' show CatalogTranscription;

typedef CafeBookChoice = ({CafeSentence sentence, bool write});

Future<CafeBookChoice?> openCafeRecommendedBook(
  BuildContext context,
  CafeRecommendedBook book, {
  required String backLabel,
  CatalogTranscription? onSavePassage,
  ValueChanged<CafeReadingVisit?>? onReading,
  bool? preferOriginal,
  bool forWindow = false,
  bool sharedReader = false,
  LibraryController? shelfLibrary,
}) async {
  final standard = book.edition;
  final original = CatalogFullWork.original(book.key);
  final shelf = shelfLibrary == null
      ? null
      : (
          owner: shelfLibrary,
          book: ShelfSourceBook(
            key: switch (book.key) {
              'seo-si' => koreanShelfSourceKey(1515),
              'azaleas' => koreanShelfSourceKey(featuredSourcePageId),
              _ => book.key,
            },
            title: book.title,
            author: book.author,
          ),
        );
  final pinnedEdition = shelfLibrary?.library.sourceBooks
      .where((saved) => saved.key == shelf?.book.key)
      .firstOrNull
      ?.edition;
  final useOriginal =
      preferOriginal ??
      (original != null && pinnedEdition == original.bookmarkKey.toString());
  final initial = useOriginal ? original ?? standard : standard;
  final alternate = useOriginal ? standard : original;
  void remember(CatalogFullWork work) => onReading?.call((
    key: book.key,
    original: original != null && work.bookmarkKey == original.bookmarkKey,
  ));
  Widget readerScreen(BuildContext readerContext) {
    Future<bool?> openAtDesk(
      String text,
      String citation, {
      required bool write,
    }) async {
      if (!readerContext.mounted ||
          ModalRoute.isCurrentOf(readerContext) != true) {
        return null;
      }
      Navigator.of(readerContext).pop((
        sentence: CafeSentence(
          book.key,
          book.title,
          text,
          sourceCitation: citation,
        ),
        write: write,
      ));
      return true;
    }

    Widget reader(CatalogFullWork work, [CatalogEditionControls? controls]) =>
        CatalogFullWorkPage(
          title: book.title,
          author: book.author,
          work: work,
          editionControls: controls,
          shelf: shelf,
          cafeCover: sharedReader ? null : book.cover,
          backLabel: backLabel,
          collectLabel: onSavePassage == null
              ? (forWindow ? '필사 책상에 펼치기' : '책상에 펼치기')
              : '원문 담기',
          placeOnDeskLabel: forWindow ? '필사 책상에 펼치기' : '책상에 펼치기',
          onCollect:
              onSavePassage ??
              (text, citation) => openAtDesk(text, citation, write: false),
          onTranscribe: onSavePassage == null
              ? null
              : (text, citation) => openAtDesk(text, citation, write: true),
          onPlaceOnDesk: onSavePassage == null
              ? null
              : (text, citation) => openAtDesk(text, citation, write: false),
        );
    return catalogEditionReader(
      initial: initial,
      alternate: alternate,
      reader: reader,
      shelf: shelf,
      useShelfEdition: false,
      onEditionChanged: remember,
    );
  }

  final route = sharedReader
      ? paperPanelRoute<CafeBookChoice>(readerScreen, color: originalPanelColor)
      : cafeReadingRoute<CafeBookChoice>(
          readerScreen,
          showRoom: false,
          approachingBook: true,
        );
  if (shelf != null) {
    shelf.owner.rememberShelfSourceEdition(
      shelf.book.key,
      initial.bookmarkKey.toString(),
    );
  }
  remember(initial);
  try {
    final chosen = await Navigator.of(context).push(route);
    await route.completed;
    return chosen;
  } finally {
    onReading?.call(null);
  }
}

Future<CafeBookChoice?> showCafeRecommendationShelf(
  BuildContext context, {
  required CafeRecommendedBook dailyBook,
  bool forWindow = false,
  CatalogTranscription? onSavePassage,
  ValueChanged<CafeReadingVisit?>? onReading,
  LibraryController? shelfLibrary,
}) async {
  final route = cafeReadingRoute<CafeBookChoice>(
    (_) => _CafeRecommendationShelf(
      dailyBook: dailyBook,
      forWindow: forWindow,
      onSavePassage: onSavePassage,
      onReading: onReading,
      shelfLibrary: shelfLibrary,
    ),
    showRoom: true,
  );
  final chosen = await Navigator.of(context).push(route);
  await route.completed;
  return chosen;
}

class _CafeRecommendationShelf extends StatefulWidget {
  const _CafeRecommendationShelf({
    required this.dailyBook,
    required this.forWindow,
    this.onSavePassage,
    this.onReading,
    this.shelfLibrary,
  });

  final CafeRecommendedBook dailyBook;
  final bool forWindow;
  final CatalogTranscription? onSavePassage;
  final ValueChanged<CafeReadingVisit?>? onReading;
  final LibraryController? shelfLibrary;

  @override
  State<_CafeRecommendationShelf> createState() =>
      _CafeRecommendationShelfState();
}

class _CafeRecommendationShelfState extends State<_CafeRecommendationShelf> {
  late CafeRecommendedBook _selected = widget.dailyBook;
  bool _opening = false;

  Future<void> _openBook(CafeRecommendedBook book) async {
    if (_opening) return;
    setState(() {
      _selected = book;
      _opening = true;
    });
    try {
      final choice = await openCafeRecommendedBook(
        context,
        book,
        backLabel: '추천 서가',
        forWindow: widget.forWindow,
        onSavePassage: widget.onSavePassage,
        onReading: widget.onReading,
        shelfLibrary: widget.shelfLibrary,
      );
      if (choice != null &&
          mounted &&
          ModalRoute.isCurrentOf(context) == true) {
        Navigator.of(context).pop(choice);
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => Offstage(
    offstage: ModalRoute.isCurrentOf(context) == false,
    child: PaperPanel(
      header: const PaperPanelHeader(
        '추천 서가',
        backLabel: '카페로 돌아가기',
        allowWritingReturn: false,
      ),
      child: Column(
        children: [
          Expanded(
            child: CafeShelfCabinet(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final columns = ((bounds.maxWidth - 54) / 64).floor().clamp(
                    2,
                    5,
                  );
                  final rows = (cafeRecommendedBooks.length / columns).ceil();
                  return ListView.builder(
                    key: const ValueKey('cafe-recommendation-shelf'),
                    padding: const EdgeInsets.fromLTRB(9, 12, 9, 24),
                    itemCount: rows + 1,
                    itemBuilder: (context, row) {
                      if (row == 0) {
                        return CafeShelfDisplay(
                          cover: GestureDetector(
                            excludeFromSemantics: true,
                            onTap: _opening ? null : () => _openBook(_selected),
                            child: BookCover(
                              title: _selected.title,
                              variant: _selected.cover,
                              width: 108,
                              pageCount: 1,
                              details: const BookDetailsStyle(
                                ornament: BookDetailChoice(enabled: false),
                              ),
                              materialPreview: true,
                            ),
                          ),
                          label: _selected.title,
                          byline: _selected == widget.dailyBook
                              ? '오늘의 한 권 · ${_selected.author}'
                              : '${_selected.author} · ${_selected.editionLabel}',
                        );
                      }
                      final first = (row - 1) * columns;
                      return WalnutShelf(
                        minimumHeight: 0,
                        inCabinet: true,
                        sidePadding: 10,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final (offset, book)
                                in cafeRecommendedBooks
                                    .skip(first)
                                    .take(columns)
                                    .indexed)
                              Flexible(child: _spine(book, first + offset)),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _spine(CafeRecommendedBook book, int index) {
    final selected = book == _selected;
    void open() => _openBook(book);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Semantics(
        button: true,
        selected: selected,
        label: '${book.title} · ${book.author} · ${book.editionLabel}',
        excludeSemantics: true,
        onTap: _opening ? null : open,
        child: Tooltip(
          excludeFromSemantics: true,
          message: book.title,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: ValueKey('cafe-recommended-${book.key}'),
              borderRadius: BorderRadius.circular(4),
              onTap: _opening ? null : open,
              child: ShelfBookLift(
                selected: selected,
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    border: selected
                        ? Border.all(color: const Color(0xffc2a589))
                        : null,
                  ),
                  child: ShelfBookSpine(
                    title: book.title,
                    width: const <double>[52, 59, 55, 60][index % 4],
                    height: const <double>[111, 126, 116, 133][index % 4],
                    vertical: true,
                    variant: book.cover,
                    details: const BookDetailsStyle(),
                    active: false,
                    fullVerticalTitle: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
