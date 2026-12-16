import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../source/photo_lines.dart';
import '../source/ocr_photo_adjustment.dart';
import '../source/source_scan.dart';
import 'original_photo.dart';
import 'photo_handle_drag.dart';
import 'paper_panel.dart';

Future<List<double>?> chooseOriginalPhotoRegion(
  BuildContext context,
  Uint8List bytes, {
  required Color color,
  required List<double>? current,
  List<Rect> lines = const [],
  List<Rect> markedLines = const [],
  bool fromPhoto = false,
}) => Navigator.of(context).push<List<double>>(
  paperPanelRoute(
    (_) => _OriginalPhotoCrop(
      bytes: bytes,
      color: color,
      current: current,
      lines: lines,
      markedLines: markedLines,
      fromPhoto: fromPhoto,
    ),
    color: color,
  ),
);

class _OriginalPhotoCrop extends StatefulWidget {
  const _OriginalPhotoCrop({
    required this.bytes,
    required this.color,
    required this.current,
    required this.lines,
    required this.markedLines,
    required this.fromPhoto,
  });

  final Uint8List bytes;
  final Color color;
  final List<double>? current;
  final List<Rect> lines, markedLines;
  final bool fromPhoto;

  @override
  State<_OriginalPhotoCrop> createState() => _OriginalPhotoCropState();
}

class _OriginalPhotoCropState extends State<_OriginalPhotoCrop> {
  late final _image = ScanImage.decode(widget.bytes);
  late final _slope = _measureSlope();

  Future<double> _measureSlope() async {
    final bounds = photoExcerptRegion(widget.lines);
    final region = bounds == null
        ? null
        : Rect.fromLTRB(bounds[0], bounds[1], bounds[2], bounds[3]);
    return (await measurePhotoTilt(widget.bytes, region: region)).slope;
  }

  late bool _choosingLines = widget.lines.isNotEmpty;
  late List<double>? _region =
      widget.current ?? photoExcerptRegion(widget.markedLines);
  late List<Rect> _marks = widget.markedLines;
  int? _firstLine;
  Offset? _start, _dragCorner, _lastHandlePoint;

  Offset _point(Offset offset, Size size) => Offset(
    (offset.dx / size.width).clamp(0, 1),
    (offset.dy / size.height).clamp(0, 1),
  );

  int? _nearestLine(Offset normalized, Size size, {double limit = 16}) {
    int? nearest;
    var distance = double.infinity;
    for (final (index, row) in widget.lines.indexed) {
      final dx =
          (normalized.dx - normalized.dx.clamp(row.left, row.right)) *
          size.width;
      final dy =
          (normalized.dy - normalized.dy.clamp(row.top, row.bottom)) *
          size.height;
      final squared = dx * dx + dy * dy;
      if (squared < distance) {
        nearest = index;
        distance = squared;
      }
    }
    return distance <= limit * limit ? nearest : null;
  }

  void _chooseLine(Offset point, Size size) {
    final nearest = _nearestLine(_point(point, size), size);
    if (nearest == null) return;
    final first = _firstLine ??= nearest;
    _selectLines(
      first <= nearest ? first : nearest,
      first >= nearest ? first : nearest,
    );
  }

  void _selectLines(int start, int end) {
    if (_marks.length == end - start + 1 &&
        _marks.first == widget.lines[start] &&
        _marks.last == widget.lines[end]) {
      return;
    }
    setState(() {
      _marks = widget.lines.sublist(start, end + 1);
      _region = photoExcerptRegion(_marks);
    });
  }

  void _moveLineHandle(bool start, int index) {
    final first = widget.lines.indexOf(_marks.first);
    final last = widget.lines.lastIndexOf(_marks.last);
    if (first < 0 || last < first) return;
    _firstLine = null;
    if (start) {
      _selectLines(index.clamp(0, last), last);
    } else {
      _selectLines(first, index.clamp(first, widget.lines.length - 1));
    }
  }

