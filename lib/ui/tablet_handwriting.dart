import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_digital_ink_recognition/google_mlkit_digital_ink_recognition.dart'
    as ml;
import 'package:uuid/uuid.dart';

import '../data/model.dart';
import 'paper.dart';
import 'paper_panel.dart';

bool get nativeHandwritingAvailable =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android);

Future<String> recognizeKoreanHandwriting(
  List<List<HandwritingPoint>> strokes,
  String preContext,
  VoidCallback onDownloading,
) async {
  if (!nativeHandwritingAvailable) {
    throw UnsupportedError('Handwriting recognition requires the mobile app.');
  }
  const language = 'ko';
  final manager = ml.DigitalInkRecognizerModelManager();
  if (!await manager.isModelDownloaded(language)) {
    onDownloading();
    if (!await manager.downloadModel(language, isWifiRequired: false)) {
      throw StateError('Handwriting model download failed.');
    }
  }
  final recognizer = ml.DigitalInkRecognizer(languageCode: language);
  try {
    final ink = ml.Ink()
      ..strokes = [
        for (final stroke in strokes)
          ml.Stroke()
            ..points = [
              for (final point in stroke)
                ml.StrokePoint(x: point.x, y: point.y, t: point.time),
            ],
      ];
    final candidates = await recognizer.recognize(
      ink,
      context: ml.DigitalInkRecognitionContext(
        preContext: preContext,
        writingArea: ml.WritingArea(
          width: HandwritingSample.width,
          height: HandwritingSample.height,
        ),
      ),
    );
    return candidates.firstOrNull?.text ?? '';
  } finally {
    await recognizer.close();
  }
}

/// Keep the digital ink in page coordinates so it remains legible when a
/// device is rotated or the saved handwriting is viewed on another device.
class HandwritingPaper extends StatelessWidget {
  const HandwritingPaper({
    super.key,
    required this.strokes,
    required this.color,
    this.onPointerDown,
    this.onPointerMove,
    this.onPointerUp,
    this.onPointerCancel,
    this.repaint,
  });

  final List<List<HandwritingPoint>> strokes;
  final int color;
  final void Function(PointerDownEvent, Size)? onPointerDown;
  final void Function(PointerMoveEvent, Size)? onPointerMove;
  final PointerUpEventListener? onPointerUp;
  final PointerCancelEventListener? onPointerCancel;
  final Listenable? repaint;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: HandwritingSample.width / HandwritingSample.height,
    child: LayoutBuilder(
      builder: (context, box) => Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: onPointerDown == null
            ? null
            : (event) => onPointerDown!(event, box.biggest),
        onPointerMove: onPointerMove == null
            ? null
            : (event) => onPointerMove!(event, box.biggest),
        onPointerUp: onPointerUp,
        onPointerCancel: onPointerCancel,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _HandwritingPainter(strokes, penColors[color], repaint),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    ),
  );
}

class _HandwritingPainter extends CustomPainter {
  _HandwritingPainter(this.strokes, this.color, Listenable? repaint)
    : super(repaint: repaint);
  final List<List<HandwritingPoint>> strokes;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / HandwritingSample.width,
      size.height / HandwritingSample.height,
    );
    canvas.clipRect(
      const Rect.fromLTWH(
        0,
        0,
        HandwritingSample.width,
        HandwritingSample.height,
      ),
    );
    final guide = Paint()..color = brandInk.withValues(alpha: .14);
    for (final y in [80.0, 160.0, 239.0]) {
      canvas.drawLine(Offset(0, y), Offset(HandwritingSample.width, y), guide);
    }
    final pen = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      final first = stroke.first;
      if (stroke.length == 1) {
        canvas.drawCircle(Offset(first.x, first.y), 0.8, pen);
        continue;
      }
      final path = Path()..moveTo(first.x, first.y);
      for (final point in stroke.skip(1)) {
        path.lineTo(point.x, point.y);
      }
      canvas.drawPath(path, pen);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HandwritingPainter oldDelegate) =>
      oldDelegate.strokes != strokes || oldDelegate.color != color;
}

class TabletHandwritingPanel extends StatefulWidget {
  const TabletHandwritingPanel({
    super.key,
    required this.color,
    required this.preContext,
    this.original,
    this.recognize = recognizeKoreanHandwriting,
  });
  final int color;
  final String preContext;
  final String? original;
  final Future<String> Function(
    List<List<HandwritingPoint>>,
    String,
    VoidCallback,
  )
  recognize;

  @override
  State<TabletHandwritingPanel> createState() => _TabletHandwritingPanelState();
}

class _TabletHandwritingPanelState extends State<TabletHandwritingPanel> {
  final _text = TextEditingController();
  final _watch = Stopwatch()..start();
  final _strokeRevision = ValueNotifier(0);
  List<List<HandwritingPoint>> _strokes = [];
  int? _pointer;
  bool _busy = false;
  bool _closing = false;
  String? _status;

  void _start(PointerDownEvent event, Size size) {
    // Don't let a resting palm or the scrolling finger create marks.
    if (_busy ||
        _pointer != null ||
        (event.kind != PointerDeviceKind.stylus &&
            event.kind != PointerDeviceKind.mouse)) {
      return;
    }
    FocusScope.of(context).unfocus();
    _pointer = event.pointer;
    setState(() {
      _strokes = [
        ..._strokes,
        [_point(event, size)],
      ];
      _status = null;
      _text.clear();
    });
  }

