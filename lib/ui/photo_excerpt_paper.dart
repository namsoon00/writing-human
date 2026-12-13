import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;

/// Selects a passage directly on the paper without focusing a text input.
class PhotoExcerptPaper extends StatefulWidget {
  const PhotoExcerptPaper({
    super.key,
    required this.text,
    required this.style,
    required this.ink,
    required this.range,
    required this.onSelected,
  });

  final String text;
  final TextStyle style;
  final Color ink;
  final TextRange? range;
  final ValueChanged<TextRange>? onSelected;

  @override
  State<PhotoExcerptPaper> createState() => _PhotoExcerptPaperState();
}

class _PhotoExcerptPaperState extends State<PhotoExcerptPaper> {
  static const _hold = Duration(milliseconds: 300);
  static final _paragraphBreak = RegExp(r'\n[^\S\n]*\n(?:[^\S\n]*\n)*');
  final _textKey = GlobalKey();
  late final _highlight = ValueNotifier<TextRange?>(widget.range);
  late List<TextRange> _paragraphs = _paragraphRanges();
  late List<int> _boundaries = _graphemeOffsets();
  TextRange? _anchor;
  Offset? _dragPoint;
  EdgeDraggingAutoScroller? _autoScroll;

  RenderParagraph? _paragraph() {
    final object = _textKey.currentContext?.findRenderObject();
    return object is RenderParagraph && object.hasSize ? object : null;
  }

  List<TextRange> _paragraphRanges() {
    final text = widget.text;
    final ranges = <TextRange>[];
    var start = 0;
    for (final gap in _paragraphBreak.allMatches(text)) {
      if (gap.start > start) {
        ranges.add(TextRange(start: start, end: gap.start));
      }
      start = gap.end;
    }
    if (start < text.length) {
      ranges.add(TextRange(start: start, end: text.length));
    }
    return ranges;
  }

  List<int> _graphemeOffsets() {
    var offset = 0;
    return [
      0,
      for (final character in widget.text.characters)
        offset += character.length,
    ];
  }

