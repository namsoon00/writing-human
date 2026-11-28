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

class Bookshelf extends StatefulWidget {
  const Bookshelf({
    super.key,
    required this.controller,
    required this.onOpen,
    required this.query,
    this.scrollController,
    this.selectedBookId,
    this.organizing = false,
    this.animateOpening = true,
  });

  final LibraryController controller;
  final ValueChanged<Book> onOpen;
  final String query;
  final ScrollController? scrollController;
  final String? selectedBookId;
  final bool organizing, animateOpening;

  @override
  State<Bookshelf> createState() => _BookshelfState();
}

class _BookshelfState extends State<Bookshelf>
    with SingleTickerProviderStateMixin {
  final _stage = GlobalKey();
  late final AnimationController _motion;
  _BookPull? _pull;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isCurrent = ModalRoute.isCurrentOf(context) != false;
    final enablesTicking = TickerMode.valuesOf(context).enabled;
    if (!isCurrent || !enablesTicking) _cancelPull();
  }

  void _cancelPull() {
    if (_pull == null) return;
    _motion.stop();
    _pull = null;
  }

  @override
  void didUpdateWidget(Bookshelf oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animateOpening ||
        widget.organizing ||
        oldWidget.query != widget.query ||
        oldWidget.controller != widget.controller) {
      _cancelPull();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  Future<void> _open(
    BuildContext tileContext,
    Book book,
    Widget tile, {
    Widget? front,
  }) async {
    if (_pull != null) return;
    if (widget.organizing ||
        !widget.animateOpening ||
        !widget.controller.library.style.pageMotion ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      widget.onOpen(book);
      return;
    }

    final stage = _stage.currentContext?.findRenderObject();
    final source = tileContext.findRenderObject();
    if (stage is! RenderBox ||
        source is! RenderBox ||
        !stage.hasSize ||
        !source.hasSize) {
      widget.onOpen(book);
      return;
    }

    final origin =
        source.localToGlobal(Offset.zero, ancestor: stage) & source.size;
    final width = front == null ? origin.width * 1.04 : origin.height / 1.28;
    final direction = origin.center.dx < stage.size.width / 2 ? 1.0 : -1.0;
    final center = (origin.center.dx + 11 * direction)
        .clamp(width / 2, math.max(width / 2, stage.size.width - width / 2))
        .toDouble();
    final pull = (
      id: book.id,
      source: origin,
      destination: Rect.fromCenter(
        center: Offset(center, origin.center.dy - 13),
        width: width,
        height: origin.height * 1.035,
      ),
      tile: tile,
      front: front,
      direction: direction,
    );
    setState(() => _pull = pull);
    try {
      await _motion.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted || _pull != pull) return;
    setState(() => _pull = null);
    if (ModalRoute.isCurrentOf(context) == false) return;
    final controller = widget.controller;
    final current = book.id == controller.practiceBook.id
        ? controller.practiceBook
        : controller.library.books
              .where((item) => item.id == book.id)
              .firstOrNull;
    if (current != null) widget.onOpen(current);
  }

  Widget _liftedBook(_BookPull pull) => AnimatedBuilder(
    animation: _motion,
    builder: (context, _) {
      final progress = Curves.easeOutCubic.transform(_motion.value);
      final rect = Rect.lerp(pull.source, pull.destination, progress)!;
      final reveal = pull.front == null
          ? 0.0
          : ((progress - .12) / .49).clamp(0.0, 1.0);
      return Positioned.fromRect(
        key: ValueKey('shelf-lifted-${pull.id}'),
        rect: rect,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .0012)
                ..rotateY(pull.direction * progress * .18)
                ..rotateZ(-pull.direction * progress * .045),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(
                        0xff422c1d,
                      ).withValues(alpha: progress * .24),
                      blurRadius: 10 * progress,
                      offset: Offset(3 * progress, 7 * progress),
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  fit: StackFit.expand,
                  children: [
                    if (progress > 0)
                      Positioned(
                        top: 4,
                        bottom: 4,
                        right: -3 * progress,
                        width: 6 * progress,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.horizontal(
                              right: Radius.circular(2),
                            ),
                            gradient: LinearGradient(
                              colors: [
                                Color(0xffb6a38b),
                                Color(0xffefe5cf),
                                Color(0xffcbbc9f),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (reveal < 1)
                      Opacity(
                        opacity: 1 - reveal,
                        child: FittedBox(
                          fit: BoxFit.fill,
                          child: SizedBox.fromSize(
                            size: pull.source.size,
                            child: pull.tile,
                          ),
                        ),
                      ),
                    if (pull.front case final front? when reveal > 0)
                      Opacity(
                        opacity: reveal,
                        child: FittedBox(fit: BoxFit.contain, child: front),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final library = controller.library;
    final practice = controller.practiceBook;
    final books = {
      for (final book in library.books) book.id: book,
      practice.id: practice,
    };
    final placements = resolveShelfPlacements(controller);
    final term = widget.query.trim().toLowerCase();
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
          final selected = widget.selectedBookId == id;
          final pulling = _pull?.id == id;
          final pageCount =
              (pageCounts[id] ?? 0) + (isPractice ? pageCounts[null] ?? 0 : 0);
          Widget cover(double width) => BookCover(
            title: book.title,
            width: width,
            variant: variant,
            details: details,
            pageCount: pageCount,
            materialPreview: true,
            bookmarked: active,
          );
          final tile = switch (item.display) {
            ShelfDisplay.cover => Transform.translate(
              offset: Offset(0, item.width * .035),
              transformHitTests: false,
              child: cover(item.width),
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
          return Builder(
            builder: (context) {
              void onTap() => _open(
                context,
                book,
                tile,
                front: item.display == ShelfDisplay.spine
                    ? cover(bookHeight / 1.36)
                    : null,
              );
              return Semantics(
                label: '${book.title} ${widget.organizing ? '고르기' : '펼치기'}',
                value: active ? '쓰던 책' : null,
                selected: widget.organizing ? selected : null,
                excludeSemantics: true,
                button: true,
                onTap: _pull == null ? onTap : null,
                child: Tooltip(
                  message: book.title,
                  excludeFromSemantics: true,
                  child: InkWell(
                    key: isPractice
                        ? const ValueKey('shelf-practice-book')
                        : ValueKey('shelf-book-$id'),
                    borderRadius: BorderRadius.circular(4),
                    onTap: _pull == null ? onTap : null,
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        border: selected
                            ? Border.all(color: brandInk, width: 2)
                            : null,
                      ),
                      child: Opacity(opacity: pulling ? 0 : 1, child: tile),
                    ),
                  ),
                ),
              );
            },
          );
        }

        return Stack(
          key: _stage,
          fit: StackFit.expand,
          children: [
            AbsorbPointer(
              absorbing: _pull != null,
              child: ListView.builder(
                key: const ValueKey('bookshelf-scroll'),
                controller: widget.scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(top: 11, bottom: 24),
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final row = rows[index];
                  return Center(
                    child: SizedBox(
                      width: width,
                      child: _WalnutShelf(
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
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_pull case final pull?) _liftedBook(pull),
          ],
        );
      },
    );
  }
}

typedef _BookPull = ({
  String id,
  Rect source,
  Rect destination,
  Widget tile,
  Widget? front,
  double direction,
});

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
              color: Color(0x30503a28),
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
                      Color(0x24000000),
                      Color(0x0dffffff),
                      Color(0x26000000),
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

class _WalnutBoard extends StatelessWidget {
  const _WalnutBoard();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x304e3625),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        width: double.infinity,
        height: 8,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xff735640)),
            RotatedBox(
              quarterTurns: 1,
              child: Image.asset(
                _walnutAsset,
                fit: BoxFit.fill,
                cacheWidth: 700,
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x3dffedda),
                    Color(0x0cffe4bb),
                    Color(0x46230e08),
                  ],
                  stops: [0, .35, 1],
                ),
              ),
            ),
          ],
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
      const _WalnutBoard(),
    ],
  );
}
