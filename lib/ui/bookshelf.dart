import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/library_controller.dart';
import '../data/model.dart';
import 'book_details.dart';
import 'paper.dart';

Map<String, ShelfPlacement> resolveShelfPlacements(
  LibraryController controller,
) {
  final library = controller.library;
  final practice = controller.practiceBook;
  final books = [
    practice,
    ...library.books.where((book) => book.id != practice.id),
  ];
  final placements = {for (final book in books) book.id: ?book.shelfPlacement};
  final recent =
      library.activeBook ??
      library.books.where((book) => book.id != practice.id).lastOrNull;
  if (placements.isEmpty && recent != null && recent.id != practice.id) {
    placements[recent.id] = (row: 0, order: 0, display: ShelfDisplay.cover);
  }
  var row = placements.values.fold(1, (last, item) => math.max(last, item.row));
  var order = 0;
  var used = 0;
  for (final placement in placements.values.where((item) => item.row == row)) {
    order = math.max(order, placement.order + 1);
    used += _shelfUnits(placement.display);
  }
  final largeCollection = books.length > 5;
  for (final book in books) {
    if (placements.containsKey(book.id)) continue;
    final display =
        largeCollection && book.id != practice.id && book.id != recent?.id
        ? ShelfDisplay.spine
        : ShelfDisplay.cover;
    final units = _shelfUnits(display);
    if (used + units > 6) {
      row++;
      order = 0;
      used = 0;
    }
    placements[book.id] = (row: row, order: order++, display: display);
    used += units;
  }
  return placements;
}

int _shelfUnits(ShelfDisplay display) => switch (display) {
  ShelfDisplay.cover => 2,
  ShelfDisplay.spine => 1,
  ShelfDisplay.stack => 3,
};

class Bookshelf extends StatelessWidget {
  const Bookshelf({
    super.key,
    required this.controller,
    required this.onOpen,
    required this.query,
    this.scrollController,
    this.selectedBookId,
    this.organizing = false,
  });

  final LibraryController controller;
  final ValueChanged<Book> onOpen;
  final String query;
  final ScrollController? scrollController;
  final String? selectedBookId;
  final bool organizing;

