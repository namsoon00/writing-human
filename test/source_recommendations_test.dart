import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/source/daily_transcription.dart';
import 'package:writing_human/source/representative_shelf.dart';
import 'package:writing_human/source/source_recommendations.dart';
import 'package:writing_human/ui/source_import_sheet.dart';

import 'source_intake_test.dart' show FakeIntake;

void main() {
  test('Daily passage previews have a scene or artwork of the same work', () {
    final day = DateTime(2026, 12, 23);
    final seen = <String>{};
    final missing = <String>[];
    for (var choice = 0; ; choice++) {
      final original = DailyTranscription.forDay(
        const Library(),
        day,
        choice,
      ).original;
      if (!seen.add('${original.text}\n${original.citation}')) break;
      if (previewPassageArtwork(original) == null) {
        missing.add(original.citation);
      }
    }
    expect(seen.length, greaterThan(20));
    expect(missing, isEmpty);
  });
  test(
    'Intake recommendations offer three illustrated bundled passages and rotate',
    () {
      final date = DateTime(2026, 12, 21);
      final passages = recommendedIntakePassages(const Library(), today: date);
      expect(passages, hasLength(3));
      expect(
        passages.every((passage) => previewPassageArtwork(passage) != null),
        isTrue,
      );
      expect(
        recommendedIntakePassages(
          const Library(),
          today: date.add(const Duration(days: 6)),
        ).map((p) => p.id),
        passages.map((p) => p.id),
      );
      expect(
        recommendedIntakePassages(
          const Library(),
          today: date.add(const Duration(days: 7)),
        ).map((p) => p.id),
        isNot(passages.map((p) => p.id)),
      );
      final written = passages.first;
      final library = Library(
        records: [
          WritingRecord(id: 'r', title: '필사', originals: [written]),
        ],
        pages: [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            guidedOriginalId: written.id,
            text: '쓴 글',
          ),
        ],
      );
      expect(
        recommendedIntakePassages(library, today: date).map((p) => p.text),
        isNot(contains(written.text)),
      );
    },
  );
  final monday = DateTime(2026, 11, 30);
  List<String> titles(Library library, DateTime day) =>
      recommendedOriginalWorks(
        library,
        today: day,
      ).map((work) => work.title).toList();

  test(
    'Three works refresh on Monday and include each section of the shelf',
    () {
      final first = titles(const Library(), monday);
      expect(first, ['서시', '동백꽃', '이상한 나라의 앨리스']);
      expect(titles(const Library(), DateTime(2026, 12, 6, 23, 59)), first);
      final next = titles(const Library(), DateTime(2026, 12, 7));
      expect(next, hasLength(3));
      expect(next.toSet().intersection(first.toSet()), isEmpty);
    },
  );

  test(
    'Recommendations keep all three genres and include a seasonal title',
    () {
      for (var week = 0; week < 26; week++) {
        final date = monday.add(Duration(days: week * 7));
        final works = recommendedOriginalWorks(const Library(), today: date);
        expect(works, hasLength(3));
        expect(
          works.where((work) => work.korean?.prose == false),
          hasLength(1),
        );
        expect(works.where((work) => work.korean?.prose == true), hasLength(1));
        expect(works.where((work) => work.world != null), hasLength(1));
        expect(
          titles(const Library(), date.add(const Duration(days: 6))),
          titles(const Library(), date),
        );
      }
      expect(
        recommendedOriginalWorks(
          const Library(),
          today: DateTime(2026, 12, 14),
        ).map((work) => work.shelfKey),
        contains('shorts-novel-christmas-carol'),
      );
    },
  );

  test(
    'Started transcriptions are excluded, including older guided copies',
    () {
      const poem = RegisteredOriginal(
        'poem',
        '죽는 날까지 하늘을 우러러',
        citation: '서시 · 윤동주',
      );
      const novel = RegisteredOriginal(
        'novel',
        '오늘도 또 우리 수탉이',
        citation: '동백꽃 · 김유정',
      );
      const world = RegisteredOriginal(
        'world',
        '토끼가 지나갔다.',
        citation: '이상한 나라의 앨리스 · 루이스 캐럴',
      );
      const library = Library(
        books: [
          Book(id: 'book', title: '필사 노트', originals: [poem, world]),
        ],
        records: [WritingRecord(id: 'r', bookId: 'book', title: '필사')],
        pages: [
          WritingPage(
            id: 'old',
            recordId: 'r',
            number: 1,
            text: '죽는 날',
            guidedOriginalId: 'poem',
          ),
          WritingPage(
            id: 'read',
            recordId: 'r',
            number: 2,
            text: '내 글',
            passages: [
              PagePassage(
                id: 'reference',
                start: 0,
                attached: true,
                referenceOnly: true,
                original: novel,
              ),
            ],
          ),
          WritingPage(
            id: 'unused',
            recordId: 'r',
            number: 3,
            text: '별도로 쓴 글',
            passages: [
              PagePassage(
                id: 'unused-passage',
                start: 7,
                attached: true,
                original: world,
              ),
            ],
          ),
          WritingPage(
            id: 'empty',
            recordId: 'r',
            number: 4,
            passages: [
              PagePassage(
                id: 'empty-passage',
                start: 0,
                attached: true,
                original: world,
              ),
            ],
          ),
        ],
      );
      final remaining = titles(library, monday);
      expect(remaining, isNot(contains('서시')));
      expect(remaining, containsAll(['동백꽃', '이상한 나라의 앨리스']));
      const partial = WritingPage(
        id: 'partial',
        recordId: 'r',
        number: 5,
        text: '토끼',
        passages: [
          PagePassage(
            id: 'world-passage',
            start: 0,
            attached: true,
            original: world,
          ),
        ],
      );
      final afterWriting = library.copy(pages: [...library.pages, partial]);
      expect(titles(afterWriting, monday), isNot(contains('이상한 나라의 앨리스')));
    },
  );

  testWidgets('A recommended world work opens directly and returns to intake', (
    tester,
  ) async {
    final world = representativeWorldWorks.first;
    final intake = FakeIntake();
    addTearDown(intake.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SourceImportSheet(
            intake: intake,
            initialText: '',
            style: const WritingStyle(),
            registration: true,
            recommendations: [SourceRecommendation.world(world)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('추천 작품'), findsNothing);
    await tester.tap(find.text('작품 둘러보기'));
    await tester.pumpAndSettle();
    final entry = find.byKey(ValueKey('intake-work-${world.key}'));
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.text('체셔 고양이에게 길을 묻다'), findsOneWidget);
    expect(find.text('필사할 대목'), findsOneWidget);
    expect(find.byKey(const ValueKey('source-catalog-query')), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(entry.hitTestable(), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('작품 둘러보기'), findsOneWidget);
  });
}
