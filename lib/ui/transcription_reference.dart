import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;

import '../data/model.dart';
import '../source/original_readings.dart';
import '../source/transcription_comparison.dart';
import 'paper.dart';
import 'paper_word_text.dart';

/// Scrolls the selected original independently of the editable paper.
class TranscriptionReference extends StatefulWidget {
  const TranscriptionReference({
    super.key,
    required this.original,
    required this.comparison,
    this.onOpen,
    this.onDesk = false,
    this.startOffset = 0,
    this.sourceOffset = 0,
    this.endOffset,
    required this.controller,
    required this.style,
  });

  final RegisteredOriginal original;
  final TranscriptionComparison? comparison;
  final VoidCallback? onOpen;
  final bool onDesk;
  final int startOffset, sourceOffset;
  final int? endOffset;
  final TextEditingController controller;
  final TextStyle style;

  static const _verticalPadding = 4.0;

  static StrutStyle _strut(TextStyle style) =>
      StrutStyle.fromTextStyle(style, forceStrutHeight: true);

  static double heightForText({
    required TextStyle style,
    required TextScaler scaler,
    required double availableHeight,
    int maxLines = 4,
    double minimumHeight = 0,
    String? text,
    double? width,
  }) {
    if (availableHeight < minimumHeight) return 0;
    final measure = TextPainter(
      text: TextSpan(
        text: text != null && width != null
            ? wrapPaperWords(
                text,
                style: style,
                direction: TextDirection.ltr,
                scaler: scaler,
                width: width,
              )
            : text,
        style: style,
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      strutStyle: _strut(style),
    );
    final lineHeight = measure.preferredLineHeight;
    final requiredLines = text != null && width != null && width > 0
        ? (measure..layout(maxWidth: width)).computeLineMetrics().length
        : 4;
    measure.dispose();
    final padding = _verticalPadding * 2;
    final lines = ((availableHeight - padding) / lineHeight).floor().clamp(
      0,
      requiredLines.clamp(0, maxLines),
    );
    return lines == 0
        ? 0
        : math.max(minimumHeight, lineHeight * lines + padding);
  }

  @override
  State<TranscriptionReference> createState() => _TranscriptionReferenceState();
}

class _TranscriptionReferenceState extends State<TranscriptionReference> {
  final _scroll = ScrollController(keepScrollOffset: false);
  final _paragraph = GlobalKey();
  Object? _lastPosition;
  (String, TextStyle, double, TextScaler, TextDirection, Locale?)? _wrapKey;
  String _displayText = '';

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _follow(int offset, Object request) {
    if (request == _lastPosition) return;
    _lastPosition = request;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || request != _lastPosition) return;
      final paragraph = _paragraph.currentContext?.findRenderObject();
      if (paragraph is! RenderParagraph || !paragraph.hasSize) return;
      final caret = TextPosition(offset: offset);
      final top = paragraph.getOffsetForCaret(caret, Rect.zero).dy;
      final lineHeight = paragraph.getFullHeightForCaret(caret);
      final position = _scroll.position;
      final hasRoomForContext =
          !widget.onDesk && position.viewportDimension + 0.5 >= 3 * lineHeight;
      final target = (top - (hasRoomForContext ? lineHeight : 0.0)).clamp(
        0.0,
        position.maxScrollExtent,
      );
      if ((_scroll.offset - target).abs() > 0.5) _scroll.jumpTo(target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.original;
    final passage = originalHangulReading(
      source.text
          .substring(source.writingRange?.start ?? 0, source.writingRange?.end)
          .trimLeft(),
      source.citation,
    );
    if (passage.isEmpty) return const SizedBox.shrink();
    final scaler = MediaQuery.textScalerOf(context);
    final reference = DecoratedBox(
      decoration: BoxDecoration(
        border: widget.onDesk
            ? null
            : const Border(top: BorderSide(color: line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: TranscriptionReference._verticalPadding,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: _textReference(passage, scaler),
        ),
      ),
    );
    return Semantics(
      label: '따라 쓰는 원문',
      button: widget.onOpen != null,
      onTap: widget.onOpen,
      child: TextFieldTapRegion(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: widget.onOpen,
          child: reference,
        ),
      ),
    );
  }

  Widget _textReference(String passage, TextScaler scaler) => LayoutBuilder(
    builder: (context, constraints) => ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        final caret = value.selection.extentOffset.clamp(0, value.text.length);
        final committed =
            value.isComposingRangeValid && !value.composing.isCollapsed
            ? math.min(caret, value.composing.start)
            : caret;
        final comparison = widget.comparison;
        var offset = widget.sourceOffset.clamp(0, passage.length);
        if (comparison != null) {
          final start = widget.startOffset.clamp(0, value.text.length);
          final end = (widget.endOffset ?? value.text.length).clamp(
            start,
            value.text.length,
          );
          final written = value.text.substring(
            start,
            committed.clamp(start, end),
          );
          offset = (widget.sourceOffset + comparison.sourceOffsetFor(written))
              .clamp(0, passage.length);
          final next =
              (widget.sourceOffset + comparison.nextCharacterOffsetFor(written))
                  .clamp(offset, passage.length);
          _follow(next, (
            next,
            passage,
            constraints.biggest,
            scaler,
            widget.style,
            widget.onDesk,
          ));
        }
        final wrapKey = (
          passage,
          widget.style,
          constraints.maxWidth,
          scaler,
          Directionality.of(context),
          Localizations.maybeLocaleOf(context),
        );
        if (_wrapKey != wrapKey) {
          _wrapKey = wrapKey;
          _displayText = wrapReadingWords(
            context,
            passage,
            widget.style,
            constraints.maxWidth,
          );
        }
        final display = _displayText;
        return SingleChildScrollView(
          controller: _scroll,
          primary: false,
          child: RichText(
            key: _paragraph,
            textScaler: scaler,
            strutStyle: TranscriptionReference._strut(widget.style),
            text: TextSpan(
              style: widget.style,
              children: [
                TextSpan(
                  text: display.substring(0, offset),
                  semanticsLabel: display == passage
                      ? null
                      : passage.substring(0, offset),
                  style: const TextStyle(color: muted),
                ),
                TextSpan(
                  text: display.substring(offset),
                  semanticsLabel: display == passage
                      ? null
                      : passage.substring(offset),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
