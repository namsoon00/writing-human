import '../data/model.dart';
import '../data/original_removals.dart';
import 'photo_lines.dart';
import 'transcription_comparison.dart';

/// Captures the source so later catalog edits cannot change a written page.
RegisteredOriginal originalSnapshot(
  RegisteredOriginal original, {
  bool useLegacyRange = false,
}) {
  final range = useLegacyRange ? original.writingRange : null;
  final start = range?.start ?? 0;
  final end = range?.end ?? original.text.length;
  final text = original.text.substring(start, end);
  final parts = <OriginalExercisePart>[];
  for (final part in original.exerciseParts) {
    if (part.range.start >= end || part.range.end <= start) continue;
    final range = PencilMark(
      (part.range.start - start).clamp(0, text.length),
      (part.range.end - start).clamp(0, text.length),
    );
    if (validOriginalRange(text, range)) parts.add(part.withRange(range));
  }
  return RegisteredOriginal(
    original.id,
    text,
    citation: original.citation,
    photoId: original.photoId,
    photoGuide: original.photoGuide,
    exerciseParts: parts,
    isFullPage: parts.isNotEmpty,
    photoLines: parts.isEmpty
        ? const []
        : photoLinesWithin(
            original.photoLines,
            start,
            end - start,
          ).where((line) => validOriginalRange(text, line.range)).toList(),
    photoRegion: original.photoGuide
        ? original.photoRegion
        : originalPhotoPreviewRegion(original, useWritingRange: useLegacyRange),
  );
}

/// A page can resume its source only when the selected copy still matches.
bool sameOriginalCopy(RegisteredOriginal a, RegisteredOriginal b) =>
    a.id == b.id &&
    a.text == b.text &&
    a.citation == b.citation &&
    a.photoId == b.photoId &&
    _sameRegion(a.photoRegion, b.photoRegion);

/// Offset in the registered edition corresponding to the first guide character.
int? originalGuideStart(RegisteredOriginal copy, RegisteredOriginal original) {
  final range = original.writingRange;
  final leading = copy.text.length - copy.text.trimLeft().length;
  if (sameOriginalCopy(copy, originalSnapshot(original))) return leading;
  if (range != null &&
      sameOriginalCopy(
        copy,
        originalSnapshot(original, useLegacyRange: true),
      )) {
    return range.start + leading;
  }
  return null;
}

bool _sameRegion(List<double>? a, List<double>? b) =>
    identical(a, b) ||
    (a != null &&
        b != null &&
        a.length == b.length &&
        Iterable<int>.generate(a.length).every((i) => a[i] == b[i]));

bool pageUsesOriginal(
  WritingPage page,
  List<RegisteredOriginal> originals,
  RegisteredOriginal original,
) {
  final sources = pageOriginals(
    page,
    originals,
  ).map(passageOriginal).nonNulls.toList();
  return sources.length == 1 &&
      (sameOriginalCopy(sources.single, originalSnapshot(original)) ||
          (original.writingRange != null &&
              sameOriginalCopy(
                sources.single,
                originalSnapshot(original, useLegacyRange: true),
              )));
}

RegisteredOriginal? passageOriginal(PagePassage passage) =>
    passage.original ??
    (passage.source.trim().isEmpty && passage.citation.trim().isEmpty
        ? null
        : RegisteredOriginal(
            legacyOriginalId(passage.source, passage.citation),
            passage.source,
            citation: passage.citation,
          ));

