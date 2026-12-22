import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:writing_human/source/screenshot_text_region.dart';
import 'package:writing_human/source/source_scan.dart';
import 'package:writing_human/source/photo_text_layout.dart';

Uint8List card({required bool dark, bool contrasting = true}) {
  final background = dark ? 242 : 28;
  final paper = dark ? 31 : 248;
  final frame = image.Image(width: 300, height: 660);
  image.fill(frame, color: image.ColorRgb8(background, background, background));
  if (contrasting) {
    image.fillRect(
      frame,
      x1: 0,
      y1: 264,
      x2: 299,
      y2: 434,
      color: image.ColorRgb8(paper, paper, paper),
    );
  }
  for (var y = 295; y < 420; y += 23) {
    // Narrow, irregular strokes stand in for the content and preserve the
    // rectangular background without using a real copyrighted screenshot.
    for (var x = 90; x < 210; x += 12) {
      image.fillRect(
        frame,
        x1: x,
        y1: y,
        x2: x + 5,
        y2: y + 6,
        color: image.ColorRgb8(background, background, background),
      );
    }
  }
  return image.encodePng(frame, level: 0);
}

ScanLine line(String text, double y, double width) =>
    ScanLine(text, bounds: Rect.fromLTWH(.5 - width / 2, y, width, .04));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'finds contrasting light and dark cards in portrait screenshots',
    () async {
      for (final dark in [false, true]) {
        final bounds = await screenshotPanel(card(dark: dark));
        expect(bounds, isNotNull);
        expect(bounds!.top, closeTo(.4, .015));
        expect(bounds.bottom, closeTo(.66, .015));
      }
      expect(
        await screenshotPanel(card(dark: false, contrasting: false)),
        isNull,
      );
    },
  );

  test(
    'uses isolated heading and author as a citation and preserves poem rows',
    () {
      final bytes = card(dark: false);
      final scan = SourceScan(bytes, [
        ScanParagraph([line('저녁', .12, .09)]),
        ScanParagraph([line('고요한 길을 걷는다', .24, .42)]),
        ScanParagraph([line('작은 바람이 지나간다', .34, .47)]),
        ScanParagraph([line('마음에 빛이 남는다', .44, .42)]),
        ScanParagraph([line('김가람', .75, .12)]),
      ]);
      final reading = readScreenshotPanel(
        scan,
        const Rect.fromLTRB(0, .4, 1, .66),
      );
      expect(reading.citation, '저녁 · 김가람');
      expect(reading.printedLines, isTrue);
      expect(
        PhotoTextLayout.fromScan(reading.scan, joinWraps: false).text,
        '고요한 길을 걷는다\n작은 바람이 지나간다\n마음에 빛이 남는다',
      );
      expect(reading.scan.photo, same(bytes));
      expect(
        reading.scan.paragraphs.single.lines.first.bounds,
        scan.paragraphs[1].lines.single.bounds,
      );
      final ambiguous = SourceScan(bytes, [
        ScanParagraph([
          ...scan.paragraphs.take(4).expand((p) => p.lines),
          line('그리움', .48, .12),
        ]),
      ]);
      expect(readScreenshotPanel(ambiguous, reading.region!).citation, isNull);
    },
  );

  test(
    'removes detached card-border and volume-control glyphs before identifying metadata',
    () {
      final bytes = card(dark: false);
      final rows = [
        const ScanLine(
          '은 |',
          bounds: Rect.fromLTRB(.06, 0, .99, .15),
          words: [
            ScanWord('은', Rect.fromLTRB(.06, .03, .10, .08), null),
            ScanWord('|', Rect.fromLTRB(.98, 0, .99, .15), null),
          ],
        ),
        line('저녁 1', .20, .08),
        line('고요한 길을 걷는다', .30, .28),
        line('작은 바람이 지나간다', .40, .31),
        line('마음에 빛이 남는다', .50, .28),
        const ScanLine(
          '김가람    『',
          bounds: Rect.fromLTRB(.46, .73, .96, .91),
          words: [
            ScanWord('김', Rect.fromLTRB(.46, .73, .49, .78), null),
            ScanWord('가', Rect.fromLTRB(.49, .73, .52, .78), null),
            ScanWord('람', Rect.fromLTRB(.52, .73, .54, .78), null),
            ScanWord('『', Rect.fromLTRB(.89, .79, .96, .91), null),
          ],
        ),
      ];
      final scan = SourceScan(bytes, [ScanParagraph(rows)]);
      final reading = readScreenshotPanel(
        scan,
        const Rect.fromLTRB(0, .4, 1, .66),
      );
      expect(reading.citation, '저녁 1 · 김가람');
      expect(reading.scan.paragraphs.single.lines, rows.sublist(2, 5));
      expect(reading.unseparatedScan!.paragraphs.single.lines.last.text, '김가람');
    },
  );

  test(
    'removes browser chrome with explicit screen cues and preserves unknown lines',
    () {
      final bytes = card(dark: false, contrasting: false);
      final body = [
        line('첫 문장을 읽습니다.', .28, .65),
        line('둘째 문장을 읽습니다.', .38, .65),
        line('끝에 남긴 문장', .77, .45),
      ];
      final scan = SourceScan(
        bytes,
        [
          ScanParagraph([
            line('7:01 5G', .025, .14),
            line('m.blog.naver.com', .12, .5),
          ]),
          ScanParagraph(body),
          ScanParagraph([line('블로그 · 게시물 설명', .88, .6)]),
        ],
        width: 300,
        height: 660,
      );
      final reading = readScreenshotChrome(scan);
      expect(reading.automatic, isTrue);
      expect(reading.scan.paragraphs.single.lines, body);
      expect(reading.scan.photo, same(bytes));
      final ordinary = SourceScan(
        bytes,
        [
          ScanParagraph([line('7:01', .02, .08), ...body]),
        ],
        width: 300,
        height: 660,
      );
      expect(readScreenshotChrome(ordinary).scan, same(ordinary));
      final misread = SourceScan(
        bytes,
        [
          ScanParagraph([
            line('7:01', .02, .08),
            line('07.8×300016.0017□', .10, .45),
          ]),
          ScanParagraph(body),
          ScanParagraph([line('블로그 ㆍ게시물 설명', .9, .6)]),
        ],
        width: 300,
        height: 660,
      );
      expect(readScreenshotChrome(misread).scan.paragraphs.single.lines, body);
    },
  );
}
