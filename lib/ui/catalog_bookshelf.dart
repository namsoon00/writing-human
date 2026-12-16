import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/book_detail_style.dart';
import 'bookshelf.dart';
import 'book_details.dart';
import 'paper_layout.dart';

typedef CatalogShelfBook = ({
  Key key,
  bool onShelf,
  String title,
  String author,
  String editions,
  String? artwork,
  int coverIndex,
  VoidCallback? onTap,
  VoidCallback? onLongPress,
});

/// The catalog shares the notebook shelf's wood and covers.
class CatalogBookshelf extends StatelessWidget {
  const CatalogBookshelf({super.key, required this.books});

  final List<CatalogShelfBook> books;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final available = constraints.crossAxisExtent;
      final shelfWidth = (available - 28).clamp(0.0, 490.0);
      final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
      const gap = 5.0;
      const sidePadding = 12.0;
      final inside = math.max(0.0, shelfWidth - 2 * sidePadding);
      final minimumWidth = PaperLayout.minTarget * math.max(1.0, textScale);
      final columns = ((inside + gap) ~/ (minimumWidth + gap)).clamp(1, 6);
      final width = math.min(84.0, (inside - gap * (columns - 1)) / columns);
      final height = 142 + 35 * (textScale - 1).clamp(0.0, 1.0);
      return SliverList.builder(
        itemCount: (books.length + columns - 1) ~/ columns,
        itemBuilder: (context, row) {
          final first = row * columns;
          final last = math.min(first + columns, books.length);
          return Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: shelfWidth,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: WalnutShelf(
                  key: ValueKey('catalog-shelf-row-$row'),
                  minimumHeight: height + 15,
                  inCabinet: false,
                  sidePadding: sidePadding,
                  child: Row(
                    children: [
                      for (var index = first; index < last; index++) ...[
                        if (index > first) const SizedBox(width: gap),
                        _CatalogSpine(
                          book: books[index],
                          width: width,
                          height: height,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

class _CatalogSpine extends StatelessWidget {
  const _CatalogSpine({
    required this.book,
    required this.width,
    required this.height,
  });

  final CatalogShelfBook book;
  final double width, height;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${book.title} · ${book.author}',
    value: book.onShelf ? '${book.editions} · 책장에 꽂은 작품' : book.editions,
    button: true,
    enabled: book.onTap != null,
    onTap: book.onTap,
    onLongPress: book.onLongPress,
    excludeSemantics: true,
    child: TextFieldTapRegion(
      child: Tooltip(
        message: '${book.title} · ${book.author}\n${book.editions}',
        triggerMode: book.onLongPress == null
            ? null
            : TooltipTriggerMode.manual,
        excludeFromSemantics: true,
        child: InkWell(
          key: book.key,
          onTap: book.onTap,
          onLongPress: book.onLongPress,
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            children: [
              ShelfBookSpine(
                title: book.title,
                variant: book.coverIndex,
                width: width,
                height: height,
                compactTitle: true,
                vertical: true,
                active: false,
                details: const BookDetailsStyle(),
                artwork: switch (book.artwork) {
                  final path? => Image.asset(path, excludeFromSemantics: true),
                  null => null,
                },
              ),
              if (book.onShelf)
                const Positioned(
                  top: 0,
                  right: 5,
                  child: RibbonBookmark(width: 9, height: 23),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
