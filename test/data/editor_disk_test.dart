import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/store.dart';
import 'package:writing_human/ui/paper.dart';
import 'package:writing_human/data/sqlite_store.dart';
import 'package:writing_human/ui/workspace.dart';
import 'package:writing_human/ui/collection_sheet.dart';
import 'package:writing_human/ui/source_reading.dart';
import 'package:writing_human/ui/paper_swipe.dart';

class _HeldPositionStore implements LibraryStore {
  _HeldPositionStore(this.inner);
  final LibraryStore inner;
  final started = Completer<void>();
  final release = Completer<void>();
  final writes = <Library>[];
  bool failNext = false;

  @override
  Future<Library> load() => inner.load();

  @override
  Future<void> save(Library value) async {
    writes.add(value);
    if (writes.length == 1) {
      started.complete();
      await release.future;
    }
    if (failNext) {
      failNext = false;
      throw StateError('disk full');
    }
    await inner.save(value);
  }

  @override
  Future<void> close() => inner.close();
}

void main() {
  sqfliteFfiInit();
  test(
    'Queued selection moves persist only their latest positions around a text edit',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'writing-position-writes-',
      );
      final disk = await SqliteLibraryStore.open(
        '${dir.path}/library.db',
        factory: databaseFactoryFfi,
      );
      const prose = '잊고 있던 문장이 평범한 날의 한가운데 떠올랐어';
      const initial = Library(
        records: [WritingRecord(id: 'r', title: '메모')],
        pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: prose)],
        activePageId: 'p',
        writing: true,
      );
      await disk.save(initial);
      final gated = _HeldPositionStore(disk);
      final controller = LibraryController(gated, initial);
      addTearDown(() async {
        if (!gated.release.isCompleted) gated.release.complete();
        await controller.settled;
        controller.dispose();
        await gated.close();
        await dir.delete(recursive: true);
      });
      controller.editPage('p', prose, 0, 1, 0, fromEditor: true);
      await gated.started.future;
      for (var i = 2; i <= 9; i++) {
        controller.editPage('p', prose, 0, i, 0, fromEditor: true);
      }
      const edited = '$prose!';
      controller.editPage(
        'p',
        edited,
        edited.length,
        edited.length,
        0,
        fromEditor: true,
      );
      for (var i = 2; i <= 12; i++) {
        controller.editPage('p', edited, 1, i, 0, fromEditor: true);
      }
      expect(controller.library.activePage!.extent, 12);
      expect(controller.saving, isTrue);
      gated.release.complete();
      await controller.settled;
      expect(gated.writes.map((l) => l.activePage!.extent), [
        1,
        9,
        edited.length,
        12,
      ]);
      final restored = (await disk.load()).activePage!;
      expect(restored.text, edited);
      expect(restored.base, 1);
      expect(restored.extent, 12);
      expect(controller.saving, isFalse);
      gated.failNext = true;
      controller.editPage('p', edited, 1, 14, 0, fromEditor: true);
      await controller.settled;
      expect(controller.saveError, isNotNull);
      expect(controller.library.activePage!.extent, 14);
      controller.retrySave();
      await controller.settled;
      expect(controller.saveError, isNull);
      expect((await disk.load()).activePage!.extent, 14);
    },
  );

  testWidgets('Paper editor writes to SQLite and restores after reopening', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    late Directory directory;
    late SqliteLibraryStore store;
    late LibraryController controller;
    await tester.runAsync(() async {
      directory = await Directory.systemTemp.createTemp('writing-paper-ui-');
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
    Widget app() => MaterialApp(home: Workspace(controller: controller));
    Future<void> saved() async {
      await tester.pump();
      await tester.runAsync(() => controller.settled);
      await tester.pumpAndSettle();
      expect(controller.saveError, isNull);
    }

    Future<void> turn(double distance, {bool preview = true}) async {
      final number = find.byKey(const ValueKey('page-number'));
      final gesture = await tester.startGesture(tester.getCenter(number));
      await gesture.moveBy(Offset(distance, 0));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('page-turn-reveal')),
        preview ? findsOneWidget : findsNothing,
      );
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      await saved();
      final footer = find.byKey(const ValueKey('page-number-swipe'));
      if (footer.evaluate().isNotEmpty) {
        // The new page is already visible; its position write can finish later.
        await saved();
        expect(tester.widget<PaperSwipe>(footer).onNext, isNotNull);
      }
      expect(find.byKey(const ValueKey('page-turn-reveal')), findsNothing);
    }

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final heading = find.byKey(const ValueKey('writing-title'));
    final field = find.byKey(const ValueKey('page-text'));
    expect(tester.widget<Text>(heading).data, '쓰는 인간');
    expect(
      find.byKey(const ValueKey('daily-transcription-note')),
      findsNothing,
    );
    expect(field, findsNothing);
    await tester.tap(find.text('책장'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('daily-transcription-shelf')),
      findsOneWidget,
    );
    await tester.tap(find.text('새 책'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '실제 파일 검수');
    await tester.tap(find.text('책 만들고 쓰기'));
    await saved();
    final initialBookId = controller.library.books.single.id;
    await tester.tap(find.text('책장'));
    await tester.pumpAndSettle();
    expect(find.text('목차'), findsNothing);
    await tester.tap(find.byKey(ValueKey('shelf-book-$initialBookId')));
    await tester.pumpAndSettle();
    await saved();
    await tester.tap(find.byKey(const ValueKey('open-book-contents')));
    await tester.pumpAndSettle();
    final collection = find.byType(CollectionSheet);
    await tester.tap(
      find.descendant(of: collection, matching: find.text('담은 원문')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('original-list-register')));
    await tester.pumpAndSettle();
    final direct = find.byKey(const ValueKey('source-write-direct'));
    await tester.ensureVisible(direct);
    await tester.tap(direct);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('source-text')),
      '먼저 골라 둔 실제 파일 원문',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('source-confirm')));
    await saved();
    expect(
      controller.library.books.single.originals.single.text,
      '먼저 골라 둔 실제 파일 원문',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(SourceReading),
        matching: find.byKey(const ValueKey('paper-back')).hitTestable(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: collection,
        matching: find.byKey(const ValueKey('paper-back')).hitTestable(),
      ),
    );
    await tester.pumpAndSettle();
    final text = tester.widget<TextField>(field).controller!;
    expect(
      tester.widget<TextField>(field).style!.fontFamily,
      'WritingHumanDevelopment',
    );
    await tester.tap(find.byTooltip('쓰기 도구'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('writing-pen-gel')));
    await saved();
    final typeface = find.text('쓰는 인간체');
    await tester.ensureVisible(typeface);
    await tester.pumpAndSettle();
    await tester.tap(typeface);
    await saved();
    await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
    await tester.pumpAndSettle();
    final current = tester.widget<TextField>(field);
    expect(current.controller, same(text));
    expect(current.style!.shadows, isNotEmpty);
    expect(
      tester.widget<TextField>(field).style!.fontFamily,
      'WritingHumanDevelopment',
    );
    await tester.tap(field);
    await tester.pump();
    const composing = TextEditingValue(
      text: '한글을 쓰는 사ㄹ',
      selection: TextSelection.collapsed(offset: 9),
      composing: TextRange(start: 7, end: 9),
    );
    tester.testTextInput.updateEditingValue(composing);
    await saved();
    expect(tester.widget<TextField>(field).controller, same(text));
    expect(text.value, composing);

    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '가가',
        selection: TextSelection.collapsed(offset: 1),
      ),
    );
    await saved();
    await tester.tap(find.byTooltip('쓰기 도구'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('writing-pen-fountain')));
    await saved();
    await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller, same(text));
    expect(text.selection.baseOffset, 1);
    await tester.showKeyboard(field);
    final middleComposing = const TextEditingValue(
      text: '가ㄴ가',
      selection: TextSelection.collapsed(offset: 2),
      composing: TextRange(start: 1, end: 2),
    );
    tester.testTextInput.updateEditingValue(middleComposing);
    await saved();
    expect(text.value, middleComposing);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '가가가',
        selection: TextSelection.collapsed(offset: 2),
      ),
    );
    await saved();
    final mixedPage = controller.library.activePage!;
    expect(mixedPage.inkRuns.map((run) => run.ink.pen), [
      WritingPenPreset.gel,
      WritingPenPreset.fountain,
      WritingPenPreset.gel,
    ]);
    final editable = find.descendant(
      of: field,
      matching: find.byType(EditableText),
    );
    final spans = text
        .buildTextSpan(
          context: tester.element(editable),
          style: tester.widget<TextField>(field).style,
          withComposing: false,
        )
        .children!
        .cast<TextSpan>();
    expect(spans.map((span) => span.text), ['가', '가', '가']);
    expect(spans.map((span) => span.style!.shadows), [
      for (final run in mixedPage.inkRuns)
        writingInkDecoration(
          run.ink,
          controller.library.style.fontSize,
        ).shadows,
    ]);
    await tester.runAsync(() async {
      final fromDisk = (await store.load()).activePage!;
      expect(fromDisk.text, mixedPage.text);
      expect(
        fromDisk.inkRuns.map((run) => run.toJson()),
        mixedPage.inkRuns.map((run) => run.toJson()),
      );
    });

    final body = List.filled(70, '새 종이에도 온전히 남는 한글 문장. 🌿').join('\n');
    final committed = TextEditingValue(
      text: body,
      selection: const TextSelection(baseOffset: 3, extentOffset: 8),
    );
    tester.testTextInput.updateEditingValue(committed);
    await saved();
    expect(tester.widget<Text>(heading).data, '실제 파일 검수');
    final bookId = controller.library.books.single.id;
    await tester.tap(find.text('책장'));
    await tester.pumpAndSettle();
    expect(find.text('목차'), findsNothing);
    await tester.tap(find.byKey(ValueKey('shelf-book-$bookId')));
    await tester.pumpAndSettle();
    await saved();
    await tester.tap(find.byKey(const ValueKey('open-book-contents')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('책 더 보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('책 이름 변경'));
    await tester.pumpAndSettle();
    final titleInput = find.byKey(const ValueKey('book-title-input'));
    expect(
      tester.widget<TextFormField>(titleInput).controller!.text,
      '실제 파일 검수',
    );
    await tester.enterText(titleInput, '   ');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(find.text('책 이름을 입력해 주세요.'), findsOneWidget);
    await tester.enterText(titleInput, '  새 이름으로 남긴 책  ');
    await tester.tap(find.text('저장'));
    await saved();
    await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(heading).data, '새 이름으로 남긴 책');
    expect(tester.widget<TextField>(field).controller!.value, committed);
    tester.widget<TextField>(field).scrollController!.jumpTo(710);
    await saved();
    final pageId = controller.library.activePageId;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await controller.settled;
      controller.dispose();
      await store.close();
      expect(
        await File('${directory.path}/library.db').length(),
        greaterThan(0),
      );
      store = await SqliteLibraryStore.open(
        '${directory.path}/library.db',
        factory: databaseFactoryFfi,
      );
      controller = LibraryController(store, await store.load());
    });
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final restored = tester.widget<TextField>(field);
    expect(restored.controller!.text, body);
    expect(restored.controller!.selection, committed.selection);
    expect(restored.scrollController!.offset, 710);
    expect(restored.style!.fontFamily, 'WritingHumanDevelopment');
    expect(restored.style!.fontFamilyFallback, contains('NanumMyeongjo'));
    expect(controller.library.style.useDevelopmentTypeface, isTrue);
    expect(controller.library.activePageId, pageId);
    expect(controller.library.books.single.title, '새 이름으로 남긴 책');
    expect(controller.library.books.single.id, bookId);
    expect(tester.widget<Text>(heading).data, '새 이름으로 남긴 책');
    expect(
      controller.library.books.single.originals.single.text,
      '먼저 골라 둔 실제 파일 원문',
    );
    expect(
      controller.library.records.single.bookId,
      controller.library.books.single.id,
    );
    expect(find.text('저장됨'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await turn(-160);
    expect(find.byKey(const ValueKey('book-back-cover')), findsOneWidget);
    await tester.runAsync(() async {
      final stored = await store.load();
      expect(stored.pages.length, 1);
      expect(stored.activePageId, pageId);
      expect(stored.activePage!.text, body);
      expect(stored.activePage!.scroll, 710);
    });
    await tester.tap(find.text('한 쪽 더'));
    await saved();
    expect(find.text('2'), findsOneWidget);
    const next = TextEditingValue(
      text: '두 번째 쪽도 실제 파일에 남깁니다.',
      selection: TextSelection(baseOffset: 2, extentOffset: 5),
    );
    await tester.tap(field);
    tester.testTextInput.updateEditingValue(next);
    await saved();
    final secondId = controller.library.activePageId;
    expect(controller.library.pages.length, 2);
    expect(controller.library.pages.first.text, body);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await controller.settled;
      controller.dispose();
      await store.close();
      store = await SqliteLibraryStore.open(
        '${directory.path}/library.db',
        factory: databaseFactoryFfi,
      );
      controller = LibraryController(store, await store.load());
    });
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(controller.library.activePageId, secondId);
    expect(find.text('2'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.value, next);
    await turn(160, preview: false);
    expect(controller.library.activePageId, pageId);
    expect(tester.widget<TextField>(field).controller!.text, body);
    expect(
      tester.widget<TextField>(field).controller!.selection,
      committed.selection,
    );
    expect(tester.widget<TextField>(field).scrollController!.offset, 710);
    await turn(160);
    expect(find.byKey(const ValueKey('inside-bookplate')), findsOneWidget);
    await tester.tap(find.text('앞표지'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('book-front-cover')), findsOneWidget);
    await tester.runAsync(() async {
      final stored = await store.load();
      expect(stored.activePageId, pageId);
      expect(stored.pages.length, 2);
      expect(stored.activePage!.text, body);
    });
    await tester.tap(find.byKey(const ValueKey('open-front-cover')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('첫 쪽 펼치기'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, body);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.runAsync(() => controller.settled);
  });
}
