import 'package:flutter/material.dart';

/// Keep short UI labels and cover titles at Korean word boundaries whenever
/// a whole word fits. Very long individual words retain normal text wrapping.
class PaperWordText extends StatelessWidget {
  const PaperWordText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.fitWords = false,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool fitWords;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final effectiveStyle = DefaultTextStyle.of(context).style.merge(style);
      final fitShortWords =
          fitWords &&
          RegExp(
            r'\S+',
          ).allMatches(text).every((word) => word.group(0)!.length <= 8);
      final painter = TextPainter(
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      );
      String wrapParagraph(String paragraph) {
        if (!constraints.hasBoundedWidth || !paragraph.contains(' ')) {
          return paragraph;
        }
        painter.text = TextSpan(text: paragraph, style: effectiveStyle);
        painter.layout(maxWidth: constraints.maxWidth);
        final splitsWord = RegExp(r'\S+').allMatches(paragraph).any((word) {
          final line = painter.getLineBoundary(
            TextPosition(offset: word.start),
          );
          return line.end < word.end;
        });
        if (!splitsWord && !fitShortWords) return paragraph;
        final words = paragraph.split(' ');
        final lines = <String>[];
        var line = words.first;
        for (final word in words.skip(1)) {
          final candidate = '$line $word';
          painter.text = TextSpan(text: candidate, style: effectiveStyle);
          painter.layout();
          if (line.isNotEmpty && painter.width > constraints.maxWidth) {
            lines.add(line);
            line = word;
          } else {
            line = candidate;
          }
        }
        return [...lines, line].join('\n');
      }

      final wrapped = text.split('\n').map(wrapParagraph).join('\n');
      painter.dispose();
      final label = Text(
        wrapped,
        semanticsLabel: wrapped == text ? null : text,
        style: style,
        softWrap: !fitShortWords,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
      return fitShortWords
          ? FittedBox(fit: BoxFit.scaleDown, child: label)
          : label;
    },
  );
}

/// Reflow reading text without changing its UTF-16 offsets or hard line breaks.
/// Only existing horizontal spaces become display line breaks, so highlights
/// and a selected transcription position still refer to the original string.
String wrapReadingWords(
  BuildContext context,
  String text,
  TextStyle? style,
  double width,
) => wrapPaperWords(
  text,
  style: DefaultTextStyle.of(context).style.merge(style),
  direction: Directionality.of(context),
  scaler: MediaQuery.textScalerOf(context),
  locale: Localizations.maybeLocaleOf(context),
  width: width,
);

/// Use the same display offsets in the editor, its previews and the guide.
/// [firstLineOccupied] accounts for the part of a guide line already written.
String wrapPaperWords(
  String text, {
  required TextStyle style,
  required TextDirection direction,
  required TextScaler scaler,
  Locale? locale,
  required double width,
  double firstLineOccupied = 0,
}) {
  if (!width.isFinite || width <= 0 || !_hangul.hasMatch(text)) return text;
  final painter = TextPainter(
    textDirection: direction,
    textScaler: scaler,
    locale: locale,
  );
  void layout(
    String value, {
    double maxWidth = double.infinity,
    double occupied = 0,
  }) {
    painter.text = TextSpan(
      style: style,
      children: [
        if (occupied > 0) const WidgetSpan(child: SizedBox.shrink()),
        TextSpan(text: value),
      ],
    );
    painter.setPlaceholderDimensions([
      if (occupied > 0)
        PlaceholderDimensions(
          size: Size(occupied, 0),
          alignment: PlaceholderAlignment.bottom,
        ),
    ]);
    painter.layout(maxWidth: maxWidth);
  }

  String wrapLine(String line, double occupied) {
    final words = _readingWord.allMatches(line).toList();
    if (words.isEmpty || (words.length == 1 && occupied == 0)) return line;
    layout(line, maxWidth: width, occupied: occupied);
    final shift = occupied > 0 ? 1 : 0;
    final splitsWord = words.any((word) {
      final boundary = painter.getLineBoundary(
        TextPosition(offset: word.start + shift),
      );
      return boundary.end < word.end + shift &&
          _hangul.hasMatch(word.group(0)!);
    });
    if (!splitsWord) return line;

    final breaks = <int>[];
    var start = 0;
    // The first word may be the continuation of a partially typed word.
    // Move it only if there is an existing separating space before it.
    final first = occupied > 0 && words.first.start > 0 ? 0 : 1;
    for (final word in words.skip(first)) {
      layout(line.substring(start, word.end));
      if (painter.width + occupied > width) {
        breaks.add(word.start - 1);
        start = word.start;
        occupied = 0;
      }
    }
    final result = StringBuffer();
    var previous = 0;
    for (final index in breaks) {
      result.write(line.substring(previous, index));
      result.write('\n');
      previous = index + 1;
    }
    result.write(line.substring(previous));
    return result.toString();
  }

  try {
    final lines = text.split('\n');
    return [
      for (final (index, line) in lines.indexed)
        wrapLine(line, index == 0 ? firstLineOccupied.clamp(0.0, width) : 0),
    ].join('\n');
  } finally {
    painter.dispose();
  }
}

final _hangul = RegExp(r'[가-힣ᄀ-ᇿㄱ-ㆎ]');
final _readingWord = RegExp(r'[^ \t\r]+');
