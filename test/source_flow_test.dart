import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/ui/catalog_work_row.dart';
import 'package:writing_human/ui/ink_mark.dart';
import 'package:writing_human/ui/paper_palette.dart';
import 'package:writing_human/ui/source_import_sheet.dart';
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
        sourceField;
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
    await tester.enterText(bodyField, partial);
    tester.view.viewInsets = const FakeViewPadding(bottom: 310);
    await tester.pumpAndSettle();
    final bar = find.byKey(const ValueKey('transcription-progress'));
    final done = find.text('원문을 다 썼어요');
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
    expect(done, findsNothing);

    await tester.enterText(bodyField, full);
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    expect(done, findsOneWidget);
    await tester.tap(find.text('내 생각 쓰기'));
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'page');
    expect(store.data.activePage!.text, '$full\n\n');
  });

  testWidgets(
    'An empty original library offers reading discovery before a form',
    (tester) async {
      final store = MemoryStore();
      await open(tester, store, FakeIntake());
      await tester.tap(place);
      await tester.pumpAndSettle();
      expect(reading, findsOneWidget);
      expect(sourceField, findsNothing);
      final recommended = find.widgetWithText(ChoiceChip, '추천 원문');
      expect(tester.widget<ChoiceChip>(recommended).selected, isTrue);
      expect(find.byType(CatalogWorkRow), findsNWidgets(3));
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
    'The footer reads the linked original and returns to the same paper',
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
      expect(
        tester.widget<Text>(readingText).textSpan!.toPlainText(),
        first.text,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(bodyField).controller, same(input));
      expect(input.value, before);

      await tester.tap(place);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('원문 목록'));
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
      await tester.tap(find.byTooltip('원문 목록'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('original-list-register')));
      await tester.pumpAndSettle();
      expect(find.text('직접 쓰기').hitTestable(), findsOneWidget);
      expect(store.data.activePage!.guidedOriginalId, first.id);
      expect(store.writes, writes);
    },
  );

  testWidgets('The footer opens a preserved copy outside the saved list', (
    tester,
  ) async {
    const historicalText = '당시 읽고 옮기던 원문';
    const historical = RegisteredOriginal('archived', historicalText);
    const later = RegisteredOriginal('archived', '나중에 바꾼 목록 원문');
    final store = MemoryStore()
      ..data = const Library(
        books: [
          Book(id: 'b', title: '노트', originals: [later]),
        ],
        records: [WritingRecord(id: 'r', bookId: 'b', title: '기록')],
        pages: [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            passages: [
              PagePassage(
                id: 'link',
                start: 0,
                source: historicalText,
                original: historical,
                attached: true,
              ),
            ],
          ),
        ],
        activePageId: 'p',
        writing: true,
      );
    await open(tester, store, FakeIntake());
    await tester.tap(place);
    await tester.pumpAndSettle();
    String readingBody() =>
        tester.widget<Text>(readingText).textSpan!.toPlainText();
    expect(readingBody(), historical.text);
    expect(find.byTooltip('원문 더 보기'), findsNothing);

    await tester.tap(find.byTooltip('원문 목록'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(later.text));
    await tester.pumpAndSettle();
    expect(readingBody(), later.text);
    expect(store.writes, 0);
  });

  testWidgets('Close and system back protect an edited original draft', (
    tester,
  ) async {
    final store = MemoryStore();
    await open(tester, store, FakeIntake());
    await openRegistration(tester);
    await openDirectSourceEntry(tester);
    await tester.enterText(sourceField, '천천히 읽고 담을 문장');
    final controller = tester.widget<TextField>(sourceField).controller!;
    final value = controller.value;
    await tester.tap(closeIn(find.byType(SourceImportSheet)));
    await tester.pumpAndSettle();
    expect(find.text('담지 않은 원문을 닫을까요?'), findsOneWidget);
    await tester.tap(find.text('계속 편집'));
    await tester.pumpAndSettle();
    expect(controller.value, value);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('담지 않은 원문을 닫을까요?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, '닫기'));
    await tester.pumpAndSettle();
    expect(find.text('직접 쓰기').hitTestable(), findsOneWidget);
    await tester.tap(closeIn(find.byType(SourceImportSheet)));
    await settleSourceSheets(tester);
    expect(reading, findsOneWidget);
    expect(store.writes, 0);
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
      final start = find.byKey(const ValueKey('source-save-and-write'));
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
