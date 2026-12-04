import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../data/model.dart' show PencilMark;
import 'paper_palette.dart';

TextRange? passageCharacterAt(
  RenderParagraph paragraph,
  String text,
  Offset globalPoint,
) {
  final local = paragraph.globalToLocal(globalPoint);
  final boundary = CharacterBoundary(text);
  // Let a finger follow the underside of a line or start just outside it.
  TextRange? closest;
  var bestDistance = double.infinity;
  final examined = <TextRange>{};
  for (final y in [local.dy, local.dy - 6, local.dy - 12]) {
    final offset = paragraph.getPositionForOffset(Offset(local.dx, y)).offset;
    for (final index in [offset, offset - 1, offset + 1]) {
      if (index < 0 || index >= text.length) continue;
      final range = boundary.getTextBoundaryAt(index);
      if (!examined.add(range) ||
          text.substring(range.start, range.end).trim().isEmpty) {
        continue;
      }
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: range.start, extentOffset: range.end),
      );
      for (final box in boxes) {
        final rect = box.toRect();
        if (rect.width <= 0) continue;
        final dx = math.max(
          0.0,
          math.max(rect.left - local.dx, local.dx - rect.right),
        );
        final dy = math.max(0.0, local.dy - rect.bottom);
        if (dx > 8 || dy > 12 || local.dy < rect.top - 2) continue;
        final distance = dx * dx + dy * dy;
        if (distance < bestDistance) {
          closest = range;
          bestDistance = distance;
        }
      }
    }
  }
  return closest;
}

class PaperPassageUnderline extends CustomPainter {
  PaperPassageUnderline({
    required this.paragraphKey,
    required this.selection,
    required this.savedMarks,
    required this.trace,
  }) : super(repaint: trace);

  final GlobalKey paragraphKey;
  final TextRange? selection;
  final List<PencilMark> savedMarks;
  final ValueNotifier<TextRange?> trace;

  @override
  void paint(Canvas canvas, Size size) {
    final range = trace.value ?? selection;
    if (range == null && savedMarks.isEmpty) return;
    final paragraph = paragraphKey.currentContext?.findRenderObject();
    if (paragraph is! RenderParagraph || !paragraph.hasSize) return;
    final marks = range == null
        ? savedMarks
        : PencilMark.normalize([
            ...savedMarks,
            PencilMark(range.start, range.end),
          ]);
    final pencil = Paint()
      ..color = brandInk.withValues(alpha: .62)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final grain = Paint()
      ..color = brandInk.withValues(alpha: .18)
      ..strokeWidth = .7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final mark in marks) {
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: mark.start, extentOffset: mark.end),
      );
      for (final box in boxes) {
        final width = box.right - box.left;
        if (width <= 0) continue;
        final y = box.bottom + 1.4;
        final bend = math.min(1.1, width / 24);
        final line = Path()
          ..moveTo(box.left, y + .3)
          ..quadraticBezierTo(box.left + width * .5, y - bend, box.right, y);
        canvas.drawPath(line, pencil);
        canvas.drawLine(
          Offset(box.left + width * .08, y + .85),
          Offset(box.right - width * .035, y + .3),
          grain,
        );
      }
    }
  }

  @override
  bool shouldRepaint(PaperPassageUnderline oldDelegate) =>
      oldDelegate.selection != selection ||
      oldDelegate.savedMarks != savedMarks ||
      oldDelegate.trace != trace ||
      oldDelegate.paragraphKey != paragraphKey;
}
