import 'dart:ui' show Rect, TextRange;

import '../data/model.dart';
import 'source_scan.dart';

extension OriginalPhotoLineBounds on OriginalPhotoLine {
  Rect get bounds => Rect.fromLTRB(
    left / OriginalPhotoLine.coordinateScale,
    top / OriginalPhotoLine.coordinateScale,
    right / OriginalPhotoLine.coordinateScale,
    bottom / OriginalPhotoLine.coordinateScale,
  );
}

/// Uses OCR line locations to frame the text or a saved legacy range.
List<double>? originalPhotoPreviewRegion(
  RegisteredOriginal original, {
  bool useWritingRange = true,
}) {
  if (original.photoId == null) return null;
  final range = useWritingRange ? original.writingRange : null;
  return original.photoRegion ??
      photoExcerptRegion([
        for (final line in original.photoLines)
          if (range == null ||
              (range.start < line.range.end && line.range.start < range.end))
            line.bounds,
      ]);
}

List<double>? photoExcerptRegion(Iterable<Rect> lines) {
  if (lines.isEmpty) return null;
  final bounds = lines
      .reduce((first, next) => first.expandToInclude(next))
      .inflate(.012)
      .intersect(const Rect.fromLTWH(0, 0, 1, 1));
  return bounds.isEmpty
      ? null
      : [bounds.left, bounds.top, bounds.right, bounds.bottom];
}

List<OriginalPhotoLine> mapPhotoLines(
  Iterable<(String, List<ScanLine>)> paragraphs, {
  Rect Function(Rect)? transformBounds,
  bool matchByPosition = true,
}) {
  final result = <OriginalPhotoLine>[];
  var offset = 0;
  for (final (text, scanned) in paragraphs) {
    if (text.isEmpty) continue;
    final lines = text.split('\n');
    final keepPositions = matchByPosition && lines.length == scanned.length;
    var lineOffset = offset;
    for (final (index, content) in lines.indexed) {
      final startOfLine = lineOffset;
      lineOffset += content.length + 1;
      final trimmed = content.trim();
      if (trimmed.isEmpty) continue;
      final matches = scanned.where((row) => row.text.trim() == trimmed);
      final scanLine = keepPositions
          ? scanned[index]
          : matches.length == 1
          ? matches.single
          : null;
      final start = startOfLine + content.indexOf(trimmed);
      if (scanLine?.bounds case final bounds?) {
        if (photoLineForRange(
              TextRange(start: start, end: start + trimmed.length),
              transformBounds?.call(bounds) ?? bounds,
            )
            case final line?) {
          result.add(line);
          if (result.length == OriginalPhotoLine.limit) return result;
        }
      }
    }
    offset += text.length + 2;
  }
  return result;
}

OriginalPhotoLine? photoLineForRange(TextRange range, Rect box) {
  final left = _coordinate(box.left), top = _coordinate(box.top);
  final right = _coordinate(box.right), bottom = _coordinate(box.bottom);
  if (left >= right || top >= bottom) return null;
  return OriginalPhotoLine(
    PencilMark(range.start, range.end),
    left,
    top,
    right,
    bottom,
  );
}

int _coordinate(double value) =>
    (value.clamp(0.0, 1.0) * OriginalPhotoLine.coordinateScale).round();

/// Keeps matching photo rows with character offsets relative to the excerpt.
List<OriginalPhotoLine> photoLinesWithin(
  List<OriginalPhotoLine> lines,
  int start,
  int length,
) => [
  for (final line in lines)
    if (line.range.start < start + length && line.range.end > start)
      OriginalPhotoLine(
        PencilMark(
          (line.range.start - start).clamp(0, length),
          (line.range.end - start).clamp(0, length),
        ),
        line.left,
        line.top,
        line.right,
        line.bottom,
      ),
];
