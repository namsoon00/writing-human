import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;

import '../data/library_controller.dart';
import '../data/model.dart';
import '../data/shelf_placements.dart';
import '../source/shelf_source_catalog.dart';
import 'book_details.dart';
import 'browser_motion_stub.dart'
    if (dart.library.js_interop) 'browser_motion_web.dart';
import 'paper.dart';
import 'shelf_move.dart';

enum ShelfFilter {
  all('전체'),
  reading('읽는 책'),
  writing('쓰는 책');

  const ShelfFilter(this.label);
  final String label;
}

class Bookshelf extends StatefulWidget {
  static const trailingPadding = 24.0;

  const Bookshelf({
    super.key,
    required LibraryController this.controller,
    required this.onOpen,
    required this.query,
    this.scrollController,
    this.writingMatches,
    this.filter = ShelfFilter.all,
    this.dailySlip,
    this.selectedBookId,
    this.organizing = false,
    this.animateOpening = true,
    this.onOpenSourceBook,
    this.onShelfBookId,
    this.allowPlacement = false,
    this.placingBookId,
    this.onPlaced,
  }) : selecting = false,
       fallbackBooks = const [],
       fallbackCoverIndex = null,
       selectionDisplay = null;

  const Bookshelf.forSelection({
    super.key,
    this.controller,
    this.fallbackBooks = const [],
    this.fallbackCoverIndex,
    required this.onOpen,
    required this.selectedBookId,
    this.selectionDisplay,
  }) : selecting = true,
       filter = ShelfFilter.all,
       query = '',
       scrollController = null,
       writingMatches = null,
       dailySlip = null,
       organizing = false,
       animateOpening = false,
       onOpenSourceBook = null,
       onShelfBookId = null,
       allowPlacement = false,
       placingBookId = null,
       onPlaced = null;

  final LibraryController? controller;
  final List<Book> fallbackBooks;
  final int Function(Book?)? fallbackCoverIndex;
  final ValueChanged<Book> onOpen;
  final ValueChanged<ShelfSourceBook>? onOpenSourceBook;
  final ValueChanged<String>? onShelfBookId;
  final String query;
  final ShelfFilter filter;
  final ScrollController? scrollController;
  final ({int count, IndexedWidgetBuilder builder})? writingMatches;
  final Widget? dailySlip;
  final String? selectedBookId;
  final bool organizing, selecting, animateOpening, allowPlacement;
  final String? placingBookId;
  final VoidCallback? onPlaced;
  final Widget Function(BuildContext, Widget cover, String title)?
  selectionDisplay;

  @override
  State<Bookshelf> createState() => _BookshelfState();
}

