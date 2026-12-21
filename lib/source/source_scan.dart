import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'camera_page.dart';

/// All rectangles are fractions of the displayed image, with top-left origin.
class ScanWord {
  const ScanWord(this.text, this.bounds, this.confidence);
  final String text;
  final Rect? bounds;
  final double? confidence;
}

class ScanLine {
  const ScanLine(
    this.text, {
    this.bounds,
    this.confidence,
    this.words = const [],
  });
  final String text;
  final Rect? bounds;
  final double? confidence;
  final List<ScanWord> words;

  bool get needsReview =>
      (confidence ?? 1) < .65 ||
      words.any((word) => (word.confidence ?? 1) < .65);
}

class ScanParagraph {
  const ScanParagraph(this.lines);
  final List<ScanLine> lines;

  String get text => lines.map((line) => line.text).join('\n');

  Rect? get bounds {
    Rect? result;
    for (final line in lines) {
      if (line.bounds case final box?) {
        result = result?.expandToInclude(box) ?? box;
      }
    }
    return result;
  }
}

class SourceScan {
  const SourceScan(
    this.photo,
    this.paragraphs, {
    this.width,
    this.height,
    this.projection,
  });

  final Uint8List photo;
  final int? width, height;
  final CameraPage? projection;
  final List<ScanParagraph> paragraphs;

  List<int> get pageReadingOrder {
    final order = List.generate(paragraphs.length, (index) => index);
    final boxes = [for (final paragraph in paragraphs) paragraph.bounds];
    if (boxes.any((box) => box == null)) return order;
    final left = order.where((i) => boxes[i]!.right <= .52).toList();
    final right = order.where((i) => boxes[i]!.left >= .48).toList();
    // Two columns must have a real gutter and share vertical space. Other
    // layouts retain the recognizer's order and can be adjusted in review.
    if (left.isEmpty ||
        right.isEmpty ||
        left.map((i) => boxes[i]!.right).reduce(math.max) >=
            right.map((i) => boxes[i]!.left).reduce(math.min) ||
        !left.any(
          (i) => right.any(
            (j) =>
                boxes[i]!.top < boxes[j]!.bottom &&
                boxes[j]!.top < boxes[i]!.bottom,
          ),
        )) {
      return order;
    }
    int vertical(int a, int b) {
      final y = boxes[a]!.top.compareTo(boxes[b]!.top);
      return y == 0 ? a.compareTo(b) : y;
    }

    final spanning =
        order.where((i) => !left.contains(i) && !right.contains(i)).toList()
          ..sort(vertical);
    final columns = [left..sort(vertical), right..sort(vertical)];
    return [
      for (final row in spanning) ...[
        for (final column in columns)
          ..._takeBefore(column, (i) => vertical(i, row) < 0),
        row,
      ],
      for (final column in columns) ...column,
    ];
  }

  /// Discard an isolated printed page number in a photographed page margin.
  /// OCR without positions, short excerpts, and numbers within the writing
  /// remain intact. Call this on a whole photo, before forming text ranges.
  SourceScan withoutMarginPageNumbers() {
    final lines = paragraphs
        .expand((paragraph) => paragraph.lines)
        .where((line) => line.text.trim().isNotEmpty)
        .toList();
    if (lines.any((line) => line.bounds == null)) return this;
    final content = lines.where(
      (line) => !_pageNumber.hasMatch(line.text.trim()),
    );
    final prose = content
        .where((line) => _proseCharacters.allMatches(line.text).length >= 5)
        .toList();
    if (prose.length < 3) return this;
    final contentBounds = content
        .map((line) => line.bounds!)
        .reduce((a, b) => a.expandToInclude(b));
    final heights = prose.map((line) => line.bounds!.height).toList()..sort();
    final widths = prose.map((line) => line.bounds!.width).toList()..sort();
    final rowHeight = heights[heights.length ~/ 2];
    final rowWidth = widths[widths.length ~/ 2];
    final pageBounds = lines
        .map((line) => line.bounds!)
        .reduce((a, b) => a.expandToInclude(b));

    bool isMarginNumber(ScanLine line) {
      if (!_pageNumber.hasMatch(line.text.trim())) return false;
      final box = line.bounds!;
      if (box.width > math.min(.15, rowWidth * .24) ||
          box.height > rowHeight * 1.25) {
        return false;
      }
      final lower =
          box.center.dy >= .68 &&
          pageBounds.bottom - box.bottom <= rowHeight * .6 &&
          box.top - contentBounds.bottom >= math.max(.014, rowHeight * .85);
      // A large or closely followed opening number can be a chapter heading.
      final upper =
          box.center.dy <= .16 &&
          box.top - pageBounds.top <= rowHeight * .6 &&
          box.height <= rowHeight * .95 &&
          contentBounds.top - box.bottom >= math.max(.018, rowHeight * 1.3);
      return lower || upper;
    }

    final omitted = lines.where(isMarginNumber).toSet();
    if (omitted.isEmpty) return this;
    return SourceScan(
      photo,
      [
        for (final paragraph in paragraphs)
          if (paragraph.lines.where((line) => !omitted.contains(line)).toList()
              case final kept when kept.isNotEmpty)
            ScanParagraph(kept),
      ],
      width: width,
      height: height,
      projection: projection,
    );
  }

