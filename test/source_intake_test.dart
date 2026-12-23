import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as image;
import 'package:writing_human/data/library_backup.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/original_photo_store.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/source/camera_page.dart';
import 'package:writing_human/source/photo_lines.dart';
import 'package:writing_human/source/photo_content_analysis.dart';
import 'package:writing_human/source/source_intake.dart';
import 'package:writing_human/source/representative_shelf.dart';
import 'package:writing_human/ui/catalog_full_work_page.dart';
import 'package:writing_human/ui/source_search.dart';
import 'package:writing_human/source/source_scan.dart';
import 'package:writing_human/source/originals.dart';
import 'package:writing_human/source/transcription_comparison.dart';
import 'package:writing_human/ui/transcription_seal.dart';
import 'package:writing_human/ui/collection_sheet.dart';
import 'package:writing_human/ui/catalog_work_row.dart';
import 'package:writing_human/ui/work_illustration.dart';
import 'package:writing_human/ui/book_details.dart';
import 'package:writing_human/ui/book_detail_design.dart';
import 'package:writing_human/ui/paper.dart';
import 'package:writing_human/ui/paper_panel.dart';
import 'package:writing_human/ui/photo_excerpt_paper.dart';
import 'package:writing_human/ui/photo_content_review.dart';
import 'package:writing_human/ui/photo_original_paper.dart';
import 'package:writing_human/ui/original_list_item.dart';
import 'package:writing_human/ui/original_photo.dart';
import 'package:writing_human/ui/reading_details.dart';
import 'package:writing_human/ui/source_import_sheet.dart';
import 'package:writing_human/ui/notebook_photo_import.dart';
import 'package:writing_human/ui/notebook_photo_panel.dart';
import 'package:writing_human/data/writing_export.dart';
import 'package:writing_human/ui/source_intake_home.dart';
import 'package:writing_human/ui/source_reading.dart';
import 'package:writing_human/ui/writing_chrome.dart';
import 'package:writing_human/ui/writing_pen.dart';
import 'package:writing_human/ui/transcription_guide.dart';

import 'widget_test.dart' show MemoryStore;

final sourceField = find.byKey(const ValueKey('source-text'));
final photoPaper = find.byKey(const ValueKey('photo-original-paper'));
final photoCorrection = find.descendant(
  of: find.byType(PhotoOriginalCorrection),
  matching: find.byType(EditableText),
);

String photoDraft(WidgetTester tester) {
  final paper = tester.widget<Text>(photoPaper);
  return paper.data ?? paper.textSpan!.toPlainText();
}

Offset photoCharacter(WidgetTester tester, int start, {int length = 1}) {
  final text = tester.renderObject<RenderParagraph>(photoPaper);
  final box = text
      .getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + length),
      )
      .first;
  return text.localToGlobal(box.toRect().center);
}

Future<void> chooseAllPhotoText(WidgetTester tester) async {
  final all = find.text('전체 선택');
  await tester.ensureVisible(all);
  await tester.tap(all);
  await tester.pumpAndSettle();
}

Future<void> correctPhoto(WidgetTester tester, String text) async {
  await tester.tap(find.text('글 고치기'));
  await tester.pumpAndSettle();
  await tester.enterText(photoCorrection, text);
  await tester.pumpAndSettle();
}

final bodyField = find.byKey(const ValueKey('page-text'), skipOffstage: false);
final confirm = find.byKey(const ValueKey('source-confirm'));
final sourceCitation = find.byKey(const ValueKey('original-citation'));
final place = find.byKey(const ValueKey('writing-originals'));
final reading = find.byType(SourceReading);
final readingText = find.byKey(const ValueKey('source-reading-text'));

void expectReadingDisplay(Text rendered, String original) {
  final display = rendered.data ?? rendered.textSpan!.toPlainText();
  expect(rendered.semanticsLabel ?? display, original);
  expect(display.length, original.length);
  for (var i = 0; i < original.length; i++) {
    expect(display[i], original[i] == ' ' ? anyOf(' ', '\n') : original[i]);
  }
}

void expectFeaturedPoem(WidgetTester tester) {
  final quote = tester.widget<Text>(
    find.byKey(const ValueKey('catalog-reading-quote')),
  );
  final source = quote.semanticsLabel ?? quote.data!;
  expect(source, contains('죽어도 아니 눈물 흘리오리다.'));
  expectReadingDisplay(quote, source);
}

final transcriptionReference = find.byKey(
  const ValueKey('transcription-reference'),
);
final transcriptionGuide = find.byKey(const ValueKey('transcription-guide'));

String remainingInline(WidgetTester tester) {
  final painter =
      tester.widget<CustomPaint>(transcriptionGuide).painter!
          as TranscriptionGuidePainter;
  final value = tester.widget<TextField>(bodyField).controller!.value;
  return painter.remainderFor(value);
}

TextSpan referenceText(WidgetTester tester) =>
    tester
            .widget<RichText>(
              find.descendant(
                of: transcriptionReference,
                matching: find.byType(RichText),
              ),
            )
            .text
        as TextSpan;

String remainingReference(WidgetTester tester) =>
    referenceText(tester).children!.last.toPlainText();

Finder closeIn(Finder parent) => find.descendant(
  of: parent,
  matching: find.byKey(const ValueKey('paper-back')).hitTestable(),
);

Future<void> settleSourceSheets(WidgetTester tester) async {
  // App callbacks can open or dismiss another route after its first animation.
  // Advance both transitions before interacting with the underlying paper.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

Future<void> openOriginalRegistration(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('original-list-register')));
  await tester.pumpAndSettle();
}

Future<void> showOriginalList(WidgetTester tester) async {
  final back = find.byTooltip('담은 원문');
  if (back.evaluate().isNotEmpty) {
    await tester.tap(back);
    await tester.pumpAndSettle();
  }
}

Future<void> openRegistration(WidgetTester tester) async {
  final first = find.byKey(const ValueKey('first-example-own-original'));
  if (first.hitTestable().evaluate().isNotEmpty) {
    await tester.tap(first);
    await tester.pumpAndSettle();
  } else {
    await tester.tap(place);
    await tester.pumpAndSettle();
    expect(reading, findsOneWidget);
    await openOriginalRegistration(tester);
  }
  expect(find.byType(SourceImportSheet), findsOneWidget);
  expect(reading, findsNothing);
}

Future<void> openDirectSourceEntry(WidgetTester tester) async {
  final write = find.byKey(const ValueKey('source-write-direct'));
  if (write.evaluate().isEmpty) return;
  await tester.ensureVisible(write);
  await tester.tap(write);
  await tester.pumpAndSettle();
}

class FakeIntake extends SourceIntake {
  final events = StreamController<void>.broadcast();
  final shares = <IncomingSource>[];
  final acknowledged = <String>[];
  List<String> blocks = ['첫 문단입니다.', '둘째 문단입나다.'];
  Completer<List<String>>? reading;
  int photos = 0, cancellations = 0, scans = 0;
  bool cancelPicker = false;
  bool? pickedWithCamera;
  SourcePhoto? recovered;
  SourceScan? positioned;
  SourceScan? croppedPositioned;
  Rect? recognizedRegion;
  List<Offset> recognizedOutline = const [];
  final SourcePhoto photo;

  FakeIntake({SourcePhoto? photo})
    : photo =
          photo ??
          SourcePhoto(
            'synthetic.png',
            base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAAAAAA6fptVAAAACklEQVR4nGP4DwABAQEAsTj2FAAAAABJRU5ErkJggg==',
            ),
          );

  @override
  bool get canUseCamera => true;
  @override
  Future<SourcePhoto?> pickPhoto({required bool camera}) async {
    photos++;
    pickedWithCamera = camera;
    return cancelPicker ? null : photo;
  }

  @override
  Future<SourcePhoto> readSharedPhoto(String id) async => photo;

  @override
  Future<SourcePhoto?> recoverPhoto() async => recovered;
  @override
  Future<SourceScan> scan(
    SourcePhoto photo, {
    Rect? region,
    List<Rect> mask = const [],
    List<Offset> outline = const [],
  }) async {
    scans++;
    recognizedRegion = region;
    recognizedOutline = outline;
    if (region == null && positioned != null) return positioned!;
    if (region != null && croppedPositioned != null) return croppedPositioned!;
    return SourceScan.fromText(
      photo.bytes,
      reading == null ? blocks : await reading!.future,
    );
  }

  @override
  void cancelRecognition() => cancellations++;
  @override
  Stream<void> get incomingChanges => events.stream;
  @override
  Future<List<IncomingSource>> pendingShares() async => [...shares];
  @override
  Future<void> acknowledgeShare(String id) async {
    acknowledged.add(id);
    shares.removeWhere((item) => item.id == id);
  }

  void deliver(IncomingSource share) {
    shares.add(share);
    events.add(null);
  }

  @override
  void dispose() {
    events.close();
  }
}

Library existing() => Library(
  records: const [WritingRecord(id: 'r', title: '기존 필사')],
  pages: const [
    WritingPage(
      id: 'p',
      recordId: 'r',
      number: 1,
      text: '기존에 적은 문장',
      base: 2,
      extent: 5,
    ),
  ],
  activePageId: 'p',
  writing: true,
);

Future<void> open(
  WidgetTester tester,
  MemoryStore store,
  FakeIntake intake,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewInsets);
  addTearDown(intake.dispose);
  await tester.pumpWidget(WritingHumanApp(store: store, sourceIntake: intake));
  await tester.pumpAndSettle();
}

Future<void> preparePhotoStorage(WidgetTester tester) async {
  final dir = await tester.runAsync(
    () => Directory.systemTemp.createTemp('writing-original-'),
  );
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    channel,
    (_) async => dir!.path,
  );
  addTearDown(() async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    );
    await dir!.delete(recursive: true);
  });
}

Future<Finder> openDraftPhoto(WidgetTester tester) async {
  await tester.tap(find.byTooltip('사진 크게 보기'));
  await tester.pump();
  final image = find.byKey(const ValueKey('photo-region-image'));
  for (var attempt = 0; attempt < 35 && image.evaluate().isEmpty; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(image, findsOneWidget);
  await tester.pumpAndSettle();
  return image;
}

Future<void> saveWithPhoto(WidgetTester tester, {Finder? action}) async {
  await tester.runAsync(() async {
    await tester.tap(action ?? confirm);
    await tester.pump();
    for (
      var i = 0;
      i < 50 && find.byType(SourceImportSheet).evaluate().isNotEmpty;
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 30));
    }
    // Saved originals now open their reader, which loads a local photo.
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 30));
    }
  });
  await tester.pumpAndSettle();
}

Future<void> openSourceSearch(WidgetTester tester) async {
  final search = find.byKey(const ValueKey('source-search-direct'));
  await tester.ensureVisible(search);
  await tester.tap(search);
  await tester.pumpAndSettle();
}

Future<void> revealSourceCitation(WidgetTester tester) async {
  await tester.ensureVisible(sourceCitation);
  await tester.pumpAndSettle();
}

Future<void> extractPhoto(WidgetTester tester, {bool settle = true}) async {
  final secondary = find.widgetWithText(TextButton, '사진에서 글자 읽기');
  if (secondary.evaluate().isNotEmpty) {
    await tester.ensureVisible(secondary);
    await tester.tap(secondary);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '사진에서 글자 읽기'));
  } else {
    await tester.tap(confirm);
  }
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> openPhotoMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('사진 편집 더 보기'));
  await tester.pumpAndSettle();
}

Future<void> takePhoto(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('source-camera-direct')));
  await tester.pumpAndSettle();
}

final transcriptionSeal = find.byWidgetPredicate(
  (widget) =>
      widget is CustomPaint && widget.painter is TranscriptionSealPainter,
);

// Geometric OCR fixtures use known pixel colors and row positions. They test
// the classification and selection contract independently of platform OCR.
SourceScan _mixedPhoto({bool exercise = false}) {
  final photo = image.Image(width: 240, height: 300);
  image.fill(photo, color: image.ColorRgb8(250, 246, 238));
  final texts = exercise
      ? ['3. 다음 식의 값을 구하세요.', '2x + 3 = 11', '2x = 8', 'x = 4']
      : [
          '어떤 날은 한 문장이 오래 마음에 남는다.',
          '다시 읽고 싶은 문장',
          '천천히 읽으면 보이지 않던 것이 보인다.',
          '오늘의 나에게 필요한 말',
        ];
  final colors = exercise
      ? [
          image.ColorRgb8(20, 20, 20),
          image.ColorRgb8(20, 20, 20),
          image.ColorRgb8(145, 145, 145),
          image.ColorRgb8(145, 145, 145),
        ]
      : [
          image.ColorRgb8(20, 20, 20),
          image.ColorRgb8(24, 45, 145),
          image.ColorRgb8(20, 20, 20),
          image.ColorRgb8(24, 45, 145),
        ];
  final lines = <ScanLine>[];
  for (final (index, text) in texts.indexed) {
    final y = 30 + index * 58;
    for (var x = 26; x < 204; x += 12) {
      image.fillRect(
        photo,
        x1: x,
        y1: y + 2,
        x2: x + 6,
        y2: y + 20,
        color: colors[index],
      );
    }
    lines.add(
      ScanLine(text, bounds: Rect.fromLTRB(.10, y / 300, .88, (y + 24) / 300)),
    );
  }
  final bytes = image.encodePng(photo, level: 9);
  return SourceScan(
    bytes,
    [
      for (final line in lines) ScanParagraph([line]),
    ],
    width: 240,
    height: 300,
  );
}

SourceScan _threePartExercise({bool sparse = false}) {
  const texts = [
    '3. 다음 식의 값을 구하세요.',
    '2x + 3 = 11',
    '2x = 8',
    '해설: 양변에서 3을 뺍니다.',
    'x = 4',
    '4. 다음 식을 계산하세요.',
    '6 + 2',
  ];
  final photo = image.Image(width: 260, height: 450);
  image.fill(photo, color: image.ColorRgb8(250, 246, 238));
  final lines = <ScanLine>[];
  for (final (index, text) in texts.indexed) {
    final y = 22 + index * 60;
    final color = index == 2
        ? image.ColorRgb8(24, 45, 145)
        : image.ColorRgb8(20, 20, 20);
    for (var x = 26; x < 230; x += 12) {
      image.fillRect(
        photo,
        x1: x,
        y1: y + 2,
        x2: x + 6,
        y2: y + (sparse ? 7 : 20),
        color: color,
      );
    }
    lines.add(
      ScanLine(
        text,
        bounds: Rect.fromLTRB(.1, y / 450, .9, (y + (sparse ? 9 : 24)) / 450),
      ),
    );
  }
  return SourceScan(
    image.encodePng(photo, level: 9),
    [
      for (final line in lines) ScanParagraph([line]),
    ],
    width: 260,
    height: 450,
  );
}

