import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, TextRange;

import '../data/model.dart';
import 'source_scan.dart';

typedef PhotoLineProjection = Offset Function(double x, double y);

const _photoBounds = Rect.fromLTWH(0, 0, 1, 1);
const _excerptPadding = .012;

extension OriginalPhotoLineBounds on OriginalPhotoLine {
  Rect get bounds => Rect.fromLTRB(
    left / OriginalPhotoLine.coordinateScale,
    top / OriginalPhotoLine.coordinateScale,
    right / OriginalPhotoLine.coordinateScale,
    bottom / OriginalPhotoLine.coordinateScale,
  );
}

/// Neighboring selected rows form a band. Distant selections retain their own
/// mark so that excluded handwriting or printed text is never covered.
List<List<Rect>> photoLineSelectionGroups(Iterable<Rect> rows) {
  final groups = <List<Rect>>[];
  for (final row in rows) {
    final previous = groups.lastOrNull?.last;
    if (previous == null ||
        row.top - previous.bottom >
            math.max(row.height, previous.height) * .85 ||
        row.bottom < previous.top ||
        row.right < previous.left ||
        row.left > previous.right) {
      groups.add([row]);
    } else {
      groups.last.add(row);
    }
  }
  return groups;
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
      .inflate(_excerptPadding)
      .intersect(_photoBounds);
  return bounds.isEmpty
      ? null
      : [bounds.left, bounds.top, bounds.right, bounds.bottom];
}

/// Projects a reading-space box without discarding the corners that identify
/// the actual line on the original photo.
List<Offset> projectPhotoLine(Rect box, PhotoLineProjection project) => [
  for (final corner in [
    box.topLeft,
    box.topRight,
    box.bottomRight,
    box.bottomLeft,
  ])
    _insidePhoto(project(corner.dx, corner.dy)),
];

Offset _insidePhoto(Offset point) =>
    Offset(point.dx.clamp(0, 1), point.dy.clamp(0, 1));

Rect photoCornerBounds(List<Offset> corners) => Rect.fromLTRB(
  corners.map((p) => p.dx).reduce(math.min),
  corners.map((p) => p.dy).reduce(math.min),
  corners.map((p) => p.dx).reduce(math.max),
  corners.map((p) => p.dy).reduce(math.max),
);

/// Raw OCR provides axis-aligned boxes. Undo their shear using the angle of
/// the print, retaining the outer ink bounds at the two opposite ends.
List<Offset> photoRangeCorners(Rect region, double slope) {
  final rise = (slope * region.width).clamp(
    -region.height * .82,
    region.height * .82,
  );
  final left = rise < 0 ? -rise : 0.0;
  final right = rise > 0 ? rise : 0.0;
  return [
    Offset(region.left, region.top + left),
    Offset(region.right, region.top + right),
    Offset(region.right, region.bottom - left),
    Offset(region.left, region.bottom - right),
  ];
}

/// A single band around the selected lines, with padding around the print.
/// When OCR used a corrected photo, the selection is made before projection
/// so both edges preserve their own angle on the original.
List<Offset> photoLineRangeCorners(
  List<Rect> lines, {
  PhotoLineProjection? project,
  double slope = 0,
}) {
  final union = lines.reduce((first, next) => first.expandToInclude(next));
  if (project != null) {
    return projectPhotoLine(union.inflate(_excerptPadding), project);
  }
  final padded = union.inflate(_excerptPadding).intersect(_photoBounds);
  if (slope == 0) return photoRangeCorners(padded, 0);

  // Measure the envelope after removing the tilt from each line. Shearing
  // the union of the original boxes can cut the first or last line when
  // those lines have different widths or indentation.
  final deskewed = [
    for (final row in lines)
      for (final point in photoRangeCorners(row, slope))
        Offset(point.dx, point.dy - slope * point.dx),
  ];
  final box = photoCornerBounds(deskewed).inflate(_excerptPadding);
  return [
    for (final (x, y) in [
      (padded.left, box.top),
      (padded.right, box.top),
      (padded.right, box.bottom),
      (padded.left, box.bottom),
    ])
      _insidePhoto(Offset(x, y + slope * x)),
  ];
}

/// A second tilt signal for photos whose shadows or page edges dominate the
/// pixel estimate. Use widely spaced words to reduce punctuation noise.
double photoWordSlope(Iterable<ScanLine> lines) {
  final slopes = <double>[];
  for (final line in lines) {
    final words = [
      for (final word in line.words)
        if (word.bounds case final bounds?) bounds.center,
    ]..sort((a, b) => a.dx.compareTo(b.dx));
    if (words.length < 3) continue;
    for (final (index, word) in words.indexed) {
      for (final other in words.skip(index + 1)) {
        final dx = other.dx - word.dx;
        if (dx < .16) continue;
        final slope = (other.dy - word.dy) / dx;
        if (slope.abs() <= .5) slopes.add(slope);
      }
    }
  }
  slopes.sort();
  if (slopes.length < 3) return 0;
  final estimate = slopes[slopes.length ~/ 2];
  return estimate.abs() >= .008 ? estimate : 0;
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
