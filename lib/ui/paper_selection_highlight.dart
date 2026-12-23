import 'package:flutter/material.dart';

import 'editable_geometry.dart';

/// Paint the active selection in the editable's viewport coordinates. Flutter
/// owns the selection and handles; only the translucent wash is customized.
class PaperSelectionHighlight extends StatelessWidget {
  const PaperSelectionHighlight({
    super.key,
    required this.controller,
    required this.scroll,
    required this.focus,
    required this.fieldKey,
  });

  final TextEditingController controller;
  final ScrollController scroll;
  final FocusNode focus;
  final GlobalKey fieldKey;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          key: const ValueKey('writing-selection-highlight'),
          painter: _SelectionPainter(this, context),
        ),
      ),
    ),
  );
}

class _SelectionPainter extends CustomPainter {
  _SelectionPainter(this.highlight, this.context)
    : super(
        repaint: Listenable.merge([
          highlight.controller,
          highlight.scroll,
          highlight.focus,
        ]),
      );

  final PaperSelectionHighlight highlight;
  final BuildContext context;

  @override
  void paint(Canvas canvas, Size size) {
    final selection = highlight.controller.selection;
    if (!highlight.focus.hasFocus ||
        !selection.isValid ||
        selection.isCollapsed ||
        selection.end > highlight.controller.text.length) {
      return;
    }
    final editable = findEditable(
      highlight.fieldKey.currentContext?.findRenderObject(),
    );
    final surface = context.findRenderObject();
    if (editable == null ||
        !editable.attached ||
        !editable.hasSize ||
        surface is! RenderBox) {
      return;
    }

    // getBoxesForSelection already includes the scroll offset. Clip to the
    // visible editable, including during negative iOS bounce/guide offsets.
    final transform = editable.getTransformTo(surface);
    final viewport = MatrixUtils.transformRect(
      transform,
      Offset.zero & editable.size,
    ).intersect(Offset.zero & size);
    if (viewport.isEmpty) return;
    final paint = Paint()
      ..color = const Color(0xffaa833c).withValues(alpha: .25);
    for (final box in editable.getBoxesForSelection(selection)) {
      final rect = MatrixUtils.transformRect(
        transform,
        box.toRect(),
      ).intersect(viewport);
      if (!rect.isEmpty) canvas.drawRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(_SelectionPainter oldDelegate) => true;
}
