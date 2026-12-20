import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../cafe/cafe_space.dart';
import 'cafe_ink_stroke.dart';
import 'cafe_product_mesh.dart';
import 'editable_geometry.dart';

/// Reveals new ink on the editable. The optional daily glyph and nib are
/// paint-only, and can follow a committed syllable while the IME stays live.
class InkReveal extends StatefulWidget {
  const InkReveal({
    super.key,
    required this.controller,
    required this.focus,
    required this.enabled,
    this.strokeStyle,
    this.tabletop = false,
    this.penKind,
    required this.child,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final bool enabled;
  final TextStyle? strokeStyle;
  final bool tabletop;
  final CafeDeskPen? penKind;
  final Widget child;

  @override
  State<InkReveal> createState() => _InkRevealState();
}

class _InkRevealState extends State<InkReveal>
    with SingleTickerProviderStateMixin {
  late final _ink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 150),
    value: 1,
  );
  late TextEditingValue _previous;
  TextRange? _range;
  CafeInkStroke? _stroke;
  Map<String, List<List<Offset>>>? _paths;
  bool _loadingPaths = false;
  ui.Image? _deskPen;
  CafeDeskPen? _renderedDeskPen;
  int _penLoadRequest = 0;

  Future<void> _loadDeskPen() async {
    if (!widget.tabletop) return;
    final kind = widget.penKind ?? CafeDeskPen.fountain;
    if (_renderedDeskPen == kind && _deskPen != null) return;
    final request = ++_penLoadRequest;
    try {
      final image = await renderCafePenTip(kind);
      if (!mounted || request != _penLoadRequest) {
        image.dispose();
        return;
      }
      final previous = _deskPen;
      setState(() {
        _deskPen = image;
        _renderedDeskPen = kind;
      });
      if (previous != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
      }
    } catch (error) {
      debugPrint('Could not load the selected cafe pen: $error');
    }
  }

  Future<void> _loadPaths() async {
    if (_loadingPaths || _paths != null || widget.strokeStyle == null) return;
    _loadingPaths = true;
    try {
      final paths = await CafeInkStroke.load();
      if (mounted) _paths = paths;
    } catch (error) {
      debugPrint('Could not load daily handwriting paths: $error');
    }
  }

  bool get _enabled =>
      widget.enabled &&
      !MediaQuery.disableAnimationsOf(context) &&
      TickerMode.valuesOf(context).enabled;

  @override
  void initState() {
    super.initState();
    _previous = widget.controller.value;
    widget.controller.addListener(_observe);
    _loadPaths();
    _loadDeskPen();
  }