class _BookshelfState extends State<Bookshelf>
    with SingleTickerProviderStateMixin {
  final _stage = GlobalKey();
  late final AnimationController _motion;
  _BookPull? _pull;
  final _bookKeys = <String, GlobalKey>{};
  final _rowKeys = <int, GlobalKey>{};
  final _internalScroll = ScrollController();
  List<_ShelfRow> _rows = const [];
  _ShelfDrag? _drag;
  _ShelfDrop? _preview;
  Timer? _edgeScroll;

  ScrollController get _scroll => widget.scrollController ?? _internalScroll;

  bool get _canPlace {
    final controller = widget.controller;
    return widget.allowPlacement &&
        widget.query.trim().isEmpty &&
        widget.filter == ShelfFilter.all &&
        controller != null &&
        !controller.composing &&
        !controller.saving &&
        controller.saveError == null &&
        _pull == null;
  }

  Rect? _bounds(GlobalKey? key) {
    final stage = _stage.currentContext?.findRenderObject();
    final box = key?.currentContext?.findRenderObject();
    if (stage is! RenderBox ||
        box is! RenderBox ||
        !box.hasSize ||
        !stage.hasSize) {
      return null;
    }
    return box.localToGlobal(Offset.zero, ancestor: stage) & box.size;
  }

  Offset? _onShelf(Offset position) {
    final stage = _stage.currentContext?.findRenderObject();
    if (stage is! RenderBox || !stage.hasSize) return null;
    final local = stage.globalToLocal(position);
    return (Offset.zero & stage.size).contains(local) ? local : null;
  }

  _ShelfDrop? _dropAt(Offset global, String movingId) {
    final point = _onShelf(global);
    if (point == null) return null;
    final placements = resolveShelfPlacements(widget.controller!.library);
    for (final (index, row) in _rows.indexed) {
      final area = _bounds(_rowKeys[index]);
      if (area == null || !area.contains(point)) continue;
      Rect? closest;
      String? neighbor;
      var distance = double.infinity;
      for (final id in row.items.expand((item) => item.ids)) {
        final rect = _bounds(_bookKeys[id]);
        if (rect == null) continue;
        final nearest = Offset(
          point.dx.clamp(rect.left, rect.right),
          point.dy.clamp(rect.top, rect.bottom),
        );
        final candidate = (point - nearest).distanceSquared;
        if (candidate < distance) {
          distance = candidate;
          closest = rect;
          neighbor = id;
        }
      }
      if (closest == null || neighbor == null || neighbor == movingId) {
        return null;
      }
      final after = point.dx >= closest.center.dx;
      return (
        destination: _destinationFor(placements, neighbor, after),
        neighbor: neighbor,
        after: after,
        marker: Rect.fromLTWH(
          after ? closest.right + 1 : closest.left - 4,
          closest.top + 2,
          3,
          closest.height - 4,
        ),
      );
    }
    return null;
  }

  ShelfDestination _destinationFor(
    Map<String, ShelfPlacement> placements,
    String neighbor,
    bool after,
  ) {
    final row = placements[neighbor]!.row;
    final ids = shelfBooksInOrder(placements, row);
    final index = ids.indexOf(neighbor) + (after ? 1 : 0);
    return (row: row, before: index == ids.length ? null : ids[index]);
  }

  void _startDrag(String id, Widget face, Offset global) {
    if (!_canPlace || _drag != null) return;
    final bounds = _bounds(_bookKeys[id]);
    final point = _onShelf(global);
    if (bounds == null || point == null || global.dx < 24) return;
    setState(() => _drag = _ShelfDrag(id, face, bounds, point, global));
  }

  void _updateDrag(String id, Offset global) {
    final drag = _drag;
    if (drag == null || drag.id != id) return;
    drag.pointer = global;
    if ((global - drag.start).distance >= 10) drag.moved = true;
    setState(() => _preview = drag.moved ? _dropAt(global, id) : null);
    _edgeScroll ??= Timer.periodic(
      const Duration(milliseconds: 34),
      (_) => _scrollWhileHolding(),
    );
  }

  void _scrollWhileHolding() {
    final drag = _drag;
    final stage = _stage.currentContext?.findRenderObject();
    if (drag == null ||
        !drag.moved ||
        stage is! RenderBox ||
        !_scroll.hasClients) {
      return;
    }
    final point = _onShelf(drag.pointer);
    if (point == null) return;
    final dy = point.dy;
    const edge = 46.0;
    final delta = dy < edge
        ? -(edge - dy)
        : math.max(0.0, dy - (stage.size.height - edge));
    if (delta == 0) return;
    final position = _scroll.position;
    final target = (position.pixels + delta * .24).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target == position.pixels) return;
    _scroll.jumpTo(target);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _drag == drag) {
        setState(() => _preview = _dropAt(drag.pointer, drag.id));
      }
    });
  }

  void _clearDrag() {
    _edgeScroll?.cancel();
    _edgeScroll = null;
    _drag = null;
    _preview = null;
  }

  void _cancelDrag(String id) {
    if (_drag?.id == id) setState(_clearDrag);
  }

  void _finishDrag(String id, Offset global) {
    final drag = _drag;
    if (drag == null || drag.id != id) return;
    final drop = drag.moved ? _dropAt(global, id) : null;
    setState(_clearDrag);
    if (drop != null) _place(id, drop.destination);
  }

  void _place(String id, ShelfDestination destination) {
    if (!_canPlace || ModalRoute.isCurrentOf(context) == false) return;
    widget.onPlaced?.call();
    unawaited(saveShelfMove(context, widget.controller!, id, destination));
  }

  Widget _heldBook(_ShelfDrag drag) {
    final stage = _stage.currentContext?.findRenderObject();
    final point = stage is RenderBox
        ? stage.globalToLocal(drag.pointer)
        : drag.origin;
    // Keep the lower part of the insertion marker visible below the hand.
    final lift = drag.moved ? drag.bounds.bottom - drag.origin.dy + 12 : 9.0;
    return Positioned.fromRect(
      rect: drag.bounds.shift(point - drag.origin - Offset(0, lift)),
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Material(
            color: Colors.transparent,
            elevation: 9,
            borderRadius: BorderRadius.circular(4),
            child: drag.face,
          ),
        ),
      ),
    );
  }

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
    if (!isCurrent || !enablesTicking) {
      _cancelPull();
      _clearDrag();
    }
  }

  void _cancelPull() {
    if (_pull == null) return;
    _motion.stop();
    _pull = null;
  }

  @override
  void didUpdateWidget(Bookshelf oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_canPlace || oldWidget.controller != widget.controller) _clearDrag();
    if (!widget.animateOpening ||
        widget.organizing ||
        oldWidget.query != widget.query ||
        oldWidget.controller != widget.controller) {
      _cancelPull();
    }
  }

  @override
  void dispose() {
    _clearDrag();
    _internalScroll.dispose();
    _motion.dispose();
    super.dispose();
  }

  Future<void> _open(
    BuildContext tileContext,
    String id,
    Widget tile,
    VoidCallback onOpen,
  ) async {
    if (_pull != null) return;
    final controller = widget.controller;
    if (widget.organizing ||
        !widget.animateOpening ||
        controller == null ||
        !controller.library.style.pageMotion ||
        MediaQuery.disableAnimationsOf(context) ||
        // The app always exposes semantics on the web, even for ordinary taps.
        (!kIsWeb && MediaQuery.accessibleNavigationOf(context)) ||
        browserRequestsReducedMotion() ||
        !TickerMode.valuesOf(context).enabled) {
      onOpen();
      return;
    }

    final stage = _stage.currentContext?.findRenderObject();
    final source = tileContext.findRenderObject();
    if (stage is! RenderBox ||
        source is! RenderBox ||
        !stage.hasSize ||
        !source.hasSize) {
      onOpen();
      return;
    }

    final origin =
        source.localToGlobal(Offset.zero, ancestor: stage) & source.size;
    // Every shelf uses a gap of at least six logical pixels. Keep the
    // expansion inside that gap while lifting the book from its own slot.
    final scale = math.min(1.045, 1 + 4 / origin.width);
    final lift = (origin.height * .065).clamp(8.0, 14.0);
    final pull = (
      id: id,
      source: origin,
      destination: Rect.fromCenter(
        center: origin.center.translate(0, -lift),
        width: origin.width * scale,
        height: origin.height * scale,
      ),
      tile: tile,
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
    if (controller.library.books.any((book) => book.id == id) ||
        controller.library.sourceBooks.any((book) => book.id == id)) {
      onOpen();
    }
  }

  Widget _liftedBook(_BookPull pull) => AnimatedBuilder(
    animation: _motion,
    builder: (context, _) {
      // Let the extracted book register before opening its saved place.
      final progress = const Interval(
        0,
        .78,
        curve: Curves.easeOutCubic,
      ).transform(_motion.value);
      final rect = Rect.lerp(pull.source, pull.destination, progress)!;
      return Positioned.fromRect(
        key: ValueKey('shelf-lifted-${pull.id}'),
        rect: rect,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: ClipRect(
              child: FittedBox(
                child: SizedBox.fromSize(
                  size: pull.source.size,
                  child: RepaintBoundary(child: pull.tile),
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
    final library = controller?.library ?? Library(books: widget.fallbackBooks);
    final includeSources =
        widget.onOpenSourceBook != null || widget.onShelfBookId != null;
    final sources = {
      if (includeSources)
        for (final book in library.sourceBooks) book.id: book,
    };
    final books = {
      for (final book in library.books) book.id: book,
      for (final book in sources.values)
        book.id: Book(
          id: book.id,
          title: book.title,
          author: book.author,
          coverIndex: sourceBookCover(book.key),
        ),
    };
    final placements = resolveShelfPlacements(
      library,
      includeSources: includeSources,
    );
    final term = widget.query.trim().toLowerCase();
    final ids =
        placements.keys.where((id) {
          final reading = sources.containsKey(id);
          if (widget.filter == ShelfFilter.reading && !reading) return false;
          if (widget.filter == ShelfFilter.writing && reading) return false;
          final book = books[id]!;
          return book.title.toLowerCase().contains(term) ||
              (sources.containsKey(id) &&
                  book.author.toLowerCase().contains(term));
        }).toList()..sort((left, right) {
          final a = placements[left]!, b = placements[right]!;
          final row = a.row.compareTo(b.row);
          if (row != 0) return row;
          final order = a.order.compareTo(b.order);
          return order == 0 ? left.compareTo(right) : order;
        });
    final writingMatches = widget.writingMatches;
    final dailySlip = term.isEmpty ? widget.dailySlip : null;
    if (ids.isEmpty && writingMatches == null && dailySlip == null) {
      return Center(child: Text(term.isEmpty ? '아직 책이 없어요.' : '검색 결과가 없어요.'));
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
        final slipWidth = math.min(inside, (inside * .44).clamp(126.0, 184.0));
        final slipBesideCover = dailySlip != null && inside >= 222;
        final coverWidth = math.max(
          48.0,
          math.min(110.0, (inside - 2 * gap) / 3),
        );
        final bookHeight = coverWidth * 1.36;
        final rows = <_ShelfRow>[];
        for (final entry in groups.entries) {
          final featured =
              entry.key == 0 &&
              entry.value.length == 1 &&
              !sources.containsKey(entry.value.single) &&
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
                  slipBesideCover
                      ? math.min(inside * .54, inside - slipWidth - gap)
                      : inside * .54,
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

        _rows = rows;
        final canPlace = _canPlace;
        final choosing = canPlace ? widget.placingBookId : null;
        final first = rows.firstOrNull;
        final firstWidth = first == null
            ? 0.0
            : first.items.fold(0.0, (used, item) => used + item.width + gap);
        final shareShelf =
            dailySlip != null &&
            first != null &&
            firstWidth + slipWidth <= inside + .01;
        final slipShelfCount = dailySlip != null && !shareShelf ? 1 : 0;
        final emptyRowCount = dailySlip != null && rows.isEmpty ? 1 : 0;
        final shelfCount = slipShelfCount + rows.length + emptyRowCount;
        final activeBook = library.activeBook;

        Widget note() => SizedBox(width: slipWidth, child: dailySlip);

        BookDetailsStyle detailsFor(Book book) =>
            controller?.detailsFor(book) ??
            book.detailOverrides.entries.fold<BookDetailsStyle>(
              library.style.bookDetails,
              (style, entry) => style.withChoice(entry.key, entry.value),
            );
        int variantFor(Book book) =>
            controller?.coverIndexFor(book) ??
            widget.fallbackCoverIndex?.call(book) ??
            book.coverIndex ??
            math.max(0, library.books.indexOf(book)) % 3;
        Widget? sourceIllustration(String id, {bool cover = false}) {
          final source = sources[id];
          final asset = source == null
              ? null
              : sourceBookArtwork(source.key, cover: cover);
          return asset == null
              ? null
              : Image.asset(
                  asset,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                );
        }

        Widget coverFor(Book book, double width) => BookCover(
          title: book.title,
          width: width,
          variant: variantFor(book),
          details: detailsFor(book),
          pageCount: pageCounts[book.id] ?? 0,
          materialPreview: true,
          bookmarked: activeBook?.id == book.id,
          illustration: sourceIllustration(book.id, cover: true),
        );

        Widget bookTile(
          String id,
          _ShelfItem item, {
          bool featuredCopy = false,
        }) {
          final book = books[id]!;
          final active = activeBook?.id == id;
          final selected = widget.selectedBookId == id;
          final pulling = !featuredCopy && _pull?.id == id;
          final spineArt = item.display == ShelfDisplay.cover
              ? null
              : sourceIllustration(id);
          final tile = switch (item.display) {
            ShelfDisplay.cover => Transform.translate(
              offset: Offset(0, item.width * .035),
              transformHitTests: false,
              child: coverFor(book, item.width),
            ),
            ShelfDisplay.spine || ShelfDisplay.stack => ShelfBookSpine(
              title: book.title,
              width: item.width,
              height: item.display == ShelfDisplay.spine
                  ? bookHeight * .94
                  : 48,
              vertical: item.display == ShelfDisplay.spine,
              variant: variantFor(book),
              details: detailsFor(book),
              active: active,
              artwork: spineArt,
              reserveArtwork: spineArt != null,
              compactTitle: sources.containsKey(id),
              rotateTitle:
                  widget.selecting && item.display == ShelfDisplay.spine,
            ),
          };
          return Builder(
            builder: (context) {
              void open() {
                if (widget.onShelfBookId case final select?) {
                  select(id);
                } else if (sources[id] case final source?) {
                  widget.onOpenSourceBook?.call(source);
                } else {
                  final current = controller?.library.books
                      .where((candidate) => candidate.id == id)
                      .firstOrNull;
                  widget.onOpen(current ?? book);
                }
              }

              void onTap() {
                if (featuredCopy) {
                  open();
                } else {
                  unawaited(_open(context, id, tile, open));
                }
              }

              final arrangeTile = canPlace && !featuredCopy;
              final held = arrangeTile && _drag?.id == id;
              final preview = _preview;
              final shift = arrangeTile && preview?.neighbor == id
                  ? (preview!.after ? -4.0 : 4.0)
                  : 0.0;
              final face = DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: selected
                      ? Border.all(
                          color: widget.selecting
                              ? const Color(0xffc2a589)
                              : brandInk,
                          width: widget.selecting ? 1 : 2,
                        )
                      : null,
                ),
                child: Opacity(
                  opacity: pulling ? 0 : (held ? .25 : 1),
                  child: shift == 0
                      ? tile
                      : Transform.translate(
                          offset: Offset(shift, 0),
                          transformHitTests: false,
                          child: tile,
                        ),
                ),
              );
              final choosingHere = choosing != null && arrangeTile;
              final tapEnabled =
                  _pull == null && _drag == null && choosing == null;
              return Semantics(
                key: arrangeTile
                    ? _bookKeys.putIfAbsent(id, GlobalKey.new)
                    : null,
                label:
                    '${book.title} ${choosingHere
                        ? '앞에 놓기'
                        : widget.organizing || widget.selecting
                        ? '고르기'
                        : '펼치기'}',
                value: active
                    ? '쓰던 책'
                    : sources.containsKey(id)
                    ? '읽는 책'
                    : '쓰는 책',
                selected: widget.organizing || widget.selecting
                    ? selected
                    : null,
                excludeSemantics: true,
                button: true,
                onTap: choosingHere && choosing != id
                    ? () => _place(
                        choosing,
                        _destinationFor(placements, id, false),
                      )
                    : tapEnabled
                    ? onTap
                    : null,
                customSemanticsActions: choosingHere && choosing != id
                    ? {
                        const CustomSemanticsAction(label: '이 책 뒤에 놓기'): () =>
                            _place(
                              choosing,
                              _destinationFor(placements, id, true),
                            ),
                      }
                    : null,
                child: Tooltip(
                  message: book.title,
                  triggerMode: arrangeTile ? TooltipTriggerMode.manual : null,
                  excludeFromSemantics: true,
                  child: InkWell(
                    key: ValueKey(
                      featuredCopy ? 'shelf-featured-$id' : 'shelf-book-$id',
                    ),
                    borderRadius: BorderRadius.circular(4),
                    onTap: tapEnabled ? onTap : null,
                    child: arrangeTile && choosing == null
                        ? Listener(
                            onPointerCancel: (_) => _cancelDrag(id),
                            child: GestureDetector(
                              excludeFromSemantics: true,
                              behavior: HitTestBehavior.opaque,
                              onLongPressStart: (details) =>
                                  _startDrag(id, tile, details.globalPosition),
                              onLongPressMoveUpdate: (details) =>
                                  _updateDrag(id, details.globalPosition),
                              onLongPressEnd: (details) =>
                                  _finishDrag(id, details.globalPosition),
                              child: face,
                            ),
                          )
                        : widget.selecting
                        ? ShelfBookLift(selected: selected, child: face)
                        : face,
                  ),
                ),
              );
            },
          );
        }

        Widget labeledCover(_ShelfItem item, {bool featuredCopy = false}) {
          final id = item.ids.single;
          return SizedBox(
            width: item.width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      sources.containsKey(id)
                          ? '읽는 책'
                          : activeBook?.id == id
                          ? '쓰던 책'
                          : '내 책',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: brandInk, fontSize: 12),
                    ),
                  ),
                ),
                bookTile(id, item, featuredCopy: featuredCopy),
              ],
            ),
          );
        }

        final featuredBook = activeBook ?? library.books.lastOrNull;
        final featuredWithSlip =
            slipShelfCount == 1 && featuredBook != null && slipBesideCover;
        final featuredWidth = math.min(158.0, inside - slipWidth - gap);
        final shelf = Stack(
          key: _stage,
          fit: StackFit.expand,
          children: [
            AbsorbPointer(
              absorbing: _pull != null,
              child: ListView.builder(
                key: const ValueKey('bookshelf-scroll'),
                controller: widget.allowPlacement
                    ? _scroll
                    : widget.scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(
                  top: 11,
                  bottom: Bookshelf.trailingPadding,
                ),
                itemCount: shelfCount + (writingMatches?.count ?? 0),
                itemBuilder: (context, index) {
                  if (index == 0 && slipShelfCount == 1) {
                    return Center(
                      child: SizedBox(
                        width: width,
                        child: WalnutShelf(
                          minimumHeight: 0,
                          inCabinet: false,
                          child: featuredWithSlip
                              ? Row(
                                  spacing: gap,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    labeledCover((
                                      ids: [featuredBook.id],
                                      display: ShelfDisplay.cover,
                                      width: featuredWidth,
                                    ), featuredCopy: true),
                                    note(),
                                  ],
                                )
                              : Align(
                                  alignment: Alignment.centerRight,
                                  child: note(),
                                ),
                        ),
                      ),
                    );
                  }
                  final rowIndex = index - slipShelfCount;
                  if (emptyRowCount == 1 && rowIndex == 0) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('아직 책이 없어요.')),
                    );
                  }
                  if (index >= shelfCount) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: writingMatches!.builder(
                        context,
                        index - shelfCount,
                      ),
                    );
                  }
                  final row = rows[rowIndex];
                  final showSlip = rowIndex == 0 && shareShelf;
                  final board = WalnutShelf(
                    key: canPlace
                        ? _rowKeys.putIfAbsent(rowIndex, GlobalKey.new)
                        : null,
                    minimumHeight: row.featured ? 0 : bookHeight + 17,
                    inCabinet: widget.selecting,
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
                          else if (showSlip &&
                              row.items.length == 1 &&
                              item.display == ShelfDisplay.cover)
                            labeledCover(item)
                          else
                            bookTile(item.ids.single, item),
                        if (showSlip) note(),
                      ],
                    ),
                  );
                  final content = choosing == null
                      ? board
                      : GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onTapUp: (details) {
                            final drop = _dropAt(
                              details.globalPosition,
                              choosing,
                            );
                            if (drop != null) {
                              _place(choosing, drop.destination);
                            }
                          },
                          child: board,
                        );
                  final shelfRow = Center(
                    child: SizedBox(width: width, child: content),
                  );
                  return widget.allowPlacement
                      ? _ShelfDragOrigin(
                          holding: row.items.any(
                            (item) => item.ids.contains(_drag?.id),
                          ),
                          child: shelfRow,
                        )
                      : shelfRow;
                },
              ),
            ),
            if (_preview case final preview?)
              Positioned.fromRect(
                rect: preview.marker,
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: const ValueKey('shelf-insertion-marker'),
                    decoration: BoxDecoration(
                      color: const Color(0xffffdfa5),
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: const [
                        BoxShadow(color: Color(0xb3ffe7bb), blurRadius: 5),
                      ],
                    ),
                  ),
                ),
              ),
            if (_drag case final drag?) _heldBook(drag),
            if (_pull case final pull?) _liftedBook(pull),
          ],
        );
        final selection = books[widget.selectedBookId];
        final display = widget.selectionDisplay;
        if (display == null) return shelf;
        return Column(
          children: [
            Expanded(child: shelf),
            if (selection != null && constraints.maxHeight >= 255)
              display(context, coverFor(selection, 76), selection.title),
          ],
        );
      },
    );
  }
}

