import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;

/// Selects a passage on the paper without focusing a text input.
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
  static final _paragraphBreak = RegExp(r'\n[^\S\n]*\n(?:[^\S\n]*\n)*');
  final _textKey = GlobalKey();
  final _paperKey = GlobalKey();
  Offset? _dragPosition;
  late List<TextRange> _paragraphs = _paragraphRanges();
  late List<int> _boundaries = _graphemeOffsets();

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
      _paragraphs = _paragraphRanges();
      _boundaries = _graphemeOffsets();
      _dragPosition = null;
    }
  }

  void _selectParagraph(Offset point) {
    final text = _textKey.currentContext?.findRenderObject() as RenderBox?;
    if (text is! RenderParagraph || _paragraphs.isEmpty) return;
    final offset = text.getPositionForOffset(text.globalToLocal(point)).offset;
    final range = _paragraphs.firstWhere(
      (range) => offset <= range.end,
      orElse: () => _paragraphs.last,
    );
    widget.onSelected?.call(range);
  }

  void _moveEnd(DragUpdateDetails details, bool start) {
    final previous = _dragPosition;
    final range = widget.range;
    final text = _textKey.currentContext?.findRenderObject() as RenderBox?;
    if (previous == null || range == null || text is! RenderParagraph) return;
    final point = previous + details.delta;
    _dragPosition = point;
    final hit = text.getPositionForOffset(text.globalToLocal(point)).offset;
    _selectEnd(hit, start);
  }

  void _selectEnd(int hit, bool start) {
    final range = widget.range!;
    final offset = start
        ? _boundaries.lastWhere((offset) => offset <= hit && offset < range.end)
        : _boundaries.firstWhere(
            (offset) => offset >= hit && offset > range.start,
          );
    final updated = start
        ? TextRange(start: offset, end: range.end)
        : TextRange(start: range.start, end: offset);
    if (updated != range) widget.onSelected?.call(updated);
  }

  Widget _handle(Rect character, double width, {required bool start}) {
    const size = 44.0;
    const topPadding = 26.0;
    final anchor =
        (start ? character.topLeft : character.bottomRight) +
        const Offset(0, topPadding);
    final top = (anchor.dy + (start ? -size + 7 : -7)).clamp(
      0.0,
      double.infinity,
    );
    final left = (anchor.dx - size / 2).clamp(
      0.0,
      (width - size).clamp(0.0, width),
    );
    return Positioned(
      left: left,
      top: top,
      child: Semantics(
        key: ValueKey(start ? 'photo-range-start' : 'photo-range-end'),
        label: start ? '구절 시작점' : '구절 끝점',
        onIncrease: widget.onSelected == null
            ? null
            : () {
                final range = widget.range!;
                final offset = start ? range.start : range.end;
                _selectEnd(
                  _boundaries.firstWhere(
                    (next) => next > offset,
                    orElse: () => offset,
                  ),
                  start,
                );
              },
        onDecrease: widget.onSelected == null
            ? null
            : () {
                final range = widget.range!;
                final offset = start ? range.start : range.end;
                _selectEnd(
                  _boundaries.lastWhere(
                    (next) => next < offset,
                    orElse: () => offset,
                  ),
                  start,
                );
              },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: widget.onSelected == null
              ? null
              : (_) {
                  final paper =
                      _paperKey.currentContext!.findRenderObject()!
                          as RenderBox;
                  _dragPosition = paper.localToGlobal(
                    Offset(anchor.dx, character.center.dy + topPadding),
                  );
                },
          onPanUpdate: widget.onSelected == null
              ? null
              : (details) => _moveEnd(details, start),
          onPanEnd: (_) => _dragPosition = null,
          onPanCancel: () => _dragPosition = null,
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: (anchor.dx - left - 5).clamp(0, size - 10),
                  top: anchor.dy - top - (start ? 4 : 6),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.ink,
                      shape: BoxShape.circle,
                    ),
                    child: const SizedBox.square(dimension: 10),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final range = widget.range;
      var boxes = <TextBox>[];
      if (range != null) {
        final layout = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        boxes = layout.getBoxesForSelection(
          TextSelection(baseOffset: range.start, extentOffset: range.end),
        );
        layout.dispose();
      }
      return Stack(
        key: _paperKey,
        clipBehavior: Clip.none,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: widget.onSelected == null
                ? null
                : (details) => _selectParagraph(details.globalPosition),
            child: Semantics(
              customSemanticsActions: widget.onSelected == null
                  ? null
                  : {
                      for (final (index, paragraph) in _paragraphs.indexed)
                        CustomSemanticsAction(
                          label: '${index + 1}번째 문단 선택',
                        ): () =>
                            widget.onSelected?.call(paragraph),
                    },
              child: Padding(
                padding: const EdgeInsets.only(top: 26, bottom: 32),
                child: KeyedSubtree(
                  key: _textKey,
                  child: Text.rich(
                    key: const ValueKey('photo-original-paper'),
                    TextSpan(
                      style: widget.style,
                      children: [
                        if (range == null)
                          TextSpan(text: widget.text)
                        else ...[
                          TextSpan(text: widget.text.substring(0, range.start)),
                          TextSpan(
                            text: range.textInside(widget.text),
                            style: TextStyle(
                              backgroundColor: widget.ink.withValues(
                                alpha: .16,
                              ),
                            ),
                          ),
                          TextSpan(text: widget.text.substring(range.end)),
                        ],
                      ],
                    ),
                    style: widget.style,
                  ),
                ),
              ),
            ),
          ),
          if (boxes.isNotEmpty) ...[
            _handle(boxes.first.toRect(), constraints.maxWidth, start: true),
            _handle(boxes.last.toRect(), constraints.maxWidth, start: false),
          ],
        ],
      );
    },
  );
}
