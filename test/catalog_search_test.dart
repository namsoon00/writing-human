import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'source_intake_test.dart'
    show
        FakeIntake,
        open,
        openRegistration,
        openSourceSearch,
        settleSourceSheets;
import 'widget_test.dart' show MemoryStore;

void main() {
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