  @override
  void didUpdateWidget(PhotoExcerptPaper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _endDrag();
      _paragraphs = _paragraphRanges();
      _boundaries = _graphemeOffsets();
    }
    if (widget.onSelected == null) _endDrag();
    if (_anchor == null) _highlight.value = widget.range;
  }

  @override
  void dispose() {
    _endDrag();
    _highlight.dispose();
    super.dispose();
  }

  void _selectParagraph(Offset point) {
    final text = _paragraph();
    if (text == null || _paragraphs.isEmpty) return;
    final offset = text.getPositionForOffset(text.globalToLocal(point)).offset;
    final range = _paragraphs.firstWhere(
      (range) => offset <= range.end,
      orElse: () => _paragraphs.last,
    );
    widget.onSelected?.call(range);
  }

  // Find the first grapheme boundary at or after Flutter's UTF-16 offset.
  int _boundaryIndex(int offset) {
    var low = 0;
    var high = _boundaries.length - 1;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (_boundaries[mid] < offset) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  TextRange? _characterAt(Offset point) {
    final text = _paragraph();
    if (text == null || _boundaries.length < 2) return null;
    final local = text.globalToLocal(point);
    final caret = text.getPositionForOffset(local);
    final index = _boundaryIndex(caret.offset);
    // The closest caret can be on either side of the touched character.
    for (final candidate in [index, index - 1]) {
      if (candidate < 0 || candidate >= _boundaries.length - 1) continue;
      final start = _boundaries[candidate], end = _boundaries[candidate + 1];
      final boxes = text.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: end),
      );
      if (boxes.any((box) => box.toRect().contains(local))) {
        return TextRange(start: start, end: end);
      }
    }
    final fallback = (index - (caret.affinity == TextAffinity.upstream ? 1 : 0))
        .clamp(0, _boundaries.length - 2);
    return TextRange(
      start: _boundaries[fallback],
      end: _boundaries[fallback + 1],
    );
  }

  void _beginDrag(LongPressStartDetails details) {
    final point = details.globalPosition;
    final anchor = _characterAt(point);
    if (anchor == null) return;
    _anchor = anchor;
    _dragPoint = point;
    _highlight.value = anchor;
    final scrollable = Scrollable.maybeOf(context);
    if (scrollable != null) {
      _autoScroll = EdgeDraggingAutoScroller(
        scrollable,
        velocityScalar: 10,
        onScrollViewScrolled: _updateDrag,
      );
    }
  }

  RenderBox? get _viewport {
    final object = _autoScroll?.scrollable.context.findRenderObject();
    return object is RenderBox && object.hasSize ? object : null;
  }

  void _updateHighlight() {
    final anchor = _anchor, point = _dragPoint;
    if (!mounted || anchor == null || point == null) return;
    final viewport = _viewport;
    var hit = point;
    if (viewport != null) {
      final local = viewport.globalToLocal(point);
      hit = viewport.localToGlobal(
        Offset(
          local.dx,
          local.dy.clamp(0.0, math.max(0.0, viewport.size.height - 1)),
        ),
      );
    }
    final end = _characterAt(hit);
    if (end == null) return;
    _highlight.value = TextRange(
      start: math.min(anchor.start, end.start),
      end: math.max(anchor.end, end.end),
    );
  }

  void _moveDrag(LongPressMoveUpdateDetails details) {
    if (_anchor == null) return;
    _dragPoint = details.globalPosition;
    _updateDrag();
  }

  void _updateDrag() {
    _updateHighlight();
    final point = _dragPoint;
    final viewport = _viewport;
    if (point != null && viewport != null) {
      // The finger stays in the same place as content scrolls under it.
      // Refresh the target in the scroll view's new coordinates.
      _autoScroll?.startAutoScrollIfNecessary(
        Rect.fromCenter(
          center: point,
          width: 1,
          height: math.min(72, viewport.size.height / 2),
        ),
      );
    }
  }

  void _finishDrag(LongPressEndDetails details) {
    if (_anchor == null) return;
    // Keep the exact first character when the finger stays in place.
    if (_dragPoint != details.globalPosition ||
        _autoScroll?.scrolling == true) {
      _dragPoint = details.globalPosition;
      _updateHighlight();
    }
    final selection = _highlight.value!;
    _endDrag(stopMotion: true);
    widget.onSelected?.call(selection);
  }

  void _endDrag({bool stopMotion = false}) {
    final scroller = _autoScroll;
    final wasScrolling = scroller?.scrolling ?? false;
    _anchor = null;
    _dragPoint = null;
    _autoScroll = null;
    scroller?.stopAutoScroll();
    if (stopMotion && wasScrolling && scroller!.scrollable.mounted) {
      final position = scroller.scrollable.position;
      position.jumpTo(position.pixels);
    }
  }

  void _cancelDrag() {
    if (_anchor == null) return;
    _endDrag(stopMotion: true);
    _highlight.value = widget.range;
  }

  void _stepBoundary({required bool start, required int step}) {
    final range = widget.range;
    if (range == null) return;
    final current = _boundaryIndex(start ? range.start : range.end);
    final index = current + step;
    if (index < 0 || index >= _boundaries.length) return;
    final offset = _boundaries[index];
    final adjusted = start
        ? TextRange(start: offset, end: range.end)
        : TextRange(start: range.start, end: offset);
    if (adjusted.start < adjusted.end) widget.onSelected?.call(adjusted);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      gestures: {
        if (widget.onSelected != null) ...{
          TapGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                TapGestureRecognizer.new,
                (recognizer) =>
                    recognizer.onTapUp = (details) =>
                        _selectParagraph(details.globalPosition),
              ),
          LongPressGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                () => LongPressGestureRecognizer(duration: _hold),
                (recognizer) => recognizer
                  ..onLongPressStart = _beginDrag
                  ..onLongPressMoveUpdate = _moveDrag
                  ..onLongPressEnd = _finishDrag
                  ..onLongPressCancel = _cancelDrag,
              ),
        },
      },
      child: Semantics(
        identifier: 'photo-excerpt-paper',
        container: true,
        customSemanticsActions: widget.onSelected == null
            ? null
            : {
                for (final (index, paragraph) in _paragraphs.indexed)
                  CustomSemanticsAction(label: '${index + 1}번째 문단 선택'): () =>
                      widget.onSelected?.call(paragraph),
                if (widget.range != null) ...{
                  const CustomSemanticsAction(label: '시작을 한 글자 앞으로'): () =>
                      _stepBoundary(start: true, step: -1),
                  const CustomSemanticsAction(label: '시작을 한 글자 뒤로'): () =>
                      _stepBoundary(start: true, step: 1),
                  const CustomSemanticsAction(label: '끝을 한 글자 앞으로'): () =>
                      _stepBoundary(start: false, step: -1),
                  const CustomSemanticsAction(label: '끝을 한 글자 뒤로'): () =>
                      _stepBoundary(start: false, step: 1),
                },
              },
        child: CustomPaint(
          painter: _PhotoExcerptHighlight(_highlight, _paragraph, widget.ink),
          child: KeyedSubtree(
            key: _textKey,
            child: Text(
              widget.text,
              key: const ValueKey('photo-original-paper'),
              style: widget.style,
            ),
          ),
        ),
      ),
    ),
  );
}

class _PhotoExcerptHighlight extends CustomPainter {
  _PhotoExcerptHighlight(this.range, this.paragraph, this.ink)
    : super(repaint: range);

  final ValueListenable<TextRange?> range;
  final RenderParagraph? Function() paragraph;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final selected = range.value;
    final text = paragraph();
    if (selected == null || text == null) return;
    final fill = Paint()..color = ink.withValues(alpha: .16);
    for (final box in text.getBoxesForSelection(
      TextSelection(baseOffset: selected.start, extentOffset: selected.end),
    )) {
      canvas.drawRect(box.toRect(), fill);
    }
  }

  @override
  bool shouldRepaint(_PhotoExcerptHighlight oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.range != range;
}
