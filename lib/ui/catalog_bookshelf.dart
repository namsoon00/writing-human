import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'bookshelf.dart';
import 'paper.dart';

typedef CatalogShelfBook = ({
  Key key,
  String title,
  String author,
  String editions,
  int coverIndex,
  VoidCallback? onTap,
});

/// The catalog shares the notebook shelf's wood and covers, with a fixed
/// reading order and no editable notebook state.
class CatalogBookshelf extends StatelessWidget {
  const CatalogBookshelf({super.key, required this.books});

  final List<CatalogShelfBook> books;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final available = constraints.crossAxisExtent;
      final shelfWidth = (available - 28).clamp(0.0, 490.0);
      final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
      final columns = available < 240
          ? 1
          : available < 320 || largeText
          ? 2
          : 3;
      const gap = 8.0;
      final coverWidth = ((shelfWidth - 40 - gap * (columns - 1)) / columns)
          .clamp(0.0, 134.0);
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
                  minimumHeight: coverWidth * 1.36 + 15,
                  inCabinet: false,
                  child: Row(
                    children: [
                      for (var index = first; index < last; index++) ...[
                        if (index > first) const SizedBox(width: gap),
                        _CatalogCover(book: books[index], width: coverWidth),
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

class _CatalogCover extends StatelessWidget {
  const _CatalogCover({required this.book, required this.width});

  final CatalogShelfBook book;
  final double width;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${book.title} · ${book.author}',
    value: book.editions,
    button: true,
    enabled: book.onTap != null,
    onTap: book.onTap,
    excludeSemantics: true,
    child: Tooltip(
      message: '${book.title} · ${book.author}\n${book.editions}',
      excludeFromSemantics: true,
      child: InkWell(
        key: book.key,
        onTap: book.onTap,
        borderRadius: BorderRadius.circular(4),
        child: Transform.translate(
          offset: Offset(0, width * .035),
          transformHitTests: false,
          child: BookCover(
            title: book.title,
            variant: book.coverIndex,
            width: width,
            minimumTitleSize: 13,
            materialPreview: true,
          ),
        ),
      ),
    ),
  );
}