  @override
  void didUpdateWidget(InkReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_observe);
      _previous = widget.controller.value;
      widget.controller.addListener(_observe);
      _settle();
    }
    if (!widget.enabled || oldWidget.strokeStyle != widget.strokeStyle) {
      _settle();
      _loadPaths();
    }
    if (widget.tabletop &&
        (!oldWidget.tabletop || oldWidget.penKind != widget.penKind)) {
      _loadDeskPen();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_enabled) _settle();
  }

  void _settle() {
    _range = null;
    _stroke?.dispose();
    _stroke = null;
    _ink.value = 1;
  }

  void _observe() {
    final before = _previous;
    final current = _previous = widget.controller.value;
    if (before == current) return;
    if (widget.strokeStyle != null || widget.tabletop) {
      _observeDaily(before, current);
      return;
    }
    if (!_enabled ||
        !widget.focus.hasFocus ||
        !current.selection.isCollapsed ||
        (current.isComposingRangeValid && !current.composing.isCollapsed)) {
      _settle();
      return;
    }
    final end = current.selection.extentOffset;
    final added = current.text.length - before.text.length;
    final start = end - added;
    final inserted =
        added > 0 &&
        start >= 0 &&
        end <= current.text.length &&
        before.text.startsWith(current.text.substring(0, start)) &&
        before.text.substring(start) == current.text.substring(end);
    if (_ink.isAnimating) {
      // Rapid typing never restarts or dims a glyph already on the paper.
      if (before.text != current.text && (!inserted || start < _range!.end)) {
        _settle();
      }
      return;
    }
    if (!inserted ||
        added > 8 ||
        (before.isComposingRangeValid && !before.composing.isCollapsed)) {
      return;
    }
    final glyph = current.text.substring(start, end);
    if (glyph.trim().isEmpty || glyph.characters.length != 1) return;
    _range = TextRange(start: start, end: end);
    _ink.duration = const Duration(milliseconds: 150);
    _ink.forward(from: 0);
  }

  void _observeDaily(TextEditingValue before, TextEditingValue current) {
    final wasAnimating = _ink.isAnimating;
    _settle();
    if ((wasAnimating && !widget.tabletop) ||
        !_enabled ||
        !widget.focus.hasFocus ||
        !current.selection.isCollapsed) {
      return;
    }
    final previousComposing =
        before.isComposingRangeValid && !before.composing.isCollapsed;
    final composing =
        current.isComposingRangeValid && !current.composing.isCollapsed;
    final caret = current.selection.extentOffset;
    final end = composing ? current.composing.start : caret;
    final start = previousComposing
        ? before.composing.start
        : end - (current.text.length - before.text.length);
    if ((!previousComposing && composing) ||
        start < 0 ||
        start >= end ||
        end > current.text.length ||
        !before.text.startsWith(current.text.substring(0, start))) {
      return;
    }
    final previousEnd = previousComposing ? before.composing.end : start;
    final currentEnd = composing ? current.composing.end : end;
    if (previousEnd > before.text.length ||
        before.text.substring(previousEnd) !=
            current.text.substring(currentEnd)) {
      return;
    }
    final glyph = current.text.substring(start, end);
    final paths = _paths?[glyph];
    if (glyph.trim().isEmpty || glyph.characters.length != 1) return;
    final style = widget.strokeStyle;
    if ((paths == null || style == null) &&
        _deskPen == null &&
        widget.penKind?.usesAlternateTip != true) {
      return;
    }
    _range = TextRange(start: start, end: end);
    if (style != null && paths != null) {
      _stroke = CafeInkStroke(
        glyph,
        paths,
        style,
        MediaQuery.textScalerOf(context),
      );
    }
    _ink.duration = Duration(
      milliseconds: !widget.tabletop
          ? 235
          : wasAnimating
          ? 85
          : 155,
    );
    _ink.forward(from: 0);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_observe);
    _deskPen?.dispose();
    _stroke?.dispose();
    _ink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([
      _ink,
      widget.focus,
      if (widget.tabletop) widget.controller,
    ]),
    child: widget.child,
    builder: (context, child) {
      final range = _enabled && widget.focus.hasFocus && _ink.value < 1
          ? _range
          : null;
      return _InkPaint(
        range: range,
        stroke: range == null ? null : _stroke,
        deskPen:
            _enabled &&
                widget.tabletop &&
                widget.focus.hasFocus &&
                _renderedDeskPen == (widget.penKind ?? CafeDeskPen.fountain)
            ? _deskPen
            : null,
        tabletop: widget.tabletop,
        penKind: widget.penKind,
        progress: _ink.value,
        opacity: range != null && _stroke != null
            ? .25 + .75 * Curves.easeInCubic.transform(_ink.value)
            : 1 - .16 * (1 - Curves.easeOut.transform(_ink.value)),
        child: child,
      );
    },
  );
}

class _InkPaint extends SingleChildRenderObjectWidget {
  const _InkPaint({
    required this.range,
    required this.opacity,
    required this.stroke,
    required this.deskPen,
    required this.tabletop,
    required this.penKind,
    required this.progress,
    super.child,
  });
  final TextRange? range;
  final double opacity, progress;
  final CafeInkStroke? stroke;
  final ui.Image? deskPen;
  final bool tabletop;
  final CafeDeskPen? penKind;

  @override
  _RenderInkPaint createRenderObject(BuildContext context) => _RenderInkPaint(
    range,
    opacity,
    stroke,
    deskPen,
    tabletop,
    penKind,
    progress,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderInkPaint renderObject) {
    renderObject.update(
      range,
      opacity,
      stroke,
      deskPen,
      tabletop,
      penKind,
      progress,
    );
  }
}

