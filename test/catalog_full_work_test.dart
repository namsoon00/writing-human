import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/source/catalog_full_work.dart';
import 'package:writing_human/source/representative_shelf.dart';
import 'package:writing_human/ui/catalog_full_work_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Reviewed shelf editions load in full reading order', () async {
    final counts = {
      'translated-novel-23000': 13,
      'shorts-novel-wizard-of-oz': 25,
      'translated-novel-23022': 12,
      'shorts-novel-christmas-carol': 5,
      'shorts-novel-little-women': 48,
      'shorts-novel-pride-and-prejudice': 61,
      'world-treasure-island': 37,
      'world-jane-eyre': 41,
      'world-last-leaf': 1,
    };
    for (final entry in counts.entries) {
      expect(
        representativeWorldWorks.any((work) => work.key == entry.key),
        true,
      );
      final work = CatalogFullWork.world(entry.key)!;
      final text = await work.load();
      expect(text, hasLength(entry.value));
      expect(text.every((chapter) => chapter.title.isNotEmpty), true);
      expect(text.every((chapter) => chapter.paragraphs.isNotEmpty), true);
      if (entry.key != 'world-last-leaf') {
        expect(work.license, isNotNull);
        expect(work.citation, contains('Dao Consulting'));
      }
    }
    final story = await CatalogFullWork.world('world-last-leaf')!.load();
    expect(story.single.paragraphs, hasLength(55));
    expect(CatalogFullWork.world('world-the-little-prince'), isNull);
  });

  testWidgets('The whole work reader switches chapters and shows its license', (
    tester,
  ) async {
    final work = CatalogFullWork(
      'Dao Consulting (lib.txid.uk) 한국어판',
      Uri.parse('https://lib.txid.uk/book/23000'),
      () async => const [
        FullWorkChapter('1장', ['첫 장의 본문']),
        FullWorkChapter('2장', ['둘째 장의 본문']),
      ],
      license: Uri.parse('https://creativecommons.org/licenses/by/4.0/'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogFullWorkPage(title: '작품 제목', author: '작가', work: work),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('첫 장의 본문'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('full-work-chapters')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2장').last);
    await tester.pumpAndSettle();
    expect(find.text('둘째 장의 본문'), findsOneWidget);
    expect(find.text('첫 장의 본문'), findsNothing);
    await tester.tap(find.text('판본과 출처'));
    await tester.pumpAndSettle();
    expect(find.text('라이선스 보기'), findsOneWidget);
  });
}
