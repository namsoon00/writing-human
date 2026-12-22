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
    final featured = featuredWorldPassage(work);
    return passageIllustration(
          featured.text,
          shelfPassageCitation(work.citation, featured),
        ) ??
        passageIllustration(work.passage.text, work.passageCitation);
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

/// Rotate one work from each genre on local Mondays, with an occasional
/// seasonally curated work. The rotation does not depend on server time.
List<SourceRecommendation> recommendedOriginalWorks(
  Library library, {
  required DateTime today,
}) {
  final written = _writtenTitles(library);
  final day = DateTime.utc(today.year, today.month, today.day);
  final monday = day.subtract(Duration(days: today.weekday - DateTime.monday));
  final week = monday.difference(DateTime.utc(2026, 11, 30)).inDays ~/ 7;
  final seasonalKey = week % 4 == 2
      ? switch (monday.month) {
          3 || 4 || 5 => 'wikisource-1508',
          6 || 7 || 8 => 'wikisource-2584',
          9 || 10 || 11 => 'wikisource-1866',
          12 || 1 || 2 => 'shorts-novel-christmas-carol',
          _ => null,
        }
      : null;
  final result = <SourceRecommendation>[];
  final remaining = <SourceRecommendation>[];
  for (final group in _recommendationGroups) {
    final rotated = [
      for (var i = 0; i < group.length; i++) group[(week + i) % group.length],
    ];
    final eligible = rotated
        .where((work) => !written.contains(work.title))
        .toList();
    if (eligible.isEmpty) continue;
    final seasonal = eligible
        .where((work) => work.shelfKey == seasonalKey)
        .firstOrNull;
    final chosen = seasonal ?? eligible.first;
    result.add(chosen);
    remaining.addAll(eligible.where((work) => work != chosen));
  }
  for (final work in remaining) {
    if (result.length == 3) break;
    result.add(work);
  }
  return result;
}

List<SourceRecommendation> _alternateAuthors(List<SourceRecommendation> works) {
  final byAuthor = <String, List<SourceRecommendation>>{};
  for (final work in works) {
    byAuthor.putIfAbsent(work.author, () => []).add(work);
  }
  return [
    for (var index = 0; index < works.length; index++)
      for (final authorWorks in byAuthor.values)
        if (index < authorWorks.length) authorWorks[index],
  ];
}

final _recommendationGroups = [
  _alternateAuthors([
    // Keep the weekly rotation independent of additions to the artwork index.
    for (final id in const [
      1515,
      1866,
      1861,
      1508,
      1879,
      1521,
      1513,
      3646,
      1526,
      1517,
      3669,
      2921,
      3044,
      2910,
    ])
      SourceRecommendation.korean(WikisourceWork.reviewed[id]!),
  ]),
  _alternateAuthors([
    for (final work in representativeKoreanWorks)
      if (work.prose && hasRecommendedKoreanPassages(work.pageId))
        SourceRecommendation.korean(work),
  ]),
  _alternateAuthors([
    for (final work in representativeWorldWorks)
      if (!work.readingNote && recommendedWorldPassages(work).isNotEmpty)
        SourceRecommendation.world(work),
  ]),
];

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
