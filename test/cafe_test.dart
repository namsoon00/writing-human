import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/sqlite_store.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/ui/tools_screen.dart';
import 'package:writing_human/ui/workspace.dart';

import 'widget_test.dart' show MemoryStore;

final _field = find.byKey(const ValueKey('page-text'));
final _beginButton = find.byKey(const ValueKey('cafe-begin-transcription'));
final _notebook = find.byKey(const ValueKey('cafe-desk-notebook'));
final _search = find.byKey(const ValueKey('cafe-desk-find-original'));
final _catalog = find.byKey(const ValueKey('source-catalog-query'));

Future<void> _open(WidgetTester tester, MemoryStore store) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(WritingHumanApp(store: store));
  await tester.pumpAndSettle();
  await _enterDesk(tester);
}

Future<void> _enterDesk(
  WidgetTester tester, {
  LibraryController? controller,
}) async {
  await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('open-cafe')));
  await tester.pumpAndSettle();
  Future<void> waitFor(Finder target) async {
    if (controller == null) return;
    for (
      var attempt = 0;
      attempt < 120 && target.evaluate().isEmpty;
      attempt++
    ) {
      await tester.runAsync(() async {
        await controller.settled;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
      await tester.pumpAndSettle();
    }
  }

  final ready = find.byWidgetPredicate(
    (widget) =>
        widget is FilledButton &&
        widget.key == const ValueKey('cafe-begin-transcription') &&
        widget.onPressed != null,
  );
  await waitFor(ready);
  expect(ready, findsOneWidget);
  await tester.tap(_beginButton);
  await tester.pumpAndSettle();
  final create = find.text('새 책 만들기').hitTestable();
  if (create.evaluate().isNotEmpty) {
    await tester.tap(create);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '카페 노트');
    await tester.tap(find.text('책 만들고 쓰기'));
    await tester.pumpAndSettle();
  }
  await waitFor(_notebook);
  expect(_notebook, findsOneWidget);
}

Future<void> _dismissKeyboard(WidgetTester tester) async {
  final dismiss = find.byTooltip('키보드 내리기');
  if (dismiss.evaluate().isNotEmpty) {
    await tester.tap(dismiss);
    await tester.pumpAndSettle();
  }
}

