import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/sqlite_store.dart';
import 'package:writing_human/ui/workspace.dart';

void main() {
  sqfliteFfiInit();

  testWidgets(
    'First book restores the saved cover, original and mid-line caret',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late Directory directory;
      late SqliteLibraryStore store;
      late LibraryController library;
      Future<void> openLibrary() async {
        store = await SqliteLibraryStore.open(
          '${directory.path}/library.db',
          factory: databaseFactoryFfi,
        );
        library = LibraryController(store, await store.load());
      }

      await tester.runAsync(() async {
        directory = await Directory.systemTemp.createTemp(
          'writing-first-example-',
        );
        await openLibrary();
      });
      addTearDown(() async {
        library.dispose();
        await store.close();
        await directory.delete(recursive: true);
      });

      Widget app() => MaterialApp(home: Workspace(controller: library));
      Future<void> flushEdits() async {
        // Keep pumping the widget's microtasks while SQLite's isolate returns.
        await tester.pump();
        for (var attempt = 0; library.saving && attempt < 200; attempt++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
          await tester.pump();
        }
        expect(library.saving, isFalse);
        await tester.pumpAndSettle();
        expect(library.saveError, isNull);
      }

      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final editor = find.byKey(const ValueKey('page-text'));
      expect(find.text('김영랑 · 돌담에 속삭이는 햇발'), findsOneWidget);
      final start = find.byKey(const ValueKey('first-example-start'));
      expect(start.hitTestable(), findsOneWidget);
      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(library.library.books, isEmpty);
      expect(library.library.records, isEmpty);
      expect(tester.widget<TextField>(editor).controller!.text, isEmpty);
      const typed = '내 마음 고요히 고운 봄길 위에\n오늘 하루 하늘을 싶다.';
      final middle = '내 마음 고요히 고운 봄길 위에\n오늘 하루 하늘을 '.length;
      await tester.enterText(editor, typed);
      await flushEdits();
      expect(library.library.activeRecord!.bookId, isNull);
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: typed,
          selection: TextSelection.collapsed(offset: middle),
        ),
      );
      await flushEdits();
      expect(library.library.activePage!.extent, middle);
      final originalPage = library.library.activePage!.toJson();
      await tester.tap(find.byKey(const ValueKey('bind-written-paper')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('first-book-cover-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('first-book-confirm')));
      await flushEdits();
      expect(tester.widget<TextField>(editor).controller!.text, typed);
      expect(library.library.activePage!.toJson(), originalPage);
      expect(library.library.activeBook!.title, '하루 한 줄');
      expect(library.library.activeBook!.coverIndex, 2);
      expect(library.library.records, hasLength(1));
      final pageId = library.library.activePageId;
      expect(pageId, isNotNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await library.settled;
        library.dispose();
        await store.close();
        await openLibrary();
      });
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      final restored = tester.widget<TextField>(editor);
      expect(restored.controller!.text, typed);
      expect(
        restored.controller!.selection,
        TextSelection.collapsed(offset: middle),
      );
      expect(library.library.activeBook!.title, '하루 한 줄');
      expect(library.library.activeBook!.coverIndex, 2);
      expect(library.library.activePageId, pageId);
      final original = library.library.activeRecord!.originals.single;
      expect(library.library.activePage!.guidedOriginalId, original.id);
      expect(original.citation, startsWith('돌담에 속삭이는 햇발 · 김영랑'));
      const complete = '내 마음 고요히 고운 봄길 위에\n오늘 하루 하늘을 우러르고 싶다.';
      expect(original.text, complete);

      // Restore focus without a tap that would move the caret to a new position.
      restored.focusNode!.requestFocus();
      await tester.pumpAndSettle();
      final selection = restored.controller!.selection;
      expect(selection.baseOffset, middle);
      const inserted = '우러르고 ';
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: restored.controller!.text.replaceRange(
            selection.start,
            selection.end,
            inserted,
          ),
          selection: TextSelection.collapsed(
            offset: selection.start + inserted.length,
          ),
        ),
      );
      await flushEdits();
      await tester.runAsync(() async {
        final saved = await store.load();
        expect(saved.records, hasLength(1));
        expect(saved.pages, hasLength(1));
        expect(saved.activePageId, pageId);
        expect(saved.activePage!.text, complete);
      });
    },
  );
}
