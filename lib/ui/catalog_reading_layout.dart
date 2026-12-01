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

  String pageText(CatalogReadingPage page) => text
      .substring(page.start, page.end)
      .replaceFirst(RegExp(r'^\n+'), '')
      .replaceFirst(RegExp(r'\n+$'), '');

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
    final starts = <int>[0];
    final tops = <double>[0];
    try {
      for (final line in painter.computeLineMetrics().skip(1)) {
        final top = line.baseline - line.ascent;
        final position = painter.getPositionForOffset(
          Offset(line.left + line.width / 2, top + line.height / 2),
        );
        final offset = painter.getLineBoundary(position).start;
        if (offset <= starts.last || offset >= block.length) continue;
        starts.add(offset);
        tops.add(top);
      }
      tops.add(painter.height);
    } finally {
      painter.dispose();
    }
    starts.add(end - start);

    final hasArt = illustration != null && artHeight >= 36;
    final last = starts.length - 1;
    for (var first = 0; first < last;) {
      var next = first + 1;
      while (next < last && tops[next + 1] - tops[first] <= height) {
        next++;
      }
      if (hasArt && next > first + 1) {
        final textHeight = height - artHeight - artGap;
        if (next < last || tops[last] - tops[first] > textHeight) {
          // Keep the end of the scene with its art, even when the paragraph
          // was about to break after only one remaining line.
          final earliest = math.max(first + 1, last - 6);
          var artStart = last - 1;
          while (artStart > earliest &&
              tops[last] - tops[artStart - 1] <= textHeight) {
            artStart--;
          }
          next = math.min(next, artStart);
        }
      }
      pages.add((
        start: start + starts[first],
        end: start + starts[next],
        illustration: hasArt && next == last ? illustration : null,
      ));
      first = next;
    }
  }
}
