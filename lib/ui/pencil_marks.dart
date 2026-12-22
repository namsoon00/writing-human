import 'package:flutter/material.dart';
import '../data/model.dart';
import 'book_detail_design.dart';
import 'paper.dart' show writingInkDecoration;
import 'paper_word_text.dart';

/// Paints the saved range behind the glyphs using Flutter's text layout.
TextStyle passageWashStyle(BookDetailChoice choice) => TextStyle(
  backgroundColor: BookDetailDesign.color(BookDetailKind.pencil, choice)
      .withValues(
        alpha: switch (choice.variant) {
          1 => .26,
          2 => .34,
          _ => .18,
        },
      ),
);

/// Keeps Flutter's composing underline and the user's annotations in a single
/// span tree. It only reads TextEditingValue; no listener rewrites IME state.
TextSpan pencilTextSpan({
  required TextEditingValue value,
  String? displayText,
  required List<PencilMark> marks,
  TextStyle? style,
  List<WritingInkRun> inkRuns = const [],
  double inkSize = 20,
  bool withComposing = false,
  BookDetailChoice choice = const BookDetailChoice(),
}) {
  assert(displayText == null || displayText.length == value.text.length);
  final composing =
      withComposing &&
      value.isComposingRangeValid &&
      !value.composing.isCollapsed;
  final boundaries = <int>{
    0,
    value.text.length,
    for (final m in marks) ...[
      m.start.clamp(0, value.text.length),
      m.end.clamp(0, value.text.length),
    ],
    for (final run in inkRuns) ...[
      run.start.clamp(0, value.text.length),
      run.end.clamp(0, value.text.length),
    ],
    if (composing) ...[value.composing.start, value.composing.end],
  }.toList()..sort();
  var runIndex = 0;
  final styles = <WritingInk, TextStyle>{};
  final spans = <TextSpan>[];
  for (var i = 0; i + 1 < boundaries.length; i++) {
    final start = boundaries[i], end = boundaries[i + 1];
    while (runIndex < inkRuns.length && inkRuns[runIndex].end <= start) {
      runIndex++;
    }
    TextStyle? paint;
    if (runIndex < inkRuns.length && inkRuns[runIndex].start <= start) {
      final ink = inkRuns[runIndex].ink;
      paint = styles.putIfAbsent(ink, () => writingInkDecoration(ink, inkSize));
    }
    if (composing &&
        start >= value.composing.start &&
        end <= value.composing.end) {
      paint = (paint ?? const TextStyle()).copyWith(
        decoration: TextDecoration.underline,
      );
    } else if (choice.enabled &&
        marks.any((m) => m.start <= start && m.end >= end)) {
      final wash = passageWashStyle(choice);
      paint = paint?.merge(wash) ?? wash;
    }
    final original = value.text.substring(start, end);
    final display = displayText?.substring(start, end) ?? original;
    spans.add(
      TextSpan(
        text: display,
        style: paint,
        semanticsLabel: display == original ? null : original,
      ),
    );
  }
  return TextSpan(style: style, children: spans);
}

class PencilTextController extends TextEditingController {
  PencilTextController({
    required TextEditingValue value,
    required this.annotatedText,
    required this.marks,
    this.choice = const BookDetailChoice(),
    this.showComposingUnderline = true,
    this.inkRuns = const [],
    this.ink = (pen: WritingPenPreset.hexagonal, color: 0),
    this.annotatedSelection = const TextSelection.collapsed(offset: -1),
  }) : super.fromValue(value);
  String annotatedText;
  List<PencilMark> marks;
  BookDetailChoice choice;
  bool showComposingUnderline;
  List<WritingInkRun> inkRuns;
  WritingInk ink;
  TextSelection annotatedSelection;
  double wrapWidth = 0;
  (String, TextStyle?, double, TextScaler, TextDirection, Locale?)? _wrapKey;
  String? _displayText;

  String displayText(BuildContext context, TextStyle? style) {
    final key = (
      text,
      style,
      wrapWidth,
      MediaQuery.textScalerOf(context),
      Directionality.of(context),
      Localizations.maybeLocaleOf(context),
    );
    if (key != _wrapKey) {
      _wrapKey = key;
      _displayText = wrapReadingWords(context, text, style, wrapWidth);
    }
    return _displayText!;
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) => pencilTextSpan(
    value: value,
    displayText: displayText(context, style),
    marks: PencilMark.afterEdit(annotatedText, text, marks),
    style: style,
    inkRuns: WritingInkRun.afterEdit(
      annotatedText,
      text,
      inkRuns,
      ink,
      previousStart: annotatedSelection.start,
      previousEnd: annotatedSelection.end,
      caret: selection.isCollapsed ? selection.extentOffset : null,
    ),
    inkSize: style?.fontSize ?? 20,
    withComposing: withComposing && showComposingUnderline,
    choice: choice,
  );
}
