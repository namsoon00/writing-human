import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/source/novel_passages.dart';
import 'package:writing_human/source/shorts_excerpts.dart';
import 'package:writing_human/source/wikisource_preview.dart';
import 'package:writing_human/source/work_illustrations.dart';
import 'package:writing_human/ui/work_illustration.dart';

import 'source_intake_test.dart'
    show FakeIntake, open, openRegistration, openSourceSearch;
import 'widget_test.dart' show MemoryStore;

void main() {
  test('Each catalog entry resolves to a bundled illustration', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final illustrations = {
      ...WikisourceWork.reviewed.values.map(reviewedWorkIllustration),
      ...translatedNovels.map(translatedWorkIllustration),
      for (final excerpt in shortsExcerpts) excerpt.illustration,
    };
    expect(illustrations.length, greaterThan(3));
    for (final asset in illustrations) {
      expect((await rootBundle.load(asset)).lengthInBytes, greaterThan(0));
    }
  });

  testWidgets('Intake and filtered catalog cards show their illustrations', (
    tester,
  ) async {
    final store = MemoryStore();
    await open(tester, store, FakeIntake());
    tester.view.physicalSize = const Size(390, 680);
    await openRegistration(tester);

    String artwork(Finder tile) => tester
        .widget<WorkIllustration>(
          find.descendant(of: tile, matching: find.byType(WorkIllustration)),
        )
        .asset;
    expect(
      sourceIntakeWorkIds
          .map((id) => artwork(find.byKey(ValueKey('intake-work-$id'))))
          .toSet(),
      hasLength(3),
    );
    expect(find.text('사진 찍기').hitTestable(), findsOneWidget);

    await openSourceSearch(tester);
    final query = find.byKey(const ValueKey('source-catalog-query'));
    await tester.tap(find.byKey(const ValueKey('source-catalog-short')));
    await tester.pumpAndSettle();
    for (final (title, key, file) in [
      ('별 헤는 밤', 'wikisource-work-1866', 'source-starry-night.webp'),
      ('봄봄', 'wikisource-work-2036', 'source-spring-farm.webp'),
      (
        '비밀의 화원',
        'shorts-novel-secret-garden',
        'shorts-scene-secret-garden.webp',
      ),
      ('셜록 홈즈', 'translated-novel-23022', 'cafe-art-book.webp'),
    ]) {
      await tester.enterText(query, title);
      await tester.pumpAndSettle();
      expect(artwork(find.byKey(ValueKey(key))), endsWith(file));
    }
    expect(store.writes, 0);
  });
}
