import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:flutter/foundation.dart' show compute;

import 'package:image/image.dart' as image;

import 'camera_page.dart';
import 'source_scan.dart';

typedef OcrPhotoAdjustment = ({Uint8List bytes, CameraPage? projection});

typedef PhotoTilt = ({double angle, double slope});

/// Read a reduced copy so opening a saved photo does not process full-size
/// pixels. The angle is for OCR correction, the slope is in photo coordinates.
Future<PhotoTilt> measurePhotoTilt(Uint8List bytes, {Rect? region}) async {
  if (bytes.length < 1024) return (angle: 0.0, slope: 0.0);
  try {
    final sample = await ScanImage.decode(bytes, sampleDimension: 480);
    return await compute(_samplePhotoTilt, (sample.bytes, region));
  } catch (_) {
    return (angle: 0.0, slope: 0.0);
  }
}

PhotoTilt _samplePhotoTilt((Uint8List, Rect?) input) {
  final (bytes, region) = input;
  final original = image.decodePng(bytes);
  if (original == null) return (angle: 0.0, slope: 0.0);
  image.Image crop(Rect focus) {
    final x = (focus.left * original.width).floor();
    final y = (focus.top * original.height).floor();
    final width = (focus.right * original.width).ceil() - x;
    final height = (focus.bottom * original.height).ceil() - y;
    if (width < 60 || height < 38) return original;
    return image.copyCrop(original, x: x, y: y, width: width, height: height);
  }

  double angle;
  if (region != null) {
    const frame = Rect.fromLTWH(0, 0, 1, 1);
    // The selected print is a stronger signal than page edges, shadows or
    // horizontal rules just outside the excerpt. Use surrounding text only
    // if the selected area cannot establish a tilt.
    final selected = crop(region.intersect(frame));
    angle = _deskewAngle(selected, _PaperLight(selected));
    if (angle == 0) {
      final surrounding = crop(region.inflate(.047).intersect(frame));
      angle = _deskewAngle(surrounding, _PaperLight(surrounding));
    }
  } else {
    angle = _deskewAngle(original, _PaperLight(original));
  }
  return (
    angle: angle,
    slope: -math.tan(angle * math.pi / 180) * original.width / original.height,
  );
}

/// Levels the OCR copy using a previously measured angle.
OcrPhotoAdjustment straightenOcrPhoto((Uint8List, double) input) {
  final (bytes, angle) = input;
  final original = image.decodePng(bytes);
  return original == null || angle == 0
      ? (bytes: bytes, projection: null)
      : _rotateOcrPhoto(original, angle);
}

/// Only changes the pixels sent to OCR. The app keeps the original image and
/// maps recognized boxes back to it if the page was rotated.
OcrPhotoAdjustment adjustOcrPhoto(Uint8List bytes) {
  final original = image.decodePng(bytes);
  if (original == null) return (bytes: bytes, projection: null);
  final small = image.copyResize(
    original,
    width: original.width >= original.height
        ? math.min(original.width, 540)
        : null,
    height: original.height > original.width
        ? math.min(original.height, 540)
        : null,
    interpolation: image.Interpolation.average,
  );
  final light = _PaperLight(small);
  final angle = _deskewAngle(small, light);
  if (!light.needsAdjustment && angle == 0) {
    return (bytes: bytes, projection: null);
  }

  final flat = light.needsAdjustment ? light.flatten(original) : original;
  if (angle == 0) {
    return (bytes: image.encodePng(flat, level: 3), projection: null);
  }
  return _rotateOcrPhoto(flat, angle);
}

/// For an explicitly requested improved reading, flatten a detectable page
/// before leveling its print. Compose both projections back to the photo.
OcrPhotoAdjustment adjustOcrPage(Uint8List bytes) {
  final page = findCameraPage(bytes);
  if (page == null) return adjustOcrPhoto(bytes);
  final flattened = image.decodeImage(rectifyCameraPage((bytes, page)));
  if (flattened == null) return adjustOcrPhoto(bytes);
  final result = adjustOcrPhoto(image.encodePng(flattened, level: 3));
  final project = page.projection;
  return (
    bytes: result.bytes,
    projection: result.projection == null
        ? page
        : CameraPage([
            for (final corner in result.projection!.corners)
              project(corner.dx, corner.dy),
          ]),
  );
}

