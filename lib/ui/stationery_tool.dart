import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/model.dart' show WritingPenPreset;
import 'paper_palette.dart';
import 'pen_specimen.dart';
import 'paper_tool.dart';

/// Static stationery specimens. Interaction and names belong to the buttons.
class StationeryTool extends StatelessWidget {
  const StationeryTool({
    super.key,
    required this.tool,
    required this.color,
    this.penPreset = WritingPenPreset.fountain,
    this.size = const Size(74, 76),
    this.horizontal = false,
  });

  final PaperTool tool;
  final Color color;
  final WritingPenPreset penPreset;
  final Size size;
  final bool horizontal;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: size,
      painter: _StationeryPainter(tool, color, penPreset, horizontal),
    ),
  );
}

class _StationeryPainter extends CustomPainter {
  const _StationeryPainter(
    this.tool,
    this.color,
    this.penPreset,
    this.horizontal,
  );
  final PaperTool tool;
  final Color color;
  final WritingPenPreset penPreset;
  final bool horizontal;

  void _body(Canvas canvas, Rect rect, Color tint, double radius) {
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawRRect(
      shape.shift(const Offset(0, 3)),
      Paint()
        ..color = brandInk.withValues(alpha: .14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(tint, Colors.white, .18)!,
            tint,
            Color.lerp(tint, Colors.black, .28)!,
          ],
          stops: const [0, .35, 1],
        ).createShader(rect),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .6
        ..color = brandInk.withValues(alpha: .3),
    );
  }

  void _ballPen(Canvas canvas, Color barrel, Paint edge) {
    final hexagonal = penPreset == WritingPenPreset.hexagonal;
    final gel = penPreset == WritingPenPreset.gel;
    final light = penPreset == WritingPenPreset.light;
    final grip = hexagonal ? barrel : Color.lerp(barrel, ink, .48)!;
    _body(
      canvas,
      const Rect.fromLTWH(35, 13, 100, 16),
      barrel,
      hexagonal ? 2 : 7,
    );
    _body(canvas, const Rect.fromLTWH(25, 15, 25, 12), grip, hexagonal ? 2 : 5);
    _body(
      canvas,
      const Rect.fromLTWH(132, 16, 10, 10),
      light ? const Color(0xffd4c8b8) : grip,
      3,
    );
    final cone = Path()
      ..moveTo(9, 21)
      ..lineTo(26, 15.5)
      ..lineTo(26, 26.5)
      ..close();
    canvas.drawPath(cone, Paint()..color = const Color(0xffbdb5a7));
    canvas.drawPath(cone, edge);
    canvas.drawCircle(const Offset(8.5, 21), 1.4, Paint()..color = color);
    canvas.drawLine(
      const Offset(37, 19),
      const Offset(132, 19),
      Paint()
        ..strokeWidth = hexagonal ? 1.4 : .8
        ..color = Colors.white.withValues(alpha: .30),
    );
    if (gel) {
      _body(
        canvas,
        const Rect.fromLTWH(55, 16, 36, 9),
        Color.lerp(barrel, paper, .45)!,
        3,
      );
    }
    if (!hexagonal) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(101, 10, 28, 3),
          const Radius.circular(1.5),
        ),
        Paint()..color = Color.lerp(barrel, paper, .4)!,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final eraser = tool == PaperTool.eraser;
    final scale = math.min(size.width / 74, size.height / 76);
    canvas.translate(size.width / 2, size.height / 2);
    if (horizontal) {
      canvas.scale(math.min(size.width / 150, size.height / 42));
    } else {
      canvas.rotate((eraser ? 78 : 71) * math.pi / 180);
      canvas.scale(scale * (eraser ? .68 : .54));
    }
    canvas.translate(-70, -21);
    final brass = Paint()..color = const Color(0xffb39a69);
    final edge = Paint()
      ..color = const Color(0xff685135)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .65;
    switch (tool) {
      case PaperTool.writing:
        final barrel = PenSpecimen.of(penPreset).barrel;
        if (penPreset == WritingPenPreset.pencil) {
          _body(canvas, const Rect.fromLTWH(28, 14, 112, 14), barrel, 1.5);
          final point = Path()
            ..moveTo(5, 21)
            ..lineTo(28, 14)
            ..lineTo(28, 28)
            ..close();
          canvas.drawPath(point, Paint()..color = const Color(0xffd8bc8f));
          canvas.drawPath(point, edge);
          canvas.drawLine(
            const Offset(5, 21),
            const Offset(12, 21),
            Paint()
              ..color = ink
              ..strokeWidth = 2,
          );
          break;
        }
        if (penPreset != WritingPenPreset.fountain) {
          _ballPen(canvas, barrel, edge);
          break;
        }
        _body(canvas, const Rect.fromLTWH(37, 13, 99, 16), barrel, 5);
        _body(canvas, const Rect.fromLTWH(23, 15, 16, 12), ink, 2);
        canvas.drawRect(const Rect.fromLTWH(37, 13, 2, 16), brass);
        canvas.drawRect(const Rect.fromLTWH(104, 13, 1.8, 16), brass);
        canvas.drawRect(const Rect.fromLTWH(108, 13, .7, 16), brass);
        final nib = Path()
          ..moveTo(3, 21)
          ..lineTo(16, 15)
          ..lineTo(24, 17)
          ..lineTo(24, 25)
          ..lineTo(16, 27)
          ..close();
        canvas.drawPath(nib, brass);
        canvas.drawPath(nib, edge);
        canvas.drawLine(const Offset(3, 21), const Offset(19, 21), edge);
        canvas.drawCircle(const Offset(19, 21), 1, Paint()..color = ink);
      case PaperTool.highlighter:
        final plastic = Color.lerp(color, paper, .58)!;
        _body(canvas, const Rect.fromLTWH(40, 9, 95, 24), plastic, 4);
        _body(canvas, const Rect.fromLTWH(21, 13, 24, 16), plastic, 3);
        _body(canvas, const Rect.fromLTWH(128, 11, 7, 20), plastic, 2);
        final tip = Path()
          ..moveTo(5, 18)
          ..lineTo(20, 15)
          ..lineTo(21, 26)
          ..lineTo(8, 26)
          ..close();
        canvas.drawPath(tip, Paint()..color = color);
        canvas.drawPath(tip, edge);
        canvas.drawLine(
          const Offset(45, 13),
          const Offset(45, 29),
          Paint()
            ..color = brandInk.withValues(alpha: .2)
            ..strokeWidth = .6,
        );
      case PaperTool.eraser:
        _body(
          canvas,
          const Rect.fromLTWH(37, 9, 66, 25),
          const Color(0xffcfae99),
          4,
        );
        _body(canvas, const Rect.fromLTWH(58, 9, 32, 25), paper, 1);
        canvas.drawLine(const Offset(61, 10), const Offset(61, 33), edge);
        canvas.drawLine(const Offset(87, 10), const Offset(87, 33), edge);
        final sleeveInk = Paint()
          ..color = brandInk.withValues(alpha: .38)
          ..strokeWidth = .7;
        canvas.drawLine(const Offset(67, 19), const Offset(82, 19), sleeveInk);
        canvas.drawLine(const Offset(67, 23), const Offset(78, 23), sleeveInk);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StationeryPainter old) =>
      tool != old.tool ||
      color != old.color ||
      penPreset != old.penPreset ||
      horizontal != old.horizontal;
}
