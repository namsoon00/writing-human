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

  factory PhotoTextLayout.fromScan(SourceScan scan, {bool joinWraps = true}) {
    final paragraphs = scan.pageReadingOrder
        .map((index) => scan.paragraphs[index])
        .toList();
    final seen = <String>{
      if (joinWraps)
        for (final paragraph in paragraphs)
          for (final line in paragraph.lines)
            ..._interiorWords(line.text.trim()),
    };
    final continuedBlocks = <int, Rect>{};
    if (joinWraps) {
      for (var i = 1; i < paragraphs.length; i++) {
        final previous = paragraphs[i - 1];
        final next = paragraphs[i];
        if (previous.lines.isEmpty || next.lines.isEmpty) continue;
        final column = _acrossBlocks(
          previous,
          next,
          previous.lines.last,
          next.lines.first,
        );
        if (column != null) continuedBlocks[i] = column;
      }
    }

    final body = StringBuffer();
    final rows = <PhotoTextRow>[];
    for (final (index, paragraph) in paragraphs.indexed) {
      final block = paragraph.bounds;
      // A recognizer can split a single paragraph into multiple OCR blocks.
      // A verified continuation also gives the neighboring block prose context.
      final prose =
          joinWraps &&
          (_looksLikeProse(paragraph) ||
              continuedBlocks.containsKey(index) ||
              continuedBlocks.containsKey(index + 1));
      var separator = '\n\n';
      PhotoTextRow? previous;
      for (final (lineIndex, line) in paragraph.lines.indexed) {
        final text = normalizeSource(line.text);
        if (text.isEmpty) {
          previous = null;
          separator = '\n\n';
          continue;
        }
        if (body.isNotEmpty) {
          final last = previous;
          final column = lineIndex == 0 ? continuedBlocks[index] : null;
          if (column != null) {
            body.write(_lineSeparator(rows.last.line, line, column, seen));
          } else if (prose && last != null && block != null) {
            body.write(_lineSeparator(last.line, line, block, seen));
          } else {
            body.write(separator);
          }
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

// Work with the printed geometry even when OCR is unsure of individual letters.
// Confidence can be low on a perfectly ordinary line of prose.
bool _continuesAtMargin(ScanLine before, ScanLine after, Rect block) {
  final a = before.bounds;
  final b = after.bounds;
  final left = before.text.trim();
  final right = after.text.trim();
  if (a == null ||
      b == null ||
      left.contains('\n') ||
      right.contains('\n') ||
      left.length < 12 ||
      right.isEmpty ||
      _listOrDialogue.hasMatch(right)) {
    return false;
  }
  final height = math.max(a.height, b.height);
  final gap = b.top - a.bottom;
  final indentTolerance = math.min(
    block.width * .035,
    a.width / left.length * .75,
  );
  return height > 0 &&
      block.width > 0 &&
      a.right >= block.right - block.width * .12 &&
      (b.left - block.left).abs() <= indentTolerance &&
      a.left <= b.right &&
      b.left <= a.right &&
      b.center.dy > a.center.dy &&
      gap >= -height * .55 &&
      gap <= height * .9;
}

bool _looksLikeProse(ScanParagraph paragraph) {
  final block = paragraph.bounds;
  if (block == null) return false;
  final lines = paragraph.lines;
  var continuations = 0;
  var longContinuation = false;
  for (var i = 1; i < lines.length; i++) {
    final before = lines[i - 1];
    if (!_proseEnding.hasMatch(before.text.trimRight()) &&
        _continuesAtMargin(before, lines[i], block)) {
      continuations++;
      longContinuation = longContinuation || before.text.trim().length >= 24;
    }
  }
  // Recognized passages may end mid-sentence when a camera crops the page.
  return continuations >= 2 ||
      (continuations == 1 &&
          (longContinuation ||
              lines.any(
                (line) => _proseEnding.hasMatch(line.text.trimRight()),
              )));
}

Rect? _acrossBlocks(
  ScanParagraph previous,
  ScanParagraph current,
  ScanLine before,
  ScanLine after,
) {
  final a = previous.bounds;
  final b = current.bounds;
  if (a == null ||
      b == null ||
      _proseEnding.hasMatch(before.text.trimRight()) ||
      before.text.trim().length < 18) {
    return null;
  }
  final column = a.expandToInclude(b);
  // OCR sometimes puts even one printed line into its own paragraph. Only
  // connect these blocks when the line reaches the shared column margin.
  return _continuesAtMargin(before, after, column) ? column : null;
}

String _lineSeparator(
  ScanLine before,
  ScanLine after,
  Rect block,
  Set<String> seen,
) {
  if (!_continuesAtMargin(before, after, block)) return '\n';
  final left = before.text.trim();
  final right = after.text.trim();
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
    // Many Korean stems or compound-word fragments are one syllable. Keep
    // the common independent words spaced, and attach unambiguous particles.
    if (_attachedParticles.contains(second)) return '';
    if (first.length == 1 &&
        !_standaloneSyllables.contains(first) &&
        !(seen.contains(first) && seen.contains(second))) {
      return '';
    }
  }
  return ' ';
}

const _attachedParticles = {
  '은',
  '는',
  '을',
  '를',
  '의',
  '께',
  '과',
  '와',
  '에서',
  '에서는',
  '에서도',
  '으로',
  '으로는',
  '으로도',
  '에게',
  '에게서',
  '까지',
  '부터',
  '처럼',
  '만큼',
  '이라도',
  '이라면',
  '히',
};

// Common independent one-syllable words, including numerals and determiners.
const _standaloneSyllables =
    '나너저그이것수줄때곳데말일책글꿈밤낮길집문방눈손발몸입귀코피땀힘뜻빛물불흙돌풀꽃잎산강달별해비숲쉼쌀'
    '밥차술옷돈값법벌복죄땅삶죽신벽한두세네첫몇온전후다못안잘더덜또곧참늘꼭푹막왜쭉딱확훅훨즉및혹단빈새헌'
    '큰긴찬맨혼밖속위밑뒤앞옆끝중내남님형동연년월날시분초주번장권쪽명개대원만억천백십영공삼오육칠팔구곁점'
    '선면색맛향음통판상왕군국성등각급모회층행갈할될볼올쓴본난벗쇠실칼살뼈털짐';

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
