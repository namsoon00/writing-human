import 'dart:math' as math;

import '../data/model.dart';
import '../data/shelf_placements.dart';
import 'shelf_source_catalog.dart';
import '../data/writing_title.dart';
import 'originals.dart';
import 'page_originals.dart';
import 'representative_shelf.dart';
import 'wikisource_preview.dart';
import 'work_illustrations.dart';

class SourceRecommendation {
  const SourceRecommendation.korean(WikisourceWork work)
    : korean = work,
      world = null;

  const SourceRecommendation.world(ShelfWorldWork work)
    : korean = null,
      world = work;

  final WikisourceWork? korean;
  final ShelfWorldWork? world;

  String get key => world?.key ?? '${korean!.pageId}';
  String get shelfKey => world?.key ?? koreanShelfSourceKey(korean!.pageId);
  String get title => world?.title ?? korean!.title;
  String get author => world?.author ?? korean!.author;
  String? get illustration {
    if (korean case final work?) return reviewedWorkIllustration(work);
    final work = world!;
    return passageIllustration(work.passage.text, work.passageCitation);
  }
}

final _worksByShelfKey = {
  for (final work in representativeWorldWorks)
    work.key: SourceRecommendation.world(work),
  for (final work in WikisourceWork.reviewed.values)
    koreanShelfSourceKey(work.pageId): SourceRecommendation.korean(work),
};

List<SourceRecommendation> worksOnShelf(Library library) {
  if (library.sourceBooks.isEmpty) return const [];
  final positions = resolveShelfPlacements(library);
  final books = library.sourceBooks.toList()
    ..sort((a, b) {
      final left = positions[a.id]!;
      final right = positions[b.id]!;
      final row = left.row.compareTo(right.row);
      if (row != 0) return row;
      final order = left.order.compareTo(right.order);
      return order == 0 ? a.id.compareTo(b.id) : order;
    });
  return [for (final book in books) ?_worksByShelfKey[book.key]];
}

/// Keep the same choices within the local week, advancing in sets of three.
List<SourceRecommendation> recommendedOriginalWorks(
  Library library, {
  required DateTime today,
}) {
  final written = _writtenTitles(library);
  final available = _recommendationOrder
      .where((work) => !written.contains(work.title))
      .toList(growable: false);
  const count = 3;
  if (available.length <= count) return available;

  // Construct UTC from the local date so daylight saving cannot shift the week.
  final day = DateTime.utc(today.year, today.month, today.day);
  final monday = day.subtract(Duration(days: today.weekday - DateTime.monday));
  final weeks = monday.difference(DateTime.utc(2026, 11, 30)).inDays ~/ 7;
  final start = (weeks * count) % available.length;
  return [
    for (var i = 0; i < count; i++) available[(start + i) % available.length],
  ];
}

final _recommendationOrder = _catalogueInReadingOrder();

List<SourceRecommendation> _catalogueInReadingOrder() {
  final poems = representativeKoreanWorks.where(
    (work) => !work.prose && reviewedWorkIllustration(work) != null,
  );
  final novels = representativeKoreanWorks.where((work) => work.prose).toList();
  final world = representativeWorldWorks
      .where((work) => !work.readingNote)
      .toList();
  final groups = [
    poems.map(SourceRecommendation.korean).toList(),
    novels.map(SourceRecommendation.korean).toList(),
    world.map(SourceRecommendation.world).toList(),
  ];
  final longest = groups.map((group) => group.length).reduce(math.max);
  return [
    for (var i = 0; i < longest; i++)
      for (final group in groups)
        if (i < group.length) group[i],
  ];
}

Set<String> _writtenTitles(Library library) {
  final titles = <String>{};
  final records = {for (final record in library.records) record.id: record};
  final legacySources = <(String?, String?), List<RegisteredOriginal>>{};
  for (final page in library.pages) {
    if (page.text.trim().isEmpty) continue;
    final record = records[page.recordId];
    final bookId = record?.bookId;
    final legacy =
        page.guidedOriginalId == null ||
            page.passages.any((passage) => passage.attached)
        ? const <RegisteredOriginal>[]
        : legacySources.putIfAbsent(
            (bookId, bookId == null ? page.recordId : null),
            () =>
                originalsFor(library, bookId: bookId, recordId: page.recordId),
          );
    final passages = pageOriginals(page, legacy);
    if (passages.isEmpty && record != null && record.source.trim().isNotEmpty) {
      titles.add(record.title);
    }
    for (final (index, passage) in passages.indexed) {
      if (passage.referenceOnly) continue;
      final source = passageOriginal(passage);
      if (source == null || !source.canTranscribe) continue;
      final start = passage.start.clamp(0, page.text.length);
      final end = index + 1 == passages.length
          ? page.text.length
          : passages[index + 1].start.clamp(start, page.text.length);
      if (page.text.substring(start, end).trim().isNotEmpty) {
        titles.add(originalWritingTitle(source));
      }
    }
  }
  return titles;
}
