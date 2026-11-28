import 'dart:ui' show PathMetric, Tangent;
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

  void paint(Canvas canvas, Rect rect, Rect viewport, double progress) {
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
    Tangent? tip;
    for (final path in _lengths) {
      final length = remaining.clamp(0.0, path.length);
      tip = path.getTangentForOffset(length);
      final revealed = path.extractPath(0, length).computeMetrics();
      if (revealed.isNotEmpty) {
        final metric = revealed.single;
        for (var position = 0.0; position < metric.length; position += 30) {
          final center = metric.getTangentForOffset(position)!.position;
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
          Rect.fromCircle(
            center: baseline + tip.position * scale,
            radius: 68 * scale,
          ),
        );
      }
      remaining -= path.length + 30;
      if (remaining <= 0) break;
    }

    canvas.save();
    canvas.clipRect(viewport);
    canvas.save();
    canvas.clipPath(clip);
    _glyph.paint(canvas, origin);
    canvas.restore();
    if (tip != null) {
      _paintNib(
        canvas,
        baseline + tip.position * scale,
        scale * 1000,
        progress,
      );
    }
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
