import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/source/photo_lines.dart';
import 'package:writing_human/source/source_scan.dart';

void main() {
  test('Whole-page OCR drops separated folios and preserves body numbers', () {
    const first = ScanLine(
      '책을 읽으며 55편의 문장을 기억합니다.',
      bounds: Rect.fromLTWH(.12, .22, .76, .035),
    );
    const second = ScanLine(
      '겨울날의 기록을 천천히 옮겨 적습니다.',
      bounds: Rect.fromLTWH(.12, .28, .75, .035),
    );
    const third = ScanLine(
      '오랫동안 간직하고 싶은 문장입니다.',
      bounds: Rect.fromLTWH(.12, .4, .72, .035),
    );
    const inBody = ScanLine('7', bounds: Rect.fromLTWH(.12, .34, .02, .035));
    const header = ScanLine('11', bounds: Rect.fromLTWH(.84, .07, .035, .022));
    const datedEnding = ScanLine(
      '2026',
      bounds: Rect.fromLTWH(.12, .72, .07, .035),
    );
    const footer = ScanLine('12', bounds: Rect.fromLTWH(.13, .86, .035, .025));
    final photo = Uint8List.fromList([1, 2, 3]);
    final scan = SourceScan(
      photo,
      const [
        ScanParagraph([header]),
        ScanParagraph([first, second, inBody, third, datedEnding, footer]),
      ],
      width: 800,
      height: 1000,
    );

    final filtered = scan.withoutMarginPageNumbers();
    expect(filtered.paragraphs.single.lines, [
      first,
      second,
      inBody,
      third,
      datedEnding,
    ]);
    expect(filtered.photo, same(photo));
    expect((filtered.width, filtered.height), (800, 1000));
    expect(scan.paragraphs.last.lines.last, same(footer));
  });

  test('Ambiguous chapter and content numbers are retained', () {
    final photo = Uint8List(0);
    final scan = SourceScan(photo, const [
      ScanParagraph([
        ScanLine('12', bounds: Rect.fromLTWH(.48, .12, .04, .07)),
        ScanLine(
          '한 권의 책을 천천히 읽고 돌아옵니다.',
          bounds: Rect.fromLTWH(.1, .23, .8, .04),
        ),
        ScanLine(
          '읽었던 페이지에 작은 표시를 남깁니다.',
          bounds: Rect.fromLTWH(.1, .30, .8, .04),
        ),
        ScanLine(
          '오늘은 여기까지 적어 두기로 했습니다.',
          bounds: Rect.fromLTWH(.1, .72, .8, .04),
        ),
        ScanLine('2026', bounds: Rect.fromLTWH(.1, .77, .08, .04)),
      ]),
    ]);
    expect(scan.withoutMarginPageNumbers(), same(scan));
    final yearAtMargin = SourceScan(photo, const [
      ScanParagraph([
        ScanLine(
          '한 권의 책을 천천히 읽고 돌아옵니다.',
          bounds: Rect.fromLTWH(.1, .23, .8, .04),
        ),
        ScanLine(
          '읽었던 페이지에 작은 표시를 남깁니다.',
          bounds: Rect.fromLTWH(.1, .30, .8, .04),
        ),
        ScanLine(
          '오늘은 여기까지 적어 두기로 했습니다.',
          bounds: Rect.fromLTWH(.1, .4, .8, .04),
        ),
        ScanLine('2026', bounds: Rect.fromLTWH(.1, .92, .08, .027)),
      ]),
    ]);
    expect(yearAtMargin.withoutMarginPageNumbers(), same(yearAtMargin));
    final unknown = SourceScan.fromText(photo, [
      '첫 문장',
      '둘째 문장',
      '셋째 문장',
      '12',
    ]);
    expect(unknown.withoutMarginPageNumbers(), same(unknown));
    final short = SourceScan(photo, const [
      ScanParagraph([
        ScanLine('짧은 구절 하나를 옮겨 적습니다.', bounds: Rect.fromLTWH(.1, .2, .8, .04)),
        ScanLine('12', bounds: Rect.fromLTWH(.1, .9, .03, .03)),
      ]),
    ]);
    expect(short.withoutMarginPageNumbers(), same(short));
  });

  test('Original photo focus picks only lines inside the selected range', () {
    const original = RegisteredOriginal(
      'o',
      '머리말\n둘째 줄\n셋째 줄',
      photoId: 'test-photo',
      isFullPage: true,
      writingRange: PencilMark(4, 8),
      photoLines: [
        OriginalPhotoLine(PencilMark(0, 3), 500, 500, 9500, 1500),
        OriginalPhotoLine(PencilMark(4, 8), 2200, 4400, 8000, 4800),
        OriginalPhotoLine(PencilMark(9, 13), 1000, 8900, 9000, 9200),
      ],
    );
    final focus = originalPhotoPreviewRegion(original)!;
    expect(focus[0], closeTo(.208, .0001));
    expect(focus[1], closeTo(.428, .0001));
    expect(focus[2], closeTo(.812, .0001));
    expect(focus[3], closeTo(.492, .0001));
    final manual = original.withDetails(
      writingRange: original.writingRange,
      reflection: null,
      photoRegion: const [.2, .3, .7, .8],
    );
    expect(originalPhotoPreviewRegion(manual), [.2, .3, .7, .8]);
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'A selected passage keeps more of the original pixels for OCR',
    () async {
      final recorder = PictureRecorder();
      Canvas(recorder).drawColor(const Color(0xff292929), BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(4000, 1600);
      final bytes = (await image.toByteData(
        format: ImageByteFormat.png,
      ))!.buffer.asUint8List();
      image.dispose();
      picture.dispose();

      const region = Rect.fromLTRB(.25, .25, .75, .5);
      final normal = await ScanImage.decode(bytes, region: region);
      final detailed = await ScanImage.decode(
        bytes,
        region: region,
        preserveRegionDetail: true,
      );
      final whole = await ScanImage.decode(bytes, preserveRegionDetail: true);

      expect((normal.width, normal.height), (1200, 240));
      expect((detailed.width, detailed.height), (1800, 360));
      expect((whole.width, whole.height), (2400, 960));
    },
  );
}
