import '../source/originals.dart' show originalsFor;
import '../source/page_originals.dart' show pageOriginals, passageOriginal;
import 'model.dart';

/// Free-writing boundaries are also represented by PagePassage. Only the
/// text belonging to an actual source should be excluded from discovery.
String _freeWritingText(WritingPage page, List<PagePassage> links) {
  final text = StringBuffer();
  var start = 0;
  var free = true;
  for (final link in links) {
    final end = link.start.clamp(start, page.text.length);
    if (free) {
      text.write(page.text.substring(start, end));
    } else if (end > start) {
      text.write('\n');
    }
    start = end;
    free = passageOriginal(link) == null;
  }
  if (free) text.write(page.text.substring(start));
  return text.toString();
}

List<NoteSchedule> discoverPageNoteSchedules(
  Library library,
  WritingPage page,
) {
  final record = library.records
      .where((r) => r.id == page.recordId)
      .firstOrNull;
  if (record == null) return const [];
  final anchor = DateTime.tryParse(page.writtenOn ?? '');
  if (anchor == null) return const [];
  // Legacy page-wide references do not identify any free-writing ranges.
  if (page.passages.isEmpty &&
      (page.referenceOnly ||
          page.guidedOriginalId != null ||
          page.originalSlip != null)) {
    return const [];
  }
  final links = page.passages.isEmpty
      ? const <PagePassage>[]
      : pageOriginals(
          page,
          originalsFor(library, bookId: record.bookId, recordId: record.id),
        );
  final candidates = discoverNoteSchedules(
    page.id,
    _freeWritingText(page, links),
    anchor,
  );
  if (candidates.isEmpty) return const [];
  final sourceIds = {
    for (final source in {record.source, for (final link in links) link.source})
      ...discoverNoteSchedules(
        page.id,
        source,
        anchor,
      ).map((entry) => entry.id),
  };
  return candidates.where((entry) => !sourceIds.contains(entry.id)).toList();
}