  void _updateHandle(bool start, Offset delta, Size size, Rect region) {
    final current = _dragCorner;
    if (current == null) return;
    final corner = Offset(
      (current.dx + delta.dx / size.width).clamp(0, 1),
      (current.dy + delta.dy / size.height).clamp(0, 1),
    );
    _dragCorner = corner;
    if (_choosingLines) {
      final index = _nearestLine(corner, size, limit: double.infinity);
      if (index != null) _moveLineHandle(start, index);
      return;
    }
    const minimum = .02;
    final next = start
        ? Rect.fromLTRB(
            corner.dx.clamp(0.0, region.right - minimum),
            corner.dy.clamp(0.0, region.bottom - minimum),
            region.right,
            region.bottom,
          )
        : Rect.fromLTRB(
            region.left,
            region.top,
            corner.dx.clamp(region.left + minimum, 1.0),
            corner.dy.clamp(region.top + minimum, 1.0),
          );
    setState(() => _region = [next.left, next.top, next.right, next.bottom]);
  }

  Widget _rangeHandle(
    BuildContext photoContext,
    bool start,
    Rect region,
    Size size,
    Offset corner,
  ) {
    final horizontal = start ? -1 : 1;
    const handleRadius = 8.0;
    final center = Offset(
      (corner.dx * size.width + 5 * horizontal).clamp(0.0, size.width),
      (corner.dy * size.height + 5 * horizontal).clamp(0.0, size.height),
    );
    const width = 48.0, height = 48.0;
    final left = (center.dx - width / 2).clamp(0.0, size.width - width);
    final top = (center.dy - height / 2).clamp(0.0, size.height - height);
    final index = !_choosingLines
        ? null
        : start
        ? widget.lines.indexOf(_marks.first)
        : widget.lines.lastIndexOf(_marks.last);
    final canIncrease =
        index != null &&
        index <
            (start
                ? widget.lines.lastIndexOf(_marks.last)
                : widget.lines.length - 1);
    final canDecrease =
        index != null &&
        index > (start ? 0 : widget.lines.indexOf(_marks.first));
    return Positioned(
      key: ValueKey(start ? 'photo-range-start' : 'photo-range-end'),
      left: left,
      top: top,
      width: width,
      height: height,
      child: Semantics(
        label: start ? '사진 범위 시작' : '사진 범위 끝',
        value: index == null ? null : '${index + 1}번째 줄',
        increasedValue: canIncrease ? '${index + 2}번째 줄' : null,
        decreasedValue: canDecrease ? '$index번째 줄' : null,
        onIncrease: canIncrease
            ? () => _moveLineHandle(start, index + 1)
            : null,
        onDecrease: canDecrease
            ? () => _moveLineHandle(start, index - 1)
            : null,
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            gestures: {
              PhotoHandleDragRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    PhotoHandleDragRecognizer
                  >(PhotoHandleDragRecognizer.new, (recognizer) {
                    recognizer.acceptsPointer = (_) => _dragCorner == null;
                    recognizer.onStart = (point) {
                      final photo =
                          photoContext.findRenderObject()! as RenderBox;
                      _lastHandlePoint = photo.globalToLocal(point);
                      _dragCorner = corner;
                    };
                    recognizer.onUpdate = (point) {
                      final previous = _lastHandlePoint;
                      if (previous == null) return;
                      final photo =
                          photoContext.findRenderObject()! as RenderBox;
                      final local = photo.globalToLocal(point);
                      _lastHandlePoint = local;
                      _updateHandle(start, local - previous, size, region);
                    };
                    recognizer.onEnd = (_) => _finishHandle();
                    recognizer.onCancel = _finishHandle;
                  }),
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left:
                      center.dx.clamp(handleRadius, size.width - handleRadius) -
                      left -
                      handleRadius,
                  top:
                      center.dy.clamp(
                        handleRadius,
                        size.height - handleRadius,
                      ) -
                      top -
                      handleRadius,
                  child: Container(
                    width: handleRadius * 2,
                    height: handleRadius * 2,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xff70472f),
                      border: Border.all(
                        color: const Color(0xfffaf3e7),
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _finishHandle() {
    _lastHandlePoint = null;
    _dragCorner = null;
  }

  void _reset() {
    _firstLine = null;
    _finishHandle();
    _marks = const [];
    _region = null;
  }

  Widget _selectionImage(ScanImage image, {double slope = 0}) => Center(
    child: AspectRatio(
      aspectRatio: image.width / image.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final bounds = _region;
          final region = bounds == null
              ? null
              : Rect.fromLTRB(bounds[0], bounds[1], bounds[2], bounds[3]);
          final corners = region == null
              ? null
              : photoRangeCorners(region, slope);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: _choosingLines
                ? (event) => _chooseLine(event.localPosition, size)
                : null,
            onPanDown: _choosingLines
                ? null
                : (event) => _start = _point(event.localPosition, size),
            onPanUpdate: _choosingLines
                ? null
                : (event) {
                    final origin = _start;
                    if (origin == null) return;
                    final box = Rect.fromPoints(
                      origin,
                      _point(event.localPosition, size),
                    );
                    setState(
                      () =>
                          _region = [box.left, box.top, box.right, box.bottom],
                    );
                  },
            child: Stack(
              key: const ValueKey('photo-region-image'),
              fit: StackFit.expand,
              children: [
                Image.memory(
                  image.bytes,
                  fit: BoxFit.fill,
                  semanticLabel: '인식한 책 사진',
                ),
                if (region != null) ...[
                  PhotoRangeMark(region: region, slope: slope),
                  if ((_choosingLines && _marks.isNotEmpty ||
                          !_choosingLines &&
                              region.width >= .02 &&
                              region.height >= .02) &&
                      size.shortestSide >= 48) ...[
                    _rangeHandle(context, true, region, size, corners!.first),
                    _rangeHandle(context, false, region, size, corners[2]),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final region = _region;
    final usableRegion =
        region != null &&
        region[2] - region[0] >= .02 &&
        region[3] - region[1] >= .02;
    return PaperPanel(
      color: widget.color,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              PaperLayout.pageGutter,
              8,
              PaperLayout.pageGutter,
              0,
            ),
            child: PaperPanelHeader(
              widget.fromPhoto ? '원본 사진' : '사진 범위',
              allowWritingReturn: false,
              backLabel: widget.fromPhoto ? '원문 확인' : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _choosingLines
                    ? '첫 줄과 마지막 줄을 누르거나 손잡이를 움직여 보세요.'
                    : '대각선으로 영역을 그리고 양끝을 움직여 보세요.',
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FutureBuilder(
                future: _image,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text('이 사진을 표시할 수 없어요.'));
                  }
                  final image = snapshot.data;
                  if (image == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!_choosingLines) return _selectionImage(image);
                  return InteractiveViewer(
                    maxScale: 6,
                    child: FutureBuilder(
                      future: _slope,
                      builder: (context, tilt) =>
                          _selectionImage(image, slope: tilt.data ?? 0),
                    ),
                  );
                },
              ),
            ),
          ),
          Wrap(
            spacing: 12,
            children: [
              if (widget.lines.isNotEmpty) ...[
                TextButton(
                  onPressed: () => setState(() {
                    _reset();
                    _choosingLines = !_choosingLines;
                  }),
                  child: Text(_choosingLines ? '직접 범위 고르기' : '줄로 고르기'),
                ),
                if (_choosingLines)
                  TextButton(
                    onPressed: region != null || _marks.isNotEmpty
                        ? () => setState(_reset)
                        : null,
                    child: const Text('다시 고르기'),
                  ),
              ],
              if (!widget.fromPhoto)
                TextButton(
                  onPressed: () => Navigator.pop(context, <double>[]),
                  child: const Text('사진 전체'),
                ),
              FilledButton(
                onPressed: usableRegion
                    ? () => Navigator.pop(context, region)
                    : null,
                child: Text(
                  widget.fromPhoto
                      ? (_choosingLines ? '고른 줄 다시 읽기' : '고른 부분 다시 읽기')
                      : '이 부분 사용',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