typedef _BookPull = ({String id, Rect source, Rect destination, Widget tile});

typedef _ShelfRow = ({List<_ShelfItem> items, bool featured});
typedef _ShelfDrop = ({
  ShelfDestination destination,
  String neighbor,
  bool after,
  Rect marker,
});

// Keep the gesture alive when its original row scrolls off screen.
class _ShelfDragOrigin extends StatefulWidget {
  const _ShelfDragOrigin({required this.holding, required this.child});

  final bool holding;
  final Widget child;

  @override
  State<_ShelfDragOrigin> createState() => _ShelfDragOriginState();
}

class _ShelfDragOriginState extends State<_ShelfDragOrigin>
    with AutomaticKeepAliveClientMixin<_ShelfDragOrigin> {
  @override
  bool get wantKeepAlive => widget.holding;

  @override
  void didUpdateWidget(_ShelfDragOrigin oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.holding != oldWidget.holding) updateKeepAlive();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _ShelfDrag {
  _ShelfDrag(this.id, this.face, this.bounds, this.origin, this.start)
    : pointer = start;

  final String id;
  final Widget face;
  final Rect bounds;
  final Offset origin, start;
  Offset pointer;
  bool moved = false;
}

typedef _ShelfItem = ({List<String> ids, ShelfDisplay display, double width});

class ShelfBookLift extends StatelessWidget {
  const ShelfBookLift({super.key, required this.selected, required this.child});

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    duration:
        MediaQuery.disableAnimationsOf(context) ||
            browserRequestsReducedMotion()
        ? Duration.zero
        : const Duration(milliseconds: 190),
    curve: Curves.easeOutCubic,
    tween: Tween(end: selected ? -6 : 0),
    builder: (context, offset, child) => Transform.translate(
      offset: Offset(0, offset),
      transformHitTests: false,
      child: child,
    ),
    child: child,
  );
}

