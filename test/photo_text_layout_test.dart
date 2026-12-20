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
    final printed = PhotoTextLayout.fromScan(scan, joinWraps: false);
    final reading = PhotoTextLayout.fromScan(scan);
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

  test('Default reading rejoins uncertain OCR rows and short endings', () {
    const first = '이 책은 삶의 의미와 시간에 관하여 다룬 짧';
    const second = '음에 관한 이야기에서 배울 수 있는 핵';
    const third = '심 사유를 한 문단에 정리하고 있다';
    const fourth = '.';
    final scan = SourceScan(Uint8List(0), const [
      ScanParagraph([
        ScanLine(
          first,
          confidence: .45,
          bounds: Rect.fromLTWH(.1, .2, .8, .03),
        ),
        ScanLine(
          second,
          confidence: .5,
          bounds: Rect.fromLTWH(.1, .24, .76, .03),
        ),
        ScanLine(third, bounds: Rect.fromLTWH(.1, .28, .79, .03)),
        ScanLine(fourth, bounds: Rect.fromLTWH(.1, .32, .023, .03)),
      ]),
      ScanParagraph([
        ScanLine('다음 문단은 여기서 시작합니다.', bounds: Rect.fromLTWH(.14, .4, .65, .03)),
      ]),
    ]);
    final reading = PhotoTextLayout.fromScan(scan);
    final printed = PhotoTextLayout.fromScan(scan, joinWraps: false);
    expect(reading.text, '$first$second$third$fourth\n\n다음 문단은 여기서 시작합니다.');
    expect(reading.rows.map((row) => row.range.textInside(reading.text)), [
      first,
      second,
      third,
      fourth,
      '다음 문단은 여기서 시작합니다.',
    ]);
    final start = reading.text.indexOf('짧음에');
    final range = TextRange(start: start, end: start + 3);
    expect(
      reading.correspondingRange(range, printed)!.textInside(printed.text),
      '짧\n음에',
    );
  });

  test('A prose continuation informs the preceding incomplete OCR block', () {
    const first = '이 책은 삶이 지닌 의미와 시간의 짧';
    const second = '음에 관한 책이며 중요한 생각과 핵';
    const third = '심을 차분하게 이야기한다.';
    final scan = SourceScan(Uint8List(0), const [
      ScanParagraph([
        ScanLine(first, bounds: Rect.fromLTWH(.1, .2, .8, .03)),
        ScanLine(second, bounds: Rect.fromLTWH(.1, .24, .79, .03)),
      ]),
      ScanParagraph([ScanLine(third, bounds: Rect.fromLTWH(.1, .28, .6, .03))]),
    ]);
    expect(PhotoTextLayout.fromScan(scan).text, '$first$second$third');
  });

  test('Adjacent OCR blocks join only at a shared prose margin', () {
    const first = '한 편을 읽고 나서 잠시 멈춰 자신의 마음을';
    const last = '돌아본다.';
    final scan = SourceScan(Uint8List(0), const [
      ScanParagraph([ScanLine(first, bounds: Rect.fromLTWH(.1, .2, .8, .03))]),
      ScanParagraph([ScanLine(last, bounds: Rect.fromLTWH(.1, .24, .2, .03))]),
      ScanParagraph([
        ScanLine('새 문단을 시작한다.', bounds: Rect.fromLTWH(.14, .29, .5, .03)),
      ]),
    ]);
    expect(PhotoTextLayout.fromScan(scan).text, '$first $last\n\n새 문단을 시작한다.');
  });

  test('A cropped prose passage can reflow before a sentence ends', () {
    const first = '긴 여행을 마치고 가까스로 집으로 돌아온 뒤 창가에 앉아 한';
    const last = '문장을 떠올리며';
    final scan = SourceScan(Uint8List(0), const [
      ScanParagraph([
        ScanLine(first, bounds: Rect.fromLTWH(.1, .2, .8, .03)),
        ScanLine(last, bounds: Rect.fromLTWH(.1, .24, .35, .03)),
      ]),
    ]);
    expect(PhotoTextLayout.fromScan(scan).text, '$first $last');
  });

  test('Tilted prose uses the local margin and actual line spacing', () {
    // Wide tilted rows have much taller axis-aligned bounds than their ink.
    // The left edge also drifts slightly down the photographed page.
    const before = '창가에 앉아 한참 동안 읽다가 조용히 책을 덮었다.';
    const paragraphStart = '고요한 시간은 오래 기억하고 싶은 사람에게 돌아온다.';
    const wrapped = '멈추고 싶을 때 잠시 자신에게 돌아오라는 말을 건넨';
    const continued = '다. 긴 여행에서 돌아온 사람은 잠시 쉬었다가, 오늘';
    const last = '우리의 마음을 다시 돌아보기로 했다.';
    final scan = SourceScan(Uint8List(0), [
      ScanParagraph([
        _tiltedRow(before, const Rect.fromLTRB(.198, .580, .758, .680), .09),
        _tiltedRow(
          paragraphStart,
          const Rect.fromLTRB(.224, .635, .819, .723),
          .08,
        ),
        _tiltedRow(wrapped, const Rect.fromLTRB(.202, .654, .821, .776), .13),
        _tiltedRow(continued, const Rect.fromLTRB(.204, .707, .816, .816), .12),
        _tiltedRow(last, const Rect.fromLTRB(.208, .743, .601, .829), .13),
        const ScanLine('12', bounds: Rect.fromLTRB(.225, .922, .255, .936)),
      ]),
    ]);

    final reading = PhotoTextLayout.fromScan(scan);
    final printed = PhotoTextLayout.fromScan(scan, joinWraps: false);
    expect(
      reading.text,
      '$before\n$paragraphStart $wrapped$continued $last\n12',
    );
    expect(
      printed.text,
      '$before\n$paragraphStart\n$wrapped\n$continued\n$last\n12',
    );
    expect(reading.rows.map((row) => row.range.textInside(reading.text)), [
      before,
      paragraphStart,
      wrapped,
      continued,
      last,
      '12',
    ]);
    final range = TextRange(
      start: reading.text.indexOf('건넨'),
      end: reading.text.indexOf('우리의') + '우리의'.length,
    );
    final onPhoto = reading.correspondingRange(range, printed)!;
    expect(onPhoto.textInside(printed.text), '건넨\n$continued\n우리의');
    expect(printed.correspondingRange(onPhoto, reading), range);
  });

  test('A Korean place expression survives a printed word break', () {
    const first = '기억에 남았던 문장은 아무 데';
    const last = '나 펼쳐 다시 읽어도 좋다.';
    final scan = SourceScan(Uint8List(0), const [
      ScanParagraph([
        ScanLine(first, bounds: Rect.fromLTRB(.1, .2, .9, .23)),
        ScanLine(last, bounds: Rect.fromLTRB(.1, .24, .56, .27)),
      ]),
    ]);
    expect(PhotoTextLayout.fromScan(scan).text, '$first$last');
  });

  test('Independent Korean words stay spaced at a printed line break', () {
    const first = '오래도록 간직하고 싶었던 소중한 것들은 모두';
    const last = '다.';
    final scan = SourceScan(Uint8List(0), const [
      ScanParagraph([
        ScanLine(first, bounds: Rect.fromLTRB(.1, .2, .9, .23)),
        ScanLine(last, bounds: Rect.fromLTRB(.1, .24, .16, .27)),
      ]),
    ]);
    expect(PhotoTextLayout.fromScan(scan).text, '$first $last');
  });

  test('A small drift in the left margin is distinct from an indentation', () {
    const preceding = '한때의 기억을 작은 종이에 적어 두었으니';
    const first = '함께 걸었던 수많은 날들에 관한 이야기를 오늘';
    const second = '차분한 마음으로 다시 한 줄 한 줄씩 옮겼다.';
    const third = '다음 문단의 시작은 한 글자 들여쓴다.';
    final scan = SourceScan(Uint8List(0), const [
      ScanParagraph([
        ScanLine(preceding, bounds: Rect.fromLTRB(.1, .16, .9, .19)),
        ScanLine(first, bounds: Rect.fromLTRB(.113, .2, .9, .23)),
        ScanLine(second, bounds: Rect.fromLTRB(.12, .24, .9, .27)),
        ScanLine(third, bounds: Rect.fromLTRB(.16, .28, .8, .31)),
      ]),
    ]);
    expect(
      PhotoTextLayout.fromScan(scan).text,
      '$preceding $first $second\n$third',
    );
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

ScanLine _tiltedRow(String text, Rect bounds, double slope) {
  final words = text.split(' ');
  final wordHeight = bounds.height - slope.abs() * bounds.width;
  return ScanLine(
    text,
    bounds: bounds,
    words: [
      for (final (index, word) in words.indexed)
        ScanWord(
          word,
          Rect.fromCenter(
            center: Offset(
              bounds.left + (index + .5) * bounds.width / words.length,
              bounds.center.dy +
                  slope * ((index + .5) / words.length - .5) * bounds.width,
            ),
            width: bounds.width / words.length * .8,
            height: wordHeight,
          ),
          null,
        ),
    ],
  );
}
