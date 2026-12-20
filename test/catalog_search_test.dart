import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:writing_human/source/representative_shelf.dart';
import 'package:writing_human/source/shelf_source_catalog.dart';

import 'source_intake_test.dart'
    show
        FakeIntake,
        open,
        openRegistration,
        openSourceSearch,
        settleSourceSheets;
import 'widget_test.dart' show MemoryStore;

void main() {
  testWidgets('Catalog matches Korean initials across work names and authors', (
    tester,
  ) async {
    final store = MemoryStore();
    await open(tester, store, FakeIntake());
    await openRegistration(tester);
    await openSourceSearch(tester);
    final field = find.byKey(const ValueKey('source-catalog-query'));
    final garden = find.byKey(const ValueKey('shorts-novel-secret-garden'));
    for (final query in ['ㅂㅁㅇㅎㅇ', 'ㅂㅁㅇ ㅎㅇ', '비ㅁㅇ ㅎㅇ', 'ᄇᄆᄋᄒᄋ']) {
      await tester.enterText(field, query);
      await tester.pumpAndSettle();
      expect(garden, findsOneWidget, reason: query);
    }
    await tester.enterText(field, 'ㅂㅁㅇㅎㅇ');
    await tester.pumpAndSettle();
    final suggestion = find.widgetWithText(TextButton, '비밀의 화원');
    expect(suggestion, findsOneWidget);
    await tester.tap(suggestion);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, '비밀의 화원');
    await tester.tap(find.widgetWithText(ChoiceChip, '시'));
    await tester.enterText(field, 'ㄱㅅㅇ ㅈㄷㄹㄲ');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('wikisource-work-1508')), findsOneWidget);
    expect(garden, findsNothing);
    expect(store.writes, 0);
  });

  const poems = {
    -1: ('돌담에 속삭이는 햇발', 1, 8),
    -2: ('유언', 1, 8),
    -3: ('인형의 가', 4, 31),
    -4: ('향수', 10, 26),
    3044: ('빼앗긴 들에도 봄은 오는가', 11, 29),
    1970: ('가는 길', 4, 13),
    1526: ('나룻배와 행인', 5, 11),
  };

  test(
    'Seven collected poems retain their complete lines and source',
    () async {
      for (final entry in poems.entries) {
        final id = entry.key;
        final (title, stanzas, lines) = entry.value;
        final work = representativeKoreanWorks.singleWhere(
          (w) => w.pageId == id,
        );
        final edition = shelfSourceEditions(koreanShelfSourceKey(id))!.initial;
        expect(edition.citation, startsWith('$title · ${work.author} · '));
        expect(edition.source, work.url);
        final chapter = (await edition.load()).single;
        expect(chapter.title, title);
        expect(chapter.paragraphs, hasLength(stanzas));
        expect(chapter.paragraphs.join('\n').split('\n'), hasLength(lines));
      }
    },
  );

  testWidgets('Modern poems are searchable and transcribe offline', (
    tester,
  ) async {
    final client = MockClient((request) async {
      fail('Offline poems should not request ${request.url}');
    });
    await http.runWithClient(() async {
      final store = MemoryStore();
      await open(tester, store, FakeIntake());
      await openRegistration(tester);
      await openSourceSearch(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, '시'));
      final field = find.byKey(const ValueKey('source-catalog-query'));
      for (final entry in poems.entries) {
        await tester.enterText(field, entry.value.$1);
        await tester.pumpAndSettle();
        expect(
          find.byKey(ValueKey('wikisource-work-${entry.key}')),
          findsOneWidget,
        );
      }
      await tester.enterText(field, '나혜석');
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('wikisource-work--3'));
      await tester.ensureVisible(row);
      await tester.tap(row);
      await settleSourceSheets(tester);

      expect(store.data.records, isEmpty);
      final transcribe = find.widgetWithText(FilledButton, '필사하기');
      await tester.tap(transcribe);
      await settleSourceSheets(tester);
      final original = store.data.activeRecord!.originals.single;
      expect(original.text, endsWith('사람은 너와 나'));
      expect(original.citation, contains('매일신보 1921년 4월 3일자'));
      expect(original.text.split('\n\n'), hasLength(4));
      expect(store.data.activePage!.guidedOriginalId, original.id);
    }, () => client);
  });

  testWidgets('Religious texts can be found by their passages and tradition', (
    tester,
  ) async {
    final store = MemoryStore();
    await open(tester, store, FakeIntake());
    await openRegistration(tester);
    await openSourceSearch(tester);
    final field = find.byKey(const ValueKey('source-catalog-query'));
    for (final (query, key) in [
      ('시편', 'world-bible'),
      ('잠언', 'world-bible'),
      ('불경', 'world-dhammapada'),
    ]) {
      await tester.enterText(field, query);
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey(key)), findsOneWidget);
    }
    await tester.tap(find.widgetWithText(ChoiceChip, '소설'));
    await tester.enterText(field, '허생');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('world-heosaeng')), findsOneWidget);
    expect(store.writes, 0);
  });

  testWidgets(
    'A Dhammapada verse starts a transcription with its edition citation',
    (tester) async {
      final store = MemoryStore();
      await open(tester, store, FakeIntake());
      await openRegistration(tester);
      await openSourceSearch(tester);
      await tester.enterText(
        find.byKey(const ValueKey('source-catalog-query')),
        '불교',
      );
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('world-dhammapada'));
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      final action = find.descendant(
        of: find.byKey(const ValueKey('catalog-passage-1')),
        matching: find.widgetWithText(TextButton, '필사하기'),
      );
      await Scrollable.ensureVisible(tester.element(action), alignment: 0.75);
      await tester.pumpAndSettle();
      await tester.tap(action);
      await settleSourceSheets(tester);
      final verse = store.data.activeRecord!.originals.single;
      expect(verse.citation, contains('법구경'));
      expect(verse.citation, contains('5게'));
      expect(verse.text, contains('원한'));
      expect(store.data.activePage!.guidedOriginalId, verse.id);
    },
  );

  testWidgets('Catalog completes one committed word within the active genre', (
    tester,
  ) async {
    final store = MemoryStore();
    await open(tester, store, FakeIntake());
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await openRegistration(tester);
    await openSourceSearch(tester);

    final field = find.byKey(const ValueKey('source-catalog-query'));
    final suggestion = find.widgetWithText(TextButton, '아씨들');
    final work = find.byKey(const ValueKey('shorts-novel-little-women'));
    final localSuggestion = find.widgetWithText(TextButton, '동백꽃');

    await tester.tap(find.widgetWithText(ChoiceChip, '소설'));
    await tester.enterText(field, '작은 아');
    await tester.pumpAndSettle();
    expect(suggestion, findsNothing);
    await tester.enterText(field, '동백');
    await tester.pumpAndSettle();
    expect(localSuggestion, findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '세계문학'));
    await tester.showKeyboard(field);
    const composing = TextEditingValue(
      text: '작은 아',
      selection: TextSelection.collapsed(offset: 4),
      composing: TextRange(start: 3, end: 4),
    );
    tester.testTextInput.updateEditingValue(composing);
    await tester.pumpAndSettle();
    expect(suggestion, findsNothing);

    tester.testTextInput.updateEditingValue(
      composing.copyWith(composing: TextRange.empty),
    );
    await tester.pumpAndSettle();
    expect(suggestion.hitTestable(), findsOneWidget);
    expect(find.widgetWithText(TextButton, '작은 아씨들'), findsNothing);
    final selection = await tester.startGesture(
      tester.getCenter(suggestion),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    expect(suggestion.hitTestable(), findsOneWidget);
    await selection.up();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, '작은 아씨들');
    expect(suggestion, findsNothing);
    expect(work.hitTestable(), findsOneWidget);

    await tester.tap(work);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('작품 목록'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, '작은 아씨들');
    expect(work.hitTestable(), findsOneWidget);
    expect(store.writes, 0);

    await tester.enterText(field, '루이');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextButton, '루이자'), findsOneWidget);
    expect(work.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
