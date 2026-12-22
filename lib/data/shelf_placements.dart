import 'dart:math' as math;

import 'model.dart';

Map<String, ShelfPlacement> resolveShelfPlacements(
  Library library, {
  bool includeSources = true,
}) {
  final sources = includeSources
      ? library.sourceBooks
      : const <ShelfSourceBook>[];
  final placements = _resolvePlacements(library, sources);
  final legacy = sources.where((book) => book.usesLegacyShelfOrder);
  if (legacy.isNotEmpty) {
    final appended = _resolvePlacements(
      library,
      sources,
      useSourcePlacements: false,
    );
    // Old versions assigned spine positions at the end. Move the entries that
    // still match those positions and respect other placements in older data.
    placeSourceBooksFirst(placements, [
      for (final book in legacy.toList().reversed)
        if (book.placement == null || book.placement == appended[book.id])
          book.id,
    ]);
  }
  return placements;
}

Map<String, ShelfPlacement> _resolvePlacements(
  Library library,
  List<ShelfSourceBook> sources, {
  bool useSourcePlacements = true,
}) {
  final books = library.visibleBooks;
  final placements = {
    for (final book in books) book.id: ?book.shelfPlacement,
    if (useSourcePlacements)
      for (final book in sources) book.id: ?book.placement,
  };
  final automatic = books.every((book) => book.shelfPlacement == null);
  final recent = automatic ? library.activeBook ?? books.lastOrNull : null;
  if (recent != null && books.any((book) => book.id == recent.id)) {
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
    final display = largeCollection && book.id != recent?.id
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
  for (final book in sources) {
    if (placements.containsKey(book.id)) continue;
    if (used + 1 > 6) {
      row++;
      order = 0;
      used = 0;
    }
    placements[book.id] = (
      row: row,
      order: order++,
      display: ShelfDisplay.spine,
    );
    used++;
  }
  return placements;
}

/// Insert after the writing shortcut, allowing the shelf to wrap at its
/// existing viewport-dependent width.
void placeSourceBooksFirst(
  Map<String, ShelfPlacement> placements,
  List<String> ids,
) {
  if (ids.isEmpty) return;
  const row = 1;
  for (final id in ids) {
    placements.remove(id);
  }
  for (final entry in placements.entries.toList()) {
    final placement = entry.value;
    if (placement.row != row) continue;
    placements[entry.key] = (
      row: row,
      order: placement.order + ids.length,
      display: placement.display,
    );
  }
  for (final (order, id) in ids.indexed) {
    placements[id] = (row: row, order: order, display: ShelfDisplay.cover);
  }
}

int _shelfUnits(ShelfDisplay display) => switch (display) {
  ShelfDisplay.cover => 2,
  ShelfDisplay.spine => 1,
  ShelfDisplay.stack => 3,
};

typedef ShelfItem = ({List<String> ids, ShelfDisplay display, double width});

/// The same physical widths are used for rendering and placing a new book.
class ShelfMetrics {
  ShelfMetrics(double viewportWidth)
    : width = math.min(490.0, viewportWidth - 28),
      inside = math.max(1.0, math.min(490.0, viewportWidth - 28) - 40);

  final double width, inside;
  double get gap => inside < 340 ? 6.0 : 9.0;
  double get slipWidth => math.min(inside, (inside * .44).clamp(126.0, 184.0));
  double get coverWidth =>
      math.max(48.0, math.min(110.0, (inside - 2 * gap) / 3));

  double itemWidth(ShelfDisplay display, {double? featuredWidth}) =>
      math.min(inside, switch (display) {
        ShelfDisplay.cover => featuredWidth ?? coverWidth,
        ShelfDisplay.spine => 48.0,
        ShelfDisplay.stack => math.max(92.0, coverWidth * 1.31),
      });

  double occupiedWidth(List<ShelfItem> items) => items.fold(
    0.0,
    (used, item) => used + (used == 0 ? 0 : gap) + item.width,
  );

  List<List<ShelfItem>> wrap(
    List<String> ids,
    ShelfDisplay Function(String) displayFor, {
    double? featuredWidth,
  }) {
    final items = <ShelfItem>[];
    for (final id in ids) {
      final display = displayFor(id);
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
        width: itemWidth(display, featuredWidth: featuredWidth),
      ));
    }
    final rows = <List<ShelfItem>>[];
    var row = <ShelfItem>[];
    var used = 0.0;
    for (final item in items) {
      if (row.isNotEmpty && used + gap + item.width > inside + .01) {
        rows.add(row);
        row = [];
        used = 0;
      }
      if (row.isNotEmpty) used += gap;
      row.add(item);
      used += item.width;
    }
    if (row.isNotEmpty) rows.add(row);
    return rows;
  }
}