class _RenderInkPaint extends RenderProxyBox {
  _RenderInkPaint(
    this._range,
    this._opacity,
    this._stroke,
    this._deskPen,
    this._tabletop,
    this._penKind,
    this._progress,
  );

  TextRange? _range;
  double _opacity, _progress;
  CafeInkStroke? _stroke;
  ui.Image? _deskPen;
  bool _tabletop;
  CafeDeskPen? _penKind;
  static final _solidInkMask = ui.Gradient.linear(
    Offset.zero,
    const Offset(1, 0),
    const [Colors.white, Colors.white],
  );

  @override
  bool get alwaysNeedsCompositing => _range != null;

  void update(
    TextRange? range,
    double opacity,
    CafeInkStroke? stroke,
    ui.Image? deskPen,
    bool tabletop,
    CafeDeskPen? penKind,
    double progress,
  ) {
    if (_range == range &&
        _opacity == opacity &&
        _stroke == stroke &&
        _deskPen == deskPen &&
        _tabletop == tabletop &&
        _penKind == penKind &&
        _progress == progress) {
      return;
    }
    if ((_range == null) != (range == null)) markNeedsCompositingBitsUpdate();
    _range = range;
    _opacity = opacity;
    _stroke = stroke;
    _deskPen = deskPen;
    _tabletop = tabletop;
    _penKind = penKind;
    _progress = progress;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final range = _range;
    final deskPen = _deskPen;
    final editable = range == null && deskPen == null
        ? null
        : findEditable(child);
    if (range != null &&
        editable != null &&
        editable.hasSize &&
        editable.text?.codeUnitAt(range.end - 1) != null) {
      final boxes = editable.getBoxesForSelection(
        TextSelection(baseOffset: range.start, extentOffset: range.end),
      );
      if (boxes.length == 1) {
        final rect = boxes.single.toRect().shift(
          globalToLocal(editable.localToGlobal(Offset.zero)),
        );
        if (!rect.isEmpty && rect.overlaps(Offset.zero & size)) {
          final stroke = _stroke;
          final sweepX =
              rect.left + rect.width * Curves.easeOut.transform(_progress);
          final mask = layer as ShaderMaskLayer? ?? ShaderMaskLayer();
          if (_tabletop) {
            // Cover only the pending glyph. Completed letters and the
            // composing value remain visible at their original positions.
            final unwritten = stroke != null
                ? rect
                : Rect.fromLTRB(sweepX, rect.top, rect.right, rect.bottom);
            mask
              ..shader = _solidInkMask
              ..maskRect = unwritten.shift(offset)
              ..blendMode = BlendMode.dstOut;
          } else {
            mask
              ..shader = ui.Gradient.radial(
                Offset.zero,
                1,
                [Colors.white.withValues(alpha: _opacity), Colors.white],
                const [.64, 1],
                TileMode.clamp,
                (Matrix4.identity()
                      ..translateByDouble(rect.center.dx, rect.center.dy, 0, 1)
                      ..scaleByDouble(
                        rect.width * .61,
                        rect.height * .61,
                        1,
                        1,
                      ))
                    .storage,
              )
              ..maskRect = offset & size
              ..blendMode = BlendMode.dstIn;
          }
          layer = mask;
          context.pushLayer(mask, super.paint, offset);
          if (stroke != null) {
            stroke.paint(
              context.canvas,
              rect.shift(offset),
              offset & size,
              _progress,
              deskPen: deskPen,
              penKind: _penKind,
            );
          } else if (deskPen != null) {
            CafeInkStroke.paintDeskPen(
              context.canvas,
              deskPen,
              offset + Offset(sweepX, rect.bottom - rect.height * .22),
              viewport: offset & size,
            );
          } else if (_penKind?.usesAlternateTip == true) {
            CafeInkStroke.paintAlternatePen(
              context.canvas,
              _penKind!,
              offset + Offset(sweepX, rect.bottom - rect.height * .22),
              viewport: offset & size,
            );
          }
          return;
        }
      }
    }
    layer = null;
    super.paint(context, offset);
  }
}
