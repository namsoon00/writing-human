import 'dart:ui' show Offset, Rect;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:writing_human/source/camera_page.dart';
import 'package:writing_human/source/ocr_photo_adjustment.dart';
import 'package:writing_human/source/photo_lines.dart';
import 'package:writing_human/source/source_scan.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('The selected band preserves both edges of a perspective photo', () {
    final project = const CameraPage([
      Offset(.12, .10),
      Offset(.94, .26),
      Offset(.83, .93),
      Offset(.15, .83),
    ]).projection;
    final [a, b, c, d] = photoLineRangeCorners(const [
      Rect.fromLTRB(.22, .30, .80, .34),
      Rect.fromLTRB(.08, .42, .85, .46),
    ], project: project);
    expect(a, project(.08 - .012, .30 - .012));
    expect(c, project(.85 + .012, .46 + .012));
    expect(b.dy, greaterThan(a.dy));
    expect(c.dy - d.dy, isNot(closeTo(b.dy - a.dy, .001)));
  });

  test('Negative tilt preserves the edge of an indented first line', () {
    const slope = -.16;
    const first = Rect.fromLTRB(.45, .228, .80, .32);
    const last = Rect.fromLTRB(.10, .272, .90, .44);
    final [a, b, c, d] = photoLineRangeCorners([first, last], slope: slope);
    expect(b.dy, lessThan(a.dy));
    double level(Offset p) => p.dy - slope * p.dx;
    for (final row in [first, last]) {
      for (final corner in photoRangeCorners(row, slope)) {
        expect(level(corner), greaterThan(level(a)));
        expect(level(corner), lessThan(level(d)));
      }
    }
    expect(level(c), closeTo(level(d), .0001));
  });

  test('Rereading excludes ink outside the selected slanted band', () async {
    final photo = image.Image(width: 100, height: 100);
    image.fill(photo, color: image.ColorRgb8(255, 255, 255));
    final ink = image.ColorRgb8(20, 20, 20);
    photo.setPixel(24, 68, ink);
    photo.setPixel(48, 52, ink);
    const region = Rect.fromLTRB(.20, .30, .80, .74);
    final scan = await ScanImage.decode(
      image.encodePng(photo),
      region: region,
      outline: const [
        Offset(.20, .30),
        Offset(.80, .54),
        Offset(.80, .74),
        Offset(.20, .50),
      ],
    );
    final cropped = image.decodePng(scan.bytes)!;
    expect(cropped.getPixel(4, 38).luminance, 255);
    expect(cropped.getPixel(28, 22).luminance, 20);
  });
  test('A tilted selection follows the photographed rows', () async {
    final photo = image.Image(width: 520, height: 660);
    image.fill(photo, color: image.ColorRgb8(238, 227, 210));
    final ink = image.ColorRgb8(52, 43, 35);
    for (var y = 200; y <= 370; y += 29) {
      for (var x = 72; x <= 430; x += 11) {
        final offset = ((x - 72) * .12).round();
        image.fillRect(
          photo,
          x1: x,
          y1: y + offset,
          x2: x + 6,
          y2: y + offset + 12 + x % 3,
          color: ink,
        );
      }
    }
    final bytes = image.encodePng(photo);
    const selected = Rect.fromLTRB(.12, .29, .86, .66);
    final tilt = await measurePhotoTilt(bytes, region: selected);
    expect(tilt.angle, closeTo(-7, 1));
    expect(tilt.slope, closeTo(.12 * 520 / 660, .02));
    final [topLeft, topRight, bottomRight, bottomLeft] = photoRangeCorners(
      selected,
      tilt.slope,
    );
    expect(topLeft.dy, selected.top);
    expect(bottomRight.dy, selected.bottom);
    expect(
      topRight.dy - topLeft.dy,
      closeTo(bottomRight.dy - bottomLeft.dy, .0001),
    );

    final leveled = straightenOcrPhoto((bytes, tilt.angle));
    expect(leveled.projection, isNotNull);
    expect(leveled.bytes, isNot(equals(bytes)));
    expect(image.decodePng(bytes)!.width, photo.width);
  });

  test(
    'The saved excerpt angle ignores straight borders outside the print',
    () async {
      final photo = image.Image(width: 588, height: 785);
      image.fill(photo, color: image.ColorRgb8(210, 199, 174));
      final ink = image.ColorRgb8(40, 34, 28);
      // Broad horizontal borders distract from the faint slanted print.
      for (final y in [116, 123, 130, 137, 365, 372, 379, 386]) {
        image.drawLine(
          photo,
          x1: 40,
          y1: y,
          x2: 550,
          y2: y,
          color: ink,
          thickness: 4,
        );
      }
      for (var y = 173; y <= 304; y += 30) {
        for (var x = 118; x <= 474; x += 13) {
          final rise = ((x - 118) * .08).round();
          image.fillRect(
            photo,
            x1: x,
            y1: y + rise,
            x2: x + 7,
            y2: y + rise + 11 + x % 4,
            color: ink,
          );
        }
      }
      final tilt = await measurePhotoTilt(
        image.encodePng(photo),
        region: const Rect.fromLTRB(.17, .18, .85, .46),
      );
      expect(tilt.angle, closeTo(-4.5, 1));
      expect(tilt.slope, greaterThan(.04));
    },
  );

  test('Clean, level paper keeps the same OCR input', () {
    final page = image.Image(width: 360, height: 240);
    image.fill(page, color: image.ColorRgb8(245, 245, 245));
    for (var y = 55; y <= 185; y += 26) {
      image.drawLine(
        page,
        x1: 55,
        y1: y,
        x2: 305,
        y2: y,
        color: image.ColorRgb8(30, 30, 30),
        thickness: 3,
      );
    }
    final bytes = image.encodePng(page);
    final adjusted = adjustOcrPhoto(bytes);
    expect(adjusted.bytes, same(bytes));
    expect(adjusted.projection, isNull);
  });

  test('Diagonal print is leveled and its positions map to the photo', () {
    const width = 360, height = 240;
    final page = image.Image(width: width, height: height);
    for (final pixel in page) {
      final light = 114 + 135 * pixel.x / width;
      pixel.setRgb(light, light, light);
    }
    final dark = image.ColorRgb8(24, 24, 24);
    for (var y = 55; y <= 165; y += 22) {
      image.drawLine(
        page,
        x1: 50,
        y1: y,
        x2: 310,
        y2: y + 23,
        color: dark,
        thickness: 3,
      );
    }
    final adjusted = adjustOcrPhoto(image.encodePng(page));
    final corrected = image.decodePng(adjusted.bytes)!;
    final projection = adjusted.projection!.projection;
    expect(corrected.width, greaterThan(width));
    final atLeft = projection(.25, .5);
    final atRight = projection(.75, .5);
    expect(
      (atRight.dy - atLeft.dy) * height / ((atRight.dx - atLeft.dx) * width),
      closeTo(23 / 260, .02),
    );
    final middle = projection(.5, .5);
    expect(middle.dx, closeTo(.5, .005));
    expect(middle.dy, closeTo(.5, .005));

    // The paper background brightens without erasing the ink in that area.
    final levels = Uint8List(3);
    for (final (i, x, y) in [(0, .2, .18), (1, .8, .18), (2, .5, .5)]) {
      levels[i] = corrected
          .getPixel(
            (x * corrected.width).round(),
            (y * corrected.height).round(),
          )
          .luminance
          .round();
    }
    expect(levels[0], greaterThan(225));
    expect(levels[1], greaterThan(225));
    expect(corrected.any((pixel) => pixel.luminance < 60), isTrue);
  });
}