void main() {
  test(
    'Photo content analysis proposes disjoint ink rows and workbook sections',
    () {
      final note = _mixedPhoto();
      final mixed = analyzePhotoContent(note);
      expect(mixed.hasMixedText, isTrue);
      expect(mixed.rowsFor(PhotoContentFilter.printed), {0, 2});
      expect(mixed.rowsFor(PhotoContentFilter.handwriting), {1, 3});
      final filtered = selectPhotoContent(
        note,
        mixed.rowsFor(PhotoContentFilter.handwriting),
      );
      expect(photoContentRows(filtered).map((line) => line.text), [
        '다시 읽고 싶은 문장',
        '오늘의 나에게 필요한 말',
      ]);
      final exercise = analyzePhotoContent(_mixedPhoto(exercise: true));
      expect(exercise.hasExercise, isTrue);
      expect(exercise.rowsFor(PhotoContentFilter.problem), {0, 1});
      expect(exercise.rowsFor(PhotoContentFilter.solution), {2, 3});
      expect(exercise.rowsFor(PhotoContentFilter.personalSolution), {2, 3});
      expect(exercise.rowsFor(PhotoContentFilter.explanation), isEmpty);
      expect(exercise.questions, [1, 1, 1, 1]);
      final problemOnly = analyzePhotoContent(
        selectPhotoContent(_mixedPhoto(exercise: true), {0, 1}),
      );
      expect(problemOnly.hasExercise, isTrue);
      expect(problemOnly.rowsFor(PhotoContentFilter.problem), {0, 1});
      expect(problemOnly.rowsFor(PhotoContentFilter.solution), isEmpty);
      final typeset = analyzePhotoContent(
        SourceScan.fromText(note.photo, [
          '문제 1. 다음 문장을 완성하세요.\n빈칸에 알맞은 말을 쓰세요.',
          '풀이: 문맥에 맞게 정리합니다.\n정답은 봄입니다.',
          '문제 2. 알맞은 말을 고르세요.',
          '해설: 첫 번째 답입니다.',
        ]),
      );
      expect(typeset.rowsFor(PhotoContentFilter.problem), {0, 1, 4});
      expect(typeset.rowsFor(PhotoContentFilter.solution), {2, 3, 5});
      expect(typeset.rowsFor(PhotoContentFilter.explanation, question: 1), {
        2,
        3,
      });
      expect(typeset.rowsFor(PhotoContentFilter.explanation, question: 2), {5});
      expect(typeset.questions, [1, 1, 1, 1, 2, 2]);
      final separated = analyzePhotoContent(
        SourceScan.fromText(note.photo, [
          '문제 3. 값을 구하세요.',
          '문제 4. 식을 계산하세요.',
          '3. 해설: 먼저 정리합니다.',
          '해설: 4번 다음과 같이 계산합니다.',
        ]),
      );
      expect(separated.questions, [1, 2, 1, 2]);
      expect(separated.rowsFor(PhotoContentFilter.explanation, question: 1), {
        2,
      });
      expect(separated.rowsFor(PhotoContentFilter.explanation, question: 2), {
        3,
      });
      final sparse = analyzePhotoContent(_threePartExercise(sparse: true));
      expect(sparse.questions, [1, 1, 1, 1, 1, 2, 2]);
      expect(sparse.rowsFor(PhotoContentFilter.personalSolution), {2});
      expect(sparse.rowsFor(PhotoContentFilter.explanation), {3, 4});
      final handwrittenOnly = analyzePhotoContent(
        selectPhotoContent(_threePartExercise(sparse: true), {0, 2}),
      );
      expect(handwrittenOnly.questions, [1, 1]);
      expect(handwrittenOnly.rowsFor(PhotoContentFilter.personalSolution), {1});
      expect(handwrittenOnly.rowsFor(PhotoContentFilter.explanation), isEmpty);
    },
  );

  testWidgets(
    'Handwriting and a clipped drawing become a note, not a transcription source',
    (tester) async {
      await preparePhotoStorage(tester);
      final scan = _mixedPhoto();
      final intake = FakeIntake(photo: SourcePhoto('notebook.png', scan.photo))
        ..positioned = scan;
      const book = Book(id: 'notes', title: '종이 노트');
      final store = MemoryStore()
        ..data = existing().copy(
          books: [book],
          records: [
            const WritingRecord(id: 'r', title: '기존 필사', bookId: 'notes'),
          ],
        );
      await open(tester, store, intake);
      await openRegistration(tester);
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const ValueKey('source-camera-direct')));
        for (
          var i = 0;
          i < 100 && find.byType(PhotoContentReview).evaluate().isEmpty;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 20));
        }
      });
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, '원문 담기'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('photo-filter-handwriting')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('source-import-notebook')));
      await tester.pumpAndSettle();
      expect(find.byType(NotebookPhotoImport), findsOneWidget);
      expect(find.text('다시 읽고 싶은 문장\n\n오늘의 나에게 필요한 말'), findsOneWidget);
      final crop = find.byKey(const ValueKey('notebook-import-crop'));
      await tester.ensureVisible(crop);
      await tester.tap(crop);
      await tester.pump();
      final photo = find.byKey(const ValueKey('photo-region-image'));
      for (var i = 0; i < 50 && photo.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 25));
      }
      expect(photo, findsOneWidget);
      final frame = tester.getRect(photo);
      await tester.dragFrom(
        frame.topLeft + Offset(frame.width * .1, frame.height * .2),
        Offset(frame.width * .3, frame.height * .25),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('이 부분 사용'));
      await tester.pumpAndSettle();
      expect(find.text('1개 조각을 담아요.'), findsOneWidget);
      await tester.tap(find.byTooltip('원문 확인'));
      await tester.pumpAndSettle();
      expect(find.text('노트 가져오기를 닫을까요?'), findsOneWidget);
      await tester.tap(find.text('계속 담기'));
      await tester.pumpAndSettle();
      expect(find.text('1개 조각을 담아요.'), findsOneWidget);
      store.fail = true;
      final save = find.byKey(const ValueKey('notebook-import-save'));
      await saveWithPhoto(tester, action: save);
      expect(find.text('노트를 저장하지 못했어요. 다시 시도해 주세요.'), findsOneWidget);
      expect(store.data.pages, hasLength(1));
      store.fail = false;
      await saveWithPhoto(tester, action: save);
      await tester.pumpAndSettle();
      final page = store.data.activePage!;
      expect(page.text, '다시 읽고 싶은 문장\n\n오늘의 나에게 필요한 말');
      expect(page.notebookPhoto!.clips, hasLength(1));
      expect(page.notebookPhoto!.clips.single[0], closeTo(.1, .03));
      expect(page.passages, isEmpty);
      expect(store.data.books.single.originals, isEmpty);
      expect(store.data.pages.firstWhere((p) => p.id == 'p').text, '기존에 적은 문장');
      expect(find.byType(NotebookPhotoPanel), findsOneWidget);
      expect(
        await tester.runAsync(
          () => const OriginalPhotoStore().load(page.notebookPhoto!.photoId),
        ),
        scan.photo,
      );
      final backup = await tester.runAsync(
        () => LibraryBackup.collect(store.data, DateTime.utc(2026, 12, 20)),
      );
      expect(
        backup!.photos[page.notebookPhoto!.photoId],
        base64Encode(scan.photo),
      );
      final pdf = await tester.runAsync(() => exportBookPdf(store.data, book));
      expect(pdf, isNotNull);
      expect(String.fromCharCodes(pdf!.take(4)), '%PDF');
      final openPhoto = find.byKey(
        const ValueKey('notebook-open-original-photo'),
      );
      final backPhoto = find.byTooltip('쓰던 쪽');
      await tester.runAsync(() async {
        await tester.tap(openPhoto);
        for (var i = 0; i < 50 && backPhoto.evaluate().isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 20));
        }
      });
      expect(backPhoto, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(backPhoto);
      await tester.pumpAndSettle();
      expect(store.data.activePage!.id, page.id);
    },
    skip: !advancedPhotoImportEnabled,
  );

  testWidgets(
    'A shared photograph can be saved as a personal notebook once',
    (tester) async {
      await preparePhotoStorage(tester);
      final intake = FakeIntake()
        ..blocks = []
        ..shares.add(const IncomingSource('shared-note', '', hasPhoto: true));
      final store = MemoryStore()..data = existing();
      await open(tester, store, intake);
      for (
        var i = 0;
        i < 50 &&
            find
                .byKey(const ValueKey('source-import-notebook'))
                .evaluate()
                .isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(
        find.byKey(const ValueKey('source-import-notebook')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('source-import-notebook')));
      await tester.pumpAndSettle();
      await saveWithPhoto(
        tester,
        action: find.byKey(const ValueKey('notebook-import-save')),
      );
      await tester.pumpAndSettle();
      expect(store.data.pages, hasLength(2));
      expect(store.data.activePage!.notebookPhoto, isNotNull);
      expect(intake.acknowledged, ['shared-note']);
      expect(store.data.activeRecord!.originals, isEmpty);
    },
    skip: !advancedPhotoImportEnabled,
  );

  testWidgets(
    'A drawing can be imported even when OCR finds no text',
    (tester) async {
      await preparePhotoStorage(tester);
      final intake = FakeIntake()..blocks = [];
      final store = MemoryStore();
      await open(tester, store, intake);
      await openRegistration(tester);
      await takePhoto(tester);
      await tester.tap(find.byKey(const ValueKey('source-import-notebook')));
      await tester.pumpAndSettle();
      expect(find.byType(NotebookPhotoImport), findsOneWidget);
      await saveWithPhoto(
        tester,
        action: find.byKey(const ValueKey('notebook-import-save')),
      );
      await tester.pumpAndSettle();
      final page = store.data.activePage!;
      expect(page.text, isEmpty);
      expect(page.hasContent, isTrue);
      expect(page.notebookPhoto!.clips, isEmpty);
      expect(store.data.activeRecord!.originals, isEmpty);
      expect(find.byType(NotebookPhotoPanel), findsOneWidget);
    },
    skip: !advancedPhotoImportEnabled,
  );

  testWidgets(
    'Photo filters select nonadjacent rows and save the original coordinates',
    (tester) async {
      await preparePhotoStorage(tester);
      final scan = _mixedPhoto();
      final intake = FakeIntake(photo: SourcePhoto('mixed.png', scan.photo))
        ..positioned = scan;
      final store = MemoryStore();
      await open(tester, store, intake);
      tester.view.physicalSize = const Size(390, 844);
      await openRegistration(tester);
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const ValueKey('source-camera-direct')));
        for (
          var i = 0;
          i < 100 && find.byType(PhotoContentReview).evaluate().isEmpty;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 20));
        }
      });
      await tester.pumpAndSettle();
      expect(find.byType(PhotoContentReview), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('photo-filter-handwriting')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<PhotoContentReview>(find.byType(PhotoContentReview))
            .selected,
        {1, 3},
      );
      expect(photoDraft(tester), '다시 읽고 싶은 문장\n\n오늘의 나에게 필요한 말');
      final review = tester.widget<PhotoContentReview>(
        find.byType(PhotoContentReview),
      );
      final photoArea = find.byKey(const ValueKey('photo-content-image'));
      for (
        var attempt = 0;
        attempt < 40 && tester.getSize(photoArea).height < 100;
        attempt++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(tester.getSize(photoArea).height, greaterThan(100));
      await tester.ensureVisible(photoArea);
      await tester.pumpAndSettle();
      final viewport = tester.getRect(photoArea);
      final point = review.regions
          .firstWhere((region) => region.index == 0)
          .bounds
          .center;
      await tester.tapAt(
        viewport.topLeft +
            Offset(point.dx * viewport.width, point.dy * viewport.height),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<PhotoContentReview>(find.byType(PhotoContentReview))
            .selected,
        {0, 1, 3},
      );
      await tester.tap(find.byKey(const ValueKey('photo-filter-handwriting')));
      await tester.pumpAndSettle();
      await saveWithPhoto(tester);
      await settleSourceSheets(tester);
      final original = store.data.activeRecord!.originals.single;
      expect(original.text, '다시 읽고 싶은 문장\n\n오늘의 나에게 필요한 말');
      expect(original.photoLines, hasLength(2));
      expect(original.photoLines.first.bounds.top, closeTo(88 / 300, .001));
      expect(original.photoLines.last.bounds.top, closeTo(204 / 300, .001));
      expect(
        photoLineSelectionGroups(
          original.photoLines.map((line) => line.bounds),
        ),
        hasLength(2),
      );
      expect(
        await tester.runAsync(
          () => const OriginalPhotoStore().load(original.photoId!),
        ),
        scan.photo,
      );
    },
    skip: !advancedPhotoImportEnabled,
  );

  testWidgets(
    'Workbook saves optional linked parts and reopens their groups',
    (tester) async {
      await preparePhotoStorage(tester);
      final scan = _threePartExercise();
      final analysis = analyzePhotoContent(scan);
      expect(analysis.questionLabels, {1: '3번', 2: '4번'});
      expect(analysis.rowsFor(PhotoContentFilter.problem), {0, 1, 5, 6});
      expect(analysis.rowsFor(PhotoContentFilter.personalSolution), {2});
      expect(analysis.rowsFor(PhotoContentFilter.explanation), {3, 4});
      final intake = FakeIntake(
        photo: SourcePhoto('three-parts.png', scan.photo),
      )..positioned = scan;
      final store = MemoryStore();
      await open(tester, store, intake);
      tester.view.physicalSize = const Size(390, 844);
      await openRegistration(tester);
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const ValueKey('source-camera-direct')));
        for (
          var i = 0;
          i < 100 && find.byType(PhotoContentReview).evaluate().isEmpty;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 20));
        }
      });
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('photo-filter-explanation')));
      await tester.pumpAndSettle();
      expect(photoDraft(tester), contains('해설: 양변에서 3을 뺍니다.'));
      expect(photoDraft(tester), isNot(contains('2x = 8')));
      await tester.tap(
        find.byKey(const ValueKey('photo-filter-personalSolution')),
      );
      await tester.pumpAndSettle();
      expect(photoDraft(tester), '2x = 8');
      await tester.tap(find.byKey(const ValueKey('photo-filter-all')));
      await tester.pumpAndSettle();
      final questionPicker = find.byKey(
        const ValueKey('photo-exercise-question'),
      );
      await tester.tap(questionPicker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('4번').last);
      await tester.pumpAndSettle();
      expect(photoDraft(tester), contains('4. 다음 식을 계산하세요.'));
      expect(photoDraft(tester), isNot(contains('3. 다음 식')));
      await tester.tap(questionPicker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('전체 문항').last);
      await tester.pumpAndSettle();
      await saveWithPhoto(tester);
      await settleSourceSheets(tester);
      final original = store.data.activeRecord!.originals.single;
      expect(original.exerciseParts, hasLength(7));
      final groups = {for (final part in original.exerciseParts) part.question};
      expect(groups, {1, 2});
      expect(
        original.exerciseParts
            .where((part) => part.question == 2)
            .map((part) => part.kind)
            .toSet(),
        {ExercisePartKind.problem},
      );
      expect(
        original.exerciseParts
            .where((part) => part.question == 1)
            .map((part) => part.kind)
            .toSet(),
        ExercisePartKind.values.toSet(),
      );
      final saved = RegisteredOriginal.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Json,
      );
      expect(RegisteredOriginal.validList([saved]), isTrue);
      expect(
        saved.exerciseParts.map((part) => part.toJson()).toList(),
        original.exerciseParts.map((part) => part.toJson()).toList(),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SourceReading(
              originals: [saved],
              initialOriginalId: saved.id,
              transcribeLabel: '필사하기',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('문항별 보기'), findsOneWidget);
      expect(find.text('3번'), findsOneWidget);
      expect(find.text('공식 해설'), findsOneWidget);
      expect(find.text('내 풀이'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('original-exercise-whole')));
      await tester.pumpAndSettle();
      expect(readingText, findsOneWidget);
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('exercise-matched-original'),
          home: Scaffold(
            body: SourceReading(
              originals: [saved],
              initialOriginalId: saved.id,
              match: OriginalMatch(saved, 0, 1),
              transcribeLabel: '필사하기',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(readingText, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('original-exercise-grouped')));
      await tester.pumpAndSettle();
      expect(find.text('공식 해설'), findsOneWidget);
    },
    skip: !advancedPhotoImportEnabled,
  );

  testWidgets(
    'Workbook filters display and transcribe only the chosen problem',
    (tester) async {
      await preparePhotoStorage(tester);
      final scan = _mixedPhoto(exercise: true);
      final intake = FakeIntake(photo: SourcePhoto('exercise.png', scan.photo))
        ..positioned = scan;
      final store = MemoryStore();
      await open(tester, store, intake);
      tester.view.physicalSize = const Size(390, 844);
      await openRegistration(tester);
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const ValueKey('source-camera-direct')));
        for (
          var i = 0;
          i < 100 && find.byType(PhotoContentReview).evaluate().isEmpty;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 20));
        }
      });
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('photo-filter-personalSolution')),
      );
      await tester.pumpAndSettle();
      expect(photoDraft(tester), '2x = 8\n\nx = 4');
      await tester.tap(find.byKey(const ValueKey('photo-filter-problem')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<PhotoContentReview>(find.byType(PhotoContentReview))
            .selected,
        {0, 1},
      );
      await correctPhoto(tester, '3. 다음 식의 값을 구하세요.\n\n2x + 3 = 12');
      await tester.tap(find.text('고치기 마치기'));
      await tester.pumpAndSettle();
      final previous = store.data.activePage?.text;
      await saveWithPhoto(
        tester,
        action: find.byKey(const ValueKey('source-save-and-write')),
      );
      await settleSourceSheets(tester);
      final page = store.data.activePage!;
      expect(page.text, isEmpty);
      expect(
        page.passages.single.original!.text,
        '3. 다음 식의 값을 구하세요.\n\n2x + 3 = 12',
      );
      final saved = store.data.activeRecord!.originals.single;
      expect(saved.photoLines, hasLength(2));
      expect(saved.exerciseParts.map((part) => part.kind), [
        ExercisePartKind.problem,
        ExercisePartKind.problem,
      ]);
      expect(saved.exerciseParts.map((part) => part.question).toSet(), {1});
      final snapshot = page.passages.single.original!;
      expect(
        snapshot.exerciseParts.map((part) => part.toJson()).toList(),
        saved.exerciseParts.map((part) => part.toJson()).toList(),
      );
      final decoded = RegisteredOriginal.fromJson(
        jsonDecode(jsonEncode(saved.toJson())) as Json,
      );
      expect(
        decoded.exerciseParts.map((part) => part.toJson()).toList(),
        saved.exerciseParts.map((part) => part.toJson()).toList(),
      );
      if (previous != null && previous.isNotEmpty) {
        expect(store.data.pages.any((p) => p.text == previous), isTrue);
      }
    },
    skip: !advancedPhotoImportEnabled,
  );

  for (final (label, scan) in [
    ('printed and handwritten rows', _mixedPhoto()),
    ('workbook sections', _threePartExercise()),
  ]) {
    testWidgets(
      'Ordinary photo import stays simple for $label',
      (tester) async {
        await preparePhotoStorage(tester);
        final intake = FakeIntake(
          photo: SourcePhoto('mixed-photo.png', scan.photo),
        )..positioned = scan;
        final store = MemoryStore();
        await open(tester, store, intake);
        tester.view.physicalSize = const Size(390, 844);
        await openRegistration(tester);
        await tester.runAsync(() async {
          await tester.tap(find.byKey(const ValueKey('source-camera-direct')));
          for (var i = 0; i < 100 && photoPaper.evaluate().isEmpty; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            await tester.pump(const Duration(milliseconds: 20));
          }
        });
        await tester.pumpAndSettle();
        expect(photoPaper, findsOneWidget);
        expect(find.byType(PhotoContentReview), findsNothing);
        expect(
          find.byKey(const ValueKey('source-import-notebook')),
          findsNothing,
        );
        expect(find.text('전체 선택'), findsOneWidget);
        await openPhotoMenu(tester);
        expect(find.text('문제와 풀이 구분'), findsNothing);
        expect(find.text('인쇄된 글과 손글씨 구분'), findsNothing);
        expect(find.text('줄바꿈 정리'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        final draft = photoDraft(tester);
        await chooseAllPhotoText(tester);
        await saveWithPhoto(tester);
        await settleSourceSheets(tester);
        final original = store.data.activeRecord!.originals.single;
        expect(original.text, draft);
        expect(original.exerciseParts, isEmpty);
        expect(
          await tester.runAsync(
            () => const OriginalPhotoStore().load(original.photoId!),
          ),
          scan.photo,
        );
      },
      skip: advancedPhotoImportEnabled,
    );
  }

  testWidgets(
    'The first paper can import and transcribe an original without a book',
    (tester) async {
      final store = MemoryStore();
      final intake = FakeIntake()..cancelPicker = true;
      const passage = '내가 가져온 첫 문장입니다.';
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async =>
            call.method == 'Clipboard.getData' ? {'text': passage} : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await open(tester, store, intake);

      final myOriginal = find.byKey(
        const ValueKey('first-example-own-original'),
      );
      await tester.tap(myOriginal);
      await tester.pumpAndSettle();
      final intakeSheet = find.byType(SourceImportSheet);
      final photo = find.byKey(const ValueKey('source-photo-direct'));
      expect(photo.hitTestable(), findsOneWidget);
      await tester.tap(photo);
      await tester.pumpAndSettle();
      expect(intake.photos, 1);
      expect(intake.pickedWithCamera, isFalse);
      expect(store.data.pages, isEmpty);

      await tester.tap(closeIn(intakeSheet));
      await tester.pumpAndSettle();
      expect(myOriginal.hitTestable(), findsOneWidget);
      expect(store.writes, 0);

      await tester.tap(myOriginal);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('source-paste')));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(sourceField).controller!.text, passage);
      expect(store.data.pages, isEmpty);
      await tester.tap(find.byKey(const ValueKey('source-save-and-write')));
      await settleSourceSheets(tester);
      expect(intakeSheet, findsNothing);
      expect(store.data.books, isEmpty);
      expect(store.data.activeRecord!.bookId, isNull);
      expect(store.data.activeRecord!.originals.single.text, passage);
      expect(store.data.activePage!.text, isEmpty);
      expect(tester.widget<TextField>(bodyField).focusNode!.hasFocus, isTrue);
    },
  );

  testWidgets(
    'Different originals use separate pages while previous writing stays intact',
    (tester) async {
      final store = MemoryStore()
        ..data = existing().copy(
          records: const [
            WritingRecord(
              id: 'r',
              title: '기존 필사',
              originals: [
                RegisteredOriginal('first-slip', '먼저 끼울 구절', citation: '첫 출처'),
                RegisteredOriginal(
                  'second-slip',
                  '나중에 끼울 구절',
                  citation: '둘째 출처',
                ),
              ],
            ),
          ],
        );
      final before = store.data.activePage!;
      await open(tester, store, FakeIntake());
      Future<void> attach(String id) async {
        await tester.tap(place);
        await tester.pumpAndSettle();
        await showOriginalList(tester);
        expect(readingText, findsNothing);
        await tester.tap(find.byKey(ValueKey(id)));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('source-start-transcription')),
        );
        await settleSourceSheets(tester);
      }

      await attach('first-slip');
      final firstPage = store.data.activePage!;
      expect(firstPage.passages.single.original?.text, '먼저 끼울 구절');
      expect(firstPage.passages.single.start, 0);
      expect(firstPage.id, isNot(before.id));
      await attach('second-slip');
      expect(
        store.data.activePage!.passages.single.original?.id,
        'second-slip',
      );
      expect(store.data.activePage!.id, isNot(firstPage.id));
      expect(store.data.pages.first.text, before.text);
      expect(store.data.pages.first.extent, before.extent);
      expect(store.data.activePage!.text, isEmpty);
      expect(find.byKey(const ValueKey('page-original-markers')), findsNothing);
      expect(store.data.activeRecord!.originals, hasLength(2));
    },
  );

  testWidgets('The works row has its own accessible name and tap area', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final store = MemoryStore();
      await open(tester, store, FakeIntake());
      tester.view.physicalSize = const Size(320, 690);
      await openRegistration(tester);
      final row = find.byKey(const ValueKey('source-search-direct'));
      final accessibleRow = find.bySemanticsLabel('작품 둘러보기');
      expect(accessibleRow, findsOneWidget);
      final node = tester.getSemantics(accessibleRow);
      expect(node.getSemanticsData().hasAction(ui.SemanticsAction.tap), isTrue);
      expect(node.rect.height, tester.getSize(row).height);
      expect(find.bySemanticsLabel('내 글이나 사진 가져오기'), findsOneWidget);
      node.owner!.performAction(node.id, ui.SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(find.text('작품 제목이나 작가'), findsOneWidget);
      expect(store.data.pages, isEmpty);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    'The capture sheet exposes search, camera, paste and explicit save actions',
    (tester) async {
      await preparePhotoStorage(tester);
      final store = MemoryStore();
      final intake = FakeIntake();
      await open(tester, store, intake);
      tester.view.physicalSize = const Size(390, 680);
      await openRegistration(tester);

      expect(find.text('원문 담기'), findsOneWidget);
      expect(find.text('사진 찍기').hitTestable(), findsOneWidget);
      expect(sourceField, findsNothing);
      expect(find.text('붙여넣기').hitTestable(), findsOneWidget);
      expect(find.text('직접 쓰기').hitTestable(), findsOneWidget);
      expect(find.text('작품 둘러보기').hitTestable(), findsOneWidget);
      expect(find.text('추천 작품'), findsNothing);
      expect(find.text('작품 제목이나 작가'), findsNothing);
      expect(find.byType(OriginalListItem), findsNothing);
      expect(sourceCitation, findsNothing);
      expect(confirm, findsNothing);

      await tester.tap(find.text('사진 고르기'));
      await tester.pumpAndSettle();
      expect(intake.photos, 1);
      expect(intake.scans, 1);
      expect(photoPaper, findsOneWidget);
      expect(sourceField, findsNothing);
      await openPhotoMenu(tester);
      await saveWithPhoto(tester, action: find.text('사진만 담기'));
      expect(store.data.activeRecord!.originals.single.photoId, isNotNull);
      expect(store.data.activeRecord!.originals.single.canTranscribe, isFalse);
      expect(reading, findsOneWidget);
      expect(store.data.activePage!.guidedOriginalId, isNull);
    },
  );

  testWidgets(
    'Recommended passages can be read, canceled and then transcribed',
    (tester) async {
      final store = MemoryStore()..data = existing();
      await open(tester, store, FakeIntake());
      tester.view.physicalSize = const Size(390, 740);
      await openRegistration(tester);
      final before = store.data.activePage!;
      final writes = store.writes;
      final passages = find.byWidgetPredicate(
        (widget) =>
            widget is CatalogWorkRow &&
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'intake-passage-',
            ),
      );
      expect(passages, findsNWidgets(3));
      final first = passages.first;
      final quote = tester.widget<CatalogWorkRow>(first).title;
      final photo = find.byKey(const ValueKey('source-photo-direct'));
      expect(
        tester.getTopLeft(photo).dy,
        lessThan(tester.getTopLeft(first).dy),
      );
      await tester.ensureVisible(first);
      await tester.tap(first);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('intake-passage-preview')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('intake-preview-artwork')),
        findsOneWidget,
      );
      expect(store.writes, writes);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(first.hitTestable(), findsOneWidget);
      expect(store.writes, writes);
      await tester.tap(first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('intake-preview-write')));
      await settleSourceSheets(tester);
      expect(store.data.pages.first.toJson(), before.toJson());
      expect(store.data.activePage!.text, isEmpty);
      expect(store.data.activeRecord!.originals.single.text, quote);
    },
  );

  testWidgets('A shelf work opening directly in the reader has one parent', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('책장'))),
    );
    final result = showSourceSearch(
      tester.element(find.text('책장')),
      const WritingStyle(),
      FakeIntake(),
      readOnlyShelf: true,
      initialWorldWork: representativeWorldWorks.firstWhere(
        (work) => work.key == 'world-happy-prince',
      ),
    );
    // Exercise back while the chapter assets are still loading.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(CatalogFullWorkPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('책장'), findsOneWidget);
    expect(await result, isNull);
  });

  testWidgets(
    'Pinning from the catalog updates intake without saving an excerpt',
    (tester) async {
      final store = MemoryStore()..data = existing();
      final before = store.data.activePage!.toJson();
      await open(tester, store, FakeIntake());
      tester.view.physicalSize = const Size(320, 640);
      await openRegistration(tester);
      expect(find.text('내 책장에서'), findsNothing);
      await openSourceSearch(tester);
      await tester.enterText(
        find.byKey(const ValueKey('source-catalog-query')),
        '진달래꽃',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('wikisource-work-1508')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('책장에 꽂기'));
      await tester.pumpAndSettle();
      expect(store.data.sourceBooks.single.key, 'wikisource-1508');
      await tester.binding.handlePopRoute();
      await settleSourceSheets(tester);
      expect(
        tester
            .widget<CatalogWorkRow>(
              find.byKey(const ValueKey('wikisource-work-1508')),
            )
            .onShelf,
        isTrue,
      );
      await tester.binding.handlePopRoute();
      await settleSourceSheets(tester);
      expect(find.text('내 책장에서'), findsOneWidget);
      expect(find.text('사진 찍기').hitTestable(), findsOneWidget);
      final cover = find.byKey(const ValueKey('intake-shelf-wikisource-1508'));
      await tester.tap(cover);
      await settleSourceSheets(tester);
      expectFeaturedPoem(tester);
      await tester.tap(find.byTooltip('책장에서 빼기'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await settleSourceSheets(tester);
      expect(cover, findsNothing);
      expect(store.data.activeRecord!.originals, isEmpty);
      expect(store.data.activePage!.toJson(), before);
    },
  );

  testWidgets('Recommended passage collection retries from the same preview', (
    tester,
  ) async {
    final store = MemoryStore()..data = existing();
    await open(tester, store, FakeIntake());
    final before = store.data.activePage!;
    await openRegistration(tester);
    final row = find
        .byWidgetPredicate(
          (widget) =>
              widget is CatalogWorkRow &&
              widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.startsWith(
                'intake-passage-',
              ),
        )
        .first;
    final quote = tester.widget<CatalogWorkRow>(row).title;
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    final collect = find.byKey(const ValueKey('intake-preview-collect'));
    store.fail = true;
    await tester.tap(collect);
    await tester.pumpAndSettle();
    expect(find.text('원문을 저장하지 못했어요. 다시 시도해 주세요.'), findsOneWidget);
    expect(store.data.activePage!.toJson(), before.toJson());
    store.fail = false;
    await tester.tap(collect);
    await settleSourceSheets(tester);
    expect(store.data.activeRecord!.originals.single.text, quote);
    expect(store.data.activePage!.toJson(), before.toJson());
  });

  testWidgets('Featured poem is readable before saving or opening a new page', (
    tester,
  ) async {
    final store = MemoryStore()..data = existing();
    await open(tester, store, FakeIntake());
    final before = store.data.activePage!;
    final writes = store.writes;
    await openRegistration(tester);
    await openSourceSearch(tester);
    await tester.enterText(
      find.byKey(const ValueKey('source-catalog-query')),
      '진달래꽃',
    );
    await tester.pumpAndSettle();
    final featured = find.byKey(const ValueKey('wikisource-work-1508'));
    await tester.tap(featured);
    await tester.pumpAndSettle();
    final preview = find.byKey(const ValueKey('intake-work-reading'));
    expect(preview, findsOneWidget);
    expectFeaturedPoem(tester);
    expect(store.writes, writes);

    await tester.binding.handlePopRoute();
    await settleSourceSheets(tester);
    expect(featured.hitTestable(), findsOneWidget);
    expect(store.writes, writes);
    await tester.tap(featured);
    await tester.pumpAndSettle();
    final archive = find.text('원문만 담기');
    store.fail = true;
    await tester.tap(archive);
    await tester.pumpAndSettle();
    expect(preview, findsOneWidget);
    expect(find.text('원문을 담지 못했어요. 다시 눌러 주세요.'), findsOneWidget);
    expect(store.data.activePageId, before.id);
    store.fail = false;
    await tester.tap(archive);
    await settleSourceSheets(tester);
    final saved = store.data.activeRecord!.originals.single;
    expect(saved.citation, contains('oldid=430575'));
    expect(store.data.activePage!.toJson(), before.toJson());
    expect(reading, findsOneWidget);
  });

  testWidgets(
    'Camera capture opens all paragraphs and keeps corrections when reading',
    (tester) async {
      final intake = FakeIntake();
      await open(tester, MemoryStore(), intake);
      await openRegistration(tester);
      final camera = find.byKey(const ValueKey('source-camera-direct'));
      expect(camera.hitTestable(), findsOneWidget);
      expect(sourceField, findsNothing);

      await tester.tap(camera);
      await tester.pumpAndSettle();

      expect(intake.photos, 1);
      expect(intake.pickedWithCamera, isTrue);
      expect(intake.scans, 1);
      expect(find.text('원문 확인'), findsOneWidget);
      expect(find.text('구절 고르기'), findsNothing);
      expect(photoDraft(tester), '첫 문단입니다.\n\n둘째 문단입나다.');
      expect(photoCorrection, findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);

      await tester.tap(photoPaper);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      await correctPhoto(tester, '고친 첫 문단입니다.\n\n둘째 문단입나다.');
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tap(find.text('고치기 마치기'));
      await tester.pumpAndSettle();
      await openPhotoMenu(tester);
      expect(find.text('구절 고르기'), findsNothing);
      expect(find.text('옮겨 쓸 구절'), findsNothing);
      await tester.tap(find.text('보정해 다시 읽기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('계속 편집'));
      await tester.pumpAndSettle();
      expect(photoDraft(tester), '고친 첫 문단입니다.\n\n둘째 문단입나다.');
    },
  );

  testWidgets('Only the photo review draft scrolls before saving a passage', (
    tester,
  ) async {
    await preparePhotoStorage(tester);
    final store = MemoryStore()..data = existing();
    final before = store.data.activePage!.toJson();
    final intake = FakeIntake()
      ..blocks = [for (var i = 1; i <= 32; i++) '$i번째 문장에서 마음에 드는 구절을 찾습니다.'];
    await open(tester, store, intake);
    tester.view.physicalSize = const Size(320, 640);
    await openRegistration(tester);
    await takePhoto(tester);

    final title = tester.renderObject<RenderParagraph>(find.text('원문 확인'));
    final titleLines = title.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: '원문 확인'.length),
    );
    expect(titleLines.map((box) => box.top).toSet(), hasLength(1));

    final review = find.byKey(const ValueKey('source-draft-scroll'));
    final body = tester.getRect(review);
    final fixed = [
      find.text('원문 확인'),
      find.byTooltip('사진 크게 보기'),
      find.text('전체 선택'),
      find.text('다시 고르기'),
      find.text('사진에서 다시 고르기'),
      confirm,
      find.byKey(const ValueKey('source-save-and-write')),
      find.text('글 고치기'),
    ];
    final positions = fixed.map(tester.getRect).toList();
    expect(positions[4].bottom, lessThanOrEqualTo(body.top));
    expect(positions[5].top, greaterThanOrEqualTo(body.bottom));

    await tester.tapAt(photoCharacter(tester, 1));
    await tester.pumpAndSettle();
    final firstSelection = tester
        .widget<PhotoExcerptPaper>(find.byType(PhotoExcerptPaper))
        .range!;
    final originalTextTop = tester.getTopLeft(photoPaper).dy;
    await tester.dragFrom(body.center, Offset(0, -body.height * .65));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(photoPaper).dy, lessThan(originalTextTop));
    expect(fixed.map(tester.getRect), positions);
    expect(
      tester.widget<PhotoExcerptPaper>(find.byType(PhotoExcerptPaper)).range,
      firstSelection,
    );
    final text = tester.renderObject<RenderParagraph>(photoPaper);
    final later = text.getPositionForOffset(text.globalToLocal(body.center));
    expect(later.offset, greaterThan(firstSelection.end));
    await tester.tapAt(photoCharacter(tester, later.offset));
    await tester.pumpAndSettle();
    final excerpt = tester
        .widget<PhotoExcerptPaper>(find.byType(PhotoExcerptPaper))
        .range!;
    expect(excerpt.start, firstSelection.start);
    expect(excerpt.end, greaterThan(firstSelection.end));
    expect(fixed.map(tester.getRect), positions);

    await saveWithPhoto(tester);
    await settleSourceSheets(tester);
    expect(store.data.activePage!.toJson(), before);
    expect(
      store.data.activeRecord!.originals.single.text,
      excerpt.textInside(intake.blocks.join('\n\n')).trim(),
    );
  });

  testWidgets(
    'Photo correction selects a word, preserves composing and saves the whole text',
    (tester) async {
      await preparePhotoStorage(tester);
      final store = MemoryStore();
      final intake = FakeIntake();
      const header = '사진의 머리글';
      const first = '처음 남길 글.';
      const second = '둘째 줄입니다.';
      const footer = '마지막 줄';
      intake.positioned = SourceScan(
        intake.photo.bytes,
        const [
          ScanParagraph([
            ScanLine(header, bounds: Rect.fromLTWH(.1, .1, .7, .04)),
          ]),
          ScanParagraph([
            ScanLine(first, bounds: Rect.fromLTWH(.1, .3, .7, .04)),
            ScanLine(second, bounds: Rect.fromLTWH(.1, .35, .7, .04)),
          ]),
          ScanParagraph([
            ScanLine(footer, bounds: Rect.fromLTWH(.1, .9, .7, .04)),
          ]),
        ],
        width: 800,
        height: 1000,
      );
      await open(tester, store, intake);
      tester.view.physicalSize = const Size(320, 640);
      await openRegistration(tester);
      await takePhoto(tester);
      expect(photoDraft(tester), '$header\n\n$first\n$second\n\n$footer');
      final archive = find.widgetWithText(FilledButton, '원문 담기');
      expect(archive.hitTestable(), findsOneWidget);
      expect(store.data.records, isEmpty);

      await correctPhoto(tester, '$header\n\n$first\n$second\n\n고친 마지막 줄');
      final controller = tester
          .widget<EditableText>(photoCorrection)
          .controller;
      final render = tester
          .state<EditableTextState>(photoCorrection)
          .renderEditable;
      final word = render.localToGlobal(
        render.getLocalRectForCaret(const TextPosition(offset: 1)).center,
      );
      await tester.tapAt(word);
      await tester.pump(const Duration(milliseconds: 65));
      await tester.tapAt(word);
      await tester.pumpAndSettle();
      expect(controller.selection.textInside(controller.text), '사진의');
      expect(
        find.byKey(const ValueKey('paper-selection-menu')),
        findsOneWidget,
      );

      final revised = controller.value.replaced(controller.selection, '고친 사진의');
      tester.testTextInput.updateEditingValue(
        revised.copyWith(
          selection: TextSelection.collapsed(offset: revised.text.length),
        ),
      );
      await tester.pumpAndSettle();
      final corrected = controller.text;
      expect(corrected, '고친 $header\n\n$first\n$second\n\n고친 마지막 줄');
      final composing = TextRange(
        start: corrected.length - 1,
        end: corrected.length,
      );
      tester.testTextInput.updateEditingValue(
        controller.value.copyWith(composing: composing),
      );
      await tester.pumpAndSettle();
      expect(controller.value.composing, composing);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, '고치기 마치기'))
            .onPressed,
        isNull,
      );
      expect(tester.widget<FilledButton>(archive).onPressed, isNull);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, '필사하기'))
            .onPressed,
        isNull,
      );

      tester.testTextInput.updateEditingValue(
        controller.value.copyWith(composing: TextRange.empty),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('고치기 마치기'));
      await tester.pumpAndSettle();
      expect(photoCorrection, findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(photoDraft(tester), corrected);
      await chooseAllPhotoText(tester);
      await saveWithPhoto(
        tester,
        action: find.widgetWithText(TextButton, '필사하기'),
      );
      await settleSourceSheets(tester);

      final page = store.data.activePage!;
      expect(
        page.guidedOriginalId,
        store.data.activeRecord!.originals.single.id,
      );
      expect(page.text, isEmpty);
      expect(reading, findsNothing);
      expect(tester.widget<TextField>(bodyField).focusNode!.hasFocus, isTrue);
      final original = store.data.activeRecord!.originals.single;
      expect(original.text, corrected);
      expect(page.passages.single.original?.text, corrected);
      expect(original.photoId, isNotNull);
      expect(original.writingRange, isNull);
      expect(
        OriginalPhotoLine.validList(original.text, original.photoLines),
        isTrue,
      );
      expect(
        original.photoLines.map(
          (line) => original.text.substring(line.range.start, line.range.end),
        ),
        [first, second],
      );
      expect(original.photoLines.first.top, 3000);
      expect(original.photoLines.last.top, 3500);
      expect(store.data.activePage!.text, isEmpty);
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets('A compensated reread can return to the first result', (
    tester,
  ) async {
    final intake = FakeIntake()..blocks = ['처음 읽은 문장'];
    await open(tester, MemoryStore(), intake);
    await openRegistration(tester);
    await takePhoto(tester);
    expect(find.text('처음 읽은 문장'), findsOneWidget);

    intake.blocks = ['보정 후 다시 읽은 문장'];
    await tester.runAsync(() async {
      await openPhotoMenu(tester);
      await tester.tap(find.text('보정해 다시 읽기'));
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 30));
        if (photoPaper.evaluate().isNotEmpty &&
            photoDraft(tester) == intake.blocks.single) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 15));
      }
    });
    await tester.pumpAndSettle();
    expect(photoDraft(tester), '보정 후 다시 읽은 문장');
    await openPhotoMenu(tester);
    await tester.tap(find.text('보정 전 결과 보기'));
    await tester.pumpAndSettle();
    expect(find.text('처음 읽은 문장'), findsOneWidget);
    expect(find.text('보정 후 다시 읽은 문장'), findsNothing);
  });

  testWidgets('원문 정리는 저장 전 되돌릴 수 있고 저장한 글을 필사에 쓴다', (tester) async {
    final store = MemoryStore();
    await open(tester, store, FakeIntake());
    await openRegistration(tester);
    const original = '“봄”…\n별★바람';
    const cleaned = '"봄"...\n별 바람';
    await openDirectSourceEntry(tester);
    await tester.enterText(sourceField, original);
    await tester.pumpAndSettle();
    final clean = find.text('특수문자 정리');
    await tester.ensureVisible(clean);
    await tester.tap(clean);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(sourceField).controller!.text, cleaned);
    expect(store.data.records, isEmpty);
    await tester.tap(find.text('정리 되돌리기'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(sourceField).controller!.text, original);
    await tester.tap(clean);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('source-save-and-write')));
    await settleSourceSheets(tester);
    expect(store.data.activeRecord!.originals.single.text, cleaned);
    expect(store.data.activePage!.text, isEmpty);
    expect(remainingInline(tester), cleaned);
  });

  testWidgets('Original editing keeps the draft through IME and save retry', (
    tester,
  ) async {
    final store = MemoryStore()
      ..data = existing().copy(
        records: const [
          WritingRecord(
            id: 'r',
            title: '기존 필사',
            originals: [
              RegisteredOriginal('source', '고치기 전 원문', citation: '초판'),
            ],
          ),
        ],
      );
    final writing = store.data.activePage!.toJson();
    await open(tester, store, FakeIntake());
    await tester.tap(place);
    await tester.pumpAndSettle();
    await showOriginalList(tester);
    await tester.tap(find.byKey(const ValueKey('source')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('원문 더 보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('원문 수정'));
    await tester.pumpAndSettle();
    final text = find.byKey(const ValueKey('edit-original-text'));
    final citation = find.byKey(const ValueKey('edit-original-citation'));
    final button = find.widgetWithText(FilledButton, '저장');
    expect(tester.widget<TextField>(text).controller!.text, '고치기 전 원문');
    expect(tester.widget<TextField>(citation).controller!.text, '초판');

    await tester.ensureVisible(citation);
    await tester.enterText(citation, '개정판');
    await tester.enterText(text, '고친 글');
    const composing = TextEditingValue(
      text: '고친 글',
      composing: TextRange(start: 3, end: 4),
      selection: TextSelection.collapsed(offset: 4),
    );
    tester.testTextInput.updateEditingValue(composing);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(tester.widget<TextField>(text).controller!.value, composing);
    tester.testTextInput.updateEditingValue(
      composing.copyWith(composing: TextRange.empty),
    );
    await tester.pumpAndSettle();

    await tester.enterText(text, '“고친 글”…');
    await tester.pumpAndSettle();
    final cleanup = find.text('특수문자 정리');
    await tester.ensureVisible(cleanup);
    await tester.tap(cleanup);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(text).controller!.text, '"고친 글"...');
    expect(store.data.activeRecord!.originals.single.text, '고치기 전 원문');

    store.fail = true;
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('수정 내용을 저장하지 못했어요. 입력한 내용은 남아 있어요.'), findsOneWidget);
    expect(tester.widget<TextField>(text).controller!.text, '"고친 글"...');
    expect(store.data.activeRecord!.originals.single.text, '고치기 전 원문');
    store.fail = false;
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(text, findsNothing);
    expect(store.data.activeRecord!.originals.single.text, '"고친 글"...');
    expect(store.data.activeRecord!.originals.single.citation, '개정판');
    expect(store.data.activeRecord!.originals.single.id, 'source');
    expect(store.data.activePage!.toJson(), writing);
  });

  testWidgets(
    'Original deletion retains a prior citation and leaves writing intact',
    (tester) async {
      const original = RegisteredOriginal(
        'remove',
        '지울 원문',
        citation: '이전에 읽은 책',
        reflection: OriginalReflection('함께 지울 느낀 점'),
      );
      final store = MemoryStore()
        ..data = existing().copy(
          pages: [
            existing().pages.first.withDetails(guidedOriginalId: 'remove'),
          ],
          records: const [
            WritingRecord(
              id: 'r',
              title: '기존 필사',
              originals: [original, RegisteredOriginal('keep', '남겨 둘 원문')],
            ),
          ],
        );
      final writing = store.data.activePage!.text;
      await open(tester, store, FakeIntake());
      await tester.tap(place);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('remove')));
      await tester.pumpAndSettle();

      Future<void> askToDelete() async {
        await tester.tap(find.byTooltip('원문 더 보기'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('원문 삭제'));
        await tester.pumpAndSettle();
        expect(find.text('원문을 삭제할까요?'), findsOneWidget);
      }

      await askToDelete();
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(store.data.activeRecord!.originals.length, 2);

      store.fail = true;
      await askToDelete();
      await tester.tap(find.text('삭제'));
      await tester.pumpAndSettle();
      expect(find.text('원문을 삭제하지 못했어요. 다시 시도해 주세요.'), findsOneWidget);
      expect(
        store.data.activeRecord!.originals.first.reflection!.text,
        '함께 지울 느낀 점',
      );

      store.fail = false;
      await askToDelete();
      await tester.tap(find.text('삭제'));
      await tester.pumpAndSettle();
      expect(find.text('남겨 둘 원문'), findsOneWidget);
      expect(find.text('지울 원문'), findsNothing);
      expect(store.data.activeRecord!.originals.single.id, 'keep');
      expect(store.data.activePage!.text, writing);
      expect(store.data.activePage!.guidedOriginalId, isNull);
      expect(store.data.activePage!.originalCitations, ['이전에 읽은 책']);
    },
  );

  testWidgets('The original list searches saved text and citations locally', (
    tester,
  ) async {
    final store = MemoryStore()
      ..data = existing().copy(
        records: const [
          WritingRecord(
            id: 'r',
            title: '기존 필사',
            originals: [
              RegisteredOriginal('older', '등록 시각이 없는 예전 원문'),
              RegisteredOriginal(
                'spring',
                '봄날을 기다려요.\n잔디 사이에 꽃이 피었어요.',
                citation: '봄날의 편지 · 기록자',
                registeredAt: 300,
              ),
              RegisteredOriginal(
                'winter',
                '눈 내리는 저녁',
                citation: '겨울 일기',
                registeredAt: 100,
              ),
            ],
          ),
        ],
      );
    await open(tester, store, FakeIntake());
    final writes = store.writes;
    await tester.tap(place);
    await tester.pumpAndSettle();
    await showOriginalList(tester);
    final search = find.byKey(const ValueKey('saved-original-search'));
    final register = find.byKey(const ValueKey('original-list-register'));
    expect(tester.widget<TextField>(search).decoration!.hintText, '담은 원문 찾기');
    expect(find.text('새 원문 찾기'), findsNothing);
    expect(
      tester.getTopLeft(search).dy,
      greaterThan(tester.getBottomLeft(register).dy),
    );
    final filter = find.byKey(const ValueKey('saved-original-marks'));
    expect(find.text('밑칠한 원문').hitTestable(), findsOneWidget);
    expect(
      tester.getTopLeft(filter).dy,
      greaterThan(tester.getBottomLeft(search).dy),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('spring'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const ValueKey('winter'))).dy),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('winter'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const ValueKey('older'))).dy),
    );
    await tester.tap(search);
    await tester.pumpAndSettle();

    final input = find.byKey(const ValueKey('saved-original-search'));
    final candidates = find.byKey(const ValueKey('search-completions'));
    final candidate = find.descendant(
      of: candidates,
      matching: find.text('봄날의'),
    );
    await tester.enterText(input, '봄날');
    await tester.pumpAndSettle();
    final editable = find.descendant(
      of: input,
      matching: find.byType(EditableText),
    );
    final bounds = tester.getRect(editable);
    final controller = tester.widget<TextField>(input).controller!;
    expect(
      tester.widget<TextField>(input).decoration!.focusedBorder,
      isA<UnderlineInputBorder>(),
    );
    await tester.tapAt(Offset(bounds.left + 1, bounds.center.dy));
    await tester.pumpAndSettle();
    expect(controller.selection.isCollapsed, isTrue);
    expect(controller.selection.baseOffset, 0);
    await tester.tapAt(Offset(bounds.right - 12, bounds.center.dy));
    await tester.pumpAndSettle();
    expect(controller.selection.isCollapsed, isTrue);
    expect(controller.selection.baseOffset, 2);
    expect(candidate, findsOneWidget);
    expect(
      find.descendant(of: candidates, matching: find.text('봄날의 편지')),
      findsNothing,
    );
    expect(find.text('눈 내리는 저녁'), findsNothing);
    expect(find.byType(SourceImportSheet), findsNothing);
    await tester.tap(candidate);
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(input);
    expect(field.controller!.text, '봄날의');
    expect(field.focusNode!.hasFocus, isFalse);
    await tester.tap(find.byKey(const ValueKey('spring')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('담은 원문'), findsOneWidget);
    expect(find.widgetWithText(TextButton, '검색 닫기'), findsNothing);
    await tester.tap(find.byTooltip('담은 원문'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(input).controller!.text, '봄날의');

    await tester.enterText(input, '잔디 ');
    await tester.pumpAndSettle();
    expect(candidates, findsNothing);
    await tester.enterText(input, '잔디 사x 꽃이');
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '잔디 사x 꽃이',
        selection: TextSelection.collapsed(offset: 4),
      ),
    );
    await tester.pumpAndSettle();
    final middleWord = find.descendant(
      of: candidates,
      matching: find.text('사이에'),
    );
    expect(middleWord, findsOneWidget);
    await tester.tap(middleWord);
    await tester.pumpAndSettle();
    expect(controller.text, '잔디 사이에 꽃이');
    expect(find.byKey(const ValueKey('winter')), findsNothing);
    expect(find.text('봄날의 편지 · 기록자'), findsOneWidget);
    await tester.enterText(input, '없는 원문');
    await tester.pumpAndSettle();
    expect(find.text('일치하는 원문이 없어요.'), findsOneWidget);
    await tester.tap(find.byTooltip('검색 지우기'));
    await tester.pumpAndSettle();
    expect(find.text('눈 내리는 저녁'), findsOneWidget);
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(search.hitTestable(), findsOneWidget);
    expect(register.hitTestable(), findsOneWidget);
    expect(filter.hitTestable(), findsOneWidget);
    expect(find.text('밑칠한 원문').hitTestable(), findsOneWidget);
    expect(
      tester.getTopLeft(filter).dy,
      greaterThan(tester.getBottomLeft(search).dy),
    );
    await tester.enterText(input, '봄날');
    await tester.pumpAndSettle();
    final searchBounds = tester.getRect(search);
    final filterBounds = tester.getRect(filter);
    expect(searchBounds.bottom, lessThan(filterBounds.top));
    final reset = find.byKey(const ValueKey('all-originals-filter'));
    final unwritten = find.byKey(const ValueKey('unwritten-original-filter'));
    expect(reset.hitTestable(), findsOneWidget);
    expect(unwritten.hitTestable(), findsOneWidget);
    expect(filterBounds.height, greaterThanOrEqualTo(PaperLayout.minTarget));
    await tester.tap(filter);
    await tester.pumpAndSettle();
    expect(find.text('밑칠한 원문').hitTestable(), findsOneWidget);
    expect(tester.getRect(filter), filterBounds);
    expect(tester.getRect(search), searchBounds);
    expect(controller.text, '봄날');
    await tester.tap(unwritten);
    await tester.pumpAndSettle();
    expect(controller.text, '봄날');
    expect(find.text('봄날의 편지 · 기록자'), findsOneWidget);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(controller.text, '봄날');
    await tester.tap(register);
    await tester.pumpAndSettle();
    expect(find.byType(SourceImportSheet), findsOneWidget);
    expect(find.text('작품 둘러보기'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(store.writes, writes);
  });

  testWidgets('Web completions wait for IME commit and ignore stale requests', (
    tester,
  ) async {
    final requests = <Uri>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      final params = request.url.queryParameters;
      if (params['srsearch'] == 'intitle:바람*') {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      final (key, rows) = switch (params) {
        {'pssearch': '윤동'} => (
          'prefixsearch',
          [
            {'title': '저자:윤동렬', 'pageid': 1},
          ],
        ),
        {'srsearch': 'intitle:바람*'} => (
          'search',
          [
            {'title': '바람결', 'pageid': 1},
          ],
        ),
        {'srsearch': '"하늘을" 우러*'} => (
          'search',
          [
            {'snippet': '앞 글 <span>하늘을</span> 우러러 한 점 부끄럼'},
          ],
        ),
        _ => ('search', <Map<String, Object>>[]),
      };
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'query': {key: rows},
          }),
        ),
        200,
      );
    });
    await http.runWithClient(() async {
      await open(tester, MemoryStore(), FakeIntake());
      await openRegistration(tester);
      await openSourceSearch(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, '웹 검색'));
      await tester.pumpAndSettle();
      final input = find.widgetWithText(TextField, '검색어');
      await tester.showKeyboard(input);
      const composing = TextEditingValue(
        text: '바람',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 1, end: 2),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pump(const Duration(milliseconds: 500));
      expect(requests, isEmpty);
      final controller = tester.widget<TextField>(input).controller!;
      expect(controller.value, composing);
      tester.testTextInput.updateEditingValue(
        composing.copyWith(composing: TextRange.empty),
      );
      await tester.pump(const Duration(milliseconds: 360));
      expect(requests.single.queryParameters['srsearch'], 'intitle:바람*');

      await tester.tap(find.text('작가 이름'));
      await tester.enterText(input, '윤동');
      await tester.pump(const Duration(milliseconds: 360));
      await tester.pumpAndSettle();
      final suggestions = find.byKey(const ValueKey('search-completions'));
      Finder option(String title) =>
          find.descendant(of: suggestions, matching: find.text(title));
      expect(requests.last.queryParameters['psnamespace'], '100');
      expect(option('윤동렬'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 550));
      expect(option('바람결'), findsNothing);
      expect(option('윤동렬'), findsOneWidget);

      await tester.tap(find.text('기억나는 구절'));
      await tester.enterText(input, '하늘을 우러');
      await tester.pump(const Duration(milliseconds: 360));
      await tester.pumpAndSettle();
      final phrase = option('우러러');
      expect(phrase, findsOneWidget);
      await tester.tap(phrase);
      await tester.pumpAndSettle();
      expect(controller.text, '하늘을 우러러');
      expect(requests.last.queryParameters['srsearch'], '"하늘을 우러러"');
    }, () => client);
  });

  testWidgets(
    'iOS search taps place the caret between characters and preserve composing',
    (tester) async {
      await open(tester, MemoryStore(), FakeIntake());
      await openRegistration(tester);
      await openSourceSearch(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, '웹 검색'));
      await tester.pumpAndSettle();

      final input = find.widgetWithText(TextField, '검색어');
      await tester.tap(input);
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.enterText(input, '하늘을우러러');
      await tester.pump();
      final field = tester.widget<TextField>(input);
      final editor = field.focusNode!.context!
          .findAncestorStateOfType<EditableTextState>()!;
      final render = editor.renderEditable;
      Offset pointAt(int offset) => render.localToGlobal(
        render.getLocalRectForCaret(TextPosition(offset: offset)).center,
      );

      await tester.tapAt(pointAt(2));
      await tester.pump();
      expect(field.controller!.selection.extentOffset, 2);

      const composing = TextEditingValue(
        text: '하느을우러러',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 1, end: 2),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pump();
      await tester.tapAt(pointAt(4));
      await tester.pump();
      expect(field.controller!.value, composing);
      expect(tester.testTextInput.isVisible, isTrue);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets('Search imports a source citation and keeps the original draft', (
    tester,
  ) async {
    final requests = <Uri>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      final work = request.url.host == 'ko.wikisource.org';
      final params = request.url.queryParameters;
      final author = params['list'] == 'prefixsearch';
      final spacing = params['srsearch'] == 'intitle:별헤는밤';

      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'query': {
              if (author)
                'prefixsearch': [
                  {'title': '저자:윤동주', 'pageid': 515},
                ]
              else if (spacing)
                'search': [
                  {'title': '시집/별 헤는 밤의 추억', 'pageid': 122},
                  {'title': '별 헤는 밤/다른 작품', 'pageid': 123},
                  {'title': '시집/별 헤는 밤', 'pageid': 124},
                ]
              else
                'search': [
                  if (work) {'title': '바람', 'pageid': 987654321},
                  if (work) {'title': '바다와 나비', 'pageid': 123},
                  if (work) {'title': '두시언해/서시흥', 'pageid': 124},
                ],
            },
          }),
        ),
        200,
      );
    });
    await http.runWithClient(() async {
      final store = MemoryStore();
      await open(tester, store, FakeIntake());
      await openRegistration(tester);
      await openDirectSourceEntry(tester);
      await tester.enterText(sourceField, '직접 고른 구절');
      await openSourceSearch(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, '웹 검색'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, '검색어'), '바람');
      expect(requests, isEmpty);
      final input = find.widgetWithText(TextField, '검색어');
      final submit = find.byTooltip('자료 검색');
      await tester.enterText(input, '별헤는밤');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      final exact = find.widgetWithText(ListTile, '시집/별 헤는 밤');
      final prefix = find.widgetWithText(ListTile, '시집/별 헤는 밤의 추억');
      expect(
        tester.getTopLeft(exact).dy,
        lessThan(tester.getTopLeft(prefix).dy),
      );
      expect(find.text('별 헤는 밤/다른 작품'), findsNothing);
      final naver = find.text('네이버에서 더 찾기');
      await tester.scrollUntilVisible(
        naver,
        140,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('paper-panel-page')),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      expect(naver, findsOneWidget);

      await tester.tap(find.text('작가 이름'));
      await tester.pumpAndSettle();
      await tester.enterText(input, '윤동주');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(requests.last.queryParameters['psnamespace'], '100');
      expect(find.text('저자:윤동주'), findsOneWidget);

      await tester.tap(find.text('작품 제목'));
      await tester.pumpAndSettle();
      await tester.enterText(input, '바람');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(requests.last.host, 'ko.wikisource.org');
      expect(requests.last.queryParameters['srsearch'], 'intitle:바람');
      final result = find.widgetWithText(ListTile, '바람');
      expect(result, findsOneWidget);
      expect(find.text('웹 원문 · 복사 또는 캡처'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, '작품 둘러보기'));
      await tester.pumpAndSettle();
      expect(find.text('작품 제목이나 작가'), findsOneWidget);
      expect(result, findsNothing);
      await tester.tap(find.widgetWithText(ChoiceChip, '웹 검색'));
      await tester.pumpAndSettle();
      expect(result, findsOneWidget);
      expect(find.text('바다와 나비'), findsNothing);
      expect(find.text('두시언해/서시흥'), findsNothing);
      await tester.tap(result);
      await tester.pumpAndSettle();
      expect(find.text('원문을 복사하거나 화면을 캡처한 뒤 가져오세요.'), findsOneWidget);
      await tester.tap(find.text('출처만 넣기'));
      await tester.pumpAndSettle();
      await revealSourceCitation(tester);
      final citation = tester.widget<TextField>(
        find.byKey(const ValueKey('original-citation')),
      );
      expect(citation.controller!.text, contains('curid=987654321'));
      expect(
        tester.widget<TextField>(sourceField).controller!.text,
        '직접 고른 구절',
      );
      expect(store.data.records, isEmpty);
      await openSourceSearch(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, '웹 검색'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('기억나는 구절'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, '검색어'), '하늘을 우러러');
      await tester.tap(find.byTooltip('자료 검색'));
      await tester.pumpAndSettle();
      expect(requests.last.queryParameters['srsearch'], '"하늘을 우러러"');
      await tester.tap(result);
      await tester.pumpAndSettle();
      String? clipboard;
      int clipboardReads = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method != 'Clipboard.getData') return null;
          clipboardReads++;
          return clipboard == null ? null : {'text': clipboard};
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.tap(find.text('원문 열기'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('paper-back')).hitTestable(),
        findsOneWidget,
      );
      expect(clipboardReads, 0);
      final collect = find.text('복사한 글과 출처 가져오기');
      await tester.tap(collect);
      await tester.pumpAndSettle();
      expect(find.text('복사한 글이 없어요.'), findsOneWidget);
      clipboard = '복사한 구절';
      await tester.tap(collect);
      await tester.pumpAndSettle();
      expect(clipboardReads, 2);
      expect(find.text('입력한 원문을 바꿀까요?'), findsOneWidget);
      await tester.tap(find.text('바꾸기'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(sourceField).controller!.text, '복사한 구절');
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(
        store.data.activeRecord!.originals.single.citation,
        contains('위키문헌'),
      );
    }, () => client);
  });

  for (final fromBrowser in [false, true]) {
    testWidgets(
      'A web screenshot is read with its source (from browser: $fromBrowser)',
      (tester) async {
        final client = MockClient(
          (_) async => http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'query': {
                  'search': [
                    {'title': '검수 작품', 'pageid': 5182},
                  ],
                },
              }),
            ),
            200,
          ),
        );
        await http.runWithClient(() async {
          await preparePhotoStorage(tester);
          final store = MemoryStore()..data = existing();
          final intake = FakeIntake();
          await open(tester, store, intake);
          await openRegistration(tester);

          Future<void> findSource() async {
            await openSourceSearch(tester);
            await tester.tap(find.widgetWithText(ChoiceChip, '웹 검색'));
            await tester.pumpAndSettle();
            await tester.enterText(
              find.widgetWithText(TextField, '검색어'),
              '검수 작품',
            );
            await tester.tap(find.byTooltip('자료 검색'));
            await tester.pumpAndSettle();
            await tester.tap(find.widgetWithText(ListTile, '검수 작품'));
            await tester.pumpAndSettle();
            if (fromBrowser) {
              await tester.tap(find.text('원문 열기'));
              await tester.pumpAndSettle();
              expect(
                find.byKey(const ValueKey('paper-back')).hitTestable(),
                findsOneWidget,
              );
            }
          }

          const oldText = '직접 적은 초안';
          const oldCitation = '메모해 둔 출처';
          if (fromBrowser) {
            await openDirectSourceEntry(tester);
            await tester.enterText(sourceField, oldText);
            await revealSourceCitation(tester);
            await tester.enterText(
              find.byKey(const ValueKey('original-citation')),
              oldCitation,
            );
          }
          await findSource();
          final capture = find.text('캡처 가져오기');
          expect(capture.hitTestable(), findsOneWidget);
          intake.cancelPicker = true;
          await tester.tap(capture);
          await tester.pumpAndSettle();
          expect(capture.hitTestable(), findsOneWidget);
          expect(intake.scans, 0);
          intake.cancelPicker = false;

          if (fromBrowser) {
            intake.blocks = [];
            await tester.tap(capture);
            await tester.pumpAndSettle();
            expect(find.text('입력한 원문을 바꿀까요?'), findsOneWidget);
            await tester.tap(find.text('바꾸기'));
            await tester.pumpAndSettle();
            expect(intake.scans, 1);
            expect(
              tester.widget<TextField>(sourceField).controller!.text,
              oldText,
            );
            expect(
              tester
                  .widget<TextField>(
                    find.byKey(const ValueKey('original-citation')),
                  )
                  .controller!
                  .text,
              oldCitation,
            );
            expect(find.textContaining('읽힌 글자가 없어요.'), findsOneWidget);
            intake.blocks = ['캡처 첫 문단', '캡처 둘째 문단'];
            await findSource();
          } else {
            intake.blocks = ['캡처 첫 문단', '캡처 둘째 문단'];
          }
          await tester.tap(capture);
          await tester.pumpAndSettle();
          if (fromBrowser) {
            await tester.tap(find.text('바꾸기'));
            await tester.pumpAndSettle();
          }
          expect(intake.photos, fromBrowser ? 3 : 2);
          expect(intake.pickedWithCamera, isFalse);
          expect(intake.scans, fromBrowser ? 2 : 1);
          expect(find.text('원문 확인'), findsOneWidget);
          expect(photoDraft(tester), '캡처 첫 문단\n\n캡처 둘째 문단');
          expect(store.data.activeRecord!.originals, isEmpty);
          await chooseAllPhotoText(tester);
          await saveWithPhoto(tester);
          final saved = store.data.activeRecord!.originals.single;
          expect(saved.text, '캡처 첫 문단\n\n캡처 둘째 문단');
          expect(saved.citation, contains('curid=5182'));
          expect(saved.photoId, isNotNull);
          expect(store.data.activePage!.text, existing().activePage!.text);
        }, () => client);
      },
    );
  }

  testWidgets(
    'Source search fits its title and shares recommendation rows on a narrow screen',
    (tester) async {
      await open(tester, MemoryStore(), FakeIntake());
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openRegistration(tester);

      Finder expectCenteredTitle(String name) {
        final title = find.descendant(
          of: find.byType(PaperPanelTitle),
          matching: find.text(name),
        );
        final paragraph = tester.renderObject<RenderParagraph>(title);
        final lines = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: name.length),
        );
        expect(lines.map((line) => line.top).toSet(), hasLength(1));
        expect(tester.getCenter(title).dx, closeTo(160, .5));
        return title;
      }

      expectCenteredTitle('원문 담기');
      expect(find.byType(SourceIntakeHome), findsOneWidget);
      await openSourceSearch(tester);
      expect(find.text('추천 작품'), findsOneWidget);
      final recommendation = find.byType(CatalogWorkRow).first;
      final recommendedRow = tester.widget<CatalogWorkRow>(recommendation);
      final recommendationKey = (recommendedRow.key! as ValueKey<String>).value
          .substring('intake-work-'.length);
      final catalogueKey = int.tryParse(recommendationKey) == null
          ? recommendationKey
          : 'wikisource-work-$recommendationKey';
      final art = find.descendant(
        of: recommendation,
        matching: find.byType(WorkIllustration),
      );
      final recommendedArt = tester.widget<WorkIllustration>(art);
      final title = expectCenteredTitle('원문 찾기');
      final tabs = find.widgetWithText(ChoiceChip, '작품 둘러보기');
      final query = find.byKey(const ValueKey('source-catalog-query'));
      final filter = find.widgetWithText(ChoiceChip, '전체');
      expect(
        tester.getRect(tabs).top,
        greaterThanOrEqualTo(tester.getRect(title).bottom),
      );
      expect(
        tester.getRect(query).top,
        greaterThanOrEqualTo(tester.getRect(tabs).bottom),
      );
      expect(
        tester.getRect(filter).top,
        greaterThanOrEqualTo(tester.getRect(query).bottom),
      );
      await tester.enterText(query, recommendedRow.title);
      await tester.pumpAndSettle();
      final work = find.byKey(ValueKey(catalogueKey));
      await tester.ensureVisible(work);
      expect(
        tester
            .getSize(find.descendant(of: work, matching: find.byType(ListTile)))
            .height,
        greaterThanOrEqualTo(48),
      );
      final resultArt = tester.widget<WorkIllustration>(
        find.descendant(of: work, matching: find.byType(WorkIllustration)),
      );
      expect(resultArt.asset, recommendedArt.asset);
      expect(resultArt.width, recommendedArt.width);
      expect(resultArt.height, recommendedArt.height);
      await tester.tap(find.widgetWithText(ChoiceChip, '웹 검색'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byTooltip('자료 검색')).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.widgetWithText(ChoiceChip, '작품 제목')).top,
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('The curated shelf includes long poems and omits other works', (
    tester,
  ) async {
    final store = MemoryStore();
    await open(tester, store, FakeIntake());
    await openRegistration(tester);
    await openSourceSearch(tester);
    final query = find.byKey(const ValueKey('source-catalog-query'));

    await tester.enterText(query, '가갸날');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('wikisource-work-1362')), findsNothing);
    expect(find.text('다른 제목이나 작가로 찾아보세요.'), findsOneWidget);

    await tester.enterText(query, '빼앗긴 들');
    await tester.pumpAndSettle();
    final work = find.byKey(const ValueKey('wikisource-work-3044'));
    expect(work, findsOneWidget);
    expect(tester.widget<CatalogWorkRow>(work).subtitle, contains('약 610자'));
    expect(store.data.records, isEmpty);
  });

  testWidgets('A catalog novel keeps the chosen scene through a save retry', (
    tester,
  ) async {
    await preparePhotoStorage(tester);
    final requests = <Uri>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'parse': {
              'pageid': 2370,
              'revid': 468924,
              'categories': [
                {'category': 'PD-old-50'},
              ],
              'text':
                  '<div class="mw-parser-output"><div class="ws-header">'
                  '<p>작품 머리말</p></div><p>'
                  "새침하게 흐린 품이 눈이 올 듯하더니 눈은 아니 오고 얼다가 만 비가 추적추적 내리었다."
                  '<sup>각주</sup></p>'
                  '<p>'
                  "이날이야말로 동소문 안에서 인력거꾼 노릇을 하는 김 첨지에게는 오래간만에도 닥친 운수 좋은 날이었다."
                  '</p>'
                  '<p>인제 설렁탕을 사줄 수도 있다.</p>'
                  '<p>'
                  "김 첨지는 취중에도 설렁탕을 사가지고 집에 다달았다. 집이라 해도 물론 셋집이요, 또 집 전체를 세든 게 아니라 안과 뚝떨어진 행랑방 한 간을 빌려 든 것인데 물을 길어대고 한 달에 일 원씩 내는 터이다. 만일 김 첨지가 주기를 띠지 않았던들 한 발을 대문에 들여놓았을 제 그곳을 지배하는 무시무시한 정적(靜寂) — 폭풍우가 지나간 뒤의 바다 같은 정적에 다리가 떨렸으리라."
                  '</p></div>',
            },
          }),
        ),
        200,
      );
    });

    await http.runWithClient(() async {
      final store = MemoryStore();
      await open(tester, store, FakeIntake());
      await openRegistration(tester);
      await openSourceSearch(tester);
      await tester.enterText(
        find.byKey(const ValueKey('source-catalog-query')),
        '현 진 건',
      );
      await tester.pumpAndSettle();
      expect(requests, isEmpty);
      final novel = find.byKey(const ValueKey('wikisource-work-2370'));
      final poemFilter = find.widgetWithText(ChoiceChip, '시');
      final novelFilter = find.widgetWithText(ChoiceChip, '소설');
      await tester.tap(poemFilter);
      await tester.pumpAndSettle();
      expect(novel, findsNothing);
      expect(find.text('다른 제목이나 작가로 찾거나 갈래를 바꿔 보세요.'), findsOneWidget);
      await tester.tap(novelFilter);
      await tester.pumpAndSettle();
      expect(requests, isEmpty);
      expect(tester.widget<ChoiceChip>(novelFilter).selected, isTrue);
      final row = tester.widget<CatalogWorkRow>(novel);
      expect(row.title, '운수 좋은 날');
      expect(row.subtitle, '현진건 · 소설 · 대표 구절');
      await tester.tap(novel);
      await tester.pumpAndSettle();
      expect(requests.single.queryParameters['oldid'], '468924');
      expect(find.text('운수 좋은 날'), findsOneWidget);
      expect(find.text('추적추적 내리는 비'), findsOneWidget);
      expect(find.text('인제 설렁탕을 사줄 수도 있다.'), findsNothing);
      final page = find.byKey(const ValueKey('full-work-page'));
      await tester.runAsync(() async {
        await tester.tap(find.text('작품 전체 보기'));
        await tester.pump();
        for (var frame = 0; frame < 50 && page.evaluate().isEmpty; frame++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump(const Duration(milliseconds: 30));
        }
      });
      await tester.pumpAndSettle();
      expect(find.textContaining('인제 설렁탕을 사줄 수도 있다.'), findsOneWidget);
      expect(find.text('필사하기'), findsNothing);
      expect(requests, hasLength(1));
      expect(store.data.records, isEmpty);
      await tester.tap(page);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('읽던 대목으로 돌아가기').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('추적추적 내리는 비'), findsOneWidget);
      expect(find.text('인제 설렁탕을 사줄 수도 있다.'), findsNothing);
      expect(find.byKey(const ValueKey('catalog-passage-2')), findsNothing);
      expect(store.data.records, isEmpty);
      Navigator.of(tester.element(find.text('운수 좋은 날'))).maybePop();
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(novelFilter).selected, isTrue);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('source-catalog-query')),
            )
            .controller!
            .text,
        '현 진 건',
      );
      await tester.tap(novel);
      await tester.pumpAndSettle();
      expect(requests, hasLength(2));
      final chooser = find.byKey(const ValueKey('catalog-passage-chooser'));
      await tester.tap(chooser);
      await tester.pumpAndSettle();
      final second = find.text('설렁탕을 들고 집으로');
      await tester.ensureVisible(second);
      await tester.tap(second);
      await tester.pumpAndSettle();
      expect(requests, hasLength(2));
      expect(store.data.records, isEmpty);
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.text('추적추적 내리는 비'), findsNothing);

      final passage = find.byKey(const ValueKey('catalog-passage-1'));
      final transcribe = find.descendant(
        of: passage,
        matching: find.widgetWithText(TextButton, '필사하기'),
      );
      store.fail = true;
      await tester.ensureVisible(transcribe);
      await tester.tap(transcribe);
      await tester.pumpAndSettle();
      expect(find.text('필사 쪽을 저장하지 못했어요. 다시 눌러 주세요.'), findsOneWidget);
      expect(store.data.records, isEmpty);
      store.fail = false;
      await tester.tap(transcribe);
      await settleSourceSheets(tester);
      expect(requests, hasLength(2));
      expect(find.byType(SourceImportSheet), findsNothing);
      final saved = store.data.activeRecord!.originals.single;
      expect(
        saved.text,
        "만일 김 첨지가 주기를 띠지 않았던들 한 발을 대문에 들여놓았을 제 그곳을 지배하는 무시무시한 정적(靜寂) — 폭풍우가 지나간 뒤의 바다 같은 정적에 다리가 떨렸으리라.",
      );
      expect(saved.citation, contains('운수 좋은 날 · 현진건 · 위키문헌'));
      expect(saved.citation, endsWith(' · 설렁탕을 들고 집으로'));
      expect(store.data.activePage!.guidedOriginalId, saved.id);
      expect(remainingInline(tester), saved.text);
    }, () => client);
  });

  testWidgets('A translated novel saves just one excerpt with its license', (
    tester,
  ) async {
    final store = MemoryStore();
    await open(tester, store, FakeIntake());
    await openRegistration(tester);
    await openSourceSearch(tester);
    await tester.enterText(
      find.byKey(const ValueKey('source-catalog-query')),
      '앨리스',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('translated-novel-23000')));
    await tester.pumpAndSettle();
    expect(find.text('체셔 고양이에게 길을 묻다'), findsOneWidget);
    expect(find.text('흰 토끼를 따라'), findsNothing);
    final card = find.byKey(const ValueKey('catalog-passage-1'));
    final start = find.descendant(
      of: card,
      matching: find.widgetWithText(TextButton, '필사하기'),
    );
    expect(store.data.records, isEmpty);
    await Scrollable.ensureVisible(tester.element(start), alignment: 0.75);
    await tester.pumpAndSettle();
    await tester.tap(start);
    await settleSourceSheets(tester);
    final saved = store.data.activeRecord!.originals.single;
    expect(saved.text, contains('어느 쪽 길로 가야 하는지'));
    expect(saved.text, endsWith('충분히 오래 걷기만 한다면.”'));
    expect(saved.citation, contains('Dao Consulting (lib.txid.uk) 한국어판'));
    expect(
      saved.citation,
      contains('https://creativecommons.org/licenses/by/4.0/'),
    );
    expect(saved.citation, contains('체셔 고양이에게 길을 묻다'));
    expect(store.data.activePage!.guidedOriginalId, saved.id);
  });

  testWidgets('Reviewed poem imports all stanzas and keeps line breaks', (
    tester,
  ) async {
    final requests = <Uri>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      final params = request.url.queryParameters;
      final data = params['action'] == 'parse'
          ? {
              'parse': {
                'pageid': 1515,
                'revid': 387685,
                'text':
                    '<p>머리말</p><div class="poem"><p>첫 연<br>둘째 줄<br><br>'
                    '고르지 않은 연<br>&nbsp;<br>마지막 연<br>다음 줄</p></div>',
                'categories': [
                  {'category': 'PD-old-70'},
                ],
              },
            }
          : {
              'query': {
                'search': [
                  {'title': '서시', 'pageid': 1515},
                ],
              },
            };
      return http.Response.bytes(utf8.encode(jsonEncode(data)), 200);
    });
    await http.runWithClient(() async {
      final store = MemoryStore();
      await open(tester, store, FakeIntake());
      await openRegistration(tester);
      await openSourceSearch(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, '웹 검색'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, '검색어'), '서시');
      await tester.tap(find.byTooltip('자료 검색'));
      await tester.pumpAndSettle();
      expect(requests, hasLength(1));
      await tester.tap(find.widgetWithText(ListTile, '서시'));
      await tester.pumpAndSettle();
      expect(requests.last.queryParameters['oldid'], '387685');
      expect(find.text('머리말'), findsNothing);
      expect(find.byType(CheckboxListTile), findsNothing);
      final import = find.widgetWithText(FilledButton, '원문 가져오기');
      await tester.tap(import);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(sourceField).controller!.text,
        '첫 연\n둘째 줄\n\n고르지 않은 연\n\n마지막 연\n다음 줄',
      );
      await revealSourceCitation(tester);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('original-citation')))
            .controller!
            .text,
        '서시 · 윤동주 · 위키문헌 · https://ko.wikisource.org/w/index.php?oldid=387685',
      );
      expect(store.data.records, isEmpty);
    }, () => client);
  });

  testWidgets(
    'Browsing opens the reviewed edition before starting transcription',
    (tester) async {
      final requests = <Uri>[];
      final release = Completer<void>();
      final client = MockClient((request) async {
        requests.add(request.url);
        await release.future;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'parse': {
                'pageid': 2921,
                'revid': 389127,
                'categories': [
                  {'category': 'PD-old-70'},
                ],
                'text':
                    '<div class="poem"><p><big>모란이 피기까지는</big><br>첫 줄<br>둘째 줄</p></div>',
              },
            }),
          ),
          200,
        );
      });
      await http.runWithClient(() async {
        final store = MemoryStore();
        await open(tester, store, FakeIntake());
        await openRegistration(tester);
        final more = find.byKey(const ValueKey('source-search-direct'));
        await tester.ensureVisible(more);
        await tester.tap(more);
        await tester.pumpAndSettle();
        expect(find.text('작품 제목이나 작가'), findsOneWidget);
        expect(find.widgetWithText(TextField, '검색어'), findsNothing);
        expect(requests, isEmpty);
        await tester.enterText(
          find.byKey(const ValueKey('source-catalog-query')),
          '모란 이 피기',
        );
        await tester.pumpAndSettle();
        final poem = find.byKey(const ValueKey('wikisource-work-2921'));
        await tester.ensureVisible(poem);
        await tester.pumpAndSettle();
        expect(tester.widget<CatalogWorkRow>(poem).title, '모란이 피기까지는');
        await tester.tap(poem);
        await tester.pump();
        expect(requests.single.queryParameters['oldid'], '389127');
        expect(store.writes, 0);
        expect(requests, hasLength(1));
        release.complete();
        await settleSourceSheets(tester);
        expect(find.text('첫 줄\n둘째 줄'), findsOneWidget);
        expect(store.writes, 0);
        await tester.tap(find.text('필사하기'));
        await settleSourceSheets(tester);
        expect(store.writes, 1);
        expect(find.text('원문 미리보기'), findsNothing);
        expect(find.byType(SourceImportSheet), findsNothing);
        final saved = store.data.activeRecord!.originals.single;
        expect(saved.text, '첫 줄\n둘째 줄');
        expect(store.data.activePage!.guidedOriginalId, saved.id);
        expect(remainingInline(tester), saved.text);
      }, () => client);
    },
  );

  for (final existingText in [false, true]) {
    testWidgets(
      'Catalog transcription retries loading and preserves prior writing (existing text: $existingText)',
      (tester) async {
        final requests = <Uri>[];
        final client = MockClient((request) async {
          requests.add(request.url);
          if (!existingText && requests.length == 1) {
            return http.Response('', 503);
          }
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'parse': {
                  'pageid': 1515,
                  'revid': 387685,
                  'categories': [
                    {'category': 'PD-old-70'},
                  ],
                  'text': '<div class="poem"><p>첫 번째 연</p><p>옮겨 쓸 연</p></div>',
                },
              }),
            ),
            200,
          );
        });
        await http.runWithClient(() async {
          final store = MemoryStore();
          if (existingText) {
            store.data = const Library(
              books: [
                Book(
                  id: 'book',
                  title: '기록',
                  originals: [RegisteredOriginal('previous', '이미 담은 원문')],
                ),
              ],
              records: [WritingRecord(id: 'r', bookId: 'book', title: '글')],
              pages: [
                WritingPage(id: 'p', recordId: 'r', number: 1, text: '이미 쓴 글'),
              ],
              activePageId: 'p',
              writing: true,
            );
          }
          await open(tester, store, FakeIntake());
          await openRegistration(tester);
          if (existingText) {
            await openDirectSourceEntry(tester);
            await tester.enterText(sourceField, '새로 적던 원문');
            await tester.pumpAndSettle();
          }
          expect(requests, isEmpty);
          await openSourceSearch(tester);
          await tester.pumpAndSettle();
          expect(find.text('작품 제목이나 작가'), findsOneWidget);
          expect(requests, isEmpty);
          await tester.enterText(
            find.byKey(const ValueKey('source-catalog-query')),
            '서시',
          );
          await tester.pumpAndSettle();
          final poem = find.byKey(const ValueKey('wikisource-work-1515'));
          await tester.ensureVisible(poem);
          await tester.tap(poem);
          await settleSourceSheets(tester);
          if (existingText) {
            final dialog = find.byType(AlertDialog);
            expect(find.text('작성 중인 원문을 바꾸고 필사할까요?'), findsOneWidget);
            final writes = store.writes;
            await tester.tap(find.widgetWithText(TextButton, '취소'));
            await tester.pumpAndSettle();
            expect(store.writes, writes);
            await tester.tap(
              find.byKey(const ValueKey('paper-back')).hitTestable(),
            );
            await settleSourceSheets(tester);
            expect(
              tester.widget<TextField>(sourceField).controller!.text,
              '새로 적던 원문',
            );
            await tester.tap(find.text('새 원문 찾기'));
            await tester.pumpAndSettle();
            await tester.enterText(
              find.byKey(const ValueKey('source-catalog-query')),
              '서시',
            );
            await tester.pumpAndSettle();
            await tester.tap(poem);
            await tester.pumpAndSettle();
            await tester.tap(
              find.descendant(of: dialog, matching: find.text('필사하기')),
            );
            await settleSourceSheets(tester);
          } else {
            expect(find.text('원문을 불러오지 못했어요. 다시 불러와 주세요.'), findsOneWidget);
            expect(store.writes, 0);
            await tester.tap(find.text('다시 불러오기'));
            await settleSourceSheets(tester);
            expect(store.writes, 0);
            await tester.tap(find.text('필사하기'));
            await settleSourceSheets(tester);
          }
          expect(
            requests.map((request) => request.queryParameters['oldid']),
            List.filled(2, '387685'),
          );
          expect(find.text('원문 미리보기'), findsNothing);
          final saved = existingText
              ? store.data.books.single.originals.last
              : store.data.activeRecord!.originals.last;
          final page = store.data.activePage!;
          expect(saved.text, '첫 번째 연\n\n옮겨 쓸 연');
          expect(saved.citation, contains('oldid=387685'));
          expect(page.guidedOriginalId, saved.id);
          expect(page.text, isEmpty);
          expect(page.referenceOnly, isFalse);
          if (existingText) {
            expect(store.data.books.single.originals.first.id, 'previous');
            expect(store.data.activeRecord!.bookId, 'book');
            expect(store.data.pages.first.text, '이미 쓴 글');
            expect(store.data.pages.first.guidedOriginalId, isNull);
            expect(page.number, 1);
            expect(
              store.data.activeRecord!.id,
              isNot(store.data.records.first.id),
            );
          }
          expect(reading, findsNothing);
          expect(find.byType(SourceImportSheet), findsNothing);
          expect(remainingInline(tester), saved.text);
        }, () => client);
      },
    );
  }

  test('A complete unique word can suggest text before a second word', () {
    const original = RegisteredOriginal('a', '아침이다. 햇빛이 책장에 내려앉았다.');
    const repeated = RegisteredOriginal('b', '햇빛이 창문에 번졌다.');
    const duplicateWithin = RegisteredOriginal('c', '햇빛이 곁에, 햇빛이 앞에.');
    OriginalMatch? findMatch(
      List<RegisteredOriginal> originals,
      String typed,
    ) => matchOriginal(originals, typed, typed.length);

    expect(findMatch([original], '햇빛이')?.remainder, ' 책장에 내려앉았다.');
    expect(
      findMatch([
        const RegisteredOriginal('short', '봄 바람이 분다.'),
      ], '봄')?.remainder,
      ' 바람이 분다.',
    );
    expect(findMatch([original], '햇빛'), isNull);
    expect(findMatch([original], '빛이'), isNull);
    expect(findMatch([original], '햇빛이 책')?.remainder, '장에 내려앉았다.');
    expect(findMatch([original, repeated], '햇빛이'), isNull);
    expect(findMatch([duplicateWithin], '햇빛이'), isNull);
    expect(findMatch([original], '햇빛이 문'), isNull);
  });

  test(
    'A saved reflection follows the marked words while the line continues',
    () {
      const original = RegisteredOriginal(
        'saved',
        '책장에 천천히 내려앉았다.',
        reflection: OriginalReflection('천천히 쓰자.', mark: PencilMark(0, 3)),
      );
      const written = '책장에 천천히';
      final attachment = reflectionForWriting(
        [original],
        written,
        written.length,
      )!;
      expect(attachment.match.original, original);
      expect(attachment.offset, 3);
    },
  );

  testWidgets('A margin pencil leaves with the clipped writing line', (
    tester,
  ) async {
    const first = '책장에 햇빛이 내려앉았다.';
    const note = '천천히 읽고 싶다.';
    final store = MemoryStore()
      ..data = Library(
        records: const [
          WritingRecord(
            id: 'r',
            title: '필사',
            originals: [
              RegisteredOriginal(
                'o',
                first,
                reflection: OriginalReflection(note, mark: PencilMark(0, 3)),
              ),
            ],
          ),
        ],
        pages: [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            text: '$first\n${List.filled(25, '다른 필사 줄').join('\n')}',
          ),
        ],
        activePageId: 'p',
        writing: true,
      );
    await open(tester, store, FakeIntake());
    final marker = find.descendant(
      of: find.byKey(const ValueKey('writing-reflection')),
      matching: find.byIcon(CupertinoIcons.pencil),
    );
    expect(marker, findsOneWidget);
    tester.widget<TextField>(bodyField).scrollController!.jumpTo(12);
    await tester.pumpAndSettle();
    expect(marker, findsNothing);
    expect(store.data.activeRecord!.originals.single.reflection!.text, note);
  });

  testWidgets('Book originals can open from another record', (tester) async {
    const title = '함께 읽는 책';
    const first = '서두를 건너뛰어도 됩니다. 햇빛이 책장에 천천히 내려앉았다.';
    const second = '햇빛이 책장까지 번졌다.';
    final store = MemoryStore()
      ..data = const Library(
        books: [
          Book(id: 'b', title: title),
          Book(
            id: 'other',
            title: '다른 책',
            originals: [
              RegisteredOriginal('other-original', '햇빛이 책장에 다른 이야기가 남았다.'),
            ],
          ),
        ],
        records: [
          WritingRecord(id: 'r', bookId: 'b', title: '첫 필사'),
          WritingRecord(id: 'r2', bookId: 'b', title: '둘째 필사'),
        ],
        pages: [
          WritingPage(id: 'p', recordId: 'r', number: 1),
          WritingPage(id: 'p2', recordId: 'r2', number: 1, text: '먼저 쓰던 기록'),
        ],
        activePageId: 'p',
        writing: true,
      );
    await open(tester, store, FakeIntake());
    expect(find.byTooltip('여기에 필사 추가'), findsNothing);
    expect(find.text('다음 쪽'), findsNothing);
    Future<void> saveOriginal(String source, String citation) async {
      await openDirectSourceEntry(tester);
      await tester.enterText(sourceField, source);
      await revealSourceCitation(tester);
      await tester.enterText(
        find.byKey(const ValueKey('original-citation')),
        citation,
      );
      await tester.tap(confirm);
      await tester.pumpAndSettle();
    }

    await openRegistration(tester);
    await saveOriginal(first, '12쪽');
    expect(store.data.books.first.originals.single.text, first);
    expect(store.data.records.first.originals, isEmpty);
    await tester.tap(closeIn(reading));
    await tester.pumpAndSettle();
    await tester.tap(find.text('책장'));
    await tester.pumpAndSettle();
    expect(find.text('목차'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('shelf-book-b')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-book-contents')));
    await tester.pumpAndSettle();
    final collection = find.byType(CollectionSheet);
    final bookOriginals = find.descendant(
      of: collection,
      matching: find.text('담은 원문'),
    );
    await tester.ensureVisible(bookOriginals);
    await tester.tap(bookOriginals);
    await tester.pumpAndSettle();
    await openOriginalRegistration(tester);
    await saveOriginal(second, '45쪽');
    expect(store.data.books.first.originals.map((entry) => entry.text), [
      first,
      second,
    ]);
    expect(store.data.books.last.originals.single.id, 'other-original');
    expect(store.data.pages.map((page) => page.text), ['', '먼저 쓰던 기록']);
    await tester.tap(closeIn(reading));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('contents-record-r2')));
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'p2');

    final overlay = transcriptionReference;
    final body = tester.widget<TextField>(bodyField).controller!;
    await tester.enterText(bodyField, '책장에');
    await tester.pumpAndSettle();
    expect(overlay, findsNothing);
    await tester.enterText(bodyField, '내 글을 쓰고\n\n햇빛이 책장에');
    await tester.pumpAndSettle();
    expect(overlay, findsNothing);
    final before = body.value;
    tester.widget<TextField>(bodyField).focusNode!.unfocus();
    await settleSourceSheets(tester);

    await tester.tap(place.hitTestable());
    await tester.pumpAndSettle();
    await showOriginalList(tester);
    expect(readingText, findsNothing);
    await tester.tap(find.text('12쪽'));
    await tester.pumpAndSettle();
    expect(find.text('12쪽'), findsOneWidget);
    expectReadingDisplay(tester.widget<Text>(readingText), first);
    expect(
      tester.getRect(reading),
      Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio),
    );
    await tester.tap(closeIn(reading));
    await tester.pumpAndSettle();
    await openOriginalRegistration(tester);
    await saveOriginal('정오의 종소리가 들렸다.', '60쪽');
    expect(store.data.books.first.originals, hasLength(3));
    expect(readingText, findsNothing);
    expect(find.text('정오의 종소리가 들렸다.'), findsOneWidget);
    expect(find.text('원문을 담았어요.'), findsOneWidget);
    await tester.tap(closeIn(reading));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(bodyField).controller, same(body));
    expect(body.value, before);
    expect(tester.widget<TextField>(bodyField).focusNode!.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(bodyField);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(bodyField).focusNode!.hasFocus, isTrue);
    expect(store.data.activePage!.text, before.text);
    expect(tester.testTextInput.isVisible, isTrue);
    final resumed = '${before.text} 천';
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: resumed,
        selection: TextSelection.collapsed(offset: resumed.length),
      ),
    );
    await tester.pumpAndSettle();
    expect(store.data.activePage!.text, resumed);
    expect(store.data.activePage!.passages, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Existing reflections remain editable without changing the writing paper',
    (tester) async {
      const source = '햇빛이 책장에 천천히 내려앉았다.';
      final store = MemoryStore()
        ..data = const Library(
          books: [
            Book(
              id: 'b',
              title: '책',
              originals: [
                RegisteredOriginal(
                  'o',
                  source,
                  citation: '첫 원문',
                  reflection: OriginalReflection('이전에 남긴 생각'),
                ),
                RegisteredOriginal('second', '다른 날의 문장', citation: '둘째 원문'),
              ],
            ),
          ],
          records: [WritingRecord(id: 'r', bookId: 'b', title: '필사')],
          pages: [
            WritingPage(id: 'p', recordId: 'r', number: 1, text: '햇빛이'),
            WritingPage(id: 'p2', recordId: 'r', number: 2),
          ],
          activePageId: 'p',
          writing: true,
          style: WritingStyle(pageMotion: false),
        );
      await open(tester, store, FakeIntake());
      await tester.enterText(bodyField, '햇빛이');
      final body = tester.widget<TextField>(bodyField).controller!;
      final before = body.value;
      const note = '오늘도 천천히 걷고 싶다.';
      final field = find.byKey(const ValueKey('original-reflection-input'));
      await tester.tap(place);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('o')));
      await tester.pumpAndSettle();
      expect(find.text('첫 원문'), findsOneWidget);
      final reflectionRow = find
          .ancestor(of: find.text('이전에 남긴 생각'), matching: find.byType(InkWell))
          .first;
      final bounds = tester.getRect(reflectionRow);
      expect(bounds.height, greaterThanOrEqualTo(48));
      await tester.tapAt(bounds.topLeft + const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(field, findsOneWidget);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '하ㄴ',
          selection: TextSelection.collapsed(offset: 2),
          composing: TextRange(start: 0, end: 2),
        ),
      );
      await tester.pump(const Duration(milliseconds: 450));
      expect(
        store.data.books.single.originals.first.reflection!.text,
        '이전에 남긴 생각',
      );

      store.fail = true;
      await tester.enterText(field, note);
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(find.text('느낀 점을 저장하지 못했어요.'), findsOneWidget);
      final retry = find.descendant(of: reading, matching: find.text('다시 저장'));
      expect(retry, findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, note);
      store.fail = false;
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(store.data.books.single.originals.first.reflection!.text, note);

      await tester.tap(closeIn(reading));
      await tester.pumpAndSettle();
      await tester.tap(closeIn(reading));
      await tester.pumpAndSettle();
      expect(body.value, before);
      expect(find.text(note), findsOneWidget);
      expect(field, findsNothing);
      expect(find.text('느낀 점 남기기'), findsNothing);

      await tester.tap(place);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('o')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(note).hitTestable().last);
      await tester.pumpAndSettle();
      await tester.enterText(field, '');
      await tester.tap(find.byTooltip('담은 원문'));
      await tester.pumpAndSettle();
      expect(store.data.books.single.originals.first.reflection, isNull);
      await tester.tap(find.text('다른 날의 문장'));
      await tester.pumpAndSettle();
      await tester.tap(closeIn(reading));
      await tester.pumpAndSettle();
      // Detail back returns to the original list, then to the writing page.
      await tester.tap(closeIn(reading));
      await tester.pumpAndSettle();
      await tester.tap(place);
      await tester.pumpAndSettle();
      await showOriginalList(tester);
      expect(readingText, findsNothing);
      expect(find.text('둘째 원문'), findsOneWidget);
      expect(find.text('다른 날의 문장').hitTestable(), findsOneWidget);
    },
  );

  testWidgets(
    'The linked original is in progress until its text is fully transcribed',
    (tester) async {
      const current = RegisteredOriginal(
        'current',
        '아침에 책을 펼쳤습니다. 다음 장을 천천히 읽었습니다.',
        citation: '아침에 읽은 글의 첫 대목에 붙인 긴 출처 이름',
        registeredAt: 1,
      );
      const another = RegisteredOriginal(
        'another',
        '저녁 강가에서 불빛이 보였습니다.',
        registeredAt: 2,
      );
      const written = '아침에 책을 펼쳤습니다.';
      final store = MemoryStore()
        ..data = Library(
          books: const [
            Book(id: 'b', title: '책', originals: [current, another]),
          ],
          records: const [WritingRecord(id: 'r', bookId: 'b', title: '필사')],
          pages: [
            WritingPage(
              id: 'p',
              recordId: 'r',
              number: 1,
              text: written,
              base: written.length,
              extent: written.length,
              guidedOriginalId: current.id,
              originalCitations: const ['이전 출처 기록'],
            ),
          ],
          activePageId: 'p',
          writing: true,
        );
      await open(tester, store, FakeIntake());
      tester.view.physicalSize = const Size(320, 700);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      final before = store.data.activePage!.toJson();

      await tester.tap(place);
      await tester.pumpAndSettle();
      expect(find.text('이 쪽에 남긴 출처'), findsNothing);
      final linkedRow = find.byWidgetPredicate(
        (widget) => widget is OriginalListItem && widget.title == current.text,
      );
      final otherRow = find.byWidgetPredicate(
        (widget) => widget is OriginalListItem && widget.title == another.text,
      );
      final label = find.text('쓰는 중');
      expect(label, findsOneWidget);
      expect(find.descendant(of: linkedRow, matching: label), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('쓰는 중')), findsOneWidget);
      expect(
        tester.getTopLeft(otherRow).dy,
        lessThan(tester.getTopLeft(linkedRow).dy),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(otherRow);
      await tester.pumpAndSettle();
      expect(find.text('필사하기'), findsOneWidget);
      await tester.tap(find.byTooltip('담은 원문'));
      await tester.pumpAndSettle();
      expect(find.descendant(of: linkedRow, matching: label), findsOneWidget);
      expect(store.data.activePage!.toJson(), before);

      await tester.tap(linkedRow);
      await tester.pumpAndSettle();
      await tester.tap(find.text('이어서 쓰기'));
      await tester.pumpAndSettle();
      expect(store.data.activePage!.toJson(), before);
      expect(store.data.pages, hasLength(1));

      final completed = current.text.replaceAll('.', '');
      await tester.enterText(bodyField, completed);
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: completed,
          selection: const TextSelection.collapsed(offset: 1),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(place);
      await tester.pumpAndSettle();
      expect(linkedRow, findsOneWidget);
      expect(label, findsNothing);
      expect(find.text('이 쪽에 남긴 출처'), findsNothing);
      expect(store.data.activePage!.originalCitations, ['이전 출처 기록']);
      expect(store.data.activePage!.text, completed);
    },
  );

  testWidgets(
    'Saved originals share catalogue rows independent of book decoration',
    (tester) async {
      const slip = BookDetailChoice(variant: 2, tone: 2);
      const divider = BookDetailChoice(variant: 1, tone: 3);
      const pencil = BookDetailChoice(variant: 1, tone: 2);
      const first = '햇빛이 책장에 내려앉았다.';
      final style = const WritingStyle().copy(
        fontIndex: 2,
        useDevelopmentTypeface: false,
        bookDetails: const BookDetailsStyle()
            .withChoice(BookDetailKind.sourceSlip, slip)
            .withChoice(BookDetailKind.recordDivider, divider)
            .withChoice(BookDetailKind.pencil, pencil),
      );
      final store = MemoryStore()
        ..data = Library(
          books: const [
            Book(
              id: 'b',
              title: '책',
              coverIndex: 2,
              paperIndex: 3,
              originals: [
                RegisteredOriginal(
                  'a',
                  first,
                  citation: '12쪽',
                  reflection: OriginalReflection(
                    '내일도 읽고 싶다.',
                    mark: PencilMark(0, 3),
                  ),
                ),
                RegisteredOriginal('b', '저녁이 창가에 내려왔다.', citation: '25쪽'),
              ],
            ),
          ],
          records: const [WritingRecord(id: 'r', bookId: 'b', title: '필사')],
          pages: const [WritingPage(id: 'p', recordId: 'r', number: 1)],
          activePageId: 'p',
          writing: true,
          style: style,
        );
      await open(tester, store, FakeIntake());
      final writingPaper = tester.widget<PaperBackdrop>(
        find.ancestor(of: place, matching: find.byType(PaperBackdrop)),
      );
      expect(writingPaper.color, paperColors[3]);
      await tester.tap(place);
      await tester.pumpAndSettle();
      final surface = find.byKey(const ValueKey('source-paper'));
      final paper = tester.widget<PaperBackdrop>(
        find.descendant(of: surface, matching: find.byType(PaperBackdrop)),
      );
      expect(tester.widget<PaperPanel>(surface).color, paper.color);
      const panel = originalPanelColor;
      expect(panel, isNot(writingPaper.color));
      expect(paper.color, panel);
      expect(paper.grainOpacity, panelGrainOpacity);
      expect(paper.coverIndex, isNull);
      expect(paper.binding.enabled, isFalse);
      final rows = find.descendant(
        of: reading,
        matching: find.byType(CatalogWorkRow),
      );
      expect(rows, findsNWidgets(2));
      expect(find.text('쓰는 중'), findsNothing);
      expect(find.text('책'), findsOneWidget);
      expect(
        find.descendant(of: reading, matching: find.byType(SourceSlip)),
        findsNothing,
      );
      expect(
        find.descendant(of: reading, matching: find.byType(RecordDivider)),
        findsNothing,
      );
      final firstRow = find.widgetWithText(CatalogWorkRow, first);
      expect(tester.widget<CatalogWorkRow>(firstRow).subtitle, '12쪽');
      expect(
        find.descendant(of: firstRow, matching: find.byType(Divider)),
        findsOneWidget,
      );
      final filter = find.byKey(const ValueKey('saved-original-marks'));
      final mark = find.descendant(of: filter, matching: find.byType(InkMark));
      expect(mark, findsNothing);
      await tester.tap(filter);
      await tester.pumpAndSettle();
      expect(mark, findsOneWidget);
      expect(rows, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('all-originals-filter')));
      await tester.pumpAndSettle();
      expect(mark, findsNothing);
      expect(rows, findsNWidgets(2));
      await tester.tap(find.text(first));
      await tester.pumpAndSettle();
      final span = tester.widget<Text>(readingText).textSpan! as TextSpan;
      expect(span.style!.fontFamily, 'NanumGothic');
      final washed = span.children!.whereType<TextSpan>().first;
      expect(washed.text, '햇빛이');
      expect(washed.style!.decoration, isNull);
      expect(
        washed.style!.backgroundColor,
        BookDetailDesign.color(
          BookDetailKind.pencil,
          pencil,
        ).withValues(alpha: .26),
      );
      expect(find.text('내일도 읽고 싶다.'), findsOneWidget);

      await tester.tap(closeIn(reading));
      await tester.pumpAndSettle();
      await openOriginalRegistration(tester);
      final capture = find.byType(SourceImportSheet);
      expect(
        tester
            .widget<Scaffold>(
              find.ancestor(of: capture, matching: find.byType(Scaffold)).first,
            )
            .backgroundColor,
        panel,
      );
      expect(find.text('추천 작품'), findsNothing);
      final catalog = find.byKey(const ValueKey('source-search-direct'));
      await tester.ensureVisible(catalog);
      await tester.tap(catalog);
      await tester.pumpAndSettle();
      final title = find.text('동백꽃');
      await tester.scrollUntilVisible(
        title,
        320,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('source-catalog-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final row = find.ancestor(
        of: title,
        matching: find.byType(CatalogWorkRow),
      );
      expect(tester.widget<CatalogWorkRow>(row).subtitle, '김유정 · 소설 · 대표 구절');
      expect(
        find.descendant(of: row, matching: find.byType(Divider)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.byType(SourceSlip)),
        findsNothing,
      );
      expect(
        tester
            .widget<PaperPanel>(
              find.ancestor(
                of: find.descendant(
                  of: find.byType(PaperPanelTitle),
                  matching: find.text('원문 찾기'),
                ),
                matching: find.byType(PaperPanel),
              ),
            )
            .color,
        panel,
      );
    },
  );

  testWidgets('Older sources and citation-only passages stay visible', (
    tester,
  ) async {
    final store = MemoryStore()
      ..data = existing().copy(
        records: const [
          WritingRecord(id: 'r', title: '필사', source: '기록에 있던 원문'),
        ],
        pages: const [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            passages: [
              PagePassage(
                id: 'a',
                start: 0,
                source: '줄에 붙인 원문',
                citation: '책 · 24쪽',
              ),
              PagePassage(id: 'b', start: 0, citation: '출처만 · 30쪽'),
            ],
          ),
        ],
      );
    await open(tester, store, FakeIntake());
    await tester.tap(place);
    await tester.pumpAndSettle();
    expect(find.text('기록에 있던 원문'), findsOneWidget);
    expect(find.text('줄에 붙인 원문'), findsOneWidget);
    expect(find.text('책 · 24쪽'), findsOneWidget);
    await tester.tap(find.text('출처만 · 30쪽'));
    await tester.pumpAndSettle();
    expect(find.text('출처를 남긴 기록입니다.'), findsOneWidget);
    expect(store.data.activePage!.passages, hasLength(2));
    await tester.tap(find.byTooltip('담은 원문'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('줄에 붙인 원문'));
    await tester.pumpAndSettle();
    expect(find.text('느낀 점 남기기'), findsNothing);
    expect(store.data.activePage!.passages.first.source, '줄에 붙인 원문');
    expect(store.data.activePage!.passages, hasLength(2));
  });

  testWidgets('Long drafts scroll lazily and preserve full edits on retry', (
    tester,
  ) async {
    final store = MemoryStore()..data = existing();
    final text = List.generate(
      420,
      (index) =>
          '${index + 1}번째 문단. 책갈피를 끼워 두고 오늘도 천천히 한 줄을 옮겨 적습니다. '
          '다음 문장을 읽기 전에 여기까지 쓰고 잠시 쉬어 갑니다.',
    ).join('\n\n');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async =>
          call.method == 'Clipboard.getData' ? {'text': text} : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await open(tester, store, FakeIntake());
    await openRegistration(tester);
    await tester.tap(find.byKey(const ValueKey('source-paste')));
    await tester.pumpAndSettle();

    final preview = find.byKey(const ValueKey('long-source-scroll'));
    expect(preview, findsOneWidget);
    expect(sourceField, findsNothing);
    expect(find.textContaining('420번째 문단'), findsNothing);
    await tester.drag(preview, const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(tester.widget<ListView>(preview).controller!.offset, greaterThan(0));

    final edit = find.text('글 고치기');
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    final controller = tester.widget<TextField>(sourceField).controller!;
    expect(controller.text, text);
    final edited = '가$text';
    const selection = TextSelection.collapsed(offset: 1);
    const composing = TextRange(start: 0, end: 1);
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: edited,
        selection: selection,
        composing: composing,
      ),
    );
    await tester.pump();
    expect(controller.selection, selection);
    expect(controller.value.composing, composing);
    expect(tester.widget<TextButton>(confirm).onPressed, isNull);

    tester.testTextInput.updateEditingValue(
      TextEditingValue(text: edited, selection: selection),
    );
    await tester.pumpAndSettle();
    final done = find.text('고치기 마치기');
    await tester.ensureVisible(done);
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(preview, findsOneWidget);

    await revealSourceCitation(tester);
    final citation = find.byKey(const ValueKey('original-citation'));
    await tester.ensureVisible(citation);
    await tester.enterText(citation, '필사 원전 · 2쪽');
    await tester.pumpAndSettle();
    store.fail = true;
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.byType(SourceImportSheet), findsOneWidget);
    expect(find.text('원문을 저장하지 못했어요. 이 화면에서 다시 담아 주세요.'), findsOneWidget);

    store.fail = false;
    await tester.tap(confirm);
    await settleSourceSheets(tester);
    final saved = store.data.activeRecord!.originals.single;
    expect(saved.text, edited);
    expect(saved.citation, '필사 원전 · 2쪽');
  });

  testWidgets(
    'Clipboard is read only on Paste; confirm saves a separate original',
    (tester) async {
      final store = MemoryStore()..data = existing();
      final intake = FakeIntake();
      var reads = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method != 'Clipboard.getData') return null;
          reads++;
          return {'text': ' 첫 줄\r\n\r\n둘째 줄 '};
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await open(tester, store, intake);
      final body = tester.widget<TextField>(bodyField).controller!;
      final original = body.value;
      await openRegistration(tester);
      expect(reads, 0);
      await tester.tap(find.byKey(const ValueKey('source-paste')));
      await tester.pumpAndSettle();
      expect(reads, 1);
      expect(
        tester.widget<TextField>(sourceField).controller!.text,
        '첫 줄\n\n둘째 줄',
      );
      expect(store.data.records.single.source, isEmpty);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(store.data.activeRecord!.originals.single.text, '첫 줄\n\n둘째 줄');
      expect(reading, findsOneWidget);
      await tester.tap(closeIn(reading));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(bodyField).controller, same(body));
      expect(body.value, original);
      expect(store.data.activePageId, 'p');
      await settleSourceSheets(tester);
      await tester.tap(place.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey(store.data.activeRecord!.originals.single.id)),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(readingText).textSpan!.toPlainText(),
        '첫 줄\n\n둘째 줄',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Photo text cleanup can save corrected paragraphs without opening transcription',
    (tester) async {
      await preparePhotoStorage(tester);
      final store = MemoryStore()
        ..data = const Library(
          records: [WritingRecord(id: 'r', title: '기존 기록')],
          pages: [WritingPage(id: 'p', recordId: 'r', number: 1)],
          activePageId: 'p',
          writing: true,
        );
      final intake = FakeIntake();
      await open(tester, store, intake);
      final body = tester.widget<TextField>(bodyField).controller!;
      await openRegistration(tester);
      await takePhoto(tester);
      expect(intake.photos, 1);
      expect(find.text('원문 확인'), findsOneWidget);
      expect(store.data.records.single.originals, isEmpty);
      await correctPhoto(tester, '첫 문단입니다.\n\n“둘째 문단입니다.”');
      final cleanup = find.text('특수문자 정리');
      await tester.ensureVisible(cleanup);
      await tester.tap(cleanup);
      await tester.pumpAndSettle();
      await chooseAllPhotoText(tester);
      await saveWithPhoto(tester);
      expect(
        store.data.activeRecord!.originals.single.text,
        '첫 문단입니다.\n\n"둘째 문단입니다."',
      );
      expect(reading, findsOneWidget);
      await tester.tap(closeIn(reading));
      await tester.pumpAndSettle();
      expect(store.data.activePage!.text, isEmpty);
      expect(tester.widget<TextField>(bodyField).controller, same(body));
      expect(tester.widget<TextField>(bodyField).focusNode!.hasFocus, isFalse);
      expect(transcriptionReference, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'One held drag selects across photo paragraphs and saves only that range',
    (tester) async {
      await preparePhotoStorage(tester);
      final store = MemoryStore()..data = existing();
      final previous = store.data.activePage!;
      final intake = FakeIntake();
      const first = '이쪽은 책의 머리글입니다.';
      const chosen = '오래 간직하고 싶은 문장입니다.';
      const last = '책의 맨 아래 적힌 글자입니다.';
      intake.positioned = SourceScan(
        intake.photo.bytes,
        const [
          ScanParagraph([
            ScanLine(first, bounds: Rect.fromLTWH(.1, .1, .8, .05)),
          ]),
          ScanParagraph([
            ScanLine(chosen, bounds: Rect.fromLTWH(.1, .4, .8, .05)),
          ]),
          ScanParagraph([
            ScanLine(last, bounds: Rect.fromLTWH(.1, .8, .8, .05)),
          ]),
        ],
        width: 800,
        height: 1000,
      );
      await open(tester, store, intake);
      await openRegistration(tester);
      await takePhoto(tester);

      expect(find.text('사진 보며 필사하기'), findsNothing);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      final draft = photoDraft(tester);
      final start = draft.indexOf(chosen) + 1;
      final end = draft.indexOf(last) + 5;
      final from = photoCharacter(tester, start);
      final to = photoCharacter(tester, end - 1);
      final gesture = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 350));
      await gesture.moveTo(to);
      await tester.pump();

      expect(tester.testTextInput.isVisible, isFalse);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      expect(
        tester.widget<PhotoExcerptPaper>(find.byType(PhotoExcerptPaper)).range,
        isNull,
      );
      await gesture.up();
      await tester.pumpAndSettle();
      final range = tester
          .widget<PhotoExcerptPaper>(find.byType(PhotoExcerptPaper))
          .range!;
      expect(range, TextRange(start: start, end: end));
      final selected = draft.substring(start, end).trim();

      await saveWithPhoto(
        tester,
        action: find.byKey(const ValueKey('source-save-and-write')),
      );
      await settleSourceSheets(tester);
      final page = store.data.activePage!;
      final link = page.passages.single.original!;
      expect(
        store.data.pages.firstWhere((page) => page.id == previous.id).toJson(),
        previous.toJson(),
      );
      expect(page.text, isEmpty);
      expect(link.text, selected);
      final original = store.data.activeRecord!.originals.single;
      expect(original.photoLines, hasLength(2));
      expect(original.photoLines.first.range.start, 0);
      expect(original.photoLines.last.range.end, selected.length);
      expect(link.photoRegion![1], closeTo(.388, .002));
      expect(
        await tester.runAsync(
          () => const OriginalPhotoStore().load(link.photoId!),
        ),
        intake.photo.bytes,
      );
      expect(remainingInline(tester), selected);
      expect(find.byType(OriginalPhoto), findsNothing);
    },
  );

  testWidgets(
    'Photo review excludes a margin page number from saved text and rows',
    (tester) async {
      await preparePhotoStorage(tester);
      final store = MemoryStore()..data = existing();
      final intake = FakeIntake();
      const first = '이 책은 삶의 의미와 시간의 짧';
      const second = '음에 관한 글.';
      const third = '55편의 글을 읽으며 문장을 간직합니다.';
      intake.positioned = SourceScan(
        intake.photo.bytes,
        const [
          ScanParagraph([
            ScanLine(first, bounds: Rect.fromLTWH(.1, .15, .8, .035)),
            ScanLine(second, bounds: Rect.fromLTWH(.1, .20, .3, .035)),
          ]),
          ScanParagraph([
            ScanLine(third, bounds: Rect.fromLTWH(.1, .45, .8, .035)),
            ScanLine('12', bounds: Rect.fromLTWH(.1, .83, .035, .022)),
          ]),
        ],
        width: 800,
        height: 1000,
      );
      await open(tester, store, intake);
      await openRegistration(tester);
      await takePhoto(tester);
      expect(photoDraft(tester), '$first$second\n\n$third');
      await openPhotoMenu(tester);
      await tester.tap(find.text('사진 속 줄바꿈 보기'));
      await tester.pumpAndSettle();
      expect(photoDraft(tester), '$first\n$second\n\n$third');
      await chooseAllPhotoText(tester);
      await saveWithPhoto(
        tester,
        action: find.byKey(const ValueKey('source-save-and-write')),
      );
      await settleSourceSheets(tester);

      final link = store.data.activePage!.passages.single.original!;
      final original = store.data.activeRecord!.originals.single;
      expect(link.text, '$first\n$second\n\n$third');
      expect(original.text, link.text);
      expect(original.photoLines, hasLength(3));
      expect(original.photoLines.last.range.end, original.text.length);
      expect(
        await tester.runAsync(
          () => const OriginalPhotoStore().load(original.photoId!),
        ),
        intake.photo.bytes,
      );
    },
  );

  testWidgets(
    'Photo wraps are joined before choosing and retain their photo rows',
    (tester) async {
      await preparePhotoStorage(tester);
      final store = MemoryStore()..data = existing();
      final intake = FakeIntake();
      const first = '이 책은 삶의 의미와 시간의 짧';
      const last = '음에 관한 글.';
      intake.positioned = SourceScan(
        intake.photo.bytes,
        const [
          ScanParagraph([
            ScanLine(
              first,
              confidence: .42,
              bounds: Rect.fromLTWH(.1, .15, .8, .035),
            ),
            ScanLine(
              last,
              confidence: .6,
              bounds: Rect.fromLTWH(.1, .2, .3, .035),
            ),
          ]),
        ],
        width: 800,
        height: 1000,
      );
      await open(tester, store, intake);
      await openRegistration(tester);
      await takePhoto(tester);

      expect(photoDraft(tester), '$first$last');
      await tester.tapAt(photoCharacter(tester, first.length + 4));
      await tester.pumpAndSettle();
      final paper = find.byType(PhotoExcerptPaper);
      String chosen() => tester
          .widget<PhotoExcerptPaper>(paper)
          .range!
          .textInside(photoDraft(tester));
      expect(chosen(), '$first$last');
      await openPhotoMenu(tester);
      await tester.tap(find.text('사진 속 줄바꿈 보기'));
      await tester.pumpAndSettle();
      expect(chosen(), '$first\n$last');
      await openPhotoMenu(tester);
      await tester.tap(find.text('읽기 좋게 줄 잇기'));
      await tester.pumpAndSettle();
      expect(chosen(), '$first$last');

      await saveWithPhoto(tester);
      final original = store.data.activeRecord!.originals.single;
      expect(original.text, '$first$last');
      expect(
        original.photoLines.map(
          (line) => original.text.substring(line.range.start, line.range.end),
        ),
        [first, last],
      );
      expect(store.data.activePage!.text, existing().activePage!.text);
    },
  );

  testWidgets(
    'A screenshot suggests the poem, preserves the image and can read the whole screen',
    (tester) async {
      await preparePhotoStorage(tester);
      final store = MemoryStore()..data = existing();
      final frame = image.Image(width: 300, height: 660);
      image.fill(frame, color: image.ColorRgb8(24, 24, 24));
      image.fillRect(
        frame,
        x1: 0,
        y1: 264,
        x2: 299,
        y2: 434,
        color: image.ColorRgb8(248, 248, 248),
      );
      final bytes = image.encodePng(frame, level: 0);
      ScanLine centered(String text, double y, double width) =>
          ScanLine(text, bounds: Rect.fromLTWH(.5 - width / 2, y, width, .04));
      final crop = SourceScan(
        bytes,
        [
          ScanParagraph([centered('고요한 저녁', .1, .16)]),
          ScanParagraph([centered('길을 따라 천천히 걷는다', .23, .52)]),
          ScanParagraph([centered('작은 바람이 지나간다', .34, .49)]),
          ScanParagraph([centered('마음에 빛이 남는다', .45, .43)]),
          ScanParagraph([centered('김가람', .77, .10)]),
        ],
        width: 300,
        height: 170,
      );
      final intake = FakeIntake(photo: SourcePhoto('screenshot.png', bytes))
        ..croppedPositioned = crop
        ..positioned = SourceScan(
          bytes,
          [
            ScanParagraph([centered('m.example.com', .1, .5)]),
            ScanParagraph([centered('길을 따라 천천히 걷는다', .48, .52)]),
          ],
          width: 300,
          height: 660,
        );
      await open(tester, store, intake);
      await openRegistration(tester);
      await tester.tap(find.byKey(const ValueKey('source-camera-direct')));
      await tester.pump();
      for (
        var attempt = 0;
        attempt < 120 && find.byType(PhotoExcerptPaper).evaluate().isEmpty;
        attempt++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 25));
      }
      await tester.pumpAndSettle();
      expect(intake.recognizedRegion!.top, closeTo(.4, .015));
      expect(photoDraft(tester), '길을 따라 천천히 걷는다\n작은 바람이 지나간다\n마음에 빛이 남는다');
      expect(find.text('고요한 저녁 · 김가람'), findsOneWidget);
      Future<void> waitForReading(String text) async {
        for (
          var attempt = 0;
          attempt < 120 && !photoDraft(tester).contains(text);
          attempt++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
          await tester.pump(const Duration(milliseconds: 25));
        }
        await tester.pumpAndSettle();
        expect(photoDraft(tester), contains(text));
      }

      await openPhotoMenu(tester);
      await tester.tap(find.text('사진 전체 다시 읽기'));
      await tester.pump();
      await waitForReading('m.example.com');
      expect(intake.recognizedRegion, isNull);
      expect(find.text('고요한 저녁 · 김가람'), findsNothing);
      await openPhotoMenu(tester);
      await tester.tap(find.text('사진 바꾸기'));
      await tester.pump();
      await waitForReading('마음에 빛이 남는다');
      expect(intake.recognizedRegion, isNotNull);
      await saveWithPhoto(tester);
      final saved = store.data.activeRecord!.originals.single;
      expect(saved.text, '길을 따라 천천히 걷는다\n작은 바람이 지나간다\n마음에 빛이 남는다');
      expect(saved.citation, '고요한 저녁 · 김가람');
      expect(saved.photoLines, hasLength(3));
      expect(saved.photoRegion![1], greaterThan(.4));
      expect(
        await tester.runAsync(
          () => const OriginalPhotoStore().load(saved.photoId!),
        ),
        bytes,
      );
    },
  );

  testWidgets('A photo line retry compares both readings before changing it', (
    tester,
  ) async {
    await preparePhotoStorage(tester);
    final store = MemoryStore()..data = existing();
    final frame = image.Image(width: 120, height: 90);
    image.fill(frame, color: image.ColorRgb8(230, 225, 210));
    final bytes = image.encodePng(frame);
    final intake = FakeIntake(photo: SourcePhoto('page.png', bytes))
      ..positioned = SourceScan(bytes, const [
        ScanParagraph([
          ScanLine(
            '편지를 쓰다.',
            confidence: .48,
            bounds: Rect.fromLTWH(.1, .2, .75, .1),
          ),
          ScanLine('다음 문장입니다.', bounds: Rect.fromLTWH(.1, .4, .75, .1)),
        ]),
      ])
      ..blocks = ['편지를 씀니다.'];
    await open(tester, store, intake);
    await openRegistration(tester);
    await takePhoto(tester);
    final initial = photoDraft(tester);
    expect(initial, contains('편지를 쓰다.'));

    Future<void> retry() async {
      await openPhotoMenu(tester);
      await tester.tap(find.text('글줄 다시 읽기'));
      await tester.pump();
      for (
        var attempt = 0;
        attempt < 80 && find.text('다시 읽은 글 사용').evaluate().isEmpty;
        attempt++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 25));
      }
      expect(find.text('다시 읽은 글 사용'), findsOneWidget);
    }

    await retry();
    await tester.tap(find.text('기존 글 유지'));
    await tester.pumpAndSettle();
    expect(photoDraft(tester), initial);
    await retry();
    final correction = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(correction, '편지를 씁니다.');
    await tester.pumpAndSettle();
    await tester.tap(find.text('고친 글 사용'));
    await tester.pumpAndSettle();
    expect(photoDraft(tester), contains('편지를 씁니다.'));
    expect(photoDraft(tester), contains('다음 문장입니다.'));
    await tester.tap(find.text('전체 선택'));
    await tester.pumpAndSettle();
    await saveWithPhoto(tester);
    final original = store.data.activeRecord!.originals.single;
    expect(original.text, contains('편지를 씁니다.'));
    expect(original.photoLines, hasLength(2));
    expect(
      await tester.runAsync(
        () => const OriginalPhotoStore().load(original.photoId!),
      ),
      bytes,
    );
  });

  testWidgets(
    'A photo sentence is selected with one tap and can extend into another paragraph',
    (tester) async {
      await preparePhotoStorage(tester);
      final store = MemoryStore()..data = existing();
      final intake = FakeIntake()
        ..blocks = ['먼저 읽는 문장. 3.5를 적었다. “좋았다!”', '옮겨 쓰고 싶은 글.'];
      await open(tester, store, intake);
      await openRegistration(tester);
      await takePhoto(tester);

      final paper = find.byType(PhotoExcerptPaper);
      TextRange? selection() => tester.widget<PhotoExcerptPaper>(paper).range;
      final draft = photoDraft(tester);
      final sentenceStart = draft.indexOf('3.5');
      final sentenceEnd = draft.indexOf(' “');
      final nextParagraph = draft.indexOf('옮겨');
      final middle = photoCharacter(tester, sentenceStart + 2);
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(selection(), TextRange(start: sentenceStart, end: sentenceEnd));
      expect(photoCharacter(tester, sentenceStart + 2), middle);
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(selection(), TextRange(start: sentenceStart, end: sentenceEnd));

      final quoted = photoCharacter(tester, draft.indexOf('좋았다'));
      await tester.tapAt(quoted);
      await tester.pumpAndSettle();
      expect(selection()!.textInside(draft), '3.5를 적었다. “좋았다!”');
      await tester.tapAt(photoCharacter(tester, nextParagraph + 1));
      await tester.pumpAndSettle();
      expect(selection()!.textInside(draft), draft.substring(sentenceStart));
      await tester.tap(find.text('다시 고르기'));
      await tester.pumpAndSettle();
      expect(selection(), isNull);
      final stroke = await tester.startGesture(photoCharacter(tester, 0));
      await stroke.moveTo(photoCharacter(tester, 5));
      await stroke.up();
      await tester.pumpAndSettle();
      expect(selection(), const TextRange(start: 0, end: 6));
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(selection()!.textInside(draft), '3.5를 적었다.');

      final paragraph = tester.renderObject<RenderParagraph>(photoPaper);
      final lastCharacter = paragraph
          .getBoxesForSelection(
            TextSelection(
              baseOffset: sentenceEnd - 1,
              extentOffset: sentenceEnd,
            ),
          )
          .first
          .toRect();
      final endHandle = paragraph.localToGlobal(
        Offset(lastCharacter.right - 2, lastCharacter.bottom + 3),
      );
      final lastGlyph = paragraph.localToGlobal(lastCharacter.center);
      final through = nextParagraph + '옮겨 쓰고'.length;
      final target =
          photoCharacter(tester, through - 1) + endHandle - lastGlyph;
      final scroller = find
          .ancestor(of: paper, matching: find.byType(ListView))
          .first;
      final scroll = tester.widget<ListView>(scroller).controller!;
      final initialOffset = scroll.offset;
      final gesture = await tester.startGesture(endHandle);
      await gesture.moveBy(const Offset(0, 12));
      await tester.pump();
      expect(scroll.offset, initialOffset);
      await gesture.moveTo(target);
      await tester.pump();
      expect(selection()!.end, sentenceEnd);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(selection(), TextRange(start: sentenceStart, end: through));

      final firstCharacter = paragraph
          .getBoxesForSelection(
            TextSelection(
              baseOffset: sentenceStart,
              extentOffset: sentenceStart + 1,
            ),
          )
          .first
          .toRect();
      final startHandle = paragraph.localToGlobal(
        Offset(firstCharacter.left + 2, firstCharacter.top - 3),
      );
      final firstGlyph = paragraph.localToGlobal(firstCharacter.center);
      final shortenedStart = draft.indexOf('적었다');
      final inward =
          photoCharacter(tester, shortenedStart) + startHandle - firstGlyph;
      final cancelled = await tester.startGesture(startHandle);
      await cancelled.moveTo(inward);
      await tester.pump();
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(selection(), TextRange(start: sentenceStart, end: through));

      final shrink = await tester.startGesture(startHandle);
      await shrink.moveTo(inward);
      await shrink.up();
      await tester.pumpAndSettle();
      expect(selection(), TextRange(start: shortenedStart, end: through));
      expect(tester.testTextInput.isVisible, isFalse);
      await saveWithPhoto(
        tester,
        action: find.byKey(const ValueKey('source-save-and-write')),
      );
      await settleSourceSheets(tester);
      expect(store.data.activePage!.text, isEmpty);
      expect(
        store.data.activeRecord!.originals.single.text,
        draft.substring(shortenedStart, through),
      );
    },
  );

  testWidgets(
    'Photo range can be selected backwards and a cancelled drag keeps the range',
    (tester) async {
      final intake = FakeIntake()
        ..blocks = ['처음의 문장', '🌿다시 읽을 문장', '남기고 싶은 말'];
      await open(tester, MemoryStore(), intake);
      await openRegistration(tester);
      await takePhoto(tester);
      final draft = photoDraft(tester);
      final first = draft.indexOf('🌿');
      final last = draft.indexOf('남기고') + 2;
      final from = photoCharacter(tester, last);
      final to = photoCharacter(tester, first, length: '🌿'.length);
      final gesture = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 350));
      await gesture.moveTo(to);
      await gesture.up();
      await tester.pumpAndSettle();
      final paper = find.byType(PhotoExcerptPaper);
      final selected = tester.widget<PhotoExcerptPaper>(paper).range;
      expect(selected, TextRange(start: first, end: last + 1));

      final second = await tester.startGesture(photoCharacter(tester, 0));
      await tester.pump(const Duration(milliseconds: 350));
      await second.moveTo(from);
      await tester.pump();
      await second.cancel();
      await tester.pumpAndSettle();
      expect(tester.widget<PhotoExcerptPaper>(paper).range, selected);
      expect(tester.testTextInput.isVisible, isFalse);
    },
  );

  testWidgets(
    'Photo text scrolls normally and extends the range at the edge while held',
    (tester) async {
      tester.view.physicalSize = const Size(390, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final intake = FakeIntake()
        ..blocks = List.generate(20, (i) => '책 사진의 ${i + 1}번째 줄입니다.');
      await open(tester, MemoryStore(), intake);
      await openRegistration(tester);
      await takePhoto(tester);
      final paper = find.byType(PhotoExcerptPaper);
      final scroller = find
          .ancestor(of: paper, matching: find.byType(ListView))
          .first;
      final scroll = tester.widget<ListView>(scroller).controller!;
      final viewport = tester.getRect(scroller);
      final down = photoCharacter(tester, 1);
      await tester.dragFrom(down, const Offset(0, -65));
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(0));
      expect(tester.widget<PhotoExcerptPaper>(paper).range, isNull);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();

      final gesture = await tester.startGesture(photoCharacter(tester, 1));
      await tester.pump(const Duration(milliseconds: 350));
      await gesture.moveTo(Offset(viewport.center.dx, viewport.bottom - 5));
      for (var frame = 0; frame < 12; frame++) {
        await tester.pump(const Duration(milliseconds: 70));
      }
      expect(scroll.offset, greaterThan(40));
      await gesture.up();
      final releaseOffset = scroll.offset;
      await tester.pumpAndSettle();
      final picked = tester.widget<PhotoExcerptPaper>(paper).range!;
      expect(picked.start, 1);
      expect(picked.end, greaterThan(photoDraft(tester).indexOf('4번째 줄')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(scroll.offset, releaseOffset);
    },
  );

  testWidgets(
    'A corrected photo selection can be saved directly from the editor',
    (tester) async {
      await preparePhotoStorage(tester);
      final store = MemoryStore()..data = existing();
      final intake = FakeIntake()..blocks = ['머리말', '고처 쓰는 문장.', '마지막 줄'];
      await open(tester, store, intake);
      await openRegistration(tester);
      await takePhoto(tester);
      final paragraph = tester.renderObject<RenderParagraph>(photoPaper);
      final start = photoDraft(tester).indexOf('고처');
      final hit = paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: start + 1, extentOffset: start + 2),
          )
          .first
          .toRect()
          .center;
      await tester.tapAt(paragraph.localToGlobal(hit));
      await tester.pumpAndSettle();
      await correctPhoto(tester, '머리말\n\n고쳐 쓰는 문장입니다.\n\n마지막 줄');
      await saveWithPhoto(tester);
      expect(store.data.activeRecord!.originals.single.text, '고쳐 쓰는 문장입니다.');
      expect(store.data.activePage!.text, existing().activePage!.text);
    },
  );

  testWidgets('Photo taps and both handles reread the chosen area', (
    tester,
  ) async {
    await preparePhotoStorage(tester);
    final store = MemoryStore()..data = existing();
    final intake = FakeIntake();
    intake.positioned = SourceScan(
      intake.photo.bytes,
      const [
        ScanParagraph([
          ScanLine('맨 첫 줄입니다.', bounds: Rect.fromLTRB(.1, .12, .85, .20)),
          ScanLine('필사할 첫 줄입니다.', bounds: Rect.fromLTRB(.1, .32, .85, .40)),
          ScanLine('필사할 마지막 줄입니다.', bounds: Rect.fromLTRB(.1, .48, .85, .56)),
        ]),
      ],
      width: 600,
      height: 800,
    );
    await open(tester, store, intake);
    await openRegistration(tester);
    await takePhoto(tester);
    final image = await openDraftPhoto(tester);
    final mark = find.byType(PhotoRangeMark);
    Rect region() => tester.widget<PhotoRangeMark>(mark).region;
    await tester.tap(find.text('직접 범위 고르기'));
    await tester.pumpAndSettle();
    final photo = tester.getRect(image);
    await tester.dragFrom(
      photo.topLeft + Offset(photo.width * .25, photo.height * .24),
      Offset(photo.width * .42, photo.height * .35),
    );
    await tester.pumpAndSettle();
    final manual = region();
    final manualEnd = find.byKey(const ValueKey('photo-range-end'));
    await tester.dragFrom(
      tester.getCenter(manualEnd),
      Offset(photo.width * .10, photo.height * .06),
    );
    await tester.pumpAndSettle();
    expect(region().topLeft, manual.topLeft);
    expect(region().right, closeTo(manual.right + .10, .0001));
    expect(region().bottom, closeTo(manual.bottom + .06, .0001));
    await tester.tap(find.text('줄로 고르기'));
    await tester.pumpAndSettle();

    final rect = tester.getRect(image);
    await tester.tapAt(Offset(rect.center.dx, rect.top + rect.height * .36));
    await tester.pump();
    expect(region().bottom, closeTo(.412, .0001));
    await tester.tapAt(Offset(rect.center.dx, rect.top + rect.height * .52));
    await tester.pump();
    expect(region().bottom, closeTo(.572, .0001));

    final upper = find.byKey(const ValueKey('photo-range-start'));
    final lower = find.byKey(const ValueKey('photo-range-end'));
    expect(tester.getSize(upper), const Size(48, 48));
    expect(tester.getSize(lower), const Size(48, 48));
    final startGrip = tester.getCenter(upper) + const Offset(14, 0);
    await tester.dragFrom(startGrip, Offset(0, -rect.height * .18));
    await tester.pumpAndSettle();
    expect(region().top, closeTo(.108, .0001));
    expect(region().bottom, closeTo(.572, .0001));
    await tester.dragFrom(
      tester.getCenter(lower) + const Offset(-14, 0),
      Offset(0, -rect.height * .15),
    );
    await tester.pumpAndSettle();
    expect(region().top, closeTo(.108, .0001));
    expect(region().bottom, closeTo(.412, .0001));
    await tester.dragFrom(
      tester.getCenter(upper),
      Offset(0, rect.height * .19),
    );
    await tester.pumpAndSettle();
    expect(region().top, closeTo(.308, .0001));
    await tester.dragFrom(
      tester.getCenter(lower),
      Offset(0, rect.height * .15),
    );
    await tester.pumpAndSettle();
    expect(region().bottom, closeTo(.572, .0001));
    intake.blocks = ['필사할 첫 줄입니다.', '필사할 마지막 줄입니다.'];
    await tester.tap(find.text('고른 줄 다시 읽기'));
    await tester.pumpAndSettle();
    expect(intake.recognizedRegion!.top, closeTo(.308, .0001));
    expect(intake.recognizedRegion!.bottom, closeTo(.572, .0001));
    expect(
      tester
          .widget<PhotoExcerptPaper>(find.byType(PhotoExcerptPaper))
          .range!
          .textInside(photoDraft(tester)),
      intake.blocks.join('\n\n'),
    );
    await saveWithPhoto(tester);
    final original = store.data.activeRecord!.originals.single;
    expect(original.text, intake.blocks.join('\n\n'));
    final bytes = await tester.runAsync(
      () => const OriginalPhotoStore().load(original.photoId!),
    );
    expect(bytes, intake.photo.bytes);
  });

  testWidgets('Tapping the right end of a tilted row selects that row', (
    tester,
  ) async {
    await preparePhotoStorage(tester);
    const page = CameraPage([
      Offset(.08, .12),
      Offset(.92, .32),
      Offset(.88, .93),
      Offset(.10, .80),
    ]);
    const first = Rect.fromLTRB(.13, .30, .85, .34);
    const second = Rect.fromLTRB(.13, .42, .85, .46);
    const third = Rect.fromLTRB(.13, .54, .85, .58);
    final intake = FakeIntake();
    intake.positioned = SourceScan(
      intake.photo.bytes,
      const [
        ScanParagraph([
          ScanLine('가장 위의 글줄입니다.', bounds: first),
          ScanLine('가운데 있는 글줄입니다.', bounds: second),
          ScanLine('가장 아래의 글줄입니다.', bounds: third),
        ]),
      ],
      width: 600,
      height: 800,
      projection: page,
    );
    await open(tester, MemoryStore()..data = existing(), intake);
    await openRegistration(tester);
    await takePhoto(tester);
    final image = await openDraftPhoto(tester);
    final rect = tester.getRect(image);
    final project = page.projection;
    Offset screen(Offset point) =>
        rect.topLeft + Offset(rect.width * point.dx, rect.height * point.dy);
    final mark = find.byType(PhotoRangeMark);
    void expectLines(List<Rect> lines) {
      expect(
        tester.widget<PhotoRangeMark>(mark).corners,
        photoLineRangeCorners(lines, project: project),
      );
    }

    final firstRight = project(.83, first.center.dy);
    expect(page.originalBounds(second).contains(firstRight), isTrue);
    await tester.tapAt(screen(firstRight));
    await tester.pumpAndSettle();
    expectLines([first]);
    await tester.tapAt(screen(project(.83, third.center.dy)));
    await tester.pumpAndSettle();
    expectLines([first, third]);
    final end = find.byKey(const ValueKey('photo-range-end'));
    final secondCenter = screen(project(second.center.dx, second.center.dy));
    final thirdCenter = screen(project(third.center.dx, third.center.dy));
    await tester.dragFrom(tester.getCenter(end), secondCenter - thirdCenter);
    await tester.pumpAndSettle();
    expectLines([first, second]);
    final selection = tester.widget<PhotoRangeMark>(mark);
    await tester.tap(find.text('고른 줄 다시 읽기'));
    await tester.pumpAndSettle();
    expect(intake.recognizedRegion, selection.region);
    expect(intake.recognizedOutline, selection.corners);
  });

  testWidgets('Archived photo keeps the selected rows tilted when reopened', (
    tester,
  ) async {
    await preparePhotoStorage(tester);
    final photo = image.Image(width: 600, height: 800);
    image.fill(photo, color: image.ColorRgb8(225, 216, 197));
    final ink = image.ColorRgb8(40, 37, 33);
    for (final y in [200, 260]) {
      for (var x = 120; x < 480; x += 12) {
        final rise = ((x - 120) * .08).round();
        image.fillRect(
          photo,
          x1: x,
          y1: y + rise,
          x2: x + 7,
          y2: y + rise + 12,
          color: ink,
        );
      }
    }
    final bytes = image.encodePng(photo);
    final id = await tester.runAsync(
      () => const OriginalPhotoStore().save(bytes),
    );
    final original = RegisteredOriginal(
      'saved',
      '첫 줄\n둘째 줄',
      photoId: id!,
      photoRegion: const [.14, .20, .88, .44],
      photoLines: const [
        OriginalPhotoLine(PencilMark(0, 3), 2000, 2500, 8000, 3013),
        OriginalPhotoLine(PencilMark(4, 8), 2000, 3250, 8000, 3763),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showOriginalPhoto(
                context,
                id,
                color: originalPanelColor,
                original: original,
              ),
              child: const Text('원본 사진 열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('원본 사진 열기'));
    await tester.pump();
    final marker = find.byType(PhotoRangeMark);
    for (
      var attempt = 0;
      attempt < 80 && marker.evaluate().isEmpty;
      attempt++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(marker, findsOneWidget);
    final corners = tester.widget<PhotoRangeMark>(marker).corners;
    expect(corners.first.dx, closeTo(.188, .0001));
    expect(corners[1].dx, closeTo(.812, .0001));
    expect(corners[1].dy - corners.first.dy, greaterThan(.025));
    expect(
      corners[2].dy - corners[3].dy,
      closeTo(corners[1].dy - corners.first.dy, .0001),
    );
    final saved = await tester.runAsync(
      () => const OriginalPhotoStore().load(id),
    );
    expect(saved, bytes);
  });

  testWidgets(
    'Page review stores the whole page with line positions and exact photo bytes',
    (tester) async {
      await preparePhotoStorage(tester);
      final store = MemoryStore();
      final intake = FakeIntake();
      intake.positioned = SourceScan(
        intake.photo.bytes,
        const [
          ScanParagraph([
            ScanLine('오른쪽 문단', bounds: Rect.fromLTRB(.58, .17, .89, .27)),
          ]),
          ScanParagraph([
            ScanLine(
              '왼쪽 문단',
              bounds: Rect.fromLTRB(.12, .17, .44, .27),
              confidence: .5,
            ),
          ]),
        ],
        width: 600,
        height: 800,
      );
      await open(tester, store, intake);
      await openRegistration(tester);
      await takePhoto(tester);
      expect(photoDraft(tester), '왼쪽 문단\n\n오른쪽 문단');
      expect(intake.photos, 1);
      await openDraftPhoto(tester);
      expect(find.text('원본 사진'), findsOneWidget);
      await tester.tap(find.byTooltip('원문 확인'));
      await tester.pumpAndSettle();
      await revealSourceCitation(tester);
      final citation = find.byKey(const ValueKey('original-citation'));
      await tester.ensureVisible(citation);
      await tester.enterText(citation, '12쪽');
      await tester.pumpAndSettle();
      await chooseAllPhotoText(tester);
      await saveWithPhoto(tester);
      final original = store.data.activeRecord!.originals.single;
      expect(original.text, '왼쪽 문단\n\n오른쪽 문단');
      expect(original.citation, '12쪽');
      expect(original.isFullPage, isTrue);
      expect(original.photoLines, hasLength(2));
      expect(original.writingRange, isNull);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showOriginalPhoto(
                  context,
                  original.photoId!,
                  color: originalPanelColor,
                  original: original,
                ),
                child: const Text('원본 사진 열기'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('원본 사진 열기'));
      final marks = find.byType(PhotoRangeMark);
      for (
        var attempt = 0;
        attempt < 35 && marks.evaluate().isEmpty;
        attempt++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 25));
      }
      expect(marks, findsOneWidget);
      final marker = tester.widget<PhotoRangeMark>(marks);
      expect(marker.region.left, closeTo(.108, .0001));
      expect(marker.region.right, closeTo(.902, .0001));
      expect(marker.region.top, closeTo(.158, .0001));
      expect(marker.region.bottom, closeTo(.282, .0001));
      expect(find.byKey(const ValueKey('photo-range-start')), findsNothing);
      final painted = find.byKey(const ValueKey('photo-range-mark'));
      final image = find.descendant(
        of: find.byKey(const ValueKey('saved-original-photo')),
        matching: find.byWidgetPredicate(
          (widget) => widget is RawImage && widget.image != null,
        ),
      );
      for (
        var attempt = 0;
        attempt < 35 && image.evaluate().isEmpty;
        attempt++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 25));
      }
      expect(tester.getRect(painted), tester.getRect(image));
      expect(tester.getSize(painted).aspectRatio, closeTo(1, .01));
      final bytes = await tester.runAsync(
        () => const OriginalPhotoStore().load(original.photoId!),
      );
      expect(bytes, intake.photo.bytes);
      expect(matchOriginal([original], '왼쪽', 2)?.remainder, ' 문단');
      final restored = await tester.runAsync(() async {
        final backup = await LibraryBackup.collect(
          store.data,
          DateTime.utc(2026, 11, 13),
        );
        return LibraryBackup.decode(backup.encode());
      });
      expect(restored!.photos.keys.toSet(), {original.photoId});
      expect(
        restored.library.records.single.originals.single.writingRange?.toJson(),
        original.writingRange?.toJson(),
      );
      expect(store.data.pages.single.text, isEmpty);
    },
  );

  testWidgets('Original panel preserves composition, selection, and scroll', (
    tester,
  ) async {
    final source =
        '${List.filled(18, '앞쪽에 있는 문장을 옮깁니다.').join('\n')}'
        '\n햇빛이 책장에 천천히 내려앉았다.';
    final store = MemoryStore()
      ..data = existing().copy(
        records: [WritingRecord(id: 'r', title: '기존 필사', source: source)],
      );
    await open(tester, store, FakeIntake());
    final field = tester.widget<TextField>(bodyField);
    await tester.showKeyboard(bodyField);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    const composing = TextEditingValue(
      text: '햇빛이 책장에 처',
      selection: TextSelection.collapsed(offset: 9),
      composing: TextRange(start: 8, end: 9),
    );
    tester.testTextInput.updateEditingValue(composing);
    await tester.pump();
    expect(tester.widget<TextButton>(place).onPressed, isNull);
    expect(field.controller!.value, composing);
    expect(transcriptionReference, findsNothing);

    const committed = TextEditingValue(
      text: '햇빛이 책장에',
      selection: TextSelection.collapsed(offset: 7),
    );
    tester.testTextInput.updateEditingValue(committed);
    await tester.pumpAndSettle();
    final before = store.data.activePage!;
    final writingArea = tester.getRect(bodyField);
    await tester.tap(place);
    await tester.pumpAndSettle();
    expect(readingText, findsNothing);
    await tester.tap(find.byType(OriginalListItem).first);
    await tester.pumpAndSettle();
    expect(readingText, findsOneWidget);
    final scrollView = find.ancestor(
      of: readingText,
      matching: find.byType(SingleChildScrollView),
    );
    final sourceScroll = tester
        .widget<SingleChildScrollView>(scrollView)
        .controller!;
    expect(sourceScroll.offset, greaterThan(0));
    expectReadingDisplay(tester.widget<Text>(readingText), source);
    await tester.tap(closeIn(reading));
    await tester.pumpAndSettle();
    await tester.tap(closeIn(reading));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(bodyField).controller,
      same(field.controller),
    );
    expect(field.controller!.value, committed);
    expect(field.focusNode!.hasFocus, isFalse);
    expect(tester.getRect(bodyField), writingArea);
    final after = store.data.activePage!;
    expect(
      (after.text, after.base, after.extent),
      (before.text, before.base, before.extent),
    );
    expect(after.scroll, closeTo(before.scroll, 1));
    expect(store.data.records.single.source, source);
    expect(store.data.records.single.sourceParagraph, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Photo cancel, empty result and closing active OCR leave the source alone',
    (tester) async {
      final store = MemoryStore();
      final intake = FakeIntake()..cancelPicker = true;
      await open(tester, store, intake);
      await openRegistration(tester);
      await openDirectSourceEntry(tester);
      await tester.enterText(sourceField, '직접 입력한 원문');
      await takePhoto(tester);
      expect(
        tester.widget<TextField>(sourceField).controller!.text,
        '직접 입력한 원문',
      );
      intake.cancelPicker = false;
      intake.blocks = [];
      await takePhoto(tester);
      await extractPhoto(tester);
      expect(find.textContaining('읽힌 글자가 없어요'), findsOneWidget);
      expect(
        tester.widget<TextField>(sourceField).controller!.text,
        '직접 입력한 원문',
      );
      intake.reading = Completer<List<String>>();
      await extractPhoto(tester, settle: false);
      expect(find.text('사진 속 글자를 읽고 있어요'), findsOneWidget);
      await tester.tap(closeIn(find.byType(SourceImportSheet)));
      await tester.pumpAndSettle();
      expect(find.text('담지 않은 원문을 닫을까요?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, '닫기'));
      await tester.pumpAndSettle();
      expect(intake.cancellations, 1);
      intake.reading!.complete(['늦게 온 결과']);
      await tester.pumpAndSettle();
      expect(store.writes, 0);
      expect(find.text('직접 쓰기').hitTestable(), findsOneWidget);
      expect(find.text('늦게 온 결과'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Shared text waits through composing and starts a separate record after review',
    (tester) async {
      final store = MemoryStore()..data = existing();
      final intake = FakeIntake();
      await open(tester, store, intake);
      await tester.tap(bodyField);
      await tester.pumpAndSettle();
      const composing = TextEditingValue(
        text: '한글을 조합 중인 하ㄴ',
        selection: TextSelection.collapsed(offset: 12),
        composing: TextRange(start: 10, end: 12),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      final original = tester.widget<TextField>(bodyField).controller!;
      intake.deliver(const IncomingSource('test-delivery', '공유한 문장입니다.'));
      await tester.pumpAndSettle();
      expect(find.byType(SourceImportSheet), findsNothing);
      expect(find.text('공유한 원문 확인'), findsOneWidget);
      expect(original.value, composing);
      expect(intake.acknowledged, isEmpty);
      tester.testTextInput.updateEditingValue(
        composing.copyWith(composing: TextRange.empty),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('공유한 원문 확인'));
      await tester.pumpAndSettle();
      expect(store.data.records, hasLength(1));
      expect(
        tester.widget<TextField>(sourceField).controller!.text,
        '공유한 문장입니다.',
      );
      await tester.tap(find.byKey(const ValueKey('source-save-and-write')));
      await tester.pumpAndSettle();
      expect(store.data.records, hasLength(2));
      expect(store.data.records.last.originals.single.text, '공유한 문장입니다.');
      expect(store.data.records.last.originals.single.registeredAt, isNotNull);
      expect(store.data.activePage!.text, isEmpty);
      expect(remainingInline(tester), '공유한 문장입니다.');
      expect(reading, findsNothing);
      expect(store.data.pages.first.text, composing.text);
      expect(intake.acknowledged, ['test-delivery']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Shared text can be stored on an existing book and acknowledged once',
    (tester) async {
      final store = MemoryStore()
        ..data = existing().copy(
          books: const [Book(id: 'shared-book', title: '문장 수첩')],
        );
      final intake = FakeIntake()
        ..shares.add(const IncomingSource('book-share', '책에 남길 구절'));
      await open(tester, store, intake);
      await revealSourceCitation(tester);
      final destination = find.byType(DropdownButtonFormField<String>);
      await tester.ensureVisible(destination);
      await tester.tap(destination);
      await tester.pumpAndSettle();
      await tester.tap(find.text('문장 수첩').last);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(store.data.records, hasLength(1));
      expect(store.data.books.single.originals.single.text, '책에 남길 구절');
      expect(store.data.activePageId, 'p');
      expect(intake.acknowledged, ['book-share']);
    },
  );

  testWidgets(
    'Shared delivery survives save failure, and retry acknowledges it exactly once',
    (tester) async {
      final store = MemoryStore()..data = existing();
      final intake = FakeIntake()
        ..shares.add(const IncomingSource('retry-id', '다시 저장할 원문'));
      await open(tester, store, intake);
      expect(find.text('공유한 원문'), findsOneWidget);
      store.fail = true;
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.text('원문을 저장하지 못했어요. 이 화면에서 다시 담아 주세요.'), findsOneWidget);
      expect(store.data.records, hasLength(1));
      expect(intake.shares, hasLength(1));
      expect(intake.acknowledged, isEmpty);
      store.fail = false;
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(store.data.records, hasLength(2));
      expect(intake.acknowledged, ['retry-id']);
      intake.deliver(const IncomingSource('retry-id', '다시 저장할 원문'));
      await tester.pumpAndSettle();
      expect(find.byType(SourceImportSheet), findsNothing);
      expect(store.data.records, hasLength(2));
      expect(intake.shares, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Source composition is preserved until it is committed on a compact keyboard layout',
    (tester) async {
      final store = MemoryStore();
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, store, FakeIntake());
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpAndSettle();
      await openRegistration(tester);
      await openDirectSourceEntry(tester);
      await tester.tap(sourceField);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      final caret = find.byKey(const ValueKey('writing-caret-stroke'));
      final sheet = find.byType(SourceImportSheet);
      expect(find.byType(BottomSheet), findsNothing);
      final start = find.widgetWithText(FilledButton, '필사하기');
      expect(start, findsOneWidget);
      expect(find.widgetWithText(TextButton, '원문만 담기'), findsOneWidget);
      expect(tester.getSize(sheet), const Size(320, 640));
      expect(tester.getBottomLeft(confirm).dy, lessThanOrEqualTo(629));
      final sourceCaret = find.descendant(
        of: find.ancestor(of: sourceField, matching: find.byType(WritingCaret)),
        matching: caret,
      );
      expect(sourceCaret, findsOneWidget);
      expect(tester.widget<TextField>(sourceField).showCursor, isFalse);
      double caretLeft() {
        late double left;
        expect(
          tester.renderObject(sourceCaret),
          paints..something((method, arguments) {
            if (method != #drawRRect) return false;
            left = (arguments.first as RRect).left;
            return true;
          }),
        );
        return left;
      }

      final initialCaret = caretLeft();
      tester.view.viewInsets = const FakeViewPadding(bottom: 270);
      const composing = TextEditingValue(
        text: '하ㄴ',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(confirm).dy, lessThanOrEqualTo(359));
      expect(tester.widget<TextButton>(confirm).onPressed, isNull);
      expect(tester.widget<FilledButton>(start).onPressed, isNull);
      expect(
        tester.widget<TextField>(sourceField).controller!.value,
        composing,
      );
      expect(caretLeft(), greaterThan(initialCaret));
      expect(store.writes, 0);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '한',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(start).dy, lessThanOrEqualTo(359));
      expect(tester.getSize(start).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(confirm).height, greaterThanOrEqualTo(48));
      expect(start.hitTestable(), findsOneWidget);
      expect(confirm.hitTestable(), findsOneWidget);
      expect(tester.widget<FilledButton>(start).onPressed, isNotNull);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(store.data.activeRecord!.originals.single.text, '한');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Save and transcribe restores the chosen guide and typed prefix after reopening',
    (tester) async {
      final store = MemoryStore();
      await open(tester, store, FakeIntake());
      await openRegistration(tester);
      const first = '한 문장을 옮겨 쓴다.';
      const second = '그다음 문장을 읽는다.';
      const original = '$first\n$second';
      await openDirectSourceEntry(tester);
      await tester.enterText(sourceField, original);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await settleSourceSheets(tester);
      final previousPage = store.data.activePage!.toJson();
      await tester.tap(
        find.byKey(ValueKey(store.data.activeRecord!.originals.single.id)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('필사하기'));
      await settleSourceSheets(tester);
      expect(store.data.activePageId, isNot(previousPage['id']));
      expect(store.data.pages, hasLength(2));
      expect(store.data.pages.first.toJson(), previousPage);
      final field = tester.widget<TextField>(bodyField);
      expect(field.controller!.text, isEmpty);
      expect(field.focusNode!.hasFocus, isTrue);
      expect(remainingInline(tester), original);
      expect(store.data.activePage!.text, isEmpty);
      await tester.enterText(bodyField, '한 문쟝을');
      await tester.pumpAndSettle();
      expect(remainingInline(tester), '장을 옮겨 쓴다.\n$second');
      expect(store.data.activePage!.text, '한 문쟝을');
      const composing = TextEditingValue(
        text: '한 문쟝을 ㅇ',
        selection: TextSelection.collapsed(offset: 7),
        composing: TextRange(start: 6, end: 7),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      expect(remainingInline(tester), '장을 옮겨 쓴다.\n$second');
      expect(field.controller!.value, composing);
      await tester.enterText(bodyField, '한 문장을');
      await tester.pumpAndSettle();
      expect(find.text('느낀 점'), findsNothing);
      expect(store.data.activePage!.text, '한 문장을');
      await tester.enterText(bodyField, '$first\n');
      await tester.pumpAndSettle();
      expect(remainingInline(tester), second);
      expect(store.data.activePage!.text, '$first\n');
      const mistyped = '한 문쟝을 옮겨 쓴다.\n';
      await tester.enterText(bodyField, mistyped);
      await tester.pumpAndSettle();
      expect(store.data.activePage!.text, mistyped);
      final saved = store.data;
      expect(
        saved.activePage!.guidedOriginalId,
        saved.activeRecord!.originals.single.id,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      store.data = Library.decode(saved.encode());
      await tester.pumpWidget(
        WritingHumanApp(store: store, sourceIntake: FakeIntake()),
      );
      await tester.pumpAndSettle();
      final reopened = tester.widget<TextField>(bodyField);
      expect(reopened.controller!.text, mistyped);
      expect(reopened.controller!.selection.extentOffset, first.length + 1);
      expect(remainingInline(tester), second);
      expect(reopened.focusNode!.hasFocus, isFalse);
    },
  );

  testWidgets(
    'Choosing or cancelling a position preserves the visible original passage',
    (tester) async {
      const written = '첫 문장.\n';
      final original = RegisteredOriginal(
        'o',
        '$written${List.generate(34, (i) => '${i + 2}번째 대목. 페이지를 천천히 넘겼습니다.\n\n').join()}',
        reflection: const OriginalReflection('여기서 잠시 멈춰 읽었다.'),
      );
      final store = MemoryStore()
        ..data = Library(
          records: [
            WritingRecord(id: 'r', title: '필사 노트', originals: [original]),
          ],
          pages: [
            WritingPage(
              id: 'p',
              recordId: 'r',
              number: 1,
              text: written,
              base: written.length,
              extent: written.length,
              guidedOriginalId: 'o',
            ),
          ],
          activePageId: 'p',
          writing: true,
        );
      await open(tester, store, FakeIntake());
      await tester.tap(place);
      await tester.pumpAndSettle();
      final originalRow = find.byType(OriginalListItem).hitTestable();
      if (originalRow.evaluate().isNotEmpty) {
        await tester.tap(originalRow);
        await tester.pumpAndSettle();
      }

      final viewport = find.ancestor(
        of: readingText,
        matching: find.byType(SingleChildScrollView),
      );
      final controller = tester
          .widget<SingleChildScrollView>(viewport)
          .controller!;
      final tail = find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('15번째 대목.'),
      );
      final paragraph = tester.renderObject<RenderParagraph>(tail);
      final target = paragraph.text.toPlainText().indexOf('15번째 대목.');
      final box = paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: target, extentOffset: target + 1),
          )
          .single;
      final readingY = paragraph.localToGlobal(Offset(box.left, box.top)).dy;
      controller.jumpTo(
        controller.offset + readingY - tester.getTopLeft(viewport).dy - 32,
      );
      await tester.pumpAndSettle();
      final readingOffset = controller.offset;
      final before = store.data.encode();

      await tester.tap(find.byTooltip('원문 더 보기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('필사 위치 고르기'));
      await tester.pumpAndSettle();

      final selection = find.byType(SelectableText).last;
      final editable = find.descendant(
        of: selection,
        matching: find.byType(EditableText),
      );
      final render = tester.state<EditableTextState>(editable).renderEditable;
      final offset = tester
          .widget<SelectableText>(selection)
          .textSpan!
          .toPlainText()
          .indexOf('15번째 대목.');
      final caret = render.localToGlobal(
        render.getLocalRectForCaret(TextPosition(offset: offset)).centerLeft,
      );
      expect(caret.dy - tester.getTopLeft(viewport).dy, closeTo(32, 16));

      await tester.dragFrom(tester.getCenter(viewport), const Offset(0, -240));
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(viewport));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, '이 위치에서 이어 쓰기'),
            )
            .onPressed,
        isNotNull,
      );
      await tester.tap(closeIn(reading));
      await tester.pumpAndSettle();
      expect(controller.offset, closeTo(readingOffset, 1));
      expect(store.data.encode(), before);
    },
  );

  testWidgets(
    'A manual original position returns to the same cursor and survives retry',
    (tester) async {
      const written = '첫 문장.';
      const target = '반복해서 나타나는 문장.\n마지막 대목.';
      const original = RegisteredOriginal(
        'o',
        '$written\n반복해서 나타나는 문장.\n앞쪽 장면.\n$target',
      );
      final store = MemoryStore()
        ..data = Library(
          records: [
            WritingRecord(id: 'r', title: '필사 노트', originals: [original]),
          ],
          pages: [
            WritingPage(
              id: 'p',
              recordId: 'r',
              number: 1,
              text: written,
              base: written.length,
              extent: written.length,
              guidedOriginalId: 'o',
            ),
          ],
          activePageId: 'p',
          writing: true,
        );
      await open(tester, store, FakeIntake());
      await tester.tap(place);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('o')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('원문 더 보기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('필사 위치 고르기'));
      await tester.pumpAndSettle();

      final after = find.byType(SelectableText).last;
      final offset = tester
          .widget<SelectableText>(after)
          .textSpan!
          .toPlainText()
          .lastIndexOf(target);
      expect(offset, greaterThanOrEqualTo(0));
      final editable = find.descendant(
        of: after,
        matching: find.byType(EditableText),
      );
      final render = tester.state<EditableTextState>(editable).renderEditable;
      final point = render
          .getLocalRectForCaret(TextPosition(offset: offset))
          .centerLeft;
      await tester.tapAt(render.localToGlobal(point + const Offset(1, 0)));
      await tester.pumpAndSettle();
      store.fail = true;
      await tester.tap(find.text('이 위치에서 이어 쓰기'));
      await tester.pumpAndSettle();
      expect(find.text('다시 저장').hitTestable(), findsOneWidget);
      expect(store.data.activePage!.passages, isEmpty);
      store.fail = false;
      await tester.tap(find.text('다시 저장').hitTestable());
      await tester.pumpAndSettle();

      final decoded = Library.decode(store.data.encode()).activePage!;
      expect(decoded.id, 'p');
      expect(decoded.text, written);
      expect(decoded.extent, written.length);
      expect(decoded.passages.single.resume, (
        writing: written.length,
        source: original.text.lastIndexOf(target),
      ));
      String paintedGuide() {
        final paint = tester.widget<CustomPaint>(transcriptionGuide);
        final painter = paint.painter! as TranscriptionGuidePainter;
        return painter.layout.text!.toPlainText(includePlaceholders: false);
      }

      expect(remainingInline(tester), target);
      expect(paintedGuide(), '\n$target');
      final body = tester.widget<TextField>(bodyField).controller!;
      final originalSelection = body.selection;
      body.selection = const TextSelection(baseOffset: 3, extentOffset: 1);
      await tester.pumpAndSettle();
      expect(remainingInline(tester), target);
      expect(paintedGuide(), '\n$target');
      body.selection = originalSelection;
      await tester.pumpAndSettle();
      expect(body.text, written);
      expect(
        body.selection,
        const TextSelection.collapsed(offset: written.length),
      );
      await tester.tap(place);
      await tester.pumpAndSettle();
      expect(
        tester.widget<SourceReading>(reading).match?.start,
        original.text.lastIndexOf(target),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      store.data = Library.decode(store.data.encode());
      await open(tester, store, FakeIntake());
      expect(paintedGuide(), '\n$target');
      expect(tester.widget<TextField>(bodyField).controller!.text, written);

      const firstWord = '반복해서';
      await tester.enterText(bodyField, '$written$firstWord');
      await tester.pumpAndSettle();
      final remainder = target.substring(firstWord.length);
      expect(remainingInline(tester), remainder);
      expect(paintedGuide(), remainder);
      expect(store.data.activePage!.text, '$written$firstWord');
    },
  );

  testWidgets('Reopening a continued page follows the saved cursor', (
    tester,
  ) async {
    const repeated = '같은 문장을 적습니다.\n';
    const next = '이어서 쓰던 문장입니다.\n';
    const last = '마지막으로 읽을 문장입니다.';
    const original = RegisteredOriginal(
      'o',
      '$repeated앞쪽 장면이 지나갑니다.\n$repeated$next$last',
      reflection: OriginalReflection('이전에 남긴 생각'),
    );
    final anchor = original.text.lastIndexOf(repeated);
    const written = '$repeated$next';
    final page = WritingPage(
      id: 'p',
      recordId: 'r',
      number: 2,
      text: written,
      base: repeated.length,
      extent: repeated.length,
      guidedOriginalId: original.id,
      passages: [
        PagePassage(
          id: 'link-resume',
          start: 0,
          source: original.text,
          original: original,
          sourceOffset: anchor,
          continued: true,
          attached: true,
        ),
      ],
    );
    final store = MemoryStore()
      ..data = Library.decode(
        Library(
          records: const [
            WritingRecord(id: 'r', title: '필사 노트', originals: [original]),
          ],
          pages: [
            const WritingPage(id: 'first', recordId: 'r', number: 1),
            page,
          ],
          activePageId: 'p',
          writing: true,
        ).encode(),
      );
    await open(tester, store, FakeIntake());
    final input = tester.widget<TextField>(bodyField).controller!;
    expect(input.selection, TextSelection.collapsed(offset: repeated.length));
    expect(remainingInline(tester), last);
    expect(transcriptionReference, findsNothing);

    await tester.tap(place);
    await tester.pumpAndSettle();
    final savedList = tester.widget<SourceReading>(reading);
    expect(savedList.initialOriginalId, isNull);
    expect(savedList.match?.original.id, original.id);
    expect(savedList.match?.start, anchor + repeated.length);
    await tester.tap(find.byKey(const ValueKey('o')));
    await tester.pumpAndSettle();
    expect(readingText, findsOneWidget);
    await tester.tap(find.text('이전에 남긴 생각'));
    await tester.pumpAndSettle();
    const note = '다시 읽고 남긴 생각';
    await tester.enterText(
      find.byKey(const ValueKey('original-reflection-input')),
      note,
    );
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    final reflection = store.data.activeRecord!.originals.single.reflection;
    expect(reflection?.text, note);
    expect(reflection?.mark, isNull);
    await tester.tap(closeIn(reading));
    await tester.pumpAndSettle();
    await tester.tap(closeIn(reading));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(bodyField).controller, same(input));
    expect(input.text, written);
    expect(input.selection, TextSelection.collapsed(offset: repeated.length));
    expect(remainingInline(tester), last);

    input.selection = TextSelection.collapsed(offset: written.length);
    await tester.pumpAndSettle();
    expect(remainingInline(tester), last);
  });

  test('A short phrase in a note cannot jump far ahead in the original', () {
    final longMiddle = List.filled(12, '사잇길을 걸어갑니다.').join(' ');
    final original = RegisteredOriginal(
      'o',
      '첫 문장.\n$longMiddle\n공책에 적어둡니다. 마지막 줄.',
    );
    final comparison = TranscriptionComparison(original);
    expect(
      comparison.remainderFor('첫 문장.\n공책에'),
      '$longMiddle\n공책에 적어둡니다. 마지막 줄.',
    );
    expect(comparison.remainderFor('첫 문장.\n공책에 적어둡니다'), '. 마지막 줄.');
  });

  test('Transcription waits for the text to resume after an interruption', () {
    final comparison = TranscriptionComparison(
      const RegisteredOriginal('o', '가나다라마바사.'),
    );
    expect(comparison.remainderFor('가나다라'), '마바사.');
    expect(comparison.remainderFor('가X나'), '나다라마바사.');
    expect(comparison.remainderFor('가X나다라'), '마바사.');
    expect(comparison.remainderFor('가낙다라마'), '바사.');
    expect(comparison.remainderFor('가나다라마바사.X'), isEmpty);
    expect(comparison.remainderFor('가나'), '다라마바사.');
  });

  test('Reference progress waits when a forward match is repeated', () {
    final comparison = TranscriptionComparison(
      const RegisteredOriginal('o', '첫 문장. 중간 구절. 나무 아래 새가 울고 나무 아래 바람이 분다.'),
    );
    const note = '첫 문장.\n메모를 남겨요.\n';
    const remainder = ' 중간 구절. 나무 아래 새가 울고 나무 아래 바람이 분다.';
    expect(comparison.remainderFor('$note나무 아래'), remainder);
    expect(comparison.remainderFor('$note나무 아래 바람'), '이 분다.');
  });

  test('Reference ignores formatting and tracks the original offsets', () {
    const original = '가😀·「漢」\r\n나, 다!';
    final comparison = TranscriptionComparison(
      const RegisteredOriginal('o', original),
    );

    expect(comparison.sourceOffsetFor('가!?1️⃣漢  나 다'), original.length);
    expect(comparison.remainderFor('가漢나다'), isEmpty);
    expect(comparison.remainderFor('가--漢\n'), '나, 다!');
    expect(comparison.remainderFor('가--漢'), '」\r\n나, 다!');
    expect(comparison.remainderFor('가--漢', composingLength: 1), ', 다!');
    expect(
      comparison.remainderFor('가—字', composingLength: 1),
      '😀·「漢」\r\n나, 다!',
    );
  });

  testWidgets(
    'The visible original waits through a detour and resumes at the next matching passage',
    (tester) async {
      const first = '첫 문장을 씁니다.';
      const skipped = '중간에 건너뛸 문장이 있습니다.';
      const next = '다음 구절을 이어 씁니다.';
      const last = '마지막 줄입니다.';
      const original = '$first\n$skipped\n$next\n$last';
      final store = MemoryStore()
        ..data = const Library(
          records: [
            WritingRecord(
              id: 'r',
              title: '필사',
              originals: [RegisteredOriginal('o', original)],
            ),
          ],
          pages: [
            WritingPage(
              id: 'p',
              recordId: 'r',
              number: 1,
              guidedOriginalId: 'o',
            ),
          ],
          activePageId: 'p',
          writing: true,
        );
      await open(tester, store, FakeIntake());
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await tester.showKeyboard(bodyField);
      await tester.pumpAndSettle();

      const note = '첫문장을씁니다!\n잠시 내 생각을 적습니다.\n';
      await tester.enterText(bodyField, note);
      await tester.pumpAndSettle();
      expect(remainingReference(tester), '$skipped\n$next\n$last');
      expect(referenceText(tester).toPlainText(), original);
      expect(store.data.activePage!.text, note);

      final partial = TextEditingValue(
        text: '$note다음 구',
        selection: TextSelection.collapsed(offset: note.length + 4),
        composing: TextRange(start: note.length + 3, end: note.length + 4),
      );
      tester.testTextInput.updateEditingValue(partial);
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(bodyField);
      expect(field.controller!.value, partial);
      expect(remainingReference(tester), '$skipped\n$next\n$last');

      const resumed = '$note다음 구절';
      await tester.enterText(bodyField, resumed);
      await tester.pumpAndSettle();
      expect(remainingReference(tester), '을 이어 씁니다.\n$last');
      expect(store.data.activePage!.text, resumed);
      expect(referenceText(tester).toPlainText(), original);
      final semantics = tester.ensureSemantics();
      try {
        await tester.pump();
        expect(find.bySemanticsLabel('원문과 다른 글자 확인'), findsNothing);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('Guided writing follows the line on roomy paper', (tester) async {
    const first = '첫 줄을 옮겨 적는다.';
    const second = '두 번째 줄을 따라 쓴다.';
    const third = '다음 줄을 읽는다.';
    final store = MemoryStore()
      ..data = const Library(
        records: [
          WritingRecord(
            id: 'r',
            title: '필사',
            originals: [RegisteredOriginal('o', '$first\n$second\n$third')],
          ),
        ],
        pages: [
          WritingPage(id: 'p', recordId: 'r', number: 1, guidedOriginalId: 'o'),
        ],
        activePageId: 'p',
        writing: true,
      );
    await open(tester, store, FakeIntake());
    expect(transcriptionGuide, findsOneWidget);
    expect(transcriptionReference, findsNothing);
    expect(remainingInline(tester), '$first\n$second\n$third');
    const keyboard = 290.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
    addTearDown(tester.view.resetViewInsets);
    await tester.showKeyboard(bodyField);
    await tester.pumpAndSettle();
    expect(transcriptionGuide, findsNothing);
    expect(transcriptionReference, findsOneWidget);
    expect(remainingReference(tester), '$first\n$second\n$third');
    final editable = tester
        .state<EditableTextState>(
          find.descendant(of: bodyField, matching: find.byType(EditableText)),
        )
        .renderEditable;
    final field = tester.widget<TextField>(bodyField);
    final rect = tester.getRect(find.byKey(const ValueKey('writing-surface')));
    final middle = rect.top + (rect.height - keyboard) / 2;
    double caretY() => editable
        .localToGlobal(
          editable
              .getLocalRectForCaret(field.controller!.selection.extent)
              .center,
        )
        .dy;
    expect(caretY(), lessThan(middle));
    await tester.enterText(bodyField, '$first\n');
    await tester.pumpAndSettle();
    expect(caretY(), closeTo(middle, 5));
    expect(remainingReference(tester), '$second\n$third');
    const draft = '$first\n두';
    final composing = TextEditingValue(
      text: draft,
      selection: TextSelection.collapsed(offset: draft.length),
      composing: TextRange(start: draft.length - 1, end: draft.length),
    );
    final offset = field.scrollController!.offset;
    tester.testTextInput.updateEditingValue(composing);
    await tester.pumpAndSettle();
    expect(field.controller!.value, composing);
    expect(field.scrollController!.offset, offset);
    tester.testTextInput.updateEditingValue(
      composing.copyWith(composing: TextRange.empty),
    );
    await tester.pumpAndSettle();
    expect(store.data.activePage!.text, draft);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Keyboard visibility switches the original without changing Korean composition',
    (tester) async {
      final passage = [
        '첫 줄을 옮겨 적는다.',
        ...List.generate(30, (i) => '${i + 1}번째 줄을 천천히 옮겨 적는다.'),
      ].join('\n');
      const heading = '머리말\n';
      final store = MemoryStore()
        ..data = Library(
          records: [
            WritingRecord(
              id: 'r',
              title: '필사',
              originals: [
                RegisteredOriginal(
                  'o',
                  '$heading$passage\n꼬리말',
                  isFullPage: true,
                  writingRange: PencilMark(
                    heading.length,
                    heading.length + passage.length,
                  ),
                ),
              ],
            ),
          ],
          pages: const [
            WritingPage(
              id: 'p',
              recordId: 'r',
              number: 1,
              guidedOriginalId: 'o',
            ),
          ],
          activePageId: 'p',
          writing: true,
        );
      await open(tester, store, FakeIntake());
      final field = tester.widget<TextField>(bodyField);
      expect(transcriptionGuide, findsOneWidget);
      expect(transcriptionReference, findsNothing);
      expect(remainingInline(tester), passage);
      expect(field.controller!.text, isEmpty);
      expect(
        field.scrollController!.position.maxScrollExtent,
        greaterThan(500),
      );

      tester.view.physicalSize = const Size(320, 350);
      await tester.pumpAndSettle();
      expect(transcriptionGuide, findsOneWidget);
      expect(transcriptionReference, findsNothing);

      tester.view.physicalSize = const Size(320, 640);
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await tester.showKeyboard(bodyField);
      await tester.pumpAndSettle();
      expect(transcriptionGuide, findsNothing);
      expect(transcriptionReference, findsOneWidget);
      expect(field.controller!.text, isEmpty);

      const composing = TextEditingValue(
        text: '첫 줄을 ㅇ',
        selection: TextSelection.collapsed(offset: 6),
        composing: TextRange(start: 5, end: 6),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      expect(remainingReference(tester), passage.substring(5));
      expect(field.controller!.value, composing);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(transcriptionGuide, findsOneWidget);
      expect(transcriptionReference, findsNothing);
      expect(field.controller!.value, composing);
      expect(remainingInline(tester), passage.substring(6));

      await tester.enterText(bodyField, '첫 줄윽');
      await tester.pumpAndSettle();
      field.focusNode!.unfocus();
      await tester.pumpAndSettle();
      expect(transcriptionGuide, findsOneWidget);
      expect(transcriptionReference, findsNothing);
      expect(remainingInline(tester), passage.substring(3));
      expect(store.data.activePage!.text, '첫 줄윽');
      expect(store.data.activePage!.guidedOriginalId, 'o');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'A middle caret or selection keeps the full remainder on the same paper',
    (tester) async {
      const written = '나 보기가 역겨워\n가실 때에는\n말없이 고이 보내드리오리다.\n\n영변';
      const rest = '에 약산\n진달래꽃\n아름따다 가실 길에 뿌리오리다.';
      const original = RegisteredOriginal('o', '$written$rest');
      final store = MemoryStore()
        ..data = const Library(
          records: [
            WritingRecord(id: 'r', title: '필사', originals: [original]),
          ],
          pages: [
            WritingPage(
              id: 'p',
              recordId: 'r',
              number: 1,
              text: written,
              base: 2,
              extent: 2,
              guidedOriginalId: 'o',
            ),
          ],
          activePageId: 'p',
          writing: true,
        );
      await open(tester, store, FakeIntake());
      final field = tester.widget<TextField>(bodyField);
      final input = field.controller!;
      final bounds = tester.getRect(bodyField);
      for (final selection in const [
        TextSelection.collapsed(offset: 2),
        TextSelection(baseOffset: 0, extentOffset: 7),
        TextSelection(baseOffset: 12, extentOffset: 3),
        TextSelection.collapsed(offset: written.length),
      ]) {
        input.selection = selection;
        await tester.pumpAndSettle();
        expect(remainingInline(tester), rest);
        expect(transcriptionReference, findsNothing);
        expect(tester.getRect(bodyField), bounds);
        expect(input.selection, selection);
        expect(input.text, written);
      }
      const middle = TextSelection(baseOffset: 9, extentOffset: 3);
      input.selection = middle;
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await tester.pumpAndSettle();
      expect(transcriptionGuide, findsNothing);
      expect(remainingReference(tester), original.text.substring(3));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(remainingInline(tester), rest);
      expect(tester.getRect(bodyField), bounds);
      expect(input.selection, middle);
      expect(store.data.activePage!.text, written);
    },
  );

  testWidgets(
    'Repeated keyboard transitions keep the written text and paper position',
    (tester) async {
      final lines = List.generate(30, (i) => '${i + 1}번째 줄을 옮겨 적는다.');
      final written = lines.take(16).join('\n');
      final caret = lines.take(5).join('\n').length;
      const paperOffset = 90.0;
      final store = MemoryStore()
        ..data = Library(
          records: [
            WritingRecord(
              id: 'r',
              title: '필사',
              originals: [RegisteredOriginal('o', lines.join('\n'))],
            ),
          ],
          pages: [
            WritingPage(
              id: 'p',
              recordId: 'r',
              number: 1,
              text: written,
              base: caret,
              extent: caret,
              scroll: paperOffset,
              guidedOriginalId: 'o',
            ),
          ],
          activePageId: 'p',
          writing: true,
        );
      await open(tester, store, FakeIntake());
      final field = tester.widget<TextField>(bodyField);
      final controller = field.controller!;
      final value = controller.value;
      final paper = field.scrollController!;
      final dismiss = find.widgetWithIcon(
        IconButton,
        CupertinoIcons.keyboard_chevron_compact_down,
      );

      expect(paper.offset, paperOffset);
      await tester.tap(find.byKey(const ValueKey('writing-originals')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(OriginalListItem).hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('source-open-writing')));
      await tester.pumpAndSettle();
      expect(paper.offset, paperOffset);
      expect(controller.value, value);
      final remainder = lines.join('\n').substring(written.length);
      expect(remainingInline(tester), remainder);
      for (final dismissWithButton in [false, true]) {
        await tester.showKeyboard(bodyField);
        tester.view.viewInsets = const FakeViewPadding(bottom: 290);
        await tester.pumpAndSettle();
        expect(transcriptionReference, findsOneWidget);
        expect(remainingReference(tester), lines.join('\n').substring(caret));
        expect(controller.value, value);
        expect(paper.offset, paperOffset);

        if (dismissWithButton) await tester.tap(dismiss);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(field.focusNode!.hasFocus, !dismissWithButton);
        expect(transcriptionReference, findsNothing);
        expect(remainingInline(tester), remainder);
        expect(
          tester.widget<TextField>(bodyField).controller,
          same(controller),
        );
        expect(controller.value, value);
        expect(store.data.activePage!.text, written);
        expect(paper.offset, paperOffset);
        expect(store.data.activePage!.scroll, paperOffset);
      }

      // Moving the caret to the end does not change the paper layout.
      controller.selection = TextSelection.collapsed(offset: written.length);
      await tester.pumpAndSettle();
      expect(transcriptionGuide, findsOneWidget);
      final guideEnd = paper.position.maxScrollExtent;
      paper.jumpTo(guideEnd);
      await tester.pumpAndSettle();
      await tester.showKeyboard(bodyField);
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await tester.pumpAndSettle();
      expect(paper.position.maxScrollExtent, lessThan(guideEnd));
      expect(paper.offset, lessThanOrEqualTo(paper.position.maxScrollExtent));
      expect(controller.selection.extentOffset, written.length);
      controller.selection = value.selection;
      await tester.pumpAndSettle();
      expect(controller.value, value);

      final continued = value.replaced(value.selection, '한');
      tester.testTextInput.updateEditingValue(continued);
      await tester.pumpAndSettle();
      expect(store.data.activePage!.text, continued.text);
    },
  );

  testWidgets(
    'The bottom original keeps the current line between its neighbors when it fits',
    (tester) async {
      final lines = List.generate(32, (i) => '${i + 1}번째 줄을 옮겨 적는다.');
      final source = lines.join('\n');
      const citationLabel = '제목 · 작가 · 자료원';
      const citation = '$citationLabel · https://example.com/source';
      final store = MemoryStore()
        ..data = Library(
          records: [
            WritingRecord(
              id: 'r',
              title: '필사',
              originals: [
                RegisteredOriginal('source', source, citation: citation),
              ],
            ),
          ],
          pages: const [
            WritingPage(
              id: 'p',
              recordId: 'r',
              number: 1,
              guidedOriginalId: 'source',
            ),
          ],
          activePageId: 'p',
          writing: true,
        );
      await open(tester, store, FakeIntake());
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(bodyField);
      expect(transcriptionGuide, findsOneWidget);
      expect(transcriptionReference, findsNothing);
      expect(remainingInline(tester), source);
      expect(field.controller!.text, isEmpty);
      final titleMark = find.descendant(
        of: find.byType(WritingHeader),
        matching: find.byType(InkMark),
      );
      final titleLabel = find.descendant(
        of: find.byType(WritingHeader),
        matching: find.byType(InkMarkedLabel),
      );
      final title = find.byKey(const ValueKey('writing-title'));
      final titleCenter = tester.getCenter(title).dx;
      final writingTop = tester.getTopLeft(bodyField).dy;
      expect(titleMark, findsOneWidget);
      expect(tester.widget<InkMarkedLabel>(titleLabel).emphasized, isFalse);

      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await tester.showKeyboard(bodyField);
      await tester.pumpAndSettle();
      expect(transcriptionReference, findsOneWidget);
      expect(
        tester.getTopLeft(transcriptionReference).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(bodyField).dy),
      );
      expect(tester.getBottomLeft(transcriptionReference).dy, lessThan(350));
      expect(tester.getTopLeft(bodyField).dy, lessThan(writingTop));
      final bodyStyle = field.style!;
      expect(
        tester.getSize(bodyField).height,
        greaterThanOrEqualTo(bodyStyle.fontSize! * bodyStyle.height!),
      );
      expect(titleMark, findsOneWidget);
      expect(tester.widget<InkMarkedLabel>(titleLabel).emphasized, isTrue);
      expect(tester.getCenter(title).dx, titleCenter);
      expect(find.text(citationLabel), findsNothing);

      final viewport = find.descendant(
        of: transcriptionReference,
        matching: find.byType(SingleChildScrollView),
      );
      final scroll = tester.widget<SingleChildScrollView>(viewport).controller!;
      final paragraph = find.descendant(
        of: viewport,
        matching: find.byType(RichText),
      );
      final lineHeight = tester.getSize(paragraph).height / lines.length;
      final viewportHeight = tester.getSize(viewport).height;
      final fullLines = (viewportHeight / lineHeight).round();
      expect(fullLines, inInclusiveRange(2, 3));
      expect(viewportHeight, closeTo(fullLines * lineHeight, 1));
      expect(scroll.position.maxScrollExtent, greaterThan(500));
      expect(scroll.offset, 0);
      final initial = field.controller!.value;
      final editorOffset = field.scrollController!.offset;
      await tester.drag(viewport, const Offset(0, -380));
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(200));
      expect(field.controller!.value, initial);
      expect(field.scrollController!.offset, editorOffset);
      expect(store.data.activePage!.text, isEmpty);

      final written = '${lines.take(8).join('\n')}\n';
      await tester.enterText(bodyField, written);
      await tester.pumpAndSettle();
      expect(remainingReference(tester), lines.skip(8).join('\n'));
      expect(scroll.offset, closeTo((fullLines == 3 ? 7 : 8) * lineHeight, 1));
      expect(scroll.offset, lessThan(scroll.position.maxScrollExtent));

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(tester.getSize(viewport).height, closeTo(3 * lineHeight, 1));
      expect(scroll.offset, closeTo(7 * lineHeight, 1));
      expect(remainingReference(tester), lines.skip(8).join('\n'));

      final composingText = '$written${lines[8]}\n';
      final composing = TextEditingValue(
        text: composingText,
        selection: TextSelection.collapsed(offset: composingText.length),
        composing: TextRange(start: written.length, end: composingText.length),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      expect(field.controller!.value, composing);
      expect(scroll.offset, closeTo(7 * lineHeight, 1));
      expect(remainingReference(tester), lines.skip(8).join('\n'));
      tester.testTextInput.updateEditingValue(
        composing.copyWith(composing: TextRange.empty),
      );
      await tester.pumpAndSettle();
      expect(scroll.offset, closeTo(8 * lineHeight, 1));
      expect(remainingReference(tester), lines.skip(9).join('\n'));

      await tester.enterText(bodyField, source);
      await tester.pumpAndSettle();
      expect(transcriptionReference, findsNothing);
      expect(
        (tester.widget<CustomPaint>(transcriptionSeal).painter!
                as TranscriptionSealPainter)
            .seals
            .single
            .kind,
        TranscriptionSealKind.complete,
      );
      await tester.enterText(bodyField, written);
      await tester.pumpAndSettle();

      field.focusNode!.unfocus();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(transcriptionGuide, findsOneWidget);
      expect(transcriptionReference, findsNothing);
      expect(remainingInline(tester), lines.skip(8).join('\n'));
      expect(titleMark, findsOneWidget);
      expect(tester.widget<InkMarkedLabel>(titleLabel).emphasized, isFalse);
      expect(field.controller!.text, written);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Transcribing from the original panel preserves written text on its own page',
    (tester) async {
      final store = MemoryStore()
        ..data = const Library(
          books: [
            Book(
              id: 'b',
              title: '문장 수첩',
              originals: [RegisteredOriginal('first', '먼저 저장한 구절')],
            ),
          ],
          records: [WritingRecord(id: 'r', bookId: 'b', title: '필사')],
          pages: [
            WritingPage(id: 'p', recordId: 'r', number: 1, text: '이미 쓴 글'),
          ],
          activePageId: 'p',
          writing: true,
        );
      await open(tester, store, FakeIntake());
      await tester.tap(place);
      await tester.pumpAndSettle();
      expect(reading, findsOneWidget);
      await openOriginalRegistration(tester);
      await openDirectSourceEntry(tester);
      final registration = find.byType(SourceImportSheet);
      expect(
        find.ancestor(of: registration, matching: find.byType(PaperBackdrop)),
        findsNothing,
      );
      expect(
        find.descendant(of: registration, matching: find.text('원문만 담기')),
        findsOneWidget,
      );
      expect(find.widgetWithText(CheckboxListTile, '바로 필사하기'), findsNothing);
      await tester.enterText(sourceField, '새로 옮겨 쓸 구절');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('source-save-and-write')));
      await settleSourceSheets(tester);

      expect(reading, findsNothing);
      expect(store.data.pages.first.text, '이미 쓴 글');
      expect(store.data.pages, hasLength(2));
      expect(store.data.activePageId, isNot('p'));
      expect(store.data.activeBook!.id, 'b');
      expect(store.data.activePage!.text, isEmpty);
      expect(store.data.activePage!.referenceOnly, isFalse);
      expect(transcriptionGuide, findsOneWidget);
      expect(transcriptionReference, findsNothing);
      expect(
        remainingInline(tester),
        store.data.activeBook!.originals.last.text,
      );
      expect(store.data.activePage!.passages.first.start, 0);
      expect(
        store.data.activePage!.guidedOriginalId,
        store.data.activeBook!.originals.last.id,
      );
    },
  );

  testWidgets(
    'Only the extracted text guides transcription on a compact keyboard layout',
    (tester) async {
      await preparePhotoStorage(tester);
      final photo = FakeIntake();
      final id = (await tester.runAsync(
        () => const OriginalPhotoStore().save(photo.photo.bytes),
      ))!;
      final store = MemoryStore()
        ..data = Library(
          records: [
            WritingRecord(
              id: 'r',
              title: '필사',
              originals: [RegisteredOriginal('o', '따라 쓸 구절', photoId: id)],
            ),
          ],
          pages: const [
            WritingPage(
              id: 'p',
              recordId: 'r',
              number: 1,
              guidedOriginalId: 'o',
            ),
          ],
          activePageId: 'p',
          writing: true,
        );
      await open(tester, store, photo);
      final image = find.byKey(const ValueKey('saved-original-photo'));
      expect(transcriptionGuide, findsOneWidget);
      expect(transcriptionReference, findsNothing);
      expect(remainingInline(tester), '따라 쓸 구절');
      expect(image, findsNothing);
      expect(find.text('사진 보기'), findsNothing);
      tester.view.physicalSize = const Size(320, 600);
      tester.view.viewInsets = const FakeViewPadding(bottom: 340);
      await tester.showKeyboard(bodyField);
      await tester.pumpAndSettle();
      expect(transcriptionGuide, findsNothing);
      expect(remainingReference(tester), '따라 쓸 구절');
      expect(find.byKey(const ValueKey('page-originals-button')), findsNothing);
      expect(tester.getSize(bodyField).height, greaterThanOrEqualTo(36));
      expect(
        tester.getRect(transcriptionReference).bottom,
        lessThanOrEqualTo(260),
      );
      expect(tester.widget<TextField>(bodyField).focusNode!.hasFocus, isTrue);

      const composing = TextEditingValue(
        text: '따라 ㅆ',
        selection: TextSelection.collapsed(offset: 4),
        composing: TextRange(start: 3, end: 4),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(bodyField);
      expect(field.controller!.value, composing);
      expect(image, findsNothing);
      final committed = composing.copyWith(
        text: '따라 씀',
        composing: TextRange.empty,
      );
      tester.testTextInput.updateEditingValue(committed);
      await tester.pumpAndSettle();
      expect(image, findsNothing);
      expect(store.data.activePage!.text, '따라 씀');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Shared photo remains archived until its text is extracted and chosen',
    (tester) async {
      await preparePhotoStorage(tester);
      final store = MemoryStore()
        ..data = const Library(
          books: [Book(id: 'b', title: '노트')],
          records: [WritingRecord(id: 'r', bookId: 'b', title: '필사')],
          pages: [WritingPage(id: 'p', recordId: 'r', number: 1)],
          activePageId: 'p',
          writing: true,
        );
      final intake = FakeIntake()
        ..shares.add(const IncomingSource('image-share', '', hasPhoto: true));
      await open(tester, store, intake);
      expect(photoPaper, findsOneWidget);
      await revealSourceCitation(tester);
      await tester.enterText(
        find.byKey(const ValueKey('original-citation')),
        '책 72쪽',
      );
      await tester.pumpAndSettle();
      await openPhotoMenu(tester);
      await saveWithPhoto(tester, action: find.text('사진만 담기'));
      final original = store.data.books.single.originals.single;
      expect(original.text, isEmpty);
      expect(original.photoId, isNotNull);
      expect(intake.scans, 1);
      expect(intake.acknowledged, ['image-share']);
      expect(
        await tester.runAsync(
          () => const OriginalPhotoStore().load(original.photoId!),
        ),
        intake.photo.bytes,
      );

      expect(reading, findsOneWidget);
      Future<void> loadPhotoAfter(Finder target) async {
        await tester.runAsync(() async {
          await tester.tap(target);
          for (var frame = 0; frame < 20; frame++) {
            await tester.pump(const Duration(milliseconds: 30));
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        await tester.pumpAndSettle();
      }

      await loadPhotoAfter(find.byKey(ValueKey(original.id)));
      expect(find.text('사진 보며 필사하기'), findsOneWidget);
      expect(find.byType(OriginalPhoto), findsOneWidget);
      expect(store.data.activePage!.guidedOriginalId, isNull);
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpAndSettle();
      final extract = find.ancestor(
        of: find.text('사진에서 글자 읽기'),
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      );
      final photo = tester.getRect(find.byType(OriginalPhoto));
      final action = tester.getRect(extract);
      final slip = tester.getRect(find.text('사진 보며 필사하기'));
      expect(action.width, 320 - 48);
      expect(action.top - photo.bottom, greaterThanOrEqualTo(12));
      expect(slip.top, greaterThan(action.bottom));

      await loadPhotoAfter(extract);
      expect(intake.scans, 2);
      expect(find.text('사진만 담기'), findsNothing);
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      final chooseArea = find.text('글자 영역 고르기');
      expect(chooseArea.hitTestable(), findsOneWidget);
      await loadPhotoAfter(chooseArea);
      final frame = tester.getRect(find.byType(Image).last);
      await tester.dragFrom(
        frame.topLeft + Offset(frame.width * .1, frame.height * .15),
        Offset(frame.width * .6, frame.height * .45),
      );
      await tester.pumpAndSettle();
      await loadPhotoAfter(find.text('이 부분 사용'));
      expect(intake.scans, 3);
      expect(intake.recognizedRegion!.width, closeTo(.6, .02));
      expect(find.text('글자 영역 바꾸기'), findsOneWidget);
      const corrected = '사진에서 확인한 첫 문단.\n\n둘째 문단입나다.';
      await correctPhoto(tester, corrected);

      expect(find.text('원문에 글 추가'), findsOneWidget);
      store.fail = true;
      await loadPhotoAfter(confirm);
      expect(find.text('원문 글을 저장하지 못했어요. 다시 저장해 주세요.'), findsOneWidget);
      expect(
        tester.widget<EditableText>(photoCorrection).controller.text,
        corrected,
      );
      expect(store.data.books.single.originals.single.text, isEmpty);
      store.fail = false;
      await saveWithPhoto(tester);

      final saved = store.data.books.single.originals.single;
      expect(saved.id, original.id);
      expect(saved.photoId, original.photoId);
      expect(saved.photoRegion, isNotNull);
      expect(saved.citation, '책 72쪽');
      expect(saved.text, '사진에서 확인한 첫 문단.\n\n둘째 문단입나다.');
      expect(store.data.activePage!.guidedOriginalId, isNull);
      final previousPage = store.data.activePage!.toJson();
      await loadPhotoAfter(find.text('필사하기'));
      expect(store.data.activePageId, isNot('p'));
      expect(
        store.data.pages.firstWhere((p) => p.id == 'p').toJson(),
        previousPage,
      );
      expect(store.data.activePage!.text, isEmpty);
      expect(store.data.activePage!.guidedOriginalId, original.id);
      expect(store.data.activePage!.originalCitations, ['책 72쪽']);
      expect(remainingInline(tester), saved.text);
      expect(find.byType(OriginalPhoto), findsNothing);
    },
  );

  testWidgets('A shared URL saves as a link without body text', (tester) async {
    final store = MemoryStore()..data = existing();
    const url = 'https://example.com/reading';
    final intake = FakeIntake()
      ..shares.add(const IncomingSource('url-share', url));
    await open(tester, store, intake);
    expect(tester.widget<TextField>(sourceField).controller!.text, isEmpty);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    final original = store.data.records.last.originals.single;
    expect(original.text, isEmpty);
    expect(original.citation, url);
    expect(original.canTranscribe, isFalse);
    expect(intake.acknowledged, ['url-share']);
  });

  testWidgets('Pencil filter opens the page containing the marked original', (
    tester,
  ) async {
    final store = MemoryStore()
      ..data = const Library(
        books: [
          Book(
            id: 'b',
            title: '문장 수첩',
            originals: [
              RegisteredOriginal('marked', '책장에 천천히 내려앉았다.'),
              RegisteredOriginal('plain', '정오의 종소리가 들렸다.'),
            ],
          ),
        ],
        records: [WritingRecord(id: 'r', bookId: 'b', title: '필사')],
        pages: [
          WritingPage(id: 'p', recordId: 'r', number: 1),
          WritingPage(
            id: 'marked-page',
            recordId: 'r',
            number: 2,
            text: '책장에 천천히 내려앉았다.',
            pencilMarks: [PencilMark(0, 3)],
          ),
        ],
        activePageId: 'p',
        writing: true,
      );
    await open(tester, store, FakeIntake());
    await tester.tap(place);
    await tester.pumpAndSettle();
    final filter = find.byKey(const ValueKey('saved-original-marks'));
    final search = find.byKey(const ValueKey('saved-original-search'));
    final filterBounds = tester.getRect(filter);
    final searchBounds = tester.getRect(search);
    final all = find.byKey(const ValueKey('all-originals-filter'));
    final unwritten = find.byKey(const ValueKey('unwritten-original-filter'));
    void expectFilter(bool selected) {
      expect(find.text('밑칠한 원문').hitTestable(), findsOneWidget);
      expect(tester.getRect(filter), filterBounds);
      expect(tester.getRect(search), searchBounds);
      final data = tester.getSemantics(filter).getSemanticsData();
      expect(data.label, '밑칠한 원문');
      expect(data.hasAction(ui.SemanticsAction.tap), isTrue);
      expect(
        data.flagsCollection.isSelected,
        selected ? ui.Tristate.isTrue : ui.Tristate.isFalse,
      );
      final ink = find.descendant(of: filter, matching: find.byType(InkMark));
      expect(ink, selected ? findsOneWidget : findsNothing);
    }

    expectFilter(false);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    expectFilter(true);
    expect(find.text('정오의 종소리가 들렸다.'), findsNothing);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    expectFilter(true);
    await tester.tap(unwritten);
    await tester.pumpAndSettle();
    expectFilter(false);
    expect(find.text('정오의 종소리가 들렸다.'), findsOneWidget);
    expect(
      tester
          .getSemantics(unwritten)
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      ui.Tristate.isTrue,
    );
    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(all).getSemanticsData().flagsCollection.isSelected,
      ui.Tristate.isTrue,
    );
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('책장에 천천히 내려앉았다.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이어서 쓰기'));
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'marked-page');
    expect(
      tester.widget<TextField>(bodyField).controller!.text,
      '책장에 천천히 내려앉았다.',
    );
  });

  testWidgets('Recovered Android picker photo is read without saving', (
    tester,
  ) async {
    final store = MemoryStore();
    final intake = FakeIntake();
    intake.recovered = intake.photo;
    await open(tester, store, intake);
    expect(photoPaper, findsOneWidget);
    expect(photoDraft(tester), '첫 문단입니다.\n\n둘째 문단입나다.');
    expect(intake.scans, 1);
    expect(intake.photos, 0);
    expect(store.writes, 0);
  });
}
