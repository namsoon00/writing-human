import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as image;

import 'source_scan.dart';

/// A suggested reading of a screenshot. The scan and its region retain the
/// original coordinate system so the source photo can always be reopened.
class ScreenshotReading {
  const ScreenshotReading(
    this.scan, {
    this.region,
    this.automatic = false,
    this.citation,
    this.printedLines = false,
    this.unseparatedScan,
  });

  final SourceScan scan;
  final Rect? region;
  final bool automatic;
  final String? citation;
  final bool printedLines;
  final SourceScan? unseparatedScan;
}

/// Examine only a small, orientation-normalized preview. A rectangular card
/// must have a broad, contrasting, nearly uniform background above and below.
/// Ordinary pages and uncertain backgrounds continue through normal OCR.
Future<Rect?> screenshotPanel(Uint8List bytes) async {
  if (bytes.length < 1024) return null;
  final thumbnail = await ScanImage.decode(bytes, sampleDimension: 480);
  if (thumbnail.height / thumbnail.width < 1.25) return null;
  return compute(_findPanel, thumbnail.bytes);
}

Rect? _findPanel(Uint8List bytes) {
  final frame = image.decodePng(bytes);
  if (frame == null || frame.height < 120 || frame.width < 60) return null;
  final w = frame.width;
  final h = frame.height;
  // The inner three fifths avoid system volume controls and card borders.
  final rows = <double?>[];
  for (var y = 0; y < h; y++) {
    final values = <double>[
      for (var x = (w * .2).round(); x < w * .8; x += 2)
        frame.getPixel(x, y).luminance.toDouble(),
    ]..sort();
    final median = values[values.length ~/ 2];
    final flat = values.where((value) => (value - median).abs() < 27).length;
    rows.add(flat >= values.length * .72 ? median : null);
  }

  final candidates = <Rect>[];
  for (final bright in [true, false]) {
    bool matches(double? value) =>
        value != null && (bright ? value >= 190 : value <= 65);
    final runs = <List<int>>[];
    for (var y = 0; y < h; y++) {
      if (!matches(rows[y])) continue;
      if (runs.isNotEmpty && y - runs.last[1] <= h * .025 + 1) {
        runs.last[1] = y;
      } else {
        runs.add([y, y]);
      }
    }
    for (final run in runs) {
      final top = run[0];
      final bottom = run[1] + 1;
      final height = (bottom - top) / h;
      if (top < h * .10 ||
          bottom > h * .90 ||
          top > h * .54 ||
          bottom < h * .46 ||
          height < .14 ||
          height > .72) {
        continue;
      }
      final band = (h * .065).round();
      bool contrasting(int start, int end) {
        final strip = rows.sublist(start, end);
        return strip.where((value) {
              return value != null && (bright ? value <= 105 : value >= 150);
            }).length >=
            strip.length * .70;
      }

      if (!contrasting(math.max(0, top - band), top) ||
          !contrasting(bottom, math.min(h, bottom + band))) {
        continue;
      }
      candidates.add(Rect.fromLTRB(0, top / h, 1, bottom / h));
    }
  }
  return candidates.length == 1 ? candidates.single : null;
}

List<ScanLine> _positionedRows(SourceScan scan) =>
    scan.paragraphs
        .expand((paragraph) => paragraph.lines)
        .where((row) => row.text.trim().isNotEmpty && row.bounds != null)
        .toList()
      ..sort((a, b) => a.bounds!.top.compareTo(b.bounds!.top));

bool hasScreenshotText(SourceScan scan) =>
    scan.paragraphs
        .expand((paragraph) => paragraph.lines)
        .where((row) => _letters.allMatches(row.text).length >= 2)
        .length >=
    2;

