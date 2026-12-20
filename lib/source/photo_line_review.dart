import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as image;

import 'ocr_photo_adjustment.dart';
import 'source_intake.dart';
import 'source_scan.dart';

typedef PhotoLineReview = ({Uint8List photo, String text});

/// Retry a single printed line using the already normalized recognition image.
/// A padded, enlarged and light-corrected copy is sent to the same local OCR
/// engine. The original line and its source coordinates remain untouched.
Future<PhotoLineReview?> reviewPhotoLine(
  SourceIntake intake,
  SourceScan scan,
  ScanLine line, {
  required bool Function() current,
}) async {
  final bounds = line.bounds;
  if (bounds == null || bounds.isEmpty) return null;
  final region = Rect.fromLTRB(
    bounds.left - .008,
    bounds.top - bounds.height * .10,
    bounds.right + .008,
    bounds.bottom + bounds.height * .10,
  ).intersect(const Rect.fromLTWH(0, 0, 1, 1));
  final crop = await ScanImage.decode(
    scan.photo,
    region: region,
    preserveRegionDetail: true,
  );
  if (!current()) return null;
  final prepared = await compute(_prepareLine, crop.bytes);
  if (!current()) return null;
  final retry = await intake
      .scanLine(SourcePhoto('ocr-line.png', prepared))
      .timeout(const Duration(seconds: 45));
  if (!current()) return null;
  final lines = retry.paragraphs
      .expand((paragraph) => paragraph.lines)
      .toList();
  // A crop can contain the edge of its neighbor. Never substitute an OCR
  // result spanning multiple lines for a single source row.
  if (lines.length != 1 || lines.single.text.trim().isEmpty) return null;
  return (photo: crop.bytes, text: lines.single.text.trim());
}

Uint8List _prepareLine(Uint8List bytes) {
  final source = image.decodePng(bytes);
  if (source == null) return bytes;
  final scale = math.min(
    3.0,
    math.min(2400 / source.width, 100 / source.height),
  );
  final enlarged = scale > 1
      ? image.copyResize(
          source,
          width: (source.width * scale).round(),
          height: (source.height * scale).round(),
          interpolation: image.Interpolation.cubic,
        )
      : source;
  return adjustOcrPhoto(image.encodePng(enlarged)).bytes;
}
