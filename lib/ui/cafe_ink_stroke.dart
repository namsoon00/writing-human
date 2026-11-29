import 'dart:math' as math;
import 'dart:ui' as ui show BlurStyle, Gradient, Image, MaskFilter;
import 'dart:ui' show PathMetric;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../cafe/cafe_space.dart';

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
    ui.Image? deskPen,
    CafeDeskPen? penKind,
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
      if (deskPen != null) {
        paintDeskPen(canvas, deskPen, contact, viewport: viewport, lift: lift);
      } else if (penKind == CafeDeskPen.pencil ||
          penKind == CafeDeskPen.ballpoint) {
        paintAlternatePen(
          canvas,
          penKind!,
          contact,
          viewport: viewport,
          lift: lift,
        );
      } else {
        canvas.clipRect(viewport);
        _paintNib(canvas, contact, scale * 1000, progress);
      }
    }
    canvas.restore();
  }

  static void paintAlternatePen(
    Canvas canvas,
    CafeDeskPen kind,
    Offset contact, {
    required Rect viewport,
    double lift = 0,
  }) {
    final pencil = kind == CafeDeskPen.pencil;
    canvas.save();
    canvas.clipRect(viewport.inflate(8));
    canvas.translate(contact.dx, contact.dy - lift * 3);
    canvas.rotate(.70);
    final fill = Paint();
    final shaft = RRect.fromRectAndRadius(
      const Rect.fromLTRB(9, -3, 32, 3),
      const Radius.circular(1.8),
    );
    canvas.drawRRect(
      shaft,
      fill..color = pencil ? const Color(0xff6e8267) : const Color(0xff514e55),
    );
    final point = Path()
      ..moveTo(0, 0)
      ..lineTo(10, -3)
      ..lineTo(10, 3)
      ..close();
    canvas.drawPath(
      point,
      fill..color = pencil ? const Color(0xffcdaa7e) : const Color(0xffb4afaa),
    );
    canvas.drawCircle(
      Offset.zero,
      pencil ? 1 : 1.15,
      fill..color = const Color(0xff393530),
    );
    canvas.restore();
  }

  static void paintDeskPen(
    Canvas canvas,
    ui.Image deskPen,
    Offset contact, {
    required Rect viewport,
    double lift = 0,
  }) {
    // The source image is the same fountain pen as the desk prop. Paint only
    // the nib and its shoulder, with the gold point anchored to the paper.
    const source = Rect.fromLTRB(134, 350, 320, 490);
    const nib = Offset(141, 484);
    final scale = (viewport.width / 940).clamp(.27, .44);
    final target = Rect.fromLTRB(
      (source.left - nib.dx) * scale,
      (source.top - nib.dy) * scale,
      (source.right - nib.dx) * scale,
      (source.bottom - nib.dy) * scale,
    );
    canvas.save();
    canvas.clipRect(viewport.inflate(12));
    canvas.translate(contact.dx, contact.dy - 3 * lift);
    canvas.rotate(math.pi / 2 - lift * .07);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(68 * scale, -38 * scale),
        width: 104 * scale,
        height: 18 * scale,
      ),
      Paint()
        ..color = const Color(0x2d503622)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 2),
    );
    canvas.saveLayer(target, Paint());
    canvas.drawImageRect(
      deskPen,
      source,
      target,
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.drawRect(
      target,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(174 * scale, -123 * scale),
          const [Colors.white, Colors.white, Colors.transparent],
          const [0, .56, 1],
        ),
    );
    canvas.restore();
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