  factory SourceScan.fromText(Uint8List photo, Iterable<String> paragraphs) =>
      SourceScan(photo, [
        for (final paragraph in paragraphs)
          if (paragraph.trim().isNotEmpty)
            ScanParagraph([
              for (final line in paragraph.trim().split('\n')) ScanLine(line),
            ]),
      ]);

  factory SourceScan.fromPlatform(ScanImage image, List<Object?> rows) {
    return SourceScan(
      image.bytes,
      [
        for (final block in rows.whereType<List<Object?>>())
          if (_lines(block) case final lines when lines.isNotEmpty)
            ScanParagraph(lines),
      ],
      width: image.width,
      height: image.height,
    );
  }
}

// A detached four-digit date may be the poem's year or the author's note.
final _pageNumber = RegExp(r'^[0-9]{1,3}$');
final _proseCharacters = RegExp(r'[가-힣A-Za-z]');

List<int> _takeBefore(List<int> sorted, bool Function(int) predicate) {
  final values = sorted.takeWhile(predicate).toList();
  sorted.removeRange(0, values.length);
  return values;
}

List<ScanLine> _lines(List<Object?> block) => [
  for (final row in block)
    if (row case {'text': final String text} when text.trim().isNotEmpty)
      ScanLine(
        _readKoreanOrdinals(text.trim()),
        bounds: _bounds((row as Map)['bounds']),
        confidence: _confidence(row['confidence']),
        words: [
          for (final word in (row['words'] as List? ?? const []))
            if (word case {'text': final String text} when text.isNotEmpty)
              ScanWord(
                text,
                _bounds(word['bounds']),
                _confidence(word['confidence']),
              ),
        ],
      ),
];

// Correct two observed OCR confusions only in a standalone Korean ordinal.
final _misreadKoreanOrdinal = RegExp(
  r'(^|[ \t])(여덜|아홈)(?=[ \t]+번째(?![가-힣A-Za-z0-9]))',
);

String _readKoreanOrdinals(String line) => line.replaceAllMapped(
  _misreadKoreanOrdinal,
  (match) => '${match[1]}${match[2] == '여덜' ? '여덟' : '아홉'}',
);

double? _confidence(Object? value) =>
    value is num && value.isFinite && value >= 0 && value <= 1
    ? value.toDouble()
    : null;

Rect? _bounds(Object? value) {
  if (value is! List ||
      value.length != 4 ||
      value.any((n) => n is! num || !n.isFinite)) {
    return null;
  }
  final coords = value
      .cast<num>()
      .map((n) => n.clamp(0, 1).toDouble())
      .toList();
  final rect = Rect.fromLTRB(coords[0], coords[1], coords[2], coords[3]);
  return rect.isEmpty ? null : rect;
}

/// Normalizing once makes the photo preview and all OCR engines use the
/// same pixels, even when the input carries a camera orientation tag.
class ScanImage {
  const ScanImage(this.bytes, this.width, this.height);

  final Uint8List bytes;
  final int width, height;

  static Future<ScanImage> decode(
    Uint8List bytes, {
    Rect? region,
    List<Rect> mask = const [],
    List<Offset> outline = const [],
    bool preserveRegionDetail = false,
    int? sampleDimension,
  }) async {
    // Limit the full-page preview. A selected passage is cropped
    // after decoding, so the extra pixels are only passed to OCR in that area.
    final maxDimension =
        sampleDimension ??
        (preserveRegionDetail && region != null ? 3600 : 2400);
    final codec = await instantiateImageCodecWithSize(
      await ImmutableBuffer.fromUint8List(bytes),
      getTargetSize: (width, height) {
        if (math.max(width, height) <= maxDimension) {
          return const TargetImageSize();
        }
        return width >= height
            ? TargetImageSize(width: maxDimension)
            : TargetImageSize(height: maxDimension);
      },
    );
    try {
      final image = (await codec.getNextFrame()).image;
      try {
        if (region == null) return await _encode(image);
        final width = math.max(1, (image.width * region.width).round());
        final height = math.max(1, (image.height * region.height).round());
        final recorder = PictureRecorder();
        final canvas = Canvas(recorder)
          ..drawColor(const Color(0xffffffff), BlendMode.src);
        Offset cropPoint(Offset point) => Offset(
          (point.dx - region.left) * width / region.width,
          (point.dy - region.top) * height / region.height,
        );
        if (outline.isNotEmpty) {
          canvas.clipPath(
            Path()..addPolygon(outline.map(cropPoint).toList(), true),
          );
        }
        for (final box in mask.isEmpty ? [region] : mask) {
          final area = box.intersect(region);
          if (area.isEmpty) continue;
          canvas.drawImageRect(
            image,
            Rect.fromLTRB(
              area.left * image.width,
              area.top * image.height,
              area.right * image.width,
              area.bottom * image.height,
            ),
            Rect.fromPoints(
              cropPoint(area.topLeft),
              cropPoint(area.bottomRight),
            ),
            Paint(),
          );
        }
        final picture = recorder.endRecording();
        try {
          final crop = await picture.toImage(width, height);
          try {
            return await _encode(crop);
          } finally {
            crop.dispose();
          }
        } finally {
          picture.dispose();
        }
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  static Future<ScanImage> _encode(Image image) async {
    final bytes = await image.toByteData(format: ImageByteFormat.png);
    if (bytes == null) throw const FormatException('사진을 읽지 못했어요.');
    return ScanImage(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      image.width,
      image.height,
    );
  }
}
