import 'dart:math' as math;
import 'dart:ui' show Rect, TextRange;

import 'source_intake.dart' show normalizeSource;
import 'source_scan.dart';

typedef PhotoTextRow = ({ScanLine line, TextRange range});

/// A reading of the OCR text with the original photo row for each text span.
class PhotoTextLayout {
  const PhotoTextLayout._(this.text, this.rows);

  final String text;
  final List<PhotoTextRow> rows;

  factory PhotoTextLayout.fromScan(SourceScan scan, {bool joinWraps = false}) {
    final paragraphs = scan.pageReadingOrder
        .map((index) => scan.paragraphs[index])
        .toList();
    final seen = <String>{
      if (joinWraps)
        for (final paragraph in paragraphs)
          for (final line in paragraph.lines)
            ..._interiorWords(line.text.trim()),
    };
    final body = StringBuffer();
    final rows = <PhotoTextRow>[];
    for (final paragraph in paragraphs) {
      final block = paragraph.bounds;
      final prose =
          joinWraps &&
          block != null &&
          paragraph.lines.any(
            (line) => _proseEnding.hasMatch(line.text.trimRight()),
          );
      var separator = '\n\n';
      PhotoTextRow? previous;
      for (final line in paragraph.lines) {
        final text = normalizeSource(line.text);
        if (text.isEmpty) {
          previous = null;
          separator = '\n\n';
          continue;
        }
        if (body.isNotEmpty) {
          final last = previous;
          body.write(
            prose && last != null
                ? _lineSeparator(last.line, line, block, seen)
                : separator,
          );
        }
        final start = body.length;
        body.write(text);
        final row = (
          line: line,
          range: TextRange(start: start, end: body.length),
        );
        rows.add(row);
        previous = row;
        separator = '\n';
      }
    }
    return PhotoTextLayout._(body.toString(), List.unmodifiable(rows));
  }

  /// Both views have the same characters within each OCR row.
  TextRange? correspondingRange(TextRange? range, PhotoTextLayout target) {
    if (range == null) return null;
    int? start;
    int? end;
    for (final (index, row) in rows.indexed) {
      final old = row.range;
      if (old.end <= range.start || old.start >= range.end) continue;
      final next = target.rows[index].range;
      start ??= next.start + math.max(0, range.start - old.start);
      end = next.end - math.max(0, old.end - range.end);
    }
    return start != null && end != null && start < end
        ? TextRange(start: start, end: end)
        : null;
  }
}

final _hangul = RegExp(r'[가-힣]+');
final _lastHangul = RegExp(r'([가-힣]+)$');
final _firstHangul = RegExp(r'^([가-힣]+)');
final _proseEnding = RegExp(r"""[.!?。！？][”’"')」』]*$""");
final _listOrDialogue = RegExp(r"""^(?:[•●▪◦*—–-]\s*|\d+[.)]\s+|[“‘"「『])""");
final _closingPunctuation = RegExp(r"""^[,.!?…。！？%”’」』）》〉)]""");
final _openingPunctuation = RegExp(r"""[“‘「『《〈(]$""");

Iterable<String> _interiorWords(String line) sync* {
  for (final word in _hangul.allMatches(line)) {
    if (word.start > 0 && word.end < line.length) yield word.group(0)!;
  }
}

String _lineSeparator(
  ScanLine before,
  ScanLine after,
  Rect block,
  Set<String> seen,
) {
  final a = before.bounds;
  final b = after.bounds;
  final left = before.text.trim();
  final right = after.text.trim();
  if (a == null ||
      b == null ||
      before.needsReview ||
      after.needsReview ||
      left.contains('\n') ||
      right.contains('\n') ||
      left.length < 24 ||
      right.length < 8 ||
      _listOrDialogue.hasMatch(right)) {
    return '\n';
  }
  final height = math.max(a.height, b.height);
  final gap = b.top - a.bottom;
  if (height <= 0 ||
      block.width <= 0 ||
      a.right < block.right - block.width * .08 ||
      (b.left - block.left).abs() > block.width * .045 ||
      a.left > b.right ||
      b.left > a.right ||
      b.center.dy <= a.center.dy ||
      gap < -height * .55 ||
      gap > height * .85) {
    return '\n';
  }
  if (_closingPunctuation.hasMatch(right) ||
      _openingPunctuation.hasMatch(left)) {
    return '';
  }
  final first = _lastHangul.firstMatch(left)?.group(1);
  final second = _firstHangul.firstMatch(right)?.group(1);
  if (first != null && second != null) {
    // A same-page occurrence gives direct evidence for a Korean word split.
    if (seen.contains(first + second) &&
        !(seen.contains(first) && seen.contains(second))) {
      return '';
    }
    // Lone syllables at either side may be a split word. Keep the source break
    // when the photo gives too little evidence to choose its spacing.
    if (first.length == 1 && second.length == 1) return '\n';
  }
  return ' ';
}

final _sentenceEnd = RegExp(
  r"""([.!?…。！？]+[”’"'」』）》〉)\]]*)(?:\s+|(?=[가-힣]|$))""",
);

List<TextRange> photoSentenceRanges(String text, TextRange paragraph) {
  final content = paragraph.textInside(text);
  final sentences = <TextRange>[];
  var start = paragraph.start;
  for (final match in _sentenceEnd.allMatches(content)) {
    final end = paragraph.start + match.start + match.group(1)!.length;
    sentences.add(TextRange(start: start, end: end));
    start = paragraph.start + match.end;
  }
  if (start < paragraph.end) {
    sentences.add(TextRange(start: start, end: paragraph.end));
  }
  return sentences;
}
