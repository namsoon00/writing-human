import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/source/shorts_excerpts.dart';

import 'source_intake_test.dart'
    show
        FakeIntake,
        open,
        openRegistration,
        openSourceSearch,
        settleSourceSheets;
import 'widget_test.dart' show MemoryStore;

void main() {
  test('The Shorts line breaks preserve the original transcription text', () {
    for (final excerpt in shortsExcerpts) {
      expect(excerpt.readingLines?.join(' '), excerpt.text);
    }
  });

  testWidgets('The catalogue reads like the short and saves the source text', (
    tester,
  ) async {
    final store = MemoryStore();
    await open(tester, store, FakeIntake());
    await openRegistration(tester);
    await openSourceSearch(tester);
    await tester.enterText(
      find.byKey(const ValueKey('source-catalog-query')),
      '작은 아씨들',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shorts-novel-little-women')));
    await tester.pumpAndSettle();

    final excerpt = shortsExcerpts.firstWhere(
      (work) => work.id == 'little-women',
    );
    final title = find.text(excerpt.title);
    final quote = find.byKey(const ValueKey('catalog-reading-quote'));
    final artwork = find.byKey(const ValueKey('catalog-reading-artwork'));
    expect(title, findsOneWidget);
    final originalLines = excerpt.readingLines!.join('\n');
    final renderedQuote = tester.widget<Text>(quote);
    expect(renderedQuote.semanticsLabel, excerpt.text);
    expect(renderedQuote.data!.length, originalLines.length);
    for (var i = 0; i < originalLines.length; i++) {
      expect(
        renderedQuote.data![i],
        originalLines[i] == ' ' ? anyOf(' ', '\n') : originalLines[i],
      );
    }
    expect(
      tester.getTopLeft(title).dx,
      closeTo(tester.getTopLeft(quote).dx, 1),
    );
    expect(
      tester.getTopLeft(quote).dy,
      greaterThan(tester.getBottomLeft(title).dy),
    );
    expect(
      tester.getTopLeft(artwork).dy,
      greaterThan(tester.getBottomLeft(quote).dy),
    );
    expect(
      tester.getTopLeft(artwork).dx,
      greaterThan(tester.getTopLeft(quote).dx),
    );
    expect(store.writes, 0);

    final attribution = find.text('판본과 출처');
    await tester.ensureVisible(attribution);
    await tester.pumpAndSettle();
    expect(attribution.hitTestable(), findsOneWidget);
    await tester.tap(attribution);
    await tester.pumpAndSettle();
    final source = find.byType(SelectableText);
    await tester.ensureVisible(source);
    expect(
      tester.widget<SelectableText>(source).data,
      contains(excerpt.sourceUrl),
    );
    expect(store.writes, 0);

    tester.view.physicalSize = const Size(320, 580);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    final write = find.widgetWithText(TextButton, '필사하기');
    expect(write.hitTestable(), findsOneWidget);
    await tester.tap(write);
    await settleSourceSheets(tester);
    final saved = store.data.activeRecord!.originals.single;
    expect(saved.text, excerpt.text);
    expect(saved.citation, contains(excerpt.sourceUrl));
    expect(store.data.activePage!.text, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
