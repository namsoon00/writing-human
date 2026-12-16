import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/ui/book_appearance.dart';
import 'package:writing_human/ui/collection_sheet.dart';
import 'package:writing_human/ui/original_edit.dart';
import 'package:writing_human/ui/original_list_item.dart';
import 'package:writing_human/ui/paper.dart';
import 'package:writing_human/ui/paper_choice.dart';
import 'package:writing_human/ui/paper_panel.dart';
import 'package:writing_human/ui/source_reading.dart';
import 'package:writing_human/ui/tools_screen.dart';

import 'widget_test.dart' show MemoryStore;

const sourceA = RegisteredOriginal(
  'source-a',
  '종이 위에 문장을 씁니다.',
  citation: '첫 원문',
);
const sourceB = RegisteredOriginal(
  'source-b',
  '다른 책의 문장을 읽습니다.',
  citation: '둘째 원문',
);
const fixture = Library(
  books: [
    Book(id: 'a', title: '쓰던 책', originals: [sourceA]),
    Book(id: 'b', title: '살펴볼 책', originals: [sourceB]),
  ],
  records: [
    WritingRecord(id: 'ra', title: '쓰던 글', bookId: 'a'),
    WritingRecord(id: 'rb', title: '다른 글', bookId: 'b'),
  ],
  pages: [
    WritingPage(
      id: 'pa',
      recordId: 'ra',
      number: 1,
      text: '종이 위에',
      base: 2,
      extent: 2,
      passages: [
        PagePassage(
          id: 'oa',
          start: 0,
          source: '종이 위에 문장을 씁니다.',
          original: sourceA,
          attached: true,
        ),
      ],
    ),
    WritingPage(
      id: 'pb',
      recordId: 'rb',
      number: 1,
      text: '다른 책의',
      base: 3,
      extent: 3,
      passages: [
        PagePassage(
          id: 'ob',
          start: 0,
          source: '다른 책의 문장을 읽습니다.',
          original: sourceB,
          attached: true,
        ),
      ],
    ),
    WritingPage(
      id: 'pb-later',
      recordId: 'rb',
      number: 2,
      text: '다른 책의 다음 쪽',
      base: 3,
      extent: 5,
    ),
  ],
  activePageId: 'pa',
  bookPositions: {'b': 'pb-later'},
  writing: true,
  style: WritingStyle(pageMotion: false),
);
const backKey = ValueKey('paper-back');
const editorKey = ValueKey('page-text');