  @override
  Widget build(BuildContext context) {
    final library = controller.library;
    final practice = controller.practiceBook;
    final books = {
      for (final book in library.books) book.id: book,
      practice.id: practice,
    };
    final placements = resolveShelfPlacements(controller);
    final term = query.trim().toLowerCase();
    final ids =
        placements.keys
            .where((id) => books[id]!.title.toLowerCase().contains(term))
            .toList()
          ..sort((left, right) {
            final a = placements[left]!, b = placements[right]!;
            final row = a.row.compareTo(b.row);
            if (row != 0) return row;
            final order = a.order.compareTo(b.order);
            return order == 0 ? left.compareTo(right) : order;
          });
    if (ids.isEmpty) {
      return const Center(child: Text('일치하는 책이 없어요.'));
    }
    final groups = <int, List<String>>{};
    for (final id in ids) {
      (groups[term.isEmpty ? placements[id]!.row : 1] ??= []).add(id);
    }
    final recordBooks = {
      for (final record in library.records) record.id: record.bookId,
    };
    final pageCounts = <String?, int>{};
    for (final page in library.pages) {
      if (!recordBooks.containsKey(page.recordId)) continue;
      final bookId = recordBooks[page.recordId];
      pageCounts.update(bookId, (count) => count + 1, ifAbsent: () => 1);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(490.0, constraints.maxWidth - 28);
        final inside = math.max(1.0, width - 40);
        final gap = inside < 340 ? 6.0 : 9.0;
        final coverWidth = math.max(
          48.0,
          math.min(110.0, (inside - 2 * gap) / 3),
        );
        final bookHeight = coverWidth * 1.36;
        final rows = <({List<_ShelfItem> items, bool featured})>[];
        for (final entry in groups.entries) {
          final featured =
              entry.key == 0 &&
              entry.value.length == 1 &&
              placements[entry.value.single]!.display == ShelfDisplay.cover;
          final items = <_ShelfItem>[];
          for (final id in entry.value) {
            final display = term.isEmpty
                ? placements[id]!.display
                : ShelfDisplay.cover;
            if (display == ShelfDisplay.stack &&
                items.isNotEmpty &&
                items.last.display == ShelfDisplay.stack &&
                items.last.ids.length < 3) {
              items.last.ids.add(id);
              continue;
            }
            items.add((
              ids: [id],
              display: display,
              width: math.min(inside, switch (display) {
                ShelfDisplay.cover when featured => math.min(
                  158.0,
                  inside * .54,
                ),
                ShelfDisplay.cover => coverWidth,
                ShelfDisplay.spine => 48.0,
                ShelfDisplay.stack => math.max(92.0, coverWidth * 1.31),
              }),
            ));
          }
          var row = <_ShelfItem>[];
          var used = 0.0;
          for (final item in items) {
            if (row.isNotEmpty && used + gap + item.width > inside + .01) {
              rows.add((items: row, featured: featured));
              row = [];
              used = 0;
            }
            if (row.isNotEmpty) used += gap;
            row.add(item);
            used += item.width;
          }
          rows.add((items: row, featured: featured));
        }

        Widget bookTile(String id, _ShelfItem item) {
          final book = books[id]!;
          final details = controller.detailsFor(book);
          final active = library.activeBook?.id == id;
          final variant = controller.coverIndexFor(book);
          final isPractice = id == practice.id;
          final selected = selectedBookId == id;
          void onTap() => onOpen(book);
          final tile = switch (item.display) {
            ShelfDisplay.cover => Transform.translate(
              offset: Offset(0, item.width * .035),
              transformHitTests: false,
              child: BookCover(
                title: book.title,
                width: item.width,
                variant: variant,
                details: details,
                pageCount:
                    (pageCounts[id] ?? 0) +
                    (isPractice ? pageCounts[null] ?? 0 : 0),
                bookmarked: active,
              ),
            ),
            ShelfDisplay.spine || ShelfDisplay.stack => _ShelfSpine(
              title: book.title,
              width: item.width,
              height: item.display == ShelfDisplay.spine
                  ? bookHeight * .94
                  : 48,
              vertical: item.display == ShelfDisplay.spine,
              variant: variant,
              details: details,
              active: active,
            ),
          };
          return Semantics(
            label: '${book.title} ${organizing ? '고르기' : '펼치기'}',
            value: active ? '쓰던 책' : null,
            selected: organizing ? selected : null,
            excludeSemantics: true,
            button: true,
            onTap: onTap,
            child: Tooltip(
              message: book.title,
              excludeFromSemantics: true,
              child: InkWell(
                key: isPractice
                    ? const ValueKey('shelf-practice-book')
                    : ValueKey('shelf-book-$id'),
                borderRadius: BorderRadius.circular(4),
                onTap: onTap,
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    border: selected
                        ? Border.all(color: paper, width: 2)
                        : null,
                  ),
                  child: tile,
                ),
              ),
            ),
          );
        }

        return ListView.builder(
          key: const ValueKey('bookshelf-scroll'),
          controller: scrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(top: 11, bottom: 20),
          itemCount: rows.length + 2,
          itemBuilder: (context, index) {
            final Widget child;
            if (index == 0) {
              child = const _WalnutBoard(top: true);
            } else if (index > rows.length) {
              child = const _WalnutFeet();
            } else {
              final row = rows[index - 1];
              child = _WalnutShelf(
                minimumHeight: row.featured ? 0 : bookHeight + 17,
                child: Row(
                  mainAxisAlignment: row.featured
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: gap,
                  children: [
                    for (final item in row.items)
                      if (item.display == ShelfDisplay.stack)
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final id in item.ids.reversed)
                              bookTile(id, item),
                          ],
                        )
                      else
                        bookTile(item.ids.single, item),
                  ],
                ),
              );
            }
            return Center(
              child: SizedBox(width: width, child: child),
            );
          },
        );
      },
    );
  }
}

typedef _ShelfItem = ({List<String> ids, ShelfDisplay display, double width});

