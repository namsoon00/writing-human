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
  final books = library.books;
  final placements = {
    for (final book in books) book.id: ?book.shelfPlacement,
    if (useSourcePlacements)
      for (final book in sources) book.id: ?book.placement,
  };
  final recent = library.activeBook ?? books.lastOrNull;
  if (recent != null && books.every((book) => book.shelfPlacement == null)) {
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