class ShelfBookSpine extends StatelessWidget {
  const ShelfBookSpine({
    super.key,
    required this.title,
    required this.width,
    required this.height,
    required this.vertical,
    required this.variant,
    required this.details,
    required this.active,
    this.artwork,
    this.reserveArtwork = false,
    this.compactTitle = false,
    this.rotateTitle = false,
    this.fullVerticalTitle = false,
  });

  final String title;
  final double width, height;
  final bool vertical, active;
  final int variant;
  final BookDetailsStyle details;
  final Widget? artwork;
  final bool compactTitle, rotateTitle, fullVerticalTitle, reserveArtwork;

  @override
  Widget build(BuildContext context) {
    final fitTitle = fullVerticalTitle && vertical && !rotateTitle;
    final letters = title.characters.where(
      (letter) => letter.trim().isNotEmpty,
    );
    final textScaler = MediaQuery.textScalerOf(context);
    final scale = textScaler.scale(13) / 13;
    final style = TextStyle(
      fontSize: 13,
      height: 1.08,
      fontWeight: FontWeight.w700,
      color: variant % 3 == 1 ? ink : const Color(0xffffefcc),
    );
    final sideArtwork = reserveArtwork && !vertical;
    final artSize = reserveArtwork
        ? math.min(32.0, width * .63)
        : math.min(26.0, width * .54);
    final linesWithArt = (height - artSize - 34) ~/ (15 * scale);
    int? wrappedTitleLines;
    if (artwork != null &&
        compactTitle &&
        vertical &&
        letters.length > linesWithArt) {
      final painter = TextPainter(
        text: TextSpan(
          text: title,
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        textDirection: Directionality.of(context),
        textScaler: textScaler,
      )..layout(maxWidth: width - 6);
      if (painter.height <= height - artSize - 22) {
        wrappedTitleLines = painter.computeLineMetrics().length;
      }
      painter.dispose();
    }
    final wrapTitleWithArtwork = wrappedTitleLines != null;
    final showArtwork =
        artwork != null &&
        (reserveArtwork ||
            letters.length <= linesWithArt ||
            wrapTitleWithArtwork);
    final artInset = showArtwork && !sideArtwork ? artSize + 10 : 0.0;
    final visibleLetters = math.max(
      1,
      (height - 24 - artInset) ~/ (15 * scale),
    );
    final lettersPerLine = math.max(1, (width - 10) ~/ (13 * scale));
    final lines = compactTitle && letters.length > visibleLetters
        ? [
            for (final word in title.trim().split(RegExp(r'\s+')))
              for (
                var start = 0;
                start < word.characters.length;
                start += lettersPerLine
              )
                word.characters.skip(start).take(lettersPerLine).toString(),
          ]
        : letters;
    final text = vertical && !rotateTitle && !wrapTitleWithArtwork
        ? [
            ...lines.take(visibleLetters),
            if (lines.length > visibleLetters) '⋮',
          ].join('\n')
        : title;
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: width,
        maxWidth: width,
        minHeight: height,
        maxHeight: fitTitle ? double.infinity : height,
      ),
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
            alignment: Alignment.center,
            fit: fitTitle ? StackFit.loose : StackFit.expand,
            children: [
              Positioned.fill(
                child: BookCoverMaterial(
                  variant: variant,
                  back: false,
                  binding: details.binding,
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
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
              ),
              if (rotateTitle)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  child: Center(
                    child: RotatedBox(
                      quarterTurns: 1,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: style.copyWith(
                          fontWeight: FontWeight.w400,
                          color: variant % 3 == 1
                              ? const Color(0xff43372a)
                              : const Color(0xffede0c6),
                        ),
                      ),
                    ),
                  ),
                )
              else if (fitTitle)
                Padding(
                  padding: EdgeInsets.fromLTRB(5, 12, 5, 12 + artInset),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 5,
                    children: [
                      for (final word in title.trim().split(RegExp(r'\s+')))
                        Text(
                          word.characters.join('\n'),
                          textAlign: TextAlign.center,
                          softWrap: false,
                          style: style,
                        ),
                    ],
                  ),
                )
              else
                Center(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      vertical ? 3 : 10,
                      0,
                      sideArtwork && showArtwork
                          ? artSize + 12
                          : (vertical ? 3 : 10),
                      artInset,
                    ),
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      softWrap: wrapTitleWithArtwork ? true : null,
                      maxLines:
                          wrappedTitleLines ??
                          (vertical
                              ? visibleLetters + (reserveArtwork ? 0 : 1)
                              : 1),
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                ),
              if (showArtwork)
                Positioned(
                  bottom: sideArtwork ? (height - artSize) / 2 : 7,
                  left: sideArtwork ? null : (width - artSize) / 2,
                  right: sideArtwork ? 7 : null,
                  width: artSize,
                  height: artSize,
                  child: artwork!,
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
  const _WalnutBoard({required this.inCabinet});
  final bool inCabinet;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(2),
      boxShadow: inCabinet
          ? const [
              BoxShadow(
                color: Color(0x9525140d),
                blurRadius: 3,
                offset: Offset(0, 2),
              ),
              BoxShadow(
                color: Color(0x5725140d),
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ]
          : const [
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
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: inCabinet
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x4dba997b),
                          Color(0x1ac8aa8a),
                          Color(0x5423110a),
                          Color(0x9223110a),
                        ],
                        stops: [0, .22, .57, 1],
                      )
                    : const LinearGradient(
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

class WalnutShelf extends StatelessWidget {
  const WalnutShelf({
    super.key,
    required this.minimumHeight,
    required this.child,
    required this.inCabinet,
    this.sidePadding = 20,
  });
  final double minimumHeight;
  final double sidePadding;
  final Widget child;
  final bool inCabinet;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ConstrainedBox(
        constraints: BoxConstraints(minHeight: minimumHeight),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(sidePadding, 15, sidePadding, 0),
            child: child,
          ),
        ),
      ),
      _WalnutBoard(inCabinet: inCabinet),
    ],
  );
}
