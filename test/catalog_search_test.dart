import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'source_intake_test.dart'
    show FakeIntake, open, openRegistration, openSourceSearch;
import 'widget_test.dart' show MemoryStore;

void main() {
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