void main() {
  setUp(() {
    final dispatcher =
        TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
  });

  testWidgets('looking for an original creates no blank writing', (
    tester,
  ) async {
    final store = MemoryStore();
    await _open(tester, store);
    await tester.tap(_search);
    await tester.pumpAndSettle();
    expect(_catalog, findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
    await tester.pumpAndSettle();
    expect(_notebook, findsOneWidget);
    expect(store.writes, 1);
    expect(store.data.records, isEmpty);
    await tester.enterText(_field, '책상에서 처음 쓰는 글');
    await tester.pumpAndSettle();
    expect(store.data.pages.single.text, '책상에서 처음 쓰는 글');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a source visit keeps the same editor, selection and saved text',
    (tester) async {
      final store = MemoryStore();
      await _open(tester, store);
      await tester.enterText(_field, '천천히 쓰는 문장');
      final controller = tester.widget<TextField>(_field).controller!;
      controller.selection = const TextSelection(
        baseOffset: 2,
        extentOffset: 5,
      );
      await tester.pumpAndSettle();
      await _dismissKeyboard(tester);
      final value = controller.value;
      final snapshot = store.data.encode();
      await tester.tap(_search);
      await tester.pumpAndSettle();
      expect(_catalog, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(_field).controller, same(controller));
      expect(controller.value, value);
      expect(store.data.encode(), snapshot);
    },
  );

  testWidgets('writing tools open over the same notebook', (tester) async {
    final store = MemoryStore();
    await _open(tester, store);
    await tester.tap(find.byTooltip('쓰기 도구'));
    await tester.pumpAndSettle();
    expect(find.byType(ToolsScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
    await tester.pumpAndSettle();
    expect(_notebook, findsOneWidget);
    expect(store.writes, 1);
  });

  testWidgets('a projected page keeps the Korean composing range intact', (
    tester,
  ) async {
    final store = MemoryStore();
    await _open(tester, store);
    const composing = TextEditingValue(
      text: '한글을 쓰는 사ㄹ',
      selection: TextSelection.collapsed(offset: 9),
      composing: TextRange(start: 7, end: 9),
    );
    await tester.showKeyboard(_field);
    tester.testTextInput.updateEditingValue(composing);
    await tester.pumpAndSettle();
    final findOriginal = _search.evaluate().firstOrNull?.widget;
    if (findOriginal is TextButton) expect(findOriginal.onPressed, isNull);
    expect(_catalog, findsNothing);
    final value = tester.widget<TextField>(_field).controller!;
    expect(value.value, composing);
    expect(
      value
              .buildTextSpan(
                context: tester.element(_field),
                style: const TextStyle(),
                withComposing: true,
              )
              .children
              ?.any(
                (child) => child.style?.decoration == TextDecoration.underline,
              ) ??
          false,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed saves keep the text and allow retry before searching', (
    tester,
  ) async {
    final store = MemoryStore();
    await _open(tester, store);
    store.fail = true;
    await tester.enterText(_field, '저장에 실패해도 남는 글');
    await tester.pumpAndSettle();
    expect(_notebook, findsOneWidget);
    expect(find.textContaining('글을 저장하지 못했어요.'), findsOneWidget);
    expect(store.data.records, isEmpty);
    expect(tester.widget<TextField>(_field).controller!.text, '저장에 실패해도 남는 글');
    store.fail = false;
    await tester.tap(find.text('다시 저장'));
    await tester.pumpAndSettle();
    await _dismissKeyboard(tester);
    await tester.tap(_search);
    await tester.pumpAndSettle();
    expect(_catalog, findsOneWidget);
    expect(store.data.activePage!.text, '저장에 실패해도 남는 글');
  });

  testWidgets('large type and the keyboard keep both opened books usable', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = MemoryStore();
    await _open(tester, store);
    expect(_search.hitTestable(), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(_notebook.hitTestable(), findsOneWidget);
    final original = find.byKey(const ValueKey('cafe-desk-original'));
    expect(original.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('source search waits for pending writing to be saved', (
    tester,
  ) async {
    final store = _GatedStore();
    await _open(tester, store);
    store.gate = Completer<void>();
    await tester.enterText(_field, '저장을 기다리는 글');
    await tester.pump();
    await tester.tap(_search);
    await tester.pump(const Duration(milliseconds: 300));
    expect(_catalog, findsNothing);
    store.gate!.complete();
    await tester.pumpAndSettle();
    expect(_catalog, findsOneWidget);
    expect(store.data.activePage!.text, '저장을 기다리는 글');
  });

  testWidgets('desk writing survives reopening a real SQLite database', (
    tester,
  ) async {
    sqfliteFfiInit();
    late Directory directory;
    late SqliteLibraryStore store;
    late LibraryController controller;
    await tester.runAsync(() async {
      directory = await Directory.systemTemp.createTemp('writing-desk-');
      store = await SqliteLibraryStore.open(
        '${directory.path}/library.db',
        factory: databaseFactoryFfi,
      );
      controller = LibraryController(store, await store.load());
    });
    addTearDown(() async {
      controller.dispose();
      await store.close();
      await directory.delete(recursive: true);
    });
    await tester.pumpWidget(
      MaterialApp(home: Workspace(controller: controller)),
    );
    await tester.pumpAndSettle();
    await _enterDesk(tester, controller: controller);
    await tester.enterText(_field, '실제 파일에 남기는 책상의 문장');
    await tester.pump();
    await tester.runAsync(() => controller.settled);
    await tester.pumpAndSettle();
    final page = controller.library.activePage!;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      controller.dispose();
      await store.close();
      store = await SqliteLibraryStore.open(
        '${directory.path}/library.db',
        factory: databaseFactoryFfi,
      );
      controller = LibraryController(store, await store.load());
    });
    expect(controller.library.activePage?.id, page.id);
    expect(controller.library.activePage?.text, '실제 파일에 남기는 책상의 문장');
    expect(
      controller.library.activeRecord?.bookId,
      controller.library.books.single.id,
    );
    expect(
      controller.library.activePage?.passages.single.source,
      page.passages.single.source,
    );
    expect(tester.takeException(), isNull);
  });
}

class _GatedStore extends MemoryStore {
  Completer<void>? gate;
  @override
  Future<void> save(Library library) async {
    if (gate case final pending?) await pending.future;
    await super.save(library);
  }
}