class _ShelfSpine extends StatelessWidget {
  const _ShelfSpine({
    required this.title,
    required this.width,
    required this.height,
    required this.vertical,
    required this.variant,
    required this.details,
    required this.active,
  });

  final String title;
  final double width, height;
  final bool vertical, active;
  final int variant;
  final BookDetailsStyle details;

  @override
  Widget build(BuildContext context) {
    final letters = title.characters.where(
      (letter) => letter.trim().isNotEmpty,
    );
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    final visibleLetters = math.max(1, (height - 24) ~/ (15 * scale));
    final text = vertical
        ? [
            ...letters.take(visibleLetters),
            if (letters.length > visibleLetters) '⋮',
          ].join('\n')
        : title;
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          boxShadow: const [
            BoxShadow(
              color: Color(0x660f0805),
              blurRadius: 5,
              offset: Offset(1, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            fit: StackFit.expand,
            children: [
              BookCoverMaterial(
                variant: variant,
                back: false,
                binding: details.binding,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0x3f000000),
                      Color(0x0dffffff),
                      Color(0x38000000),
                    ],
                    stops: [0, .35, 1],
                  ),
                ),
              ),
              Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: vertical ? 3 : 10),
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    maxLines: vertical ? visibleLetters + 1 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.08,
                      fontWeight: FontWeight.w700,
                      color: variant % 3 == 1 ? ink : const Color(0xffffefcc),
                    ),
                  ),
                ),
              ),
              if (active)
                Positioned(
                  top: 0,
                  right: 6,
                  child: RibbonBookmark(
                    choice: details.ribbon,
                    width: 9,
                    height: 18,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

const _walnutAsset = 'assets/images/cafe-walnut-longgrain.jpg';

class _WalnutSurface extends StatelessWidget {
  const _WalnutSurface({required this.shading, this.horizontal = false});
  final Gradient shading;
  final bool horizontal;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: Color(0xff725038)),
      RotatedBox(
        quarterTurns: horizontal ? 1 : 0,
        child: Image.asset(_walnutAsset, fit: BoxFit.fill, cacheWidth: 700),
      ),
      DecoratedBox(decoration: BoxDecoration(gradient: shading)),
    ],
  );
}

class _WalnutBoard extends StatelessWidget {
  const _WalnutBoard({this.top = false});
  final bool top;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.vertical(top: Radius.circular(top ? 4 : 0)),
    child: SizedBox(
      width: double.infinity,
      height: top ? 18 : 12,
      child: const _WalnutSurface(
        horizontal: true,
        shading: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x42ffe4bb), Color(0x0cffe4bb), Color(0x55130905)],
          stops: [0, .27, 1],
        ),
      ),
    ),
  );
}

class _WalnutShelf extends StatelessWidget {
  const _WalnutShelf({required this.minimumHeight, required this.child});
  final double minimumHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Stack(
        children: [
          const Positioned.fill(
            child: _WalnutSurface(
              shading: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x650e0804),
                  Color(0x071c0d05),
                  Color(0x36251508),
                ],
                stops: [0, .3, 1],
              ),
            ),
          ),
          const Positioned.fill(left: 0, right: null, child: _WalnutPost()),
          const Positioned.fill(left: null, right: 0, child: _WalnutPost()),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: minimumHeight),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 15, 20, 0),
                child: child,
              ),
            ),
          ),
        ],
      ),
      const _WalnutBoard(),
    ],
  );
}

class _WalnutPost extends StatelessWidget {
  const _WalnutPost();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 13,
    child: _WalnutSurface(
      shading: LinearGradient(
        colors: [Color(0x45120b05), Color(0x30ffe1b5), Color(0x461c1005)],
        stops: [0, .68, 1],
      ),
    ),
  );
}

class _WalnutFeet extends StatelessWidget {
  const _WalnutFeet();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 25,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          top: 8,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x1f422917), Color(0x00422917)],
              ),
            ),
          ),
        ),
        Positioned.fill(left: 0, right: null, child: _WalnutPost()),
        Positioned.fill(left: null, right: 0, child: _WalnutPost()),
      ],
    ),
  );
}
