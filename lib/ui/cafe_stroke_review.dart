import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/writing_ink.dart';
import 'cafe_ink_stroke.dart';
import 'paper.dart' show writingInkDecoration;
import 'pencil_marks.dart';
import 'paper_panel.dart';

/// A read-only replay of the first sentence on the stored page.
class CafeStrokeReview extends StatefulWidget {
  const CafeStrokeReview({
    super.key,
    required this.text,
    required this.style,
    this.inkRuns = const [],
    required this.paperColor,
    required this.useStrokePaths,
  });

  final String text;
  final TextStyle style;
  final List<WritingInkRun> inkRuns;
  final Color paperColor;
  final bool useStrokePaths;

  @override
  State<CafeStrokeReview> createState() => _CafeStrokeReviewState();
}

class _CafeStrokeReviewState extends State<CafeStrokeReview>
    with SingleTickerProviderStateMixin {
  late final _sample = _firstSentence(widget.text);
  late final _start = widget.text.length - widget.text.trimLeft().length;
  late final _runs = [
    for (final run in widget.inkRuns)
      if (run.end > _start && run.start < _start + _sample.length)
        WritingInkRun(
          math.max(run.start - _start, 0),
          math.min(run.end - _start, _sample.length),
          run.ink,
        ),
  ];
  late final _letters = _sample.characters.toList(growable: false);
  late final _progress = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: math.max(1, 235 * _letters.length)),
    value: 1,
  );
  Map<String, List<List<Offset>>> _paths = const {};
  bool _ready = false;
  bool _reduceMotion = false;

  static String _firstSentence(String text) {
    final line = text.trimLeft().split('\n').first.trimRight();
    final end = RegExp(r'[.!?。！？](?:\s|$)').firstMatch(line);
    final sentence = end == null ? line : line.substring(0, end.start + 1);
    final excerpt = sentence.characters.take(96).toString();
    return excerpt.length == sentence.length ? excerpt : '$excerpt…';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.useStrokePaths) {
      try {
        _paths = await CafeInkStroke.load();
      } catch (_) {
        // The saved text remains readable if the optional glyph art is missing.
      }
    }
    if (!mounted) return;
    setState(() => _ready = true);
    if (!_reduceMotion && widget.useStrokePaths) _progress.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) _progress.value = 1;
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PaperPanel(
    color: widget.paperColor,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const PaperPanelHeader(
            '첫 문장 다시 보기',
            backLabel: '필사',
            allowWritingReturn: false,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(3, 30, 3, 30),
              child: Semantics(
                label: _sample,
                child: _StrokePreview(
                  text: _sample,
                  letters: _letters,
                  style: widget.style,
                  inkRuns: _runs,
                  progress: _progress,
                  paths: _paths,
                ),
              ),
            ),
          ),
          if (_ready && !_reduceMotion && widget.useStrokePaths)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextButton.icon(
                onPressed: () => _progress.forward(from: 0),
                icon: const Icon(Icons.replay),
                label: const Text('다시 재생'),
              ),
            ),
        ],
      ),
    ),
  );
}

class _StrokePreview extends StatefulWidget {
  const _StrokePreview({
    required this.text,
    required this.letters,
    required this.style,
    required this.inkRuns,
    required this.progress,
    required this.paths,
  });
  final String text;
  final List<String> letters;
  final TextStyle style;
  final List<WritingInkRun> inkRuns;
  final Animation<double> progress;
  final Map<String, List<List<Offset>>> paths;

  @override
  State<_StrokePreview> createState() => _StrokePreviewState();
}

class _StrokePreviewState extends State<_StrokePreview> {
  _StrokePreviewPainter? _painter;
  Object? _layout;

  @override
  void dispose() {
    _painter?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scaler = MediaQuery.textScalerOf(context);
      final key = (widget.style, widget.paths, scaler, constraints.maxWidth);
      if (_layout != key) {
        _painter?.dispose();
        _layout = key;
        _painter = _StrokePreviewPainter(
          text: widget.text,
          letters: widget.letters,
          style: widget.style,
          inkRuns: widget.inkRuns,
          scaler: scaler,
          width: constraints.maxWidth,
          paths: widget.paths,
          progress: widget.progress,
        );
      }
      final painter = _painter!;
      return RepaintBoundary(
        child: CustomPaint(
          size: Size(constraints.maxWidth, painter.paragraph.height + 10),
          painter: painter,
        ),
      );
    },
  );
}

class _StrokePreviewPainter extends CustomPainter {
  _StrokePreviewPainter({
    required String text,
    required List<String> letters,
    required TextStyle style,
    required List<WritingInkRun> inkRuns,
    required TextScaler scaler,
    required double width,
    required Map<String, List<List<Offset>>> paths,
    required this.progress,
  }) : paragraph = TextPainter(
         text: pencilTextSpan(
           value: TextEditingValue(text: text),
           marks: const [],
           inkRuns: inkRuns,
           inkSize: style.fontSize ?? 20,
           style: style,
         ),
         textDirection: TextDirection.ltr,
         textScaler: scaler,
       )..layout(maxWidth: width),
       super(repaint: progress) {
    var offset = 0, runIndex = 0;
    for (final glyph in letters) {
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: offset, extentOffset: offset + glyph.length),
      );
      while (runIndex < inkRuns.length && inkRuns[runIndex].end <= offset) {
        runIndex++;
      }
      final ink = runIndex < inkRuns.length && inkRuns[runIndex].start <= offset
          ? inkRuns[runIndex].ink
          : null;
      final glyphStyle = ink == null
          ? style
          : style.merge(writingInkDecoration(ink, style.fontSize ?? 20));
      offset += glyph.length;
      final path = paths[glyph];
      _glyphs.add((
        rect: boxes.firstOrNull?.toRect(),
        stroke: path == null
            ? null
            : CafeInkStroke(glyph, path, glyphStyle, scaler),
      ));
    }
  }

  final TextPainter paragraph;
  final Animation<double> progress;
  final _glyphs = <({Rect? rect, CafeInkStroke? stroke})>[];

  void dispose() {
    paragraph.dispose();
    for (final glyph in _glyphs) {
      glyph.stroke?.dispose();
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress.value >= 1) {
      paragraph.paint(canvas, Offset.zero);
      return;
    }
    final position = progress.value * _glyphs.length;
    final index = position.floor();
    final clip = Path();
    for (final glyph in _glyphs.take(index)) {
      if (glyph.rect case final rect?) clip.addRect(rect.inflate(.3));
    }
    canvas.save();
    canvas.clipPath(clip);
    paragraph.paint(canvas, Offset.zero);
    canvas.restore();
    if (index >= _glyphs.length) return;
    final current = _glyphs[index];
    final rect = current.rect;
    if (rect == null || rect.isEmpty) return;
    final fraction = position - index;
    if (current.stroke case final stroke?) {
      stroke.paint(canvas, rect, Offset.zero & size, fraction);
    } else {
      final bounds = rect.inflate(.3);
      canvas.saveLayer(
        bounds,
        Paint()..color = Colors.white.withValues(alpha: fraction),
      );
      canvas.clipRect(bounds);
      paragraph.paint(canvas, Offset.zero);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_StrokePreviewPainter oldDelegate) => oldDelegate != this;
}