/// A card's border and overlapping system controls can be recognized as stray
/// letters. Only trim detached side fragments when several central text rows
/// independently establish a centered layout. Preserve the original OCR row
/// text (including spaces within Korean words) between the retained word boxes.
SourceScan _withoutCardEdgeNoise(SourceScan scan) {
  final rows = _positionedRows(scan);
  final centerRows = rows.where(
    (row) =>
        (row.bounds!.center.dx - .5).abs() < .13 &&
        row.bounds!.width < .78 &&
        _letters.allMatches(row.text).length >= 2,
  );
  if (centerRows.length < 3) return scan;
  bool edgeFragment(ScanWord word) {
    final bounds = word.bounds;
    return bounds != null &&
        (bounds.right < .16 || bounds.left > .84) &&
        _letters.allMatches(word.text).length <= 1;
  }

  ScanLine? clean(ScanLine row) {
    final bounds = row.bounds;
    if (bounds == null ||
        row.words.isEmpty ||
        row.words.any((word) => word.bounds == null)) {
      return row;
    }
    final words = row.words;
    if (words.every(edgeFragment) &&
        (bounds.top < .16 || bounds.bottom > .84)) {
      return null;
    }
    var first = 0;
    var last = words.length - 1;
    while (first < last &&
        edgeFragment(words[first]) &&
        words[first + 1].bounds!.left - words[first].bounds!.right > .10) {
      first++;
    }
    while (last > first &&
        edgeFragment(words[last]) &&
        words[last].bounds!.left - words[last - 1].bounds!.right > .10) {
      last--;
    }
    if (first == 0 && last == words.length - 1) return row;
    final kept = words.sublist(first, last + 1);
    var offset = 0;
    var start = 0;
    var end = row.text.length;
    for (final (index, word) in words.indexed) {
      final found = row.text.indexOf(word.text, offset);
      if (found < 0) return row;
      offset = found + word.text.length;
      if (index == first) start = found;
      if (index == last) {
        end = offset;
        break;
      }
    }
    return ScanLine(
      row.text.substring(start, end).trim(),
      bounds: kept
          .map((word) => word.bounds!)
          .reduce((a, b) => a.expandToInclude(b)),
      confidence: row.confidence,
      words: kept,
    );
  }

  return SourceScan(
    scan.photo,
    [
      for (final paragraph in scan.paragraphs)
        if (paragraph.lines.map(clean).whereType<ScanLine>().toList()
            case final lines when lines.isNotEmpty)
          ScanParagraph(lines),
    ],
    width: scan.width,
    height: scan.height,
    projection: scan.projection,
  );
}

/// A center-aligned poem card may have a short heading and an isolated author
/// line. Only propose metadata when both boundaries and the spacing agree.
/// Ambiguous lines stay in the reading. The full screenshot is still available.
ScreenshotReading readScreenshotPanel(SourceScan scan, Rect? region) {
  if (region != null) scan = _withoutCardEdgeNoise(scan);
  final rows = _positionedRows(scan);
  final plain = ScreenshotReading(scan, region: region, automatic: true);
  if (rows.length < 5 ||
      rows.length != scan.paragraphs.expand((p) => p.lines).length) {
    return plain;
  }
  final title = rows.first;
  final author = rows.last;
  final middle = rows.sublist(1, rows.length - 1);
  final widths = middle.map((row) => row.bounds!.width).toList()..sort();
  final heights = middle.map((row) => row.bounds!.height).toList()..sort();
  final width = widths[widths.length ~/ 2];
  final height = heights[heights.length ~/ 2];
  final centered = rows.every(
    (row) => (row.bounds!.center.dx - .5).abs() < .12,
  );
  final titleText = title.text.trim();
  final authorText = author.text.trim();
  if (!centered ||
      titleText.length < 2 ||
      titleText.length > 22 ||
      title.bounds!.width > width * .67 ||
      !RegExp(
        r'^(?:시\s*[:：]?\s*|글\s*[:：]?\s*)?[가-힣]{2,5}$',
      ).hasMatch(authorText) ||
      author.bounds!.width > width * .65 ||
      author.bounds!.top - middle.last.bounds!.bottom < height * 1.5) {
    return plain;
  }
  final steps = [
    for (var i = 1; i < middle.length; i++)
      middle[i].bounds!.center.dy - middle[i - 1].bounds!.center.dy,
  ]..sort();
  final step = steps[steps.length ~/ 2];
  final stanzas = <List<ScanLine>>[];
  for (final row in middle) {
    if (stanzas.isEmpty ||
        row.bounds!.center.dy - stanzas.last.last.bounds!.center.dy >
            step * 1.8) {
      stanzas.add([]);
    }
    stanzas.last.add(row);
  }
  final body = SourceScan(
    scan.photo,
    stanzas.map(ScanParagraph.new).toList(),
    width: scan.width,
    height: scan.height,
    projection: scan.projection,
  );
  return ScreenshotReading(
    body,
    region: region,
    automatic: true,
    citation: '$titleText · $authorText',
    printedLines: true,
    unseparatedScan: scan,
  );
}

