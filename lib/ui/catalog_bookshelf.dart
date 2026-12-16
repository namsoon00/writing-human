import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/book_detail_style.dart';
import 'bookshelf.dart';
import 'book_details.dart';
import 'paper_layout.dart';
import 'shelf_drag.dart';

typedef CatalogShelfBook = ({
  String id,
  Key key,
  bool onShelf,
  String title,
  String author,
  String editions,
  String? artwork,
  int coverIndex,
  VoidCallback? onTap,
});

/// The catalog shares the notebook shelf's wood and covers.
class CatalogBookshelf extends StatelessWidget {
  const CatalogBookshelf({super.key, required this.books, this.placement});

  final List<CatalogShelfBook> books;
  final ShelfDragInteraction<StatefulWidget>? placement;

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
      final rows = [
        for (var i = 0; i < books.length; i += columns)
          books.sublist(i, math.min(i + columns, books.length)),
      ];
      final drag = placement;
      if (drag != null) {
        drag.shelfDragRows = [
          for (final row in rows) row.map((book) => book.id).toList(),
        ];
      }
      return SliverList.builder(
        itemCount: rows.length,
        itemBuilder: (context, index) {
          final row = rows[index];
          final shelf = Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: shelfWidth,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: KeyedSubtree(
                  key: drag?.shelfDragRowKey(index),
                  child: WalnutShelf(
                    key: ValueKey('catalog-shelf-row-$index'),
                    minimumHeight: height + 15,
                    inCabinet: false,
                    sidePadding: sidePadding,
                    child: Row(
                      spacing: gap,
                      children: [
                        for (final book in row)
                          _CatalogSpine(
                            book: book,
                            width: width,
                            height: height,
                            placement: drag,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          return drag == null
              ? shelf
              : ShelfDragOrigin(
                  holding: row.any((book) => book.id == drag.heldShelfBook),
                  child: shelf,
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
    required this.placement,
  });

  final CatalogShelfBook book;
  final double width, height;
  final ShelfDragInteraction<StatefulWidget>? placement;

  @override
  Widget build(BuildContext context) {
    final drag = placement;
    final onTap = drag?.heldShelfBook == null ? book.onTap : null;
    final cover = Stack(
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
    );
    final shift = drag?.shelfBookShift(book.id) ?? 0;
    final face = shift == 0
        ? cover
        : Transform.translate(
            offset: Offset(shift, 0),
            transformHitTests: false,
            child: cover,
          );
    return Semantics(
      key: drag?.shelfDragBookKey(book.id),
      label: '${book.title} · ${book.author}',
      value: book.onShelf ? '${book.editions} · 책장에 꽂은 작품' : book.editions,
      button: true,
      enabled: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: TextFieldTapRegion(
        child: Tooltip(
          message: '${book.title} · ${book.author}\n${book.editions}',
          triggerMode: drag != null ? TooltipTriggerMode.manual : null,
          excludeFromSemantics: true,
          child: InkWell(
            key: book.key,
            onTap: onTap,
            borderRadius: BorderRadius.circular(4),
            child: drag == null
                ? face
                : drag.holdShelfBook(
                    book.id,
                    cover,
                    Opacity(
                      opacity: drag.heldShelfBook == book.id ? .25 : 1,
                      child: face,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
