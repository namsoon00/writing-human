import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/ui/ink_mark.dart';
import 'package:writing_human/ui/paper_palette.dart';
import 'package:writing_human/ui/source_import_sheet.dart';
import 'package:writing_human/ui/transcription_seal.dart';
import 'package:writing_human/ui/workspace.dart';
import 'package:writing_human/data/model.dart';

import 'source_intake_test.dart'
    show
        FakeIntake,
        bodyField,
        closeIn,
        confirm,
        existing,
        open,
        openDirectSourceEntry,
        openRegistration,
        place,
        reading,
        readingText,
        settleSourceSheets,
        sourceCitation,
        sourceField,
        transcriptionSeal;
import 'widget_test.dart' show MemoryStore;

void main() {
  testWidgets('A small typo completes a full transcription on the same page', (
    tester,
  ) async {
    const source = '지난 일은 떠올렸을 때 마음이 즐거워지는 것만 생각해요.';
    const original = RegisteredOriginal('original', source);
    final store = MemoryStore()
      ..data = const Library(
        records: [
          WritingRecord(id: 'record', title: '연습장', originals: [original]),
        ],
        pages: [
          WritingPage(
            id: 'page',
            recordId: 'record',
            number: 1,
            guidedOriginalId: 'original',
          ),
        ],
        activePageId: 'page',
        writing: true,
      );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await open(tester, store, FakeIntake());

    const partial = '지난 일은 떠올렸을 때 미음이';
    final full = source.replaceFirst('마음', '미음');
    final thoughtButton = find.byKey(const ValueKey('writing-thought'));
    final pageNumber = find.byKey(const ValueKey('page-number'));
    final originalAction = find.byKey(const ValueKey('writing-originals'));
    expect(thoughtButton, findsNothing);
    final originalPosition = tester.getCenter(originalAction);
    final pagePosition = tester.getCenter(pageNumber);
    await tester.enterText(bodyField, partial);
    await tester.pumpAndSettle();
    expect(thoughtButton, findsNothing);
    tester.view.viewInsets = const FakeViewPadding(bottom: 310);
    await tester.pumpAndSettle();
    final bar = find.byKey(const ValueKey('transcription-progress'));
    TranscriptionSealPainter painter() =>
        tester.widget<CustomPaint>(transcriptionSeal).painter!
            as TranscriptionSealPainter;
    Iterable<TranscriptionSealKind> kinds() =>
        painter().seals.map((seal) => seal.kind);
    expect(kinds(), [TranscriptionSealKind.first]);
    expect(store.data.firstTranscriptionPageId, 'page');
    final progress = tester.widget<LinearProgressIndicator>(bar);
    expect(progress.value, inExclusiveRange(0, 1));
    expect(progress.color, brandInk);
    expect(progress.semanticsLabel, '필사 진행률');
    expect(find.textContaining(RegExp(r'필사 \d+%')), findsNothing);

    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: full,
        selection: TextSelection.collapsed(offset: full.length),
        composing: TextRange(start: partial.length, end: full.length),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<LinearProgressIndicator>(bar).value, progress.value);
    expect(kinds(), [TranscriptionSealKind.first]);

    await tester.enterText(bodyField, full);
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    expect(kinds(), [TranscriptionSealKind.complete]);
    expect(thoughtButton, findsNothing);
    tester.view.viewInsets = const FakeViewPadding();
    await tester.pumpAndSettle();
    expect(kinds(), [TranscriptionSealKind.complete]);
    expect(thoughtButton, findsNothing);
    expect(tester.getCenter(pageNumber), pagePosition);
    expect(tester.getCenter(originalAction), originalPosition);

    Rect impression(String label) {
      final marks = painter().semanticsBuilder(
        tester.getSize(transcriptionSeal),
      );
      return marks.singleWhere((mark) => mark.properties.label == label).rect;
    }

    final completedAt = impression('원문을 다 썼어요');
    final withOwnWords = '$full\n\n나도 오래 기억하고 싶다.';
    await tester.enterText(bodyField, withOwnWords);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('읽고 나서'), findsNothing);
    expect(kinds(), [
      TranscriptionSealKind.complete,
      TranscriptionSealKind.reflection,
    ]);
    expect(impression('원문을 다 썼어요'), completedAt);
    final reflectedAt = impression('내 문장');
    expect(reflectedAt.top, greaterThan(completedAt.top));
    expect(reflectedAt.right, completedAt.right);
    expect(reflectedAt.size, const Size(16, 20));
    final editor = tester.widget<TextField>(bodyField).controller!;
    const selection = TextSelection.collapsed(offset: 2);
    editor.selection = selection;
    await tester.pumpAndSettle();
    expect(impression('내 문장'), reflectedAt);
    expect(impression('원문을 다 썼어요'), completedAt);
    expect(editor.selection, selection);
    expect(store.data.activePage!.text, withOwnWords);
    expect(store.data.activeRecord!.thought, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    await open(tester, store, FakeIntake());
    expect(impression('원문을 다 썼어요'), completedAt);
    expect(impression('내 문장'), reflectedAt);
    expect(tester.widget<TextField>(bodyField).controller!.text, withOwnWords);

    final adjacent = '$full 나도 기억한다.';
    await tester.enterText(bodyField, adjacent);
    await tester.pumpAndSettle();
    final pairedCompletion = impression('원문을 다 썼어요');
    final pairedReflection = impression('내 문장');
    expect(pairedCompletion.top, pairedReflection.top);
    expect(pairedCompletion.right, lessThan(pairedReflection.left));
    expect(store.data.activePage!.text, adjacent);

    await tester.enterText(bodyField, full);
    await tester.pumpAndSettle();
    expect(kinds(), [TranscriptionSealKind.complete]);
    expect(impression('원문을 다 썼어요'), completedAt);
    expect(thoughtButton, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Saved thoughts follow the last page without a second editor', (
    tester,
  ) async {
    final body = List.filled(30, '매일 종이에 한 줄씩 적었다.').join('\n');
    final saved = List.filled(18, '오래 전에 남긴 편지를 기억한다.').join('\n');
    final store = MemoryStore()
      ..data = Library(
        records: [WritingRecord(id: 'record', title: '내 노트', thought: saved)],
        pages: [
          const WritingPage(
            id: 'first',
            recordId: 'record',
            number: 1,
            text: '여기서 필사를 시작했다.',
          ),
          WritingPage(
            id: 'last',
            recordId: 'record',
            number: 2,
            text: body,
            scroll: 154,
          ),
        ],
        activePageId: 'first',
        writing: true,
      );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await open(tester, store, FakeIntake());

    final note = find.text(saved);
    final paper = find.byKey(const ValueKey('writing-with-saved-thought'));
    expect(note, findsNothing);
    expect(paper, findsNothing);
    final controller = tester
        .widget<Workspace>(find.byType(Workspace))
        .controller;
    controller.openPage('last');
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('내 생각'), findsNothing);
    expect(find.text('읽고 나서'), findsNothing);
    final scroll = tester.widget<SingleChildScrollView>(paper).controller!;
    expect(scroll.offset, 154);
    expect(find.descendant(of: paper, matching: bodyField), findsOneWidget);
    expect(find.descendant(of: paper, matching: note), findsOneWidget);
    expect(
      tester.getTopLeft(note).dy,
      greaterThan(tester.getBottomLeft(bodyField).dy),
    );
    expect(tester.getSize(note).height, greaterThan(500));
    expect(tester.widget<TextField>(bodyField).controller!.text, body);

    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(note).dy,
      lessThan(tester.getBottomLeft(paper).dy),
    );
    expect(store.data.activePage!.scroll, scroll.position.maxScrollExtent);
    expect(store.data.activePage!.text, body);
    expect(store.data.activeRecord!.thought, saved);

    controller.openPage('first');
    await tester.pumpAndSettle();
    expect(note, findsNothing);
    controller.openPage('last');
    await tester.pumpAndSettle();
    expect(note, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Free writing follows a transcription continued across pages', (
    tester,
  ) async {
    const first = '비가 그친 뒤 창문을 열었다.';
    const last = '마당에서는 나무 냄새가 났다.';
    const source = '$first\n$last';
    const original = RegisteredOriginal('original', source);
    final store = MemoryStore()
      ..data = Library(
        records: const [
          WritingRecord(id: 'record', title: '연습장', originals: [original]),
        ],
        pages: [
          const WritingPage(
            id: 'first',
            recordId: 'record',
            number: 1,
            text: first,
            guidedOriginalId: 'original',
          ),
          WritingPage(
            id: 'second',
            recordId: 'record',
            number: 2,
            passages: [
              PagePassage(
                id: 'continued',
                start: 0,
                source: source,
                original: original,
                sourceOffset: first.length + 1,
                continued: true,
                attached: true,
              ),
            ],
          ),
        ],
        activePageId: 'second',
        writing: true,
      );
    await open(tester, store, FakeIntake());
    expect(transcriptionSeal, findsNothing);
    await tester.enterText(bodyField, '$last\n\n오늘도 창을 열어 봤다.');
    await tester.pumpAndSettle();
    final progress = tester.widget<LinearProgressIndicator>(
      find.byKey(const ValueKey('transcription-progress')),
    );
    expect(progress.value, inExclusiveRange(0, 1));
    expect(store.data.pages.first.text, first);
    expect(find.text('내 생각'), findsNothing);
    expect(store.data.activePage!.text, '$last\n\n오늘도 창을 열어 봤다.');
  });

  testWidgets(
    'An empty original library offers reading discovery before a form',
    (tester) async {
      final store = MemoryStore();
      await open(tester, store, FakeIntake());
      expect(find.byKey(const ValueKey('writing-thought')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('first-example-blank')));
      await tester.pumpAndSettle();
      await tester.tap(place);
      await tester.pumpAndSettle();
      expect(reading, findsOneWidget);
      expect(sourceField, findsNothing);
      expect(find.text('담은 원문').hitTestable(), findsOneWidget);
      expect(find.text('새 원문 찾기'), findsNothing);
      final add = find.byKey(const ValueKey('original-list-register'));
      expect(add.hitTestable(), findsOneWidget);
      expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
      await tester.tap(add);
      await settleSourceSheets(tester);
      expect(find.text('사진 찍기').hitTestable(), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('source-search-direct')));
      await settleSourceSheets(tester);
      expect(find.text('작품 제목이나 작가'), findsOneWidget);
      bool hasInkMark(String label) => tester
          .widget<InkMarkedLabel>(
            find.descendant(
              of: find.widgetWithText(ChoiceChip, label),
              matching: find.byType(InkMarkedLabel),
            ),
          )
          .visible;
      expect(hasInkMark('작품 둘러보기'), isTrue);
      expect(hasInkMark('웹 검색'), isFalse);
      await tester.tap(find.widgetWithText(ChoiceChip, '웹 검색'));
      await settleSourceSheets(tester);
      expect(hasInkMark('작품 둘러보기'), isFalse);
      expect(hasInkMark('웹 검색'), isTrue);
      expect(store.writes, 0);
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await settleSourceSheets(tester);
      expect(find.byType(SourceImportSheet), findsOneWidget);
      await tester.tap(closeIn(find.byType(SourceImportSheet)));
      await settleSourceSheets(tester);
      expect(reading, findsOneWidget);
      expect(find.byType(SourceImportSheet), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(store.writes, 0);
    },
  );

  testWidgets(
    'The footer always opens the list and the quote opens the current original',
    (tester) async {
      const first = RegisteredOriginal('guided', '햇빛이 책장에 내려앉았다.');
      const second = RegisteredOriginal('other', '정오에 종소리가 울렸다.');
      final store = MemoryStore()
        ..data = const Library(
          books: [
            Book(id: 'book', title: '필사 노트', originals: [first, second]),
          ],
          records: [WritingRecord(id: 'r', bookId: 'book', title: '필사')],
          pages: [
            WritingPage(
              id: 'p',
              recordId: 'r',
              number: 1,
              text: '햇빛이',
              base: 3,
              extent: 3,
              guidedOriginalId: 'guided',
            ),
          ],
          activePageId: 'p',
          writing: true,
        );
      await open(tester, store, FakeIntake());
      final input = tester.widget<TextField>(bodyField).controller!;
      final before = input.value;
      final writes = store.writes;

      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await tester.showKeyboard(bodyField);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('transcription-reference')));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('필사 원문'), findsOneWidget);
      expect(reading, findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(input.value, before);

      await tester.tap(place);
      await tester.pumpAndSettle();
      expect(readingText, findsNothing);
      expect(find.text(first.text).hitTestable(), findsOneWidget);
      expect(find.byKey(const ValueKey('other')).hitTestable(), findsOneWidget);
      expect(
        find.byKey(const ValueKey('original-list-register')).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('other')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(readingText).textSpan!.toPlainText(),
        second.text,
      );
      await tester.tap(closeIn(reading));
      await tester.pumpAndSettle();
      // Detail back restores its list; the following back restores paper.
      await tester.tap(closeIn(reading));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(bodyField).controller, same(input));
      expect(input.value, before);

      await tester.tap(place);
      await tester.pumpAndSettle();
      expect(readingText, findsNothing);
      await tester.tap(find.byKey(const ValueKey('original-list-register')));
      await tester.pumpAndSettle();
      expect(find.text('직접 쓰기').hitTestable(), findsOneWidget);
      expect(store.data.activePage!.guidedOriginalId, first.id);
      expect(store.writes, writes);
    },
  );

  testWidgets('Close and system back protect an edited original draft', (
    tester,
  ) async {
    final store = MemoryStore();
    await open(tester, store, FakeIntake());
    await openRegistration(tester);
    await openDirectSourceEntry(tester);
    await tester.enterText(sourceField, '천천히 읽고 담을 문장');
    final field = tester.widget<TextField>(sourceField);
    final controller = field.controller!;
    final focus = field.focusNode!;
    controller.selection = const TextSelection(baseOffset: 4, extentOffset: 6);
    final value = controller.value;
    final back = closeIn(find.byType(SourceImportSheet));

    // Web semantics can focus the back button before activating it.
    tester.widget<IconButton>(back).focusNode!.requestFocus();
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isFalse);
    await tester.tap(back, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('담지 않은 원문을 닫을까요?'), findsOneWidget);
    await tester.tap(find.text('계속 편집'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(controller.value, value);
    expect(focus.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    const edited = TextEditingValue(
      text: '천천히 보고 담을 문장',
      selection: TextSelection.collapsed(offset: 6),
    );
    tester.testTextInput.updateEditingValue(edited);
    await tester.pumpAndSettle();
    expect(controller.value, edited);

    focus.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(back, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    await tester.tap(find.text('계속 편집'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(controller.value, edited);
    expect(focus.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('담지 않은 원문을 닫을까요?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, '닫기'));
    await tester.pumpAndSettle();
    expect(find.text('직접 쓰기').hitTestable(), findsOneWidget);
    await tester.tap(closeIn(find.byType(SourceImportSheet)));
    await settleSourceSheets(tester);
    expect(
      find.byKey(const ValueKey('first-example-own-original')).hitTestable(),
      findsOneWidget,
    );
    expect(reading, findsNothing);
    expect(store.writes, 0);
  });

  testWidgets('Continuing a long original keeps the active editor', (
    tester,
  ) async {
    await open(tester, MemoryStore(), FakeIntake());
    await openRegistration(tester);
    await openDirectSourceEntry(tester);
    final draft = List.filled(
      200,
      '종이에 긴 원문을 한 줄씩 천천히 옮기고 다음 대목을 읽습니다.\n',
    ).join();
    await tester.enterText(sourceField, draft);
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(sourceField);
    field.controller!.selection = const TextSelection.collapsed(offset: 12);
    final before = field.controller!.value;
    await tester.tap(
      closeIn(find.byType(SourceImportSheet)),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('계속 편집'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(sourceField).controller!.value, before);
    expect(field.focusNode!.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets(
    'Failed registration keeps the draft and retry saves one original',
    (tester) async {
      final store = MemoryStore()..data = existing();
      await open(tester, store, FakeIntake());
      final body = tester.widget<TextField>(bodyField).controller!;
      final before = body.value;
      await openRegistration(tester);
      await openDirectSourceEntry(tester);
      await tester.enterText(sourceField, '처음 고른 문장');
      await tester.pumpAndSettle();
      store.fail = true;
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.byType(SourceImportSheet), findsOneWidget);
      expect(find.text('원문을 저장하지 못했어요. 이 화면에서 다시 담아 주세요.'), findsOneWidget);
      expect(store.data.activeRecord!.originals, isEmpty);
      await tester.enterText(sourceField, '고쳐서 보관할 문장');
      await tester.pumpAndSettle();
      store.fail = false;
      await tester.tap(confirm);
      await settleSourceSheets(tester);
      expect(reading, findsOneWidget);
      expect(readingText, findsNothing);
      expect(find.text('원문을 담았어요.'), findsOneWidget);
      final saved = store.data.activeRecord!.originals.single;
      final item = find.byKey(ValueKey(saved.id));
      expect(item.hitTestable(), findsOneWidget);
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(readingText).textSpan!.toPlainText(),
        saved.text,
      );
      await tester.tap(closeIn(reading));
      await tester.pumpAndSettle();
      expect(store.data.activeRecord!.originals.single.text, '고쳐서 보관할 문장');
      expect(store.data.activePageId, 'p');
      expect(body.value, before);
      expect(store.data.activePage!.guidedOriginalId, isNull);
      await tester.tap(closeIn(reading));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(bodyField).controller, same(body));
    },
  );

  testWidgets(
    'Save and transcribe explicitly opens a new page after written text',
    (tester) async {
      final store = MemoryStore()..data = existing();
      await open(tester, store, FakeIntake());
      final before = store.data.activePage!;
      await openRegistration(tester);
      await openDirectSourceEntry(tester);
      await tester.enterText(sourceField, '지금 옮겨 쓰고 싶은 문장');
      await tester.pumpAndSettle();
      final start = find.widgetWithText(FilledButton, '필사하기');
      expect(start.hitTestable(), findsOneWidget);
      store.fail = true;
      await tester.tap(start);
      await settleSourceSheets(tester);
      expect(
        tester.widget<TextField>(sourceField).controller!.text,
        '지금 옮겨 쓰고 싶은 문장',
      );
      expect(store.data.activeRecord!.originals, isEmpty);
      expect(store.data.pages, hasLength(1));

      store.fail = false;
      await tester.tap(start);
      await settleSourceSheets(tester);
      final original = store.data.activeRecord!.originals.single;
      expect(reading, findsNothing);
      expect(find.byType(SourceImportSheet), findsNothing);
      expect(store.data.pages.first.text, before.text);
      expect(store.data.activePage!.id, isNot(before.id));
      expect(store.data.activePage!.guidedOriginalId, original.id);
      expect(store.data.activePage!.text, isEmpty);
    },
  );
  testWidgets(
    'Visible book and citation fields save to another book on a compact screen',
    (tester) async {
      final store = MemoryStore()
        ..data = existing().copy(
          books: const [
            Book(id: 'current', title: '쓰던 책'),
            Book(id: 'destination', title: '담을 책'),
          ],
          records: const [
            WritingRecord(id: 'r', bookId: 'current', title: '쓰던 글'),
          ],
        );
      await open(tester, store, FakeIntake());
      final before = store.data.activePage!;
      tester.view.physicalSize = const Size(320, 640);
      await openRegistration(tester);
      await openDirectSourceEntry(tester);
      final destination = find.byType(DropdownButtonFormField<String>);
      expect(destination.hitTestable(), findsOneWidget);
      expect(sourceCitation.hitTestable(), findsOneWidget);
      expect(
        find.descendant(of: destination, matching: find.text('쓰던 책')),
        findsOneWidget,
      );
      await tester.enterText(sourceField, '다른 책에 보관할 원문');
      await tester.pumpAndSettle();
      await tester.ensureVisible(destination);
      await tester.tap(destination);
      await tester.pumpAndSettle();
      await tester.tap(find.text('담을 책').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(sourceCitation);
      await tester.pumpAndSettle();
      await tester.tap(sourceCitation);
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expect(sourceCitation.hitTestable(), findsOneWidget);
      await tester.enterText(sourceCitation, '원문 12쪽');
      await tester.pumpAndSettle();
      expect(confirm.hitTestable(), findsOneWidget);
      await tester.tap(confirm);
      tester.view.resetViewInsets();
      await settleSourceSheets(tester);
      expect(reading, findsOneWidget);
      expect(readingText, findsNothing);
      expect(find.text('‘담을 책’에 담았어요.'), findsOneWidget);
      expect(store.data.books.first.originals, isEmpty);
      expect(store.data.books.last.originals.single.text, '다른 책에 보관할 원문');
      expect(store.data.books.last.originals.single.citation, '원문 12쪽');
      expect(store.data.activePageId, before.id);
      expect(store.data.activePage!.text, before.text);
    },
  );
}
