import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;

enum _PhotoEndpoint { start, end }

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
  static final _sentenceEnd = RegExp(
    r"""([.!?…。！？]+[”’"'」』）》〉)\]]*)(?:\s+|(?=[가-힣]|$))""",
  );
  final _textKey = GlobalKey();
  final _dragging = ValueNotifier(false);
  late final _highlight = ValueNotifier<TextRange?>(widget.range);
  late List<TextRange> _paragraphs = _paragraphRanges();
  late List<int> _boundaries = _graphemeOffsets();
  TextRange? _anchor;
  _PhotoEndpoint? _draggedEndpoint;
  Offset _handleOffset = Offset.zero;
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
    _dragging.dispose();
    super.dispose();
  }

  void _selectAt(Offset point) {
    final hit = _characterAt(point);
    if (hit == null || _paragraphs.isEmpty) return;
    final paragraph = _paragraphs.firstWhere(
      (range) => hit.start < range.end,
      orElse: () => _paragraphs.last,
    );
    final current = widget.range;
    if (current == null || !_containsRange(paragraph, current)) {
      widget.onSelected?.call(paragraph);
      return;
    }
    final sentences = _sentences(paragraph);
    var sentence = sentences.first;
    for (final candidate in sentences.skip(1)) {
      if (hit.start < candidate.start) break;
      sentence = candidate;
    }
    widget.onSelected?.call(current == sentence ? paragraph : sentence);
  }

  bool _containsRange(TextRange outer, TextRange inner) =>
      outer.start <= inner.start && outer.end >= inner.end;

  List<TextRange> _sentences(TextRange paragraph) {
    final content = paragraph.textInside(widget.text);
    final sentences = <TextRange>[];
    var start = paragraph.start;
    for (final match in _sentenceEnd.allMatches(content)) {
      final end = paragraph.start + match.start + match.group(1)!.length;
      sentences.add(TextRange(start: start, end: end));
      start = paragraph.start + match.end;
    }
    if (start < paragraph.end) {
      sentences.add(TextRange(start: start, end: paragraph.end));
    }
    return sentences;
  }

  List<TextRange> _sentencesForSelection(TextRange selection) {
    for (final paragraph in _paragraphs) {
      if (_containsRange(paragraph, selection)) return _sentences(paragraph);
    }
    return const [];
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

  static Offset _handleCenter(Rect character, _PhotoEndpoint endpoint) =>
      endpoint == _PhotoEndpoint.start
      ? Offset(character.left + 2, character.top - 3)
      : Offset(character.right - 2, character.bottom + 3);

  Rect? _endpointBox(TextRange range, _PhotoEndpoint endpoint) {
    final text = _paragraph();
    if (text == null) return null;
    final start = endpoint == _PhotoEndpoint.start;
    var index = _boundaryIndex(start ? range.start : range.end);
    if (!start) index--;
    final limit = _boundaryIndex(start ? range.end : range.start);
    // A newline has no glyph to attach to. Use the nearest selected glyph.
    while (start ? index < limit : index >= limit) {
      if (index < 0 || index + 1 >= _boundaries.length) return null;
      final boxes = text.getBoxesForSelection(
        TextSelection(
          baseOffset: _boundaries[index],
          extentOffset: _boundaries[index + 1],
        ),
      );
      for (final box in boxes) {
        final rect = box.toRect();
        if (rect.width > 0 && rect.height > 0) return rect;
      }
      index += start ? 1 : -1;
    }
    return null;
  }

  _PhotoEndpoint? _handleAt(Offset globalPosition) {
    final text = _paragraph();
    final range = widget.range;
    if (text == null || range == null || _dragging.value) return null;
    final point = text.globalToLocal(globalPosition);
    _PhotoEndpoint? hit;
    var distance = double.infinity;
    for (final endpoint in _PhotoEndpoint.values) {
      final box = _endpointBox(range, endpoint);
      if (box == null) continue;
      final center = _handleCenter(box, endpoint);
      if (!Rect.fromCenter(
        center: center,
        width: 44,
        height: 44,
      ).contains(point)) {
        continue;
      }
      final candidate = (center - point).distanceSquared;
      if (candidate < distance) {
        hit = endpoint;
        distance = candidate;
      }
    }
    return hit;
  }

  void _beginHandle(DragStartDetails details) {
    final point = details.globalPosition;
    final endpoint = _handleAt(point);
    final range = widget.range;
    final text = _paragraph();
    if (endpoint == null || range == null || text == null) return;
    final box = _endpointBox(range, endpoint);
    if (box == null) return;
    _draggedEndpoint = endpoint;
    _handleOffset = text.localToGlobal(box.center) - point;
    _startDrag(range, point);
  }

  void _beginDrag(LongPressStartDetails details) {
    final point = details.globalPosition;
    final anchor = _characterAt(point);
    if (anchor != null) _startDrag(anchor, point);
  }

  void _startDrag(TextRange anchor, Offset point) {
    _anchor = anchor;
    _dragPoint = point;
    _highlight.value = anchor;
    _dragging.value = true;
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
    var hit = point + _handleOffset;
    if (viewport != null) {
      final local = viewport.globalToLocal(hit);
      hit = viewport.localToGlobal(
        Offset(
          local.dx,
          local.dy.clamp(0.0, math.max(0.0, viewport.size.height - 1)),
        ),
      );
    }
    final character = _characterAt(hit);
    if (character == null) return;
    _highlight.value = switch (_draggedEndpoint) {
      _PhotoEndpoint.start => TextRange(
        start: math.min(
          character.start,
          _boundaries[_boundaryIndex(anchor.end) - 1],
        ),
        end: anchor.end,
      ),
      _PhotoEndpoint.end => TextRange(
        start: anchor.start,
        end: math.max(
          character.end,
          _boundaries[_boundaryIndex(anchor.start) + 1],
        ),
      ),
      null => TextRange(
        start: math.min(anchor.start, character.start),
        end: math.max(anchor.end, character.end),
      ),
    };
  }

  void _moveDrag(Offset point) {
    if (_anchor == null) return;
    _dragPoint = point;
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

  void _finishDrag(Offset point) {
    if (_anchor == null) return;
    // Keep the exact first character when the finger stays in place.
    if (_dragPoint != point || _autoScroll?.scrolling == true) {
      _dragPoint = point;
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
    _draggedEndpoint = null;
    _handleOffset = Offset.zero;
    _dragging.value = false;
    _autoScroll = null;
    scroller?.stopAutoScroll();
    if (stopMotion && wasScrolling && scroller!.scrollable.mounted) {
      final position = scroller.scrollable.position;
      position.jumpTo(position.pixels);
    }
  }

  void _cancelDrag({required bool fromHandle}) {
    if (_anchor == null || fromHandle != (_draggedEndpoint != null)) return;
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
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    gestures: {
      if (widget.onSelected != null) ...{
        _PhotoHandleDragRecognizer:
            GestureRecognizerFactoryWithHandlers<_PhotoHandleDragRecognizer>(
              _PhotoHandleDragRecognizer.new,
              (recognizer) {
                recognizer.acceptsPointer = (point) => _handleAt(point) != null;
                recognizer.dragStartBehavior = DragStartBehavior.down;
                recognizer.onStart = _beginHandle;
                recognizer.onUpdate = (details) =>
                    _moveDrag(details.globalPosition);
                recognizer.onEnd = (details) =>
                    _finishDrag(details.globalPosition);
                recognizer.onCancel = () => _cancelDrag(fromHandle: true);
                recognizer.onPointerCancelled = recognizer.onCancel;
              },
            ),
        TapGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
              TapGestureRecognizer.new,
              (recognizer) =>
                  recognizer.onTapUp = (details) =>
                      _selectAt(details.globalPosition),
            ),
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(duration: _hold),
              (recognizer) {
                recognizer.onLongPressStart = _beginDrag;
                recognizer.onLongPressMoveUpdate = (details) =>
                    _moveDrag(details.globalPosition);
                recognizer.onLongPressEnd = (details) =>
                    _finishDrag(details.globalPosition);
                recognizer.onLongPressCancel = () =>
                    _cancelDrag(fromHandle: false);
              },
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
              if (widget.range case final selection?) ...{
                for (final (index, sentence) in _sentencesForSelection(
                  selection,
                ).indexed)
                  CustomSemanticsAction(label: '${index + 1}번째 문장 선택'): () =>
                      widget.onSelected?.call(sentence),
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 24),
        child: CustomPaint(
          painter: _PhotoExcerptHighlight(_highlight, _paragraph, widget.ink),
          foregroundPainter: _PhotoExcerptHandles(
            _highlight,
            _dragging,
            _endpointBox,
            widget.ink,
            enabled: widget.onSelected != null,
          ),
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

class _PhotoHandleDragRecognizer extends PanGestureRecognizer {
  bool Function(Offset point)? acceptsPointer;
  VoidCallback? onPointerCancelled;

  @override
  void handleEvent(PointerEvent event) {
    // An accepted pan can report onEnd when the platform cancels its pointer.
    if (event is PointerCancelEvent) onPointerCancelled?.call();
    super.handleEvent(event);
  }

  @override
  bool isPointerAllowed(PointerEvent event) =>
      acceptsPointer?.call(event.position) == true &&
      super.isPointerAllowed(event);
}

class _PhotoExcerptHandles extends CustomPainter {
  _PhotoExcerptHandles(
    this.range,
    this.dragging,
    this.endpointBox,
    this.ink, {
    required this.enabled,
  }) : super(repaint: Listenable.merge([range, dragging]));

  final ValueListenable<TextRange?> range;
  final ValueListenable<bool> dragging;
  final Rect? Function(TextRange range, _PhotoEndpoint endpoint) endpointBox;
  final Color ink;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final selected = range.value;
    if (!enabled || dragging.value || selected == null) return;
    final mark = Paint()
      ..color = ink.withValues(alpha: .72)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (final endpoint in _PhotoEndpoint.values) {
      final box = endpointBox(selected, endpoint);
      if (box == null) continue;
      final isStart = endpoint == _PhotoEndpoint.start;
      final tip = _PhotoExcerptPaperState._handleCenter(box, endpoint);
      canvas.drawLine(tip, Offset(tip.dx, tip.dy + (isStart ? 10 : -10)), mark);
      canvas.drawCircle(tip, 3.6, mark);
    }
  }

  @override
  bool shouldRepaint(_PhotoExcerptHandles oldDelegate) =>
      oldDelegate.ink != ink ||
      oldDelegate.range != range ||
      oldDelegate.enabled != enabled;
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