/// Same-background browser captures lack a card boundary. Require recognizable
/// screen chrome near the top before excluding it; do not guess that short or
/// centered body text is a toolbar. A detached, identifiable footer can also
/// be excluded. Unknown text remains in the result.
ScreenshotReading readScreenshotChrome(SourceScan scan) {
  final plain = ScreenshotReading(scan);
  if (scan.width == null ||
      scan.height == null ||
      scan.height! / scan.width! < 1.25 ||
      scan.projection != null) {
    return plain;
  }
  final rows = _positionedRows(scan);
  if (rows.length < 4 ||
      rows.length != scan.paragraphs.expand((p) => p.lines).length) {
    return plain;
  }
  final urls = rows
      .where(
        (row) => row.bounds!.bottom < .23 && _address.hasMatch(row.text.trim()),
      )
      .toList();
  final status = rows
      .where(
        (row) => row.bounds!.bottom < .10 && _clock.hasMatch(row.text.trim()),
      )
      .toList();
  final gallery = rows
      .where(
        (row) => row.bounds!.bottom < .24 && _counter.hasMatch(row.text.trim()),
      )
      .toList();
  final footer = rows.indexed
      .where((entry) {
        final (index, row) = entry;
        return index > 0 &&
            row.bounds!.top > .83 &&
            _footer.hasMatch(row.text.trim()) &&
            row.bounds!.top - rows[index - 1].bounds!.bottom >= .025;
      })
      .firstOrNull
      ?.$2;
  if (status.isEmpty || (urls.isEmpty && gallery.isEmpty && footer == null)) {
    return plain;
  }
  var header = [
    ...urls,
    ...status,
    ...gallery,
  ].map((row) => row.bounds!.bottom).reduce(math.max);
  // In some captures the Latin address is misread as digits and symbols.
  // A separate clock and recognizable footer still establish a screen; only
  // discard detached, non-word-like text in the address bar position.
  if (urls.isEmpty && gallery.isEmpty && footer != null) {
    for (final (index, row) in rows.indexed) {
      if (row.bounds!.top > header &&
          row.bounds!.bottom < .20 &&
          _letters.allMatches(row.text).length <= 1 &&
          index + 1 < rows.length &&
          rows[index + 1].bounds!.top - row.bounds!.bottom > .035) {
        header = row.bounds!.bottom;
      }
    }
  }
  final content = rows
      .where((row) => row.bounds!.center.dy > header + .005)
      .toList();
  final cutoff = footer?.bounds?.top ?? 1.0;
  final kept = content.where((row) => row.bounds!.center.dy < cutoff).toSet();
  if (kept.where((row) => _letters.allMatches(row.text).length >= 2).length <
          2 ||
      kept.length == rows.length) {
    return plain;
  }
  final reading = readScreenshotPanel(
    SourceScan(
      scan.photo,
      [
        for (final paragraph in scan.paragraphs)
          if (paragraph.lines.where(kept.contains).toList() case final lines
              when lines.isNotEmpty)
            ScanParagraph(lines),
      ],
      width: scan.width,
      height: scan.height,
      projection: scan.projection,
    ),
    null,
  );
  if (reading.citation != null || urls.isEmpty) return reading;
  return ScreenshotReading(
    reading.scan,
    automatic: true,
    citation: urls.first.text.trim(),
  );
}

final _letters = RegExp(r'[가-힣A-Za-z]');
final _address = RegExp(
  r'^(?:https?://)?(?:[a-z0-9-]+\.)+(?:com|net|org|kr|io|co)(?:/[^\s]*)?$',
  caseSensitive: false,
);
final _clock = RegExp(r'^\d{1,2}:\d{2}(?:\s|$)');
final _counter = RegExp(r'^\d{1,3}\s*/\s*\d{1,3}$');
final _footer = RegExp(r'^(?:블로그\s*[·・|ㆍ⋅•]|댓글\s*\d+|좋아요\s*\d+\s*댓글)');