void main() {
  Future<MemoryStore> open(
    WidgetTester tester, {
    Library library = fixture,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = MemoryStore()..data = library;
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    return store;
  }

  Future<void> bookB(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shelf-book-b')));
    await tester.pumpAndSettle();
  }

  Future<void> originalB(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('open-book-contents')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('담은 원문'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('source-b')));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Browsing another book and source returns to the exact origin without creating writing',
    (tester) async {
      final store = await open(tester);
      await bookB(tester);
      final before = store.data.pages.map((p) => p.toJson()).toList();
      final controller = tester
          .widget<TextField>(find.byKey(editorKey))
          .controller!;
      final selection = controller.selection;
      await originalB(tester);
      expect(store.data.activePageId, 'pb-later');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SourceReading), findsNothing);
      expect(find.byType(CollectionSheet), findsNothing);
      expect(store.data.pages.map((p) => p.toJson()).toList(), before);
      expect(store.data.records, hasLength(2));
      expect(
        tester.widget<TextField>(find.byKey(editorKey)).controller,
        same(controller),
      );
      expect(controller.selection, selection);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'System back follows original list then contents then the current page',
    (tester) async {
      final store = await open(tester);
      await bookB(tester);
      await originalB(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(OriginalListItem, sourceB.text),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SourceReading), findsNothing);
      expect(find.text('목차'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CollectionSheet), findsNothing);
      expect(find.byKey(editorKey), findsOneWidget);
      expect(store.data.activePageId, 'pb-later');
    },
  );

  if (kIsWeb) {
    testWidgets(
      'Mobile web restores the guide when the viewport grows with focus held',
      (tester) async {
        await open(tester);
        final field = find.byKey(editorKey);
        final guide = find.byKey(const ValueKey('transcription-guide'));
        final reference = find.byKey(const ValueKey('transcription-reference'));
        await tester.showKeyboard(field);
        await tester.pumpAndSettle();
        final input = tester.widget<TextField>(field);
        final before = input.controller!.value;
        expect(guide, findsOneWidget);

        tester.view.physicalSize = const Size(390, 510);
        await tester.pumpAndSettle();
        expect(reference, findsOneWidget);
        expect(guide, findsNothing);

        // The browser toolbar can still take a little height after dismissal.
        tester.view.physicalSize = const Size(390, 795);
        await tester.pumpAndSettle();
        expect(input.focusNode!.hasFocus, isTrue);
        expect(guide, findsOneWidget);
        expect(reference, findsNothing);
        expect(input.controller!.value, before);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  testWidgets(
    'Opening the current original returns directly to paper without an invented list parent',
    (tester) async {
      final store = await open(tester);
      expect(find.byKey(const ValueKey('transcription-guide')), findsOneWidget);
      addTearDown(tester.view.resetViewInsets);
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await tester.showKeyboard(find.byKey(editorKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('transcription-reference')));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('필사 원문'), findsOneWidget);
      expect(find.text(sourceA.text), findsOneWidget);
      expect(find.byType(SourceReading), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SourceReading), findsNothing);
      expect(store.data.activePageId, 'pa');
    },
  );

  testWidgets(
    'Selecting a different existing transcription clears exploration and becomes the new writing',
    (tester) async {
      final store = await open(tester);
      await bookB(tester);
      await originalB(tester);
      await tester.tap(find.byKey(const ValueKey('source-open-writing')));
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'pb');
      expect(store.data.records, hasLength(2));
      expect(find.byType(SourceReading), findsNothing);
      expect(find.byType(CollectionSheet), findsNothing);
      expect(
        tester.widget<TextField>(find.byKey(editorKey)).controller!.text,
        '다른 책의',
      );
    },
  );

  testWidgets(
    'Returning during a source exit does not let its delayed callback pop the writing page',
    (tester) async {
      final store = await open(tester);
      await bookB(tester);
      await originalB(tester);
      await tester.tap(find.byKey(const ValueKey('source-open-writing')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final navigation = tester
          .widget<PaperNavigationScope>(find.byType(PaperNavigationScope))
          .notifier!;
      navigation.returnToWriting();
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'pb');
      expect(find.byType(SourceReading), findsNothing);
      expect(find.byType(CollectionSheet), findsNothing);
      expect(find.byKey(editorKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Full-screen tools return to the same text and cursor with the selected tool',
    (tester) async {
      final store = await open(tester);
      final before = store.data.activePage!.toJson();
      await tester.tap(find.text('쓰기 도구'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('paper-sheet-handle')), findsNothing);
      expect(
        tester.getRect(find.byKey(const ValueKey('paper-panel-page'))),
        const Rect.fromLTWH(0, 0, 390, 844),
      );
      await tester.tap(find.byKey(const ValueKey('choose-paper-tool-eraser')));
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(5, 300), const Offset(220, 0));
      await tester.pumpAndSettle();
      expect(find.byType(ToolsScreen), findsNothing);
      expect(store.data.activePage!.toJson(), before);
      expect(find.byKey(const ValueKey('active-paper-tool')), findsOneWidget);
      expect(find.text('지우개'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Both book appearance actions open the current book and return through tools to the same editor',
    (tester) async {
      final store = await open(tester);
      final before = store.data.activePage!.toJson();
      final editor = tester
          .widget<TextField>(find.byKey(editorKey))
          .controller!;
      final editingValue = editor.value;
      await tester.tap(find.text('쓰기 도구'));
      await tester.pumpAndSettle();

      final header = find.byKey(const ValueKey('tools-book-appearance-header'));
      final bottom = find.byKey(const ValueKey('tools-book-appearance'));
      final title = find.descendant(
        of: find.byType(ToolsScreen),
        matching: find.text('쓰기 도구'),
      );
      final guide = find.text('줄 가이드');
      const sizes = [Size(390, 844), Size(320, 640)];
      for (final size in sizes) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final headerPoint = tester.getCenter(header);
        expect(tester.getCenter(title).dx, closeTo(size.width / 2, 1));
        expect(
          tester.getCenter(header).dx,
          greaterThan(tester.getCenter(title).dx),
        );
        expect(header.hitTestable(), findsOneWidget);
        expect(tester.getSize(header).height, greaterThanOrEqualTo(48));

        await tester.ensureVisible(bottom);
        await tester.pumpAndSettle();
        expect(tester.getCenter(header), headerPoint);
        expect(bottom.hitTestable(), findsOneWidget);
        expect(tester.getSize(bottom).height, greaterThanOrEqualTo(48));
        expect(
          tester.getTopLeft(bottom).dy,
          greaterThan(tester.getBottomLeft(guide).dy),
        );
      }

      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(header.hitTestable(), findsOneWidget);
      expect(
        tester.getTopLeft(header).dy,
        greaterThan(tester.getBottomLeft(title).dy),
      );
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.view.physicalSize = sizes.first;
      await tester.pumpAndSettle();

      await tester.ensureVisible(bottom);
      await tester.tap(bottom);
      await tester.pumpAndSettle();
      expect(
        tester.widget<BookAppearance>(find.byType(BookAppearance)).book.id,
        'a',
      );
      await tester.dragFrom(const Offset(5, 300), const Offset(220, 0));
      await tester.pumpAndSettle();
      expect(find.byType(BookAppearance), findsNothing);
      expect(bottom.hitTestable(), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('choose-paper-tool-eraser')));
      await tester.pumpAndSettle();
      await tester.tap(header);
      await tester.pumpAndSettle();
      final appearance = find.byType(BookAppearance);
      expect(tester.widget<BookAppearance>(appearance).book.id, 'a');
      expect(find.byTooltip('쓰기 도구'), findsOneWidget);
      final paper = find.widgetWithText(PaperChoice, paperNames[2]);
      await tester.ensureVisible(paper);
      await tester.tap(paper);
      await tester.pumpAndSettle();
      expect(store.data.books.first.paperIndex, 2);
      expect(store.data.books.last.paperIndex, isNull);

      await tester.tap(find.byKey(backKey));
      await tester.pumpAndSettle();
      expect(find.byType(BookAppearance), findsNothing);
      expect(header.hitTestable(), findsOneWidget);
      expect(find.text('잉크'), findsNothing);
      await tester.dragFrom(const Offset(5, 300), const Offset(220, 0));
      await tester.pumpAndSettle();
      expect(find.byType(ToolsScreen), findsNothing);
      expect(store.data.activePage!.toJson(), before);
      expect(
        tester.widget<TextField>(find.byKey(editorKey)).controller,
        same(editor),
      );
      expect(editor.value, editingValue);
      expect(find.text('지우개'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Tools hide book appearance for unbound writing even when the shelf has books',
    (tester) async {
      await open(
        tester,
        library: Library(
          books: fixture.books,
          records: const [WritingRecord(id: 'ra', title: '쓰던 글')],
          pages: [fixture.pages.first],
          activePageId: 'pa',
          writing: true,
        ),
      );
      await tester.tap(find.text('쓰기 도구'));
      await tester.pumpAndSettle();
      expect(find.byType(ToolsScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('tools-book-appearance')), findsNothing);
      expect(
        find.byKey(const ValueKey('tools-book-appearance-header')),
        findsNothing,
      );
      expect(find.text('잉크').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'An origin shortcut stops at an intermediate dirty form and preserves its draft',
    (tester) async {
      final navigation = PaperNavigation();
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [navigation],
          builder: (_, child) =>
              PaperNavigationScope(navigation: navigation, child: child!),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  paperPanelRoute(
                    (context) => OriginalEdit(
                      original: sourceA,
                      style: const WritingStyle(),
                      color: paper,
                      onSave: (_, _) async => null,
                    ),
                  ),
                ),
                child: const Text('수정 열기'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('수정 열기'));
      await tester.pumpAndSettle();
      final field = find.byType(TextField).first;
      await tester.enterText(field, '저장 전 문장');
      await tester.pumpAndSettle();
      navigation.returnToWriting();
      await tester.pumpAndSettle();
      expect(find.text('원문 수정을 취소할까요?'), findsOneWidget);
      await tester.tap(find.text('계속 수정'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, '저장 전 문장');
      expect(find.byType(OriginalEdit), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('수정 취소'));
      await tester.pumpAndSettle();
      expect(find.byType(OriginalEdit), findsNothing);
    },
  );
}
