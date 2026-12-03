import '../data/model.dart';
import 'page_originals.dart';
import 'representative_shelf.dart';
import 'transcription_comparison.dart';
import 'wikisource_preview.dart';

class DailyTranscription {
  const DailyTranscription(
    this.original, {
    this.pageId,
    this.hasAnother = false,
  });

  final RegisteredOriginal original;
  final String? pageId;
  final bool hasAnother;

  static const _idPrefix = 'writing-daily-';

  static String idFor(DateTime day) =>
      '$_idPrefix${day.toIso8601String().substring(0, 10)}';

  static bool isOriginalId(String id) => id.startsWith(_idPrefix);

  static bool isForDay(String id, DateTime day) {
    final base = idFor(day);
    return id == base || id.startsWith('$base-');
  }

  String get attribution {
    final parts = original.citation.split(' · ');
    return parts.first == '오늘의 필사'
        ? parts.skip(1).firstOrNull ?? ''
        : parts.take(2).join(' · ');
  }

  static DailyTranscription forDay(
    Library library,
    DateTime day,
    int choice, {
    RegisteredOriginal? picked,
  }) {
    final base = idFor(day);
    final allocated = <String>{};
    final written = <String>{};
    final completedToday = <String>{};
    for (final page in library.pages.reversed) {
      final passages = pageOriginals(page, const []);
      for (final passage in passages) {
        final source = passageOriginal(passage);
        if (source == null) continue;
        final today = isForDay(source.id, day);
        if (today) allocated.add(source.id);
        if (passage.referenceOnly || !source.canTranscribe) continue;
        final start = passage.start.clamp(0, page.text.length);
        final end = passageEnd(passages, passage, page.text.length);
        final text = end > start ? page.text.substring(start, end) : '';
        if (text.trim().isNotEmpty) written.add(source.text);
        if (today) {
          final progress = TranscriptionComparison(
            source,
            sourceOffset: passage.sourceOffset,
          ).progressFor(text);
          if (!progress.complete) {
            return DailyTranscription(source, pageId: page.id);
          }
          completedToday.add(source.text);
        }
      }
    }
    // A saved original can outlive its page or be restored from the trash.
    allocated.addAll([
      for (final record in library.records)
        for (final original in record.originals)
          if (isForDay(original.id, day)) original.id,
      for (final book in library.books)
        for (final original in book.originals)
          if (isForDay(original.id, day)) original.id,
      for (final page in library.trashedPages)
        for (final passage in pageOriginals(page, const []))
          if (passageOriginal(passage) case final original?
              when isForDay(original.id, day))
            original.id,
    ]);
    var id = base;
    for (var number = 2; allocated.contains(id); number++) {
      id = '$base-$number';
    }
    if (picked?.id == id) {
      return DailyTranscription(picked!, hasAnother: _passages.length > 1);
    }
    final days = DateTime.utc(
      day.year,
      day.month,
      day.day,
    ).difference(DateTime.utc(2026)).inDays;
    final start = days % _passages.length;
    final ordered = [..._passages.skip(start), ..._passages.take(start)];
    final unused = ordered
        .where((passage) => !written.contains(passage.text))
        .toList();
    final other = ordered
        .where((passage) => !completedToday.contains(passage.text))
        .toList();
    final repeat = ordered
        .where((passage) => passage.text != completedToday.firstOrNull)
        .toList();
    final pool = unused.isNotEmpty
        ? unused
        : other.isNotEmpty
        ? other
        : repeat.isNotEmpty
        ? repeat
        : ordered;
    final passage = pool[choice % pool.length];
    return DailyTranscription(
      RegisteredOriginal(id, passage.text, citation: passage.citation),
      hasAnother: pool.length > 1,
    );
  }

  // Use complete excerpts already available in the catalog. Keep the short
  // recommendation practical and let the catalog offer longer selections.
  static final _passages = [
    (
      text: featuredSourceStanzas.join('\n\n'),
      citation: WikisourceWork.reviewed[featuredSourcePageId]!.citation,
    ),
    for (final work in representativeWorldWorks.where(
      (work) => !work.readingNote,
    ))
      for (final passage in worldShelfPassages(
        work,
      ).where((passage) => passage.text.length <= 200).take(1))
        (
          text: passage.text,
          citation: shelfPassageCitation(work.citation, passage),
        ),
  ];
}