/// Interpret old page-wide references without changing stored records on read.
List<PagePassage> pageOriginals(
  WritingPage page,
  List<RegisteredOriginal> originals,
) {
  final passages = [...page.passages];
  if (!passages.any((item) => item.attached)) {
    final guide = originals
        .where((item) => item.id == page.guidedOriginalId)
        .firstOrNull;
    if (guide != null && !passages.any((p) => p.start == 0)) {
      final snapshot = originalSnapshot(guide, useLegacyRange: true);
      passages.insert(
        0,
        PagePassage(
          id: 'guide-${page.id}',
          start: 0,
          source: snapshot.text,
          citation: snapshot.citation,
          original: RegisteredOriginal.validList([snapshot]) ? snapshot : null,
          attached: true,
          referenceOnly: page.referenceOnly,
        ),
      );
    }
    final slip = page.originalSlip;
    if (slip != null &&
        !passages.any(
          (p) => p.original?.id == slip.id && p.source == slip.text,
        )) {
      passages.insert(
        0,
        PagePassage(
          id: 'slip-${page.id}',
          start: 0,
          source: slip.text,
          citation: slip.citation,
          original: slip,
          attached: true,
          referenceOnly: true,
        ),
      );
    }
  }
  final ordered = passages.indexed.toList()
    ..sort((a, b) {
      final start = a.$2.start.compareTo(b.$2.start);
      return start == 0 ? a.$1.compareTo(b.$1) : start;
    });
  return ordered.map((item) => item.$2).toList();
}

PagePassage? passageAt(List<PagePassage> passages, int offset) {
  PagePassage? active;
  for (final passage in passages) {
    if (passage.following && passage.start == offset) continue;
    if (passage.start <= offset &&
        (active == null || passage.start >= active.start)) {
      active = passage;
    }
  }
  return active;
}

int passageEnd(List<PagePassage> passages, PagePassage passage, int length) {
  final index = passages.indexWhere((p) => p.id == passage.id);
  return index < 0 || index == passages.length - 1
      ? length
      : passages[index + 1].start;
}

/// Checks the written passage, including adjacent continuations of the same
/// copy. The cursor and manually chosen guide position are not progress.
bool transcriptionCompleteAt(
  WritingPage page,
  PagePassage active,
  List<WritingPage> recordPages,
  List<RegisteredOriginal> originals,
) {
  final source = passageOriginal(active);
  if (active.referenceOnly || source == null || !source.canTranscribe) {
    return false;
  }
  final segments = <({WritingPage page, PagePassage link, int end})>[];
  final pages = recordPages.any((item) => item.id == page.id)
      ? recordPages
      : [page];
  for (final item in pages) {
    final current = item.id == page.id ? page : item;
    final links = pageOriginals(current, originals);
    for (var i = 0; i < links.length; i++) {
      segments.add((
        page: current,
        link: links[i],
        end: i + 1 == links.length ? current.text.length : links[i + 1].start,
      ));
    }
  }
  final index = segments.indexWhere(
    (item) => item.page.id == page.id && item.link.id == active.id,
  );
  if (index < 0) return false;

  bool sameSource(int index) {
    final link = segments[index].link;
    final other = passageOriginal(link);
    return !link.referenceOnly &&
        other != null &&
        sameOriginalCopy(source, other);
  }

  var first = index;
  while (first > 0 && segments[first].link.continued && sameSource(first - 1)) {
    first--;
  }
  if (segments[first].link.sourceOffset != 0) return false;
  var last = index;
  while (last + 1 < segments.length &&
      segments[last + 1].link.continued &&
      sameSource(last + 1)) {
    last++;
  }
  final written = segments
      .getRange(first, last + 1)
      .map((item) => item.page.text.substring(item.link.start, item.end))
      .join('\n');
  return TranscriptionComparison(source).progressFor(written).complete;
}

/// An inserted source must not adopt text that was already after the caret.
PagePassage resumeAfterInsertion(
  WritingPage page,
  List<PagePassage> links,
  String id,
) {
  final caret = page.extent.clamp(0, page.text.length);
  final active = passageAt(links, caret);
  final original = active == null ? null : passageOriginal(active);
  if (active == null || original == null) {
    return PagePassage(id: id, start: caret, attached: true, following: true);
  }
  final consumed = active.referenceOnly || !original.canTranscribe
      ? 0
      : TranscriptionComparison(
          original,
          sourceOffset: active.sourceOffset,
        ).sourceOffsetFor(page.text.substring(active.start, caret));
  return PagePassage.fromJson({
    ...active.toJson(),
    'id': id,
    'start': caret,
    'attached': true,
    'following': true,
    'continued': true,
    'sourceOffset': (active.sourceOffset + consumed).clamp(
      0,
      active.source.length,
    ),
  });
}