/// Keep existing books in their visual rows and use the first available space.
/// Row zero is reserved for the large writing cover beside today's passage.
void placeNewShelfBook(
  Map<String, ShelfPlacement> placements,
  String id, {
  required ShelfMetrics metrics,
  required ShelfDisplay preferred,
  bool first = false,
}) {
  final rows = placements.values.map((item) => item.row).toSet().toList()
    ..sort();
  final hasFeaturedRow = rows.contains(0);
  for (final row in rows.where((row) => row > 0)) {
    final ids = shelfBooksInOrder(placements, row);
    final lines = metrics.wrap(ids, (id) => placements[id]!.display);
    for (final (lineIndex, line) in lines.indexed) {
      final used = metrics.occupiedWidth(line);
      // The daily slip already sharing the first shelf occupies real space.
      final sharesSlip =
          !hasFeaturedRow &&
          row == rows.first &&
          lineIndex == 0 &&
          used + metrics.gap + metrics.slipWidth <= metrics.inside + .01;
      final room =
          metrics.inside -
          used -
          metrics.gap -
          (sharesSlip ? metrics.slipWidth + metrics.gap : 0);
      final display = metrics.itemWidth(preferred) <= room + .01
          ? preferred
          : ShelfDisplay.spine;
      if (metrics.itemWidth(display) > room + .01) continue;
      // Inserting before a wrapped line can instead occupy a gap on the
      // previous physical shelf (including the space of the daily slip).
      // Append to wrapped lines so that their existing boundaries stay put.
      final index = first && lineIndex == 0
          ? 0
          : ids.indexOf(line.last.ids.last) + 1;
      ids.insert(index, id);
      for (final (order, key) in ids.indexed) {
        placements[key] = (
          row: row,
          order: order,
          display: key == id ? display : placements[key]!.display,
        );
      }
      return;
    }
  }
  final row = rows.isEmpty ? 1 : math.max(1, rows.last + 1);
  placements[id] = (row: row, order: 0, display: preferred);
}

/// A position in the stored shelf order, independent of viewport wrapping.
typedef ShelfDestination = ({int row, String? before});

List<String> shelfBooksInOrder(
  Map<String, ShelfPlacement> placements,
  int row,
) =>
    [
      for (final entry in placements.entries)
        if (entry.value.row == row) entry.key,
    ]..sort((a, b) {
      final order = placements[a]!.order.compareTo(placements[b]!.order);
      return order == 0 ? a.compareTo(b) : order;
    });

Map<String, ShelfPlacement>? moveShelfBook(
  Map<String, ShelfPlacement> placements,
  String id,
  ShelfDestination destination,
) {
  final book = placements[id];
  final before = destination.before;
  if (book == null || before == id) return null;

  final oldRow = shelfBooksInOrder(placements, book.row);
  final newRow = book.row == destination.row
      ? [...oldRow]
      : shelfBooksInOrder(placements, destination.row);
  newRow.remove(id);
  final index = before == null ? newRow.length : newRow.indexOf(before);
  if (index < 0) return null;
  if (book.row == destination.row && index == oldRow.indexOf(id)) return null;
  newRow.insert(index, id);

  final result = {...placements};
  void place(List<String> ids, int row) {
    for (final (order, key) in ids.indexed) {
      result[key] = (row: row, order: order, display: placements[key]!.display);
    }
  }

  if (book.row != destination.row) {
    place(oldRow..remove(id), book.row);
  }
  place(newRow, destination.row);
  return result;
}