OcrPhotoAdjustment _rotateOcrPhoto(image.Image flat, double angle) {
  final white = image.ColorRgb8(255, 255, 255);
  flat.backgroundColor = white;
  final corrected = image.copyRotate(
    flat,
    angle: angle,
    interpolation: image.Interpolation.linear,
  );
  final radians = angle * math.pi / 180;
  final cos = math.cos(radians), sin = math.sin(radians);
  final centerX = (cos.abs() * flat.width + sin.abs() * flat.height) / 2;
  final centerY = (sin.abs() * flat.width + cos.abs() * flat.height) / 2;

  Offset inOriginal(double x, double y) => Offset(
    .5 + ((x - centerX) * cos + (y - centerY) * sin) / flat.width,
    .5 + ((y - centerY) * cos - (x - centerX) * sin) / flat.height,
  );

  return (
    bytes: image.encodePng(corrected, level: 3),
    projection: CameraPage([
      inOriginal(0, 0),
      inOriginal(corrected.width.toDouble(), 0),
      inOriginal(corrected.width.toDouble(), corrected.height.toDouble()),
      inOriginal(0, corrected.height.toDouble()),
    ]),
  );
}

/// Estimates the paper brightness on a coarse grid. Sampling near the top of
/// each cell's brightness distribution prevents dark print from setting it.
class _PaperLight {
  _PaperLight(image.Image sample) {
    for (var row = 0; row < _cells; row++) {
      for (var col = 0; col < _cells; col++) {
        final left = col * sample.width ~/ _cells;
        final top = row * sample.height ~/ _cells;
        final right = (col + 1) * sample.width ~/ _cells;
        final bottom = (row + 1) * sample.height ~/ _cells;
        final levels = <int>[
          for (var y = top; y < bottom; y += 2)
            for (var x = left; x < right; x += 2)
              sample.getPixel(x, y).luminance.round().clamp(0, 255),
        ]..sort();
        _grid.add(
          levels.isEmpty ? 255 : levels[(levels.length - 1) * 85 ~/ 100],
        );
      }
    }
    final ordered = [..._grid]..sort();
    // Ignore unusually dark borders and isolated bright marks.
    final dim = ordered[ordered.length ~/ 5];
    final bright = ordered[ordered.length * 4 ~/ 5];
    needsAdjustment = bright >= 100 && (bright - dim >= 14 || dim < 213);
  }

  static const _cells = 12;
  final _grid = <int>[];
  late final bool needsAdjustment;

  double at(double x, double y) {
    final col = (x * _cells - .5).clamp(0.0, _cells - 1.0);
    final row = (y * _cells - .5).clamp(0.0, _cells - 1.0);
    final left = col.floor(), top = row.floor();
    final right = math.min(left + 1, _cells - 1);
    final bottom = math.min(top + 1, _cells - 1);
    double across(int r) {
      final a = _grid[r * _cells + left];
      return a + (_grid[r * _cells + right] - a) * (col - left);
    }

    final a = across(top);
    return a + (across(bottom) - a) * (row - top);
  }

  image.Image flatten(image.Image source) {
    final result = image.Image(width: source.width, height: source.height);
    for (final pixel in source) {
      final paper = math.max(
        76.0,
        at(pixel.x / source.width, pixel.y / source.height),
      );
      final value = (pixel.luminance * 255 / paper).round().clamp(0, 255);
      result.setPixelRgb(pixel.x, pixel.y, value, value, value);
    }
    return result;
  }
}

/// Finds the rotation that concentrates dark print into the fewest rows.
/// Only corrects a slight skew when the row pattern is clear.
double _deskewAngle(image.Image sample, _PaperLight light) {
  final width = sample.width, height = sample.height;
  final edgeX = width ~/ 12, edgeY = height ~/ 12;
  final points = <(int, int)>[];
  for (var y = edgeY; y < height - edgeY; y++) {
    for (var x = edgeX; x < width - edgeX; x++) {
      final paper = light.at(x / width, y / height);
      if (sample.getPixel(x, y).luminance < paper * .7) {
        points.add((x - width ~/ 2, y - height ~/ 2));
      }
    }
  }
  if (points.length < 160 || points.length > width * height * .2) return 0;

  final padding = (width + height) ~/ 2 + 2;
  int rowScore(double angle) {
    final radians = angle * math.pi / 180;
    final sin = math.sin(radians), cos = math.cos(radians);
    final rows = Int32List(padding * 2);
    for (final (x, y) in points) {
      rows[padding + (y * cos + x * sin).round()]++;
    }
    return rows.fold(0, (sum, count) => sum + count * count);
  }

  final upright = rowScore(0);
  var best = upright;
  var angle = 0.0;
  for (var step = -24; step <= 24; step++) {
    if (step == 0) continue;
    final candidate = step / 2;
    final score = rowScore(candidate);
    if (score > best) {
      best = score;
      angle = candidate;
    }
  }
  return angle.abs() >= 1 && best > upright * 1.12 ? angle : 0;
}
