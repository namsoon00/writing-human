import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/sqlite_store.dart';
import 'package:writing_human/ui/workspace.dart';

void main() {
  sqfliteFfiInit();

  testWidgets('First example restores the saved mid-line caret and source', (
    tester,
  ) async {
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
      await tester.pumpAndSettle();
      await tester.runAsync(() => library.settled);
      await tester.pumpAndSettle();
      expect(library.saveError, isNull);
    }

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final editor = find.byKey(const ValueKey('page-text'));
    expect(find.text('창가에 앉아 저녁빛을 바라보았다.'), findsOneWidget);
    final start = find.text('예시로 필사해 보기');
    expect(start.hitTestable(), findsOneWidget);
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(editor).controller!.text, isEmpty);
    expect(library.library.records, isEmpty);

    const typed = '마지막 빛이 종이 위에 내려앉았다.';
    final middle = '마지막 빛이 종이 위에 '.length;
    await tester.enterText(editor, typed);
    await flushEdits();
    final pageId = library.library.activePageId;
    expect(pageId, isNotNull);
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: typed,
        selection: TextSelection.collapsed(offset: middle),
      ),
    );
    await flushEdits();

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
    expect(library.library.books, isEmpty);
    expect(library.library.activePageId, pageId);
    final original = library.library.activeRecord!.originals.single;
    expect(library.library.activePage!.guidedOriginalId, original.id);
    expect(original.citation, '쓰는 인간 · 필사 예시');
    const complete = '마지막 빛이 종이 위에 천천히 내려앉았다.';
    expect(original.text, complete);

    // Restore focus without a tap that would move the caret to a new position.
    restored.focusNode!.requestFocus();
    await tester.pumpAndSettle();
    final selection = restored.controller!.selection;
    expect(selection.baseOffset, middle);
    const inserted = '천천히 ';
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
  });
}
