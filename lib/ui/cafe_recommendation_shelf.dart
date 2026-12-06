import 'package:flutter/material.dart';

import '../cafe/cafe_home.dart';
import '../cafe/cafe_checkpoint.dart';
import '../data/model.dart';
import '../source/cafe_recommended_books.dart';
import '../source/catalog_full_work.dart';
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
  bool preferOriginal = false,
}) async {
  final standard = book.edition;
  final original = CatalogFullWork.original(book.key);
  final initial = preferOriginal ? original ?? standard : standard;
  final alternate = preferOriginal ? standard : original;
  void remember(CatalogFullWork work) => onReading?.call((
    key: book.key,
    original: original != null && work.bookmarkKey == original.bookmarkKey,
  ));
  final route = cafeReadingRoute<CafeBookChoice>((readerContext) {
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

    Widget reader(CatalogFullWork work, [Widget Function(bool)? controls]) =>
        CatalogFullWorkPage(
          title: book.title,
          author: book.author,
          work: work,
          editionControls: controls,
          cafeCover: book.cover,
          backLabel: backLabel,
          collectLabel: onSavePassage == null ? '책상에 펼치기' : '원문 담기',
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
    if (alternate == null || alternate.bookmarkKey == initial.bookmarkKey) {
      return reader(initial);
    }
    return CatalogEditionReader(
      initial: initial,
      alternate: alternate,
      reader: reader,
      onEditionChanged: remember,
    );
  }, showRoom: false);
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
  CatalogTranscription? onSavePassage,
  ValueChanged<CafeReadingVisit?>? onReading,
}) async {
  final route = cafeReadingRoute<CafeBookChoice>(
    (_) => _CafeRecommendationShelf(
      dailyBook: dailyBook,
      onSavePassage: onSavePassage,
      onReading: onReading,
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
    this.onSavePassage,
    this.onReading,
  });

  final CafeRecommendedBook dailyBook;
  final CatalogTranscription? onSavePassage;
  final ValueChanged<CafeReadingVisit?>? onReading;

  @override
  State<_CafeRecommendationShelf> createState() =>
      _CafeRecommendationShelfState();
}

class _CafeRecommendationShelfState extends State<_CafeRecommendationShelf> {
  late CafeRecommendedBook _selected = widget.dailyBook;
  bool _opening = false;

  Future<void> _openBook() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final choice = await openCafeRecommendedBook(
        context,
        _selected,
        backLabel: '추천 서가',
        onSavePassage: widget.onSavePassage,
        onReading: widget.onReading,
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
                            onTap: _opening ? null : _openBook,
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
          PaperActionFooter(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 180),
              child: FilledButton(
                key: const ValueKey('cafe-open-shelf-book'),
                onPressed: _opening ? null : _openBook,
                child: const Text('책 펼치기'),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _spine(CafeRecommendedBook book, int index) {
    final selected = book == _selected;
    void select() => setState(() => _selected = book);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Semantics(
        button: true,
        selected: selected,
        label: '${book.title} · ${book.author} · ${book.editionLabel}',
        excludeSemantics: true,
        onTap: _opening ? null : select,
        child: Tooltip(
          excludeFromSemantics: true,
          message: book.title,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: ValueKey('cafe-recommended-${book.key}'),
              borderRadius: BorderRadius.circular(4),
              onTap: _opening ? null : select,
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
                    rotateTitle: true,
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
