import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../source/catalog_full_work.dart';

typedef CatalogReadingPage = ({int start, int end, String? illustration});

class CatalogReadingLayout {
  CatalogReadingLayout(
    FullWorkChapter chapter, {
    required double width,
    required double height,
    required TextStyle style,
    required TextScaler scaler,
    required TextDirection direction,
  }) : text = chapter.paragraphs.join('\n\n'),
       artHeight = math.min(150, math.max(0, height * .35)) {
    var start = 0;
    var end = 0;
    for (final (index, paragraph) in chapter.paragraphs.indexed) {
      end += paragraph.length;
      if (index < chapter.paragraphs.length - 1) end += 2;
      final art = chapter.illustrations[index];
      if (art == null && index < chapter.paragraphs.length - 1) continue;
      _addBlock(
        start,
        end,
        art,
        width: width,
        height: height,
        style: style,
        scaler: scaler,
        direction: direction,
      );
      start = end;
    }
    if (pages.isEmpty) pages.add((start: 0, end: 0, illustration: null));
  }

  final String text;
  final double artHeight;
  final pages = <CatalogReadingPage>[];
  static const artGap = 12.0;

  int pageAt(int offset) {
    var low = 0;
    var high = pages.length;
    while (low + 1 < high) {
      final middle = (low + high) ~/ 2;
      if (pages[middle].start <= offset) {
        low = middle;
      } else {
        high = middle;
      }
    }
    return low;
  }

  TextRange pageTextRange(CatalogReadingPage page) {
    var start = page.start;
    var end = page.end;
    while (start < end && text.codeUnitAt(start) == 10) {
      start++;
    }
    while (end > start && text.codeUnitAt(end - 1) == 10) {
      end--;
    }
    return TextRange(start: start, end: end);
  }

  String pageText(CatalogReadingPage page) {
    final range = pageTextRange(page);
    return text.substring(range.start, range.end);
  }

  void _addBlock(
    int start,
    int end,
    String? illustration, {
    required double width,
    required double height,
    required TextStyle style,
    required TextScaler scaler,
    required TextDirection direction,
  }) {
    final block = text.substring(start, end).trimRight();
    if (block.isEmpty) return;
    final painter = TextPainter(
      text: TextSpan(text: block, style: style),
      textDirection: direction,
      textScaler: scaler,
      textWidthBasis: TextWidthBasis.parent,
    )..layout(maxWidth: math.max(1, width));
    try {
      final lines = painter.computeLineMetrics();
      final tops = [
        0.0,
        for (final line in lines.skip(1)) line.baseline - line.ascent,
        painter.height,
      ];
      final hasArt = illustration != null && artHeight >= 36;
      final last = lines.length;
      var first = 0;
      var startOffset = start;
      while (first < last) {
        var next = first + 1;
        while (next < last && tops[next + 1] - tops[first] <= height) {
          next++;
        }
        if (hasArt && next > first + 1) {
          final textHeight = height - artHeight - artGap;
          if (next < last || tops[last] - tops[first] > textHeight) {
            // Keep the end of the scene with its art.
            final earliest = math.max(first + 1, last - 6);
            var artStart = last - 1;
            while (artStart > earliest &&
                tops[last] - tops[artStart - 1] <= textHeight) {
              artStart--;
            }
            next = math.min(next, artStart);
          }
        }

        // TextPainter's hit testing can traverse an entire shaped text block.
        // Look up an offset only when a line is chosen to start a new page.
        var endOffset = end;
        while (next < last) {
          final line = lines[next];
          final position = painter.getPositionForOffset(
            Offset(line.left + line.width / 2, tops[next] + line.height / 2),
          );
          final candidate = start + painter.getLineBoundary(position).start;
          if (candidate > startOffset && candidate < end) {
            endOffset = candidate;
            break;
          }
          next++;
        }
        pages.add((
          start: startOffset,
          end: endOffset,
          illustration: hasArt && next == last ? illustration : null,
        ));
        first = next;
        startOffset = endOffset;
      }
    } finally {
      painter.dispose();
    }
  }
}
