import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../data/model.dart';
import '../data/original_photo_store.dart';
import '../source/photo_lines.dart';
import '../source/source_scan.dart';
import 'paper_panel.dart';

const _missingOriginalPhoto = '이 기기에 원본 사진이 없어요.\n사진을 담은 기기에서 열어 주세요.';

Future<void> showOriginalPhoto(
  BuildContext context,
  String id, {
  required Color color,
  List<double>? region,
  RegisteredOriginal? original,
  String? backLabel,
}) async {
  final writingRange = original?.writingRange;
  final markedLines = <Rect>[
    if (region == null && original != null)
      for (final line in original.photoLines)
        if (writingRange == null ||
            (line.range.start < writingRange.end &&
                writingRange.start < line.range.end))
          line.bounds,
  ];
  final selectedBounds = region == null && markedLines.isEmpty
      ? original?.photoRegion
      : null;
  final route = paperPanelRoute<void>(
    (_) => PaperPanel(
      color: color,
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
              region == null ? '원본 사진' : '고른 사진 범위',
              backLabel: backLabel,
              allowWritingReturn: backLabel == null,
            ),
          ),
          Expanded(
            child: InteractiveViewer(
              maxScale: 6,
              child: OriginalPhoto(
                id: id,
                region: region,
                markedLines: markedLines,
                markedRegion: selectedBounds == null
                    ? null
                    : Rect.fromLTRB(
                        selectedBounds[0],
                        selectedBounds[1],
                        selectedBounds[2],
                        selectedBounds[3],
                      ),
              ),
            ),
          ),
        ],
      ),
    ),
    color: color,
  );
  await Navigator.of(context).push<void>(route);
  await route.completed;
}

class OriginalPhoto extends StatefulWidget {
  const OriginalPhoto({
    super.key,
    required this.id,
    this.region,
    this.fitWidth = false,
    this.compact = false,
    this.thumbnailSize,
    this.markedLines = const [],
    this.markedRegion,
  });

  final String id;
  final List<double>? region;
  final bool fitWidth, compact;
  final Size? thumbnailSize;
  final List<Rect> markedLines;
  final Rect? markedRegion;

  @override
  State<OriginalPhoto> createState() => _OriginalPhotoState();
}

class _OriginalPhotoState extends State<OriginalPhoto> {
  late var _bytes = _load();

  Future<Uint8List?> _load() async {
    final region = widget.region;
    final bytes = await const OriginalPhotoStore().load(widget.id);
    if (region == null || bytes == null) return bytes;
    final image = await ScanImage.decode(
      bytes,
      region: Rect.fromLTRB(region[0], region[1], region[2], region[3]),
      preserveRegionDetail: true,
    );
    return image.bytes;
  }

  @override
  void didUpdateWidget(OriginalPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id ||
        !listEquals(oldWidget.region, widget.region)) {
      _bytes = _load();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _bytes,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return Center(
          child: widget.compact
              ? const Icon(Icons.photo_outlined, semanticLabel: '원본 사진 불러오는 중')
              : const CircularProgressIndicator(),
        );
      }
      final bytes = snapshot.data;
      if (bytes == null) {
        if (widget.compact) {
          return Tooltip(
            message: _missingOriginalPhoto,
            child: const Icon(
              Icons.broken_image_outlined,
              semanticLabel: _missingOriginalPhoto,
            ),
          );
        }
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              snapshot.hasError
                  ? '사진을 열지 못했어요.\n화면을 닫고 다시 열어 주세요.'
                  : _missingOriginalPhoto,
              textAlign: TextAlign.center,
            ),
          ),
        );
      }
      final thumbnail = widget.thumbnailSize;
      final pixelRatio = MediaQuery.devicePixelRatioOf(context);
      final photo = Image(
        image: thumbnail == null
            ? MemoryImage(bytes)
            : ResizeImage(
                MemoryImage(bytes),
                width: (thumbnail.width * pixelRatio).ceil(),
                height: (thumbnail.height * pixelRatio).ceil(),
                policy: ResizeImagePolicy.fit,
              ),
        key: const ValueKey('saved-original-photo'),
        width: widget.fitWidth ? double.infinity : null,
        fit: widget.fitWidth ? BoxFit.fitWidth : BoxFit.contain,
        semanticLabel: '저장한 원본 사진',
        errorBuilder: (_, _, _) => thumbnail == null
            ? const Text(
                '사진을 표시할 수 없어요. 원본 파일이 열리는지 확인해 주세요.',
                textAlign: TextAlign.center,
              )
            : const Icon(
                Icons.broken_image_outlined,
                semanticLabel: '사진을 표시할 수 없어요.',
              ),
      );
      if (widget.markedLines.isNotEmpty || widget.markedRegion != null) {
        // With loose constraints the image sets the aspect ratio of this
        // stack. Its overlay shares the same viewport and zoom transform.
        return Center(
          child: Stack(
            children: [
              photo,
              Positioned.fill(
                child: PhotoLineMarks(
                  lines: widget.markedLines,
                  region: widget.markedRegion,
                ),
              ),
            ],
          ),
        );
      }
      return widget.fitWidth
          ? SingleChildScrollView(primary: false, child: photo)
          : photo;
    },
  );
}

/// Draws over the displayed image, using coordinates relative to its bounds.
class PhotoLineMarks extends StatelessWidget {
  const PhotoLineMarks({super.key, required this.lines, this.region});

  final List<Rect> lines;
  final Rect? region;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      key: const ValueKey('photo-line-marks'),
      painter: _PhotoLinePainter(lines, region),
    ),
  );
}

class _PhotoLinePainter extends CustomPainter {
  const _PhotoLinePainter(this.lines, this.region);

  final List<Rect> lines;
  final Rect? region;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = const Color(0xb55d381e)
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (final row in lines) {
      final bottom = (row.bottom * size.height + 1).clamp(0.0, size.height);
      canvas.drawLine(
        Offset(row.left * size.width, bottom),
        Offset(row.right * size.width, bottom),
        ink,
      );
    }
    if (region case final box?) {
      ink.style = PaintingStyle.stroke;
      canvas.drawRect(
        Rect.fromLTRB(
          box.left * size.width,
          box.top * size.height,
          box.right * size.width,
          box.bottom * size.height,
        ),
        ink,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PhotoLinePainter oldDelegate) =>
      oldDelegate.region != region || !listEquals(oldDelegate.lines, lines);
}