  HandwritingPoint _point(PointerEvent event, Size size) => HandwritingPoint(
    (event.localPosition.dx / size.width * HandwritingSample.width).clamp(
      0.0,
      HandwritingSample.width,
    ),
    (event.localPosition.dy / size.height * HandwritingSample.height).clamp(
      0.0,
      HandwritingSample.height,
    ),
    _watch.elapsedMilliseconds,
  );

  void _move(PointerMoveEvent event, Size size) {
    if (_pointer != event.pointer) return;
    final point = _point(event, size);
    _strokes.last.add(point);
    _strokeRevision.value++;
  }

  void _end(PointerEvent event) {
    if (_pointer == event.pointer) setState(() => _pointer = null);
  }

  Future<void> _convert() async {
    if (_busy || _pointer != null || _strokes.isEmpty) return;
    setState(() {
      _busy = true;
      _status = '글자로 읽고 있어요.';
    });
    try {
      final result = await widget.recognize(_strokes, widget.preContext, () {
        if (mounted) setState(() => _status = '한국어 인식 기능을 준비하고 있어요.');
      });
      if (!mounted) return;
      _text.text = result;
      setState(
        () => _status = result.trim().isEmpty
            ? '글자를 읽지 못했어요. 직접 고쳐 써 주세요.'
            : null,
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _status = kIsWeb
              ? '앱에서 글자를 인식할 수 있어요. 여기서는 직접 적어 주세요.'
              : '글자를 읽지 못했어요. 연결을 확인하거나 직접 적어 주세요.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _undo() {
    if (_busy || _pointer != null || _strokes.isEmpty) return;
    setState(() {
      _strokes = _strokes.take(_strokes.length - 1).toList();
      _text.clear();
      _status = null;
    });
  }

  bool get _composing =>
      _text.value.isComposingRangeValid && !_text.value.composing.isCollapsed;

  void _apply() {
    if (_busy ||
        _composing ||
        _pointer != null ||
        _strokes.isEmpty ||
        _text.text.trim().isEmpty) {
      return;
    }
    final sample = HandwritingSample(
      id: const Uuid().v4(),
      text: _text.text,
      color: widget.color,
      strokes: _strokes,
    );
    if (!sample.isValid) return;
    Navigator.of(context).pop(sample);
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    final discard =
        _strokes.isEmpty ||
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('손글씨를 그만 쓸까요?'),
                content: const Text('아직 담지 않은 손글씨는 사라져요.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('계속 쓰기'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('그만 쓰기'),
                  ),
                ],
              ),
            ) ==
            true;
    if (!mounted) return;
    _closing = false;
    if (discard) Navigator.of(context).pop();
  }

  @override
  void initState() {
    super.initState();
    _text.addListener(_textChanged);
  }

  void _textChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _strokeRevision.dispose();
    _text.removeListener(_textChanged);
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy && _strokes.isEmpty,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _close();
    },
    child: PaperPanel(
      header: Padding(
        padding: PaperLayout.headerInsets(context),
        child: PaperPanelHeader(
          '손글씨 쓰기',
          backLabel: '쓰던 쪽',
          onBack: _close,
          canClose: true,
          allowWritingReturn: false,
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.trackpad,
                },
              ),
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                children: [
                  if (widget.original case final original?
                      when original.trim().isNotEmpty) ...[
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 130),
                      child: SingleChildScrollView(
                        primary: false,
                        child: Text(
                          original,
                          style: writingTextStyle(0, size: 19, color: muted),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    '펜으로 문장을 써 보세요.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .35),
                      border: Border.all(
                        color: brandInk.withValues(alpha: .18),
                      ),
                    ),
                    child: HandwritingPaper(
                      key: const ValueKey('handwriting-paper'),
                      strokes: _strokes,
                      color: widget.color,
                      onPointerDown: _start,
                      onPointerMove: _move,
                      onPointerUp: _end,
                      onPointerCancel: _end,
                      repaint: _strokeRevision,
                    ),
                  ),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: _strokes.isEmpty || _busy ? null : _undo,
                        icon: const Icon(Icons.undo),
                        label: const Text('한 획 지우기'),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _strokes.isEmpty || _busy ? null : _convert,
                        child: const Text('글자로 읽기'),
                      ),
                    ],
                  ),
                  if (_status != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _status!,
                        style: const TextStyle(color: muted),
                      ),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('recognized-handwriting'),
                    controller: _text,
                    readOnly: _busy,
                    minLines: 2,
                    maxLines: 5,
                    style: writingTextStyle(0, size: 22),
                    decoration: const InputDecoration(
                      labelText: '인식한 글',
                      hintText: '읽은 글을 확인하거나 고쳐 주세요.',
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('keep-handwriting'),
                  onPressed:
                      _busy ||
                          _composing ||
                          _pointer != null ||
                          _strokes.isEmpty ||
                          _text.text.trim().isEmpty
                      ? null
                      : _apply,
                  child: const Text('손글씨와 함께 담기'),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class SavedHandwritingPanel extends StatelessWidget {
  const SavedHandwritingPanel({super.key, required this.samples});
  final List<HandwritingSample> samples;

  @override
  Widget build(BuildContext context) => PaperPanel(
    header: Padding(
      padding: PaperLayout.headerInsets(context),
      child: const PaperPanelHeader(
        '내 손글씨',
        backLabel: '쓰던 쪽',
        allowWritingReturn: false,
      ),
    ),
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        for (final sample in samples) ...[
          HandwritingPaper(strokes: sample.strokes, color: sample.color),
          const SizedBox(height: 12),
          Text(sample.text, style: writingTextStyle(0, size: 19, color: muted)),
          const Divider(height: 40),
        ],
      ],
    ),
  );
}
