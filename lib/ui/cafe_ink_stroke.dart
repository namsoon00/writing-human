import 'dart:math' as math;
import 'dart:ui' as ui show BlurStyle, Image, MaskFilter;
import 'dart:ui' show PathMetric;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Centerlines authored for the bundled Writing Human typeface. Coordinates
/// are in font units from the glyph's baseline.
class CafeInkStroke {
  CafeInkStroke(String glyph, List<List<Offset>> paths, this.style, this.scaler)
    : _glyph = TextPainter(
        text: TextSpan(text: glyph, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(),
      _lengths = [
        for (final path in paths)
          (Path()..addPolygon(path, false)).computeMetrics().single,
      ];

  static Future<Map<String, List<List<Offset>>>>? _cached;
  static Future<Map<String, List<List<Offset>>>> load() =>
      _cached ??= _readPaths();

  static Future<Map<String, List<List<Offset>>>> _readPaths() async {
    final data =
        jsonDecode(
              await rootBundle.loadString('assets/fonts/cafe-ink-paths.json'),
            )
            as Map<String, dynamic>;
    return data.map(
      (glyph, strokes) => MapEntry(glyph, [
        for (final stroke in strokes as List<dynamic>)
          [
            for (var i = 0; i < (stroke as List<dynamic>).length; i += 2)
              Offset(
                (stroke[i] as num).toDouble(),
                (stroke[i + 1] as num).toDouble(),
              ),
          ],
      ]),
    );
  }

  final TextStyle style;
  final TextScaler scaler;
  final TextPainter _glyph;
  final List<PathMetric> _lengths;

  void dispose() => _glyph.dispose();

  void paint(
    Canvas canvas,
    Rect rect,
    Rect viewport,
    double progress, {
    ui.Image? hand,
  }) {
    final boxes = _glyph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: _glyph.plainText.length),
    );
    if (boxes.length != 1) return;
    final origin = rect.topLeft - boxes.single.toRect().topLeft;
    final baseline =
        origin +
        Offset(
          0,
          _glyph.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        );
    final scale = scaler.scale(style.fontSize!) / 1000;

    final total = _lengths.fold(0.0, (sum, path) => sum + path.length + 30);
    var remaining = total * progress;
    final clip = Path();
    Offset? tip;
    var lift = 0.0;
    for (var i = 0; i < _lengths.length; i++) {
      final path = _lengths[i];
      final length = remaining.clamp(0.0, path.length);
      tip = path.getTangentForOffset(length)?.position;
      for (var position = 0.0; position < length; position += 30) {
        final center = path.getTangentForOffset(position)?.position;
        if (center != null) {
          clip.addOval(
            Rect.fromCircle(
              center: baseline + center * scale,
              radius: 68 * scale,
            ),
          );
        }
      }
      if (tip != null) {
        clip.addOval(
          Rect.fromCircle(center: baseline + tip * scale, radius: 68 * scale),
        );
      }
      final gap = (remaining - path.length) / 30;
      if (gap <= 1) {
        if (gap > 0 && tip != null && i + 1 < _lengths.length) {
          final next = _lengths[i + 1].getTangentForOffset(0)?.position;
          if (next != null) {
            tip = Offset.lerp(tip, next, gap);
            lift = math.sin(gap * math.pi);
          }
        }
        break;
      }
      remaining -= path.length + 30;
    }

    canvas.save();
    canvas.save();
    canvas.clipRect(viewport);
    canvas.clipPath(clip);
    _glyph.paint(canvas, origin);
    canvas.restore();
    if (tip != null) {
      final contact = baseline + tip * scale;
      if (hand == null) {
        canvas.clipRect(viewport);
        _paintNib(canvas, contact, scale * 1000, progress);
      } else {
        paintDeskPen(
          canvas,
          hand,
          contact,
          progress,
          viewport: viewport,
          lift: lift,
        );
      }
    }
    canvas.restore();
  }

  static void paintDeskPen(
    Canvas canvas,
    ui.Image hand,
    Offset contact,
    double progress, {
    required Rect viewport,
    double lift = 0,
  }) {
    final alpha = ((1 - progress) * 7).clamp(0.0, 1.0);
    final width = (viewport.width + 76).clamp(310.0, 800.0);
    final height = width * hand.height / hand.width;
    final nib = Offset(width * .0345, height * .388);
    final grip = contact - Offset(0, 3 * lift);
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(
        viewport.left,
        viewport.top - 24,
        viewport.right + 50,
        viewport.bottom,
      ),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: contact + Offset(width * .18, height * .46),
        width: width * .29,
        height: height * .30,
      ),
      Paint()
        ..color = const Color(0xff503622).withValues(alpha: .20 * alpha)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5),
    );
    canvas.translate(grip.dx, grip.dy);
    canvas.rotate(.09 - lift * .08);
    canvas.drawImageRect(
      hand,
      Rect.fromLTWH(0, 0, hand.width.toDouble(), hand.height.toDouble()),
      Rect.fromLTWH(-nib.dx, -nib.dy, width, height),
      Paint()
        ..color = Colors.white.withValues(alpha: alpha)
        ..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  void _paintNib(Canvas canvas, Offset contact, double em, double progress) {
    final alpha = ((1 - progress) * 8).clamp(0.0, 1.0);
    canvas.save();
    canvas.translate(contact.dx, contact.dy);
    canvas.rotate(-.84);
    final size = em * .8;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTRB(size * .31, -size * .105, size * 1.39, size * .105),
      Radius.circular(size * .1),
    );
    canvas.drawRRect(
      body,
      Paint()..color = const Color(0xff2c2522).withValues(alpha: alpha),
    );
    final nib = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(size * .19, -size * .09, size * .35, -size * .085)
      ..lineTo(size * .35, size * .085)
      ..quadraticBezierTo(size * .17, size * .075, 0, 0)
      ..close();
    canvas.drawPath(
      nib,
      Paint()..color = const Color(0xffb7aca0).withValues(alpha: alpha),
    );
    canvas.drawLine(
      Offset.zero,
      Offset(size * .22, 0),
      Paint()
        ..color = const Color(0xff554942).withValues(alpha: alpha)
        ..strokeWidth = .6,
    );
    canvas.restore();
  }
}
