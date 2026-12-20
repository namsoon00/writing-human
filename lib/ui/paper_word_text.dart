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
