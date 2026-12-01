import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/ui/workspace.dart';

import 'widget_test.dart' show MemoryStore;

void main() {
  testWidgets(
    'The empty bookshelf offers a new book without a separate writing list',
    (tester) async {
      tester.view.physicalSize = const Size(320, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final store = MemoryStore();
      final controller = LibraryController(store, store.data);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(home: Workspace(controller: controller)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
      await tester.pumpAndSettle();

      final newBook = find.widgetWithText(TextButton, '새 책');
      expect(find.text('내 글'), findsNothing);
      expect(find.text('새 글'), findsNothing);
      expect(tester.getRect(newBook).right, closeTo(300, .5));
      expect(tester.getSize(newBook).height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Search opens a later page and reveals the match without moving the caret',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore()
        ..data = Library(
          books: const [
            Book(id: 'b', title: '문장집', author: '기록자'),
            Book(id: 'empty', title: '빈 노트'),
          ],
          records: const [WritingRecord(id: 'r', bookId: 'b', title: '첫 필사')],
          pages: [
            const WritingPage(id: 'p1', recordId: 'r', number: 1, text: '첫 쪽'),
            WritingPage(
              id: 'p2',
              recordId: 'r',
              number: 2,
              text: '${List.filled(45, '그날 적은 문장.').join('\n')}\n마지막에서 찾은 문장',
              base: 2,
              extent: 6,
              writtenOn: '2024-01-01',
              pencilMarks: const [PencilMark(0, 2)],
            ),
          ],
          activePageId: 'p1',
          writing: true,
          style: const WritingStyle(pageMotion: false),
        );
      final controller = LibraryController(store, store.data);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(home: Workspace(controller: controller)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
      await tester.pumpAndSettle();
      expect(find.text('내 글'), findsNothing);
      await tester.tap(find.byTooltip('책장 검색'));
      await tester.pumpAndSettle();
      final search = find.widgetWithText(TextField, '문장, 책, 날짜 찾기');
      await tester.showKeyboard(search);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final input = find.descendant(
        of: search,
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(input).focusNode.hasFocus, isTrue);
      tester.testTextInput.enterText('빈');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('search-completions')), findsNothing);
      tester.testTextInput.enterText('마지막에');
      await tester.pumpAndSettle();
      final completion = find.descendant(
        of: find.byKey(const ValueKey('search-completions')),
        matching: find.text('마지막에서'),
      );
      await tester.tap(completion);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(search).controller!.text, '마지막에서');
      final result = find.textContaining('마지막에서 찾은 문장').last;
      await tester.tap(result);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      expect(store.data.activePageId, 'p2');
      expect(store.data.activePage!.pencilMarks.single.start, 0);
      expect(store.data.activePage!.pencilMarks.single.end, 2);
      final field = tester.widget<TextField>(
        find.byKey(const ValueKey('page-text')),
      );
      expect(
        field.controller!.selection,
        const TextSelection(baseOffset: 2, extentOffset: 6),
      );
      expect(field.focusNode!.hasFocus, isFalse);
      expect(field.scrollController!.offset, greaterThan(500));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Clearing search restores the shelf and a loose page can still be found',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore()
        ..data = Library(
          books: [for (var i = 0; i < 15; i++) Book(id: 'b$i', title: '노트 $i')],
          records: [
            for (var i = 0; i < 15; i++)
              WritingRecord(
                id: 'r$i',
                bookId: i.isEven ? 'b$i' : null,
                title: '필사 $i',
              ),
          ],
          pages: [
            for (var i = 0; i < 15; i++)
              WritingPage(
                id: 'p$i',
                recordId: 'r$i',
                number: 1,
                text: '첫 문장 $i\n둘째 문장 $i',
              ),
          ],
          activePageId: 'p0',
          writing: true,
        );
      final controller = LibraryController(store, store.data);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(home: Workspace(controller: controller)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
      await tester.pumpAndSettle();

      final shelf = find.byKey(const ValueKey('bookshelf-scroll'));
      double position(Finder view) => tester
          .state<ScrollableState>(
            find.descendant(of: view, matching: find.byType(Scrollable)),
          )
          .position
          .pixels;

      final writesBeforeSearch = store.writes;
      await tester.drag(shelf, const Offset(0, -280));
      await tester.pumpAndSettle();
      final shelfOffset = position(shelf);
      expect(shelfOffset, greaterThan(0));
      final search = find.byKey(const ValueKey('shelf-title-search'));
      await tester.tap(find.byTooltip('책장 검색'));
      await tester.pumpAndSettle();
      await tester.enterText(search, '둘째 문장 13');
      await tester.pumpAndSettle();
      expect(find.textContaining('둘째 문장 13').last, findsOneWidget);
      expect(find.text('이전 필사'), findsNothing);
      await tester.tap(find.byTooltip('책장 검색 닫기'));
      await tester.pumpAndSettle();
      expect(position(shelf), closeTo(shelfOffset, .01));
      expect(store.writes, writesBeforeSearch);

      await tester.tap(find.byTooltip('책장 검색'));
      await tester.pumpAndSettle();
      await tester.enterText(search, '둘째 문장 13');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('둘째 문장 13').last);
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'p13');
      expect(store.data.activeBook?.title, '이전 필사');
    },
  );
}
