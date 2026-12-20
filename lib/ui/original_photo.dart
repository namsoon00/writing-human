import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../data/model.dart';
import '../data/original_photo_store.dart';
import '../source/photo_lines.dart';
import '../source/ocr_photo_adjustment.dart';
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
  final selectedBounds = region == null
      ? (writingRange == null ? original?.photoRegion : null) ??
            photoExcerptRegion(markedLines) ??
            (markedLines.isEmpty ? original?.photoRegion : null)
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
                separateMarkRegions: original?.photoRegion != null,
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
    this.markedRegion,
    this.markedLines = const [],
    this.separateMarkRegions = false,
  });

  final String id;
  final List<double>? region;
  final bool fitWidth, compact;
  final Size? thumbnailSize;
  final Rect? markedRegion;
  final List<Rect> markedLines;
  final bool separateMarkRegions;

  @override
  State<OriginalPhoto> createState() => _OriginalPhotoState();
}

class _OriginalPhotoState extends State<OriginalPhoto> {
  late var _bytes = _load();
  late var _slope = _measureSlope();

  Future<double> _measureSlope() async {
    final storedLines = photoExcerptRegion(widget.markedLines);
    final region = storedLines == null
        ? widget.markedRegion
        : Rect.fromLTRB(
            storedLines[0],
            storedLines[1],
            storedLines[2],
            storedLines[3],
          );
    if (region == null) return 0;
    final bytes = await _bytes;
    return bytes == null
        ? 0
        : (await measurePhotoTilt(bytes, region: region)).slope;
  }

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
    final photoChanged =
        oldWidget.id != widget.id ||
        !listEquals(oldWidget.region, widget.region);
    if (photoChanged) _bytes = _load();
    if (photoChanged ||
        oldWidget.markedRegion != widget.markedRegion ||
        !listEquals(oldWidget.markedLines, widget.markedLines)) {
      _slope = _measureSlope();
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
      if (widget.markedRegion case final markedRegion?) {
        // With loose constraints the image sets the aspect ratio of this
        // stack. Its overlay shares the same viewport and zoom transform.
        return Center(
          child: Stack(
            children: [
              photo,
              Positioned.fill(
                child: FutureBuilder(
                  future: _slope,
                  builder: (context, tilt) {
                    if (tilt.connectionState != ConnectionState.done) {
                      return const SizedBox.shrink();
                    }
                    final slope = tilt.data ?? 0;
                    final groups = widget.separateMarkRegions
                        ? photoLineSelectionGroups(widget.markedLines)
                        : [widget.markedLines];
                    if (groups.length <= 1) {
                      return PhotoRangeMark(
                        region: markedRegion,
                        corners: widget.markedLines.isEmpty
                            ? photoRangeCorners(markedRegion, slope)
                            : photoLineRangeCorners(
                                widget.markedLines,
                                slope: slope,
                              ),
                      );
                    }
                    return Stack(
                      children: [
                        for (final group in groups)
                          Positioned.fill(
                            child: PhotoRangeMark(
                              region: group.reduce(
                                (a, b) => a.expandToInclude(b),
                              ),
                              corners: photoLineRangeCorners(
                                group,
                                slope: slope,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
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

/// Shows a selection in normalized coordinates on the displayed photo.
class PhotoRangeMark extends StatelessWidget {
  const PhotoRangeMark({
    super.key,
    required this.region,
    required this.corners,
  });

  final Rect region;
  final List<Offset> corners;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      key: const ValueKey('photo-range-mark'),
      painter: _PhotoRangePainter(corners),
    ),
  );
}

class _PhotoRangePainter extends CustomPainter {
  const _PhotoRangePainter(this.corners);

  final List<Offset> corners;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Path()
      ..addPolygon([
        for (final corner in corners)
          Offset(corner.dx * size.width, corner.dy * size.height),
      ], true);
    canvas.drawPath(area, Paint()..color = const Color(0x35c48732));
    canvas.drawPath(
      area,
      Paint()
        ..color = const Color(0xc470472f)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_PhotoRangePainter oldDelegate) =>
      !listEquals(oldDelegate.corners, corners);
}
