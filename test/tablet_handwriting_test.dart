import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/library_backup.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/sqlite_store.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/ui/workspace.dart';
import 'package:writing_human/ui/editor.dart';
import 'widget_test.dart' show MemoryStore;
import 'package:writing_human/ui/tablet_handwriting.dart';

const _existing = WritingPage(
  id: 'page',
  recordId: 'record',
  number: 1,
  text: '봄날',
  base: 1,
  extent: 1,
);

const _sample = HandwritingSample(
  id: 'pen',
  text: '좋은',
  color: 1,
  strokes: [
    [HandwritingPoint(10, 15, 0), HandwritingPoint(45, 60, 50)],
  ],
);

void main() {
  sqfliteFfiInit();

  test('Text edits and SQLite reopen retain original handwriting', () async {
    final directory = await Directory.systemTemp.createTemp(
      'writing-ink-test-',
    );
    final path = '${directory.path}/library.db';
    final disk = await SqliteLibraryStore.open(
      path,
      factory: databaseFactoryFfi,
    );
    const initial = Library(
      records: [WritingRecord(id: 'record', title: '노트')],
      pages: [_existing],
      activePageId: 'page',
      writing: true,
    );
    final controller = LibraryController(disk, initial);
    try {
      await disk.save(initial);
      controller.editPage('page', '봄좋은날', 3, 3, 0, handwriting: _sample);
      controller.editPage('page', '봄날이 좋아요', 7, 7, 0);
      await controller.settled;
      expect(controller.saveError, isNull);
      controller.dispose();
      await disk.close();
      final reopened = await SqliteLibraryStore.open(
        path,
        factory: databaseFactoryFfi,
      );
      try {
        final library = await reopened.load();
        final page = library.activePage!;
        final backup = LibraryBackup.decode(
          LibraryBackup(library, DateTime.utc(2026, 12, 23)).encode(),
        );
        expect(
          backup.library.activePage!.handwriting.single.toJson(),
          _sample.toJson(),
        );
        expect(page.text, '봄날이 좋아요');
        expect(page.handwriting.single.toJson(), _sample.toJson());
        expect(
          WritingPage.fromJson(page.toJson()).handwriting.single.toJson(),
          _sample.toJson(),
        );
        expect(WritingPage.fromJson(_existing.toJson()).handwriting, isEmpty);
      } finally {
        await reopened.close();
      }
    } finally {
      await directory.delete(recursive: true);
    }
  });

  testWidgets(
    'Tablet default size respects an explicit global size and phone layout',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(768, 1024);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore()
        ..data = const Library(
          records: [
            WritingRecord(id: 'record', title: '필사', keepWithoutBook: true),
          ],
          pages: [_existing],
          activePageId: 'page',
          writing: true,
        );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      expect(
        tester.widget<PageEditor>(find.byType(PageEditor)).style.fontSize,
        23,
      );
      final controller = tester
          .widget<Workspace>(find.byType(Workspace))
          .controller;
      controller.setWritingTools(null, const BookWritingTools(fontSize: 20));
      await tester.pumpAndSettle();
      expect(
        tester.widget<PageEditor>(find.byType(PageEditor)).style.fontSize,
        20,
      );
      await controller.settled;
      expect(store.data.style.fontSizeExplicit, isTrue);
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(
        tester.widget<PageEditor>(find.byType(PageEditor)).style.fontSize,
        20,
      );
      expect(find.byKey(const ValueKey('tablet-handwriting')), findsNothing);
    },
  );

  for (final size in [const Size(768, 1024), const Size(1024, 768)]) {
    testWidgets(
      'Tablet ${size.width} keeps handwriting and inserts text at caret',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        const channel = MethodChannel('google_mlkit_digital_ink_recognizer');
        List? sentStrokes;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              switch (call.method) {
                case 'vision#manageInkModels':
                  return true;
                case 'vision#startDigitalInkRecognizer':
                  sentStrokes =
                      (call.arguments['ink'] as Map)['strokes'] as List;
                  expect(call.arguments['model'], 'ko');
                  return [
                    {'text': '좋은', 'score': 0.0},
                  ];
                case 'vision#closeDigitalInkRecognizer':
                  return null;
                default:
                  fail('Unexpected recognition operation: ${call.method}');
              }
            });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(channel, null),
        );

        WritingPage page = _existing;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => PageEditor(
                  page: page,
                  onChanged: (_, text, base, extent, scroll) {
                    setState(
                      () => page = page.edited(
                        text: text,
                        base: base,
                        extent: extent,
                        scroll: scroll,
                      ),
                    );
                  },
                  onHandwriting: (_, text, base, extent, scroll, handwriting) {
                    setState(
                      () => page = page
                          .edited(
                            text: text,
                            base: base,
                            extent: extent,
                            scroll: scroll,
                          )
                          .withDetails(
                            handwriting: [...page.handwriting, handwriting],
                          ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('tablet-handwriting')));
        await tester.pumpAndSettle();
        final paper = find.byKey(const ValueKey('handwriting-paper'));
        final origin = tester.getTopLeft(paper) + const Offset(30, 40);
        final pen = await tester.startGesture(
          origin,
          kind: PointerDeviceKind.stylus,
        );
        await pen.moveBy(const Offset(25, 20));
        await pen.up();
        await tester.pumpAndSettle();
        // A resting finger must not add a second ink stroke.
        await tester.tapAt(tester.getCenter(paper));
        await tester.pumpAndSettle();
        await tester.tap(find.text('글자로 읽기'));
        await tester.pumpAndSettle();
        expect(sentStrokes, hasLength(1));
        expect(find.text('좋은'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('keep-handwriting')));
        await tester.pumpAndSettle();
        expect(page.text, '봄좋은날');
        expect(page.extent, 3);
        expect(page.handwriting.single.strokes, hasLength(1));
        expect(page.handwriting.single.text, '좋은');
        await tester.tap(find.text('내 손글씨'));
        await tester.pumpAndSettle();
        expect(find.byType(SavedHandwritingPanel), findsOneWidget);
        expect(find.byType(HandwritingPaper), findsOneWidget);
        expect(find.text('좋은'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
