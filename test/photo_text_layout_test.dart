import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/source/photo_text_layout.dart';
import 'package:writing_human/source/source_scan.dart';

void main() {
  test('OCR corrects Korean ordinals and preserves photo coordinates', () {
    final photo = Uint8List.fromList([1, 2, 3]);
    final scan = SourceScan.fromPlatform(ScanImage(photo, 640, 480), [
      [
        {
          'text': '여덜 번째 문장과 아홈 번째 문장',
          'bounds': [.1, .2, .8, .3],
          'confidence': .58,
          'words': [
            {
              'text': '여덜',
              'bounds': [.1, .2, .22, .3],
              'confidence': .5,
            },
          ],
        },
        {'text': '아홈마을, 여덜과 아홈'},
        {'text': '여덟 번째와 아홉 번째'},
      ],
    ]);

    final lines = scan.paragraphs.single.lines;
    expect(lines.map((line) => line.text), [
      '여덟 번째 문장과 아홉 번째 문장',
      '아홈마을, 여덜과 아홈',
      '여덟 번째와 아홉 번째',
    ]);
    expect(scan.photo, same(photo));
    expect(lines.first.bounds, const Rect.fromLTRB(.1, .2, .8, .3));
    expect(
      lines.first.words.single.bounds,
      const Rect.fromLTRB(.1, .2, .22, .3),
    );
    expect(lines.first.needsReview, isTrue);
    expect(
      SourceScan.fromText(photo, ['여덜 번째']).paragraphs.single.text,
      '여덜 번째',
    );
  });

  test('Photo reading joins evidenced wraps and preserves rows and verse', () {
    const top = '창가의 조용한 책상에 앉아 어제 마음에 남았던 문';
    const middle = '장을 한 글자씩 또박또박 노트에 옮겨 둔 다음';
    const bottom = '그 문장을 다시 읽었다.';
    const heading = '저녁 노트';
    const verse = '여기에도 바람이 분다.\n작은 잎이 흔들린다.';
    final scan = SourceScan(Uint8List(0), const [
      ScanParagraph([
        ScanLine(heading, bounds: Rect.fromLTWH(.15, .08, .2, .035)),
      ]),
      ScanParagraph([
        ScanLine(top, bounds: Rect.fromLTWH(.1, .2, .8, .03)),
        ScanLine(middle, bounds: Rect.fromLTWH(.1, .24, .79, .03)),
        ScanLine(bottom, bounds: Rect.fromLTWH(.1, .28, .4, .03)),
      ]),
      ScanParagraph([
        ScanLine('여기에도 바람이 분다.', bounds: Rect.fromLTWH(.14, .42, .58, .03)),
        ScanLine('작은 잎이 흔들린다.', bounds: Rect.fromLTWH(.14, .46, .41, .03)),
      ]),
    ]);
    final printed = PhotoTextLayout.fromScan(scan);
    final reading = PhotoTextLayout.fromScan(scan, joinWraps: true);
    expect(printed.text, '$heading\n\n$top\n$middle\n$bottom\n\n$verse');
    expect(reading.text, '$heading\n\n$top$middle $bottom\n\n$verse');
    expect(reading.rows.map((row) => row.range.textInside(reading.text)), [
      heading,
      top,
      middle,
      bottom,
      ...verse.split('\n'),
    ]);
    final start = reading.text.indexOf('남았던');
    final end = reading.text.indexOf('또박또박');
    final range = TextRange(start: start, end: end);
    final original = reading.correspondingRange(range, printed)!;
    expect(original.textInside(printed.text), '남았던 문\n장을 한 글자씩 ');
    expect(printed.correspondingRange(original, reading), range);
  });

  test(
    'Photo reading preserves breaks near an indentation or without layout',
    () {
      const first = '창가의 조용한 책상에 앉아 어제 마음에 남았던 이야기';
      const second = '새 문단은 들여쓴 자리에서 시작합니다.';
      final scan = SourceScan(Uint8List(0), const [
        ScanParagraph([
          ScanLine(first, bounds: Rect.fromLTWH(.1, .2, .8, .03)),
          ScanLine(second, bounds: Rect.fromLTWH(.16, .24, .64, .03)),
          ScanLine('사진 좌표가 없는 줄입니다.'),
        ]),
      ]);
      expect(
        PhotoTextLayout.fromScan(scan, joinWraps: true).text,
        '$first\n$second\n사진 좌표가 없는 줄입니다.',
      );
    },
  );
}
