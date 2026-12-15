import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../source/photo_lines.dart';
import '../source/source_scan.dart';
import 'original_photo.dart';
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
  late bool _choosingLines = widget.lines.isNotEmpty;
  late List<double>? _region =
      widget.current ?? photoExcerptRegion(widget.markedLines);
  late List<Rect> _marks = widget.markedLines;
  int? _firstLine;
  Offset? _start;

  Offset _point(Offset offset, Size size) => Offset(
    (offset.dx / size.width).clamp(0, 1),
    (offset.dy / size.height).clamp(0, 1),
  );

  void _chooseLine(Offset point, Size size) {
    final normalized = _point(point, size);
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
    if (nearest == null || distance > 16 * 16) return;
    final first = _firstLine ??= nearest;
    final (start, end) = first <= nearest ? (first, nearest) : (nearest, first);
    setState(() {
      _marks = widget.lines.sublist(start, end + 1);
      _region = photoExcerptRegion(_marks);
    });
  }

  void _reset() {
    _firstLine = null;
    _marks = const [];
    _region = null;
  }

  Widget _selectionImage(ScanImage image) => Center(
    child: AspectRatio(
      aspectRatio: image.width / image.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final region = _region;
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
                if (_choosingLines && _marks.isNotEmpty)
                  PhotoLineMarks(lines: _marks),
                if (!_choosingLines && region != null)
                  Positioned.fromRect(
                    rect: Rect.fromLTRB(
                      region[0] * size.width,
                      region[1] * size.height,
                      region[2] * size.width,
                      region[3] * size.height,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(0xff70472f),
                          width: 2,
                        ),
                        color: const Color(0x26c48732),
                      ),
                    ),
                  ),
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
                    ? '다시 읽을 첫 줄과 마지막 줄을 눌러 주세요.'
                    : '원하는 범위를 대각선으로 그려 주세요.',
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
                  final photo = _selectionImage(image);
                  return _choosingLines
                      ? InteractiveViewer(maxScale: 6, child: photo)
                      : photo;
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
