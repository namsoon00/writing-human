import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderEditable;
import 'package:flutter/semantics.dart' show SemanticsProperties;

import 'editable_geometry.dart';
import 'paper_palette.dart';

enum TranscriptionSealKind {
  first('첫\n필사', '첫 필사'),
  complete('필사\n완료', '원문을 다 썼어요'),
  reflection('내\n문장', '내 문장');

  const TranscriptionSealKind(this.engraving, this.label);
  final String engraving, label;
}

typedef TranscriptionSeal = ({
  TranscriptionSealKind kind,
  int end,
  bool besideReflection,
});

/// Paint the impressions in the writing column without adding editor lines.
class TranscriptionSealPainter extends CustomPainter {
  TranscriptionSealPainter({
    required this.seals,
    required this.textLength,
    required this.surfaceKey,
    required this.fieldKey,
    required this.scroll,
    this.overlapsGuide,
  }) : super(repaint: scroll);

  final List<TranscriptionSeal> seals;
  final int textLength;
  final GlobalKey surfaceKey, fieldKey;
  final ScrollController scroll;
  final bool Function(RenderEditable, Rect)? overlapsGuide;

  static const double width = 16;
  static const double height = 20;

  Iterable<({TranscriptionSealKind kind, Rect bounds})> _impressions(
    Size size,
  ) sync* {
    final surface = surfaceKey.currentContext?.findRenderObject();
    final editable = findEditable(fieldKey.currentContext?.findRenderObject());
    if (surface is! RenderBox || editable == null || !editable.hasSize) return;
    final paper = (Offset.zero & size).deflate(1);
    for (final seal in seals) {
      final end = seal.end.clamp(0, textLength);
      if (end == 0) continue;
      final line = editable.getLocalRectForCaret(
        TextPosition(offset: end, affinity: TextAffinity.upstream),
      );
      if (line.bottom <= 0 || line.top >= editable.size.height) continue;
      final inset = seal.besideReflection ? width + 4 : 0.0;
      final impression = Rect.fromLTWH(
        editable.size.width - width - 5 - inset,
        line.bottom + 4,
        width,
        height,
      );
      final origin = surface.globalToLocal(
        editable.localToGlobal(impression.topLeft),
      );
      final bounds = origin & impression.size;
      if (paper.contains(bounds.topLeft) &&
          paper.contains(bounds.bottomRight) &&
          overlapsGuide?.call(editable, impression.inflate(1)) != true) {
        yield (kind: seal.kind, bounds: bounds);
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final impression in _impressions(size)) {
      _paintSeal(canvas, impression.kind, impression.bounds);
    }
  }

  void _paintSeal(Canvas canvas, TranscriptionSealKind kind, Rect bounds) {
    final border = Paint()
      ..color = brandInk.withValues(alpha: .64)
      ..strokeWidth = .65
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final outline = Path()
      ..moveTo(.8, .7)
      ..lineTo(7.4, .6)
      ..moveTo(8.3, .58)
      ..lineTo(15.3, .9)
      ..lineTo(15.1, 9.8)
      ..lineTo(15.2, 19.1)
      ..lineTo(4.4, 19.35)
      ..moveTo(3.5, 19.35)
      ..lineTo(.7, 19.3)
      ..lineTo(.55, 11.9)
      ..moveTo(.57, 11)
      ..lineTo(.8, .7);
    final letters = TextPainter(
      text: TextSpan(
        text: kind.engraving,
        style: TextStyle(
          fontFamily: appFontFamily,
          color: brandInk.withValues(alpha: .82),
          fontSize: 7,
          fontWeight: FontWeight.w600,
          height: 1.02,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(bounds.center.dx, bounds.center.dy);
    canvas.rotate(-.024);
    canvas.translate(-width / 2, -height / 2);
    canvas.drawPath(outline, border);
    letters.paint(
      canvas,
      Offset((width - letters.width) / 2, (height - letters.height) / 2),
    );
    canvas.restore();
    letters.dispose();
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (size) => [
        for (final impression in _impressions(size))
          CustomPainterSemantics(
            rect: impression.bounds,
            properties: SemanticsProperties(
              label: impression.kind.label,
              textDirection: TextDirection.ltr,
            ),
          ),
      ];

  @override
  // Editing an earlier line or changing the writing font can move the last
  // line while the seal kind and text length stay the same.
  bool shouldRepaint(TranscriptionSealPainter oldDelegate) => true;
}
