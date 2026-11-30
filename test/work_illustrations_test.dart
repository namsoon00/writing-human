import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_home.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/source/novel_passages.dart';
import 'package:writing_human/source/shorts_excerpts.dart';
import 'package:writing_human/source/wikisource_preview.dart';
import 'package:writing_human/source/work_illustrations.dart';
import 'package:writing_human/ui/original_photo.dart';
import 'package:writing_human/ui/source_reading.dart';
import 'package:writing_human/ui/work_illustration.dart';

import 'source_intake_test.dart'
    show FakeIntake, open, openRegistration, openSourceSearch;
import 'widget_test.dart' show MemoryStore;

void main() {
  test('Verified catalog art is unique and bundled', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final illustrations = [
      ...WikisourceWork.reviewed.values.map(reviewedWorkIllustration).nonNulls,
      for (final work in translatedNovels)
        ?passageIllustration(
          work.passages.first.text,
          '${work.citation} · ${work.passages.first.label}',
        ),
      for (final excerpt in shortsExcerpts) excerpt.illustration,
    ];
    expect(illustrations.length, greaterThan(8));
    expect(illustrations.toSet(), hasLength(illustrations.length));
    for (final asset in illustrations) {
      expect((await rootBundle.load(asset)).lengthInBytes, greaterThan(0));
    }
    expect(reviewedWorkIllustration(WikisourceWork.reviewed[3715]!), isNull);
  });

  test('Editorial sentences have their own bundled illustration', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final illustrations = {
      for (final text in CafeEditorial.dailyLines)
        passageIllustration(text, '쓰는 인간 · 오늘의 문장'),
      for (final sentence in CafeEditorial.sentences)
        passageIllustration(sentence.text, sentence.citation),
    };
    expect(illustrations, hasLength(30));
    for (final illustration in illustrations) {
      expect(illustration, isNotNull);
      expect(
        (await rootBundle.load(illustration!)).lengthInBytes,
        greaterThan(0),
      );
    }
    final first = CafeEditorial.dailyLines.first;
    expect(
      passageIllustration(
        first.replaceFirst('쓰는 동안', '쓰는 동안\n'),
        '쓰는 인간 · 오늘의 문장',
      ),
      passageIllustration(first, '쓰는 인간 · 오늘의 문장'),
    );
    expect(passageIllustration(first, '쓰는 인간 · 지친 날'), isNull);
    expect(passageIllustration('빛이 전혀 들지 않는다.', '쓰는 인간 · 오늘의 문장'), isNull);
  });

  test('All short translated excerpts have distinct illustrations', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final illustrations = {
      for (final novel in translatedNovels)
        for (final passage in shortNovelPassages(novel.passages))
          passageIllustration(
            passage.text,
            '${novel.citation} · ${passage.label}',
          ),
    };
    expect(illustrations, hasLength(20));
    for (final illustration in illustrations) {
      expect(illustration, isNotNull);
      expect(
        (await rootBundle.load(illustration!)).lengthInBytes,
        greaterThan(0),
      );
    }
    final novel = translatedNovels.first;
    final first = novel.passages.first;
    final citation = '${novel.citation} · ${first.label}';
    expect(
      passageIllustration(first.text, citation),
      endsWith('passage-white-rabbit.webp'),
    );
    expect(
      passageIllustration(shortNovelPassages([first]).single.text, citation),
      endsWith('catalog-novel-23000-0.webp'),
    );
  });

  test('Saved sources keep the art for their specific passage', () {
    final prelude = WikisourceWork.reviewed[1515]!;
    final stars = WikisourceWork.reviewed[1866]!;
    expect(
      originalIllustration(
        RegisteredOriginal(
          'prelude',
          '하늘을 우러러 한 점 부끄럼이 없기를. 별을 노래하는 마음으로.',
          citation: prelude.citation,
        ),
      ),
      reviewedWorkIllustration(prelude),
    );
    final original = RegisteredOriginal(
      'stars',
      '가을의 하늘에서 별을 헤고 어머니의 이름을 부른다.',
      citation: stars.citation,
    );
    expect(originalIllustration(original), reviewedWorkIllustration(stars));
    expect(
      originalIllustration(original),
      isNot(reviewedWorkIllustration(prelude)),
    );
    expect(
      originalIllustration(
        original.edited('저녁에 저무는 햇살을 보았다.', original.citation),
      ),
      isNull,
    );

    final moon = WikisourceWork.reviewed[2584]!.citation;
    expect(passageIllustration('한낮의 여름장이 쓸쓸했다.', moon), isNull);
    expect(
      passageIllustration(
        '달빛 아래 메밀 밭에 꽃이 소금을 뿌린 듯 하얗게 피었다.',
        '$moon · 달빛 아래 메밀밭',
      ),
      endsWith('passage-buckwheat-moon.webp'),
    );
    final alice = translatedNovels.first.citation;
    expect(
      passageIllustration('토끼가 조끼에서 시계를 꺼냈다.', '$alice · 흰 토끼를 따라'),
      endsWith('passage-white-rabbit.webp'),
    );
    expect(passageIllustration('토끼가 다과회에 있었다.', '$alice · 모자장수의 다과회'), isNull);
    expect(passageIllustration('저녁에는 노을과 달빛을 보았어요.', ''), isNull);
    expect(
      passageIllustration(unwrittenLines, '쓰는 인간 · 오늘의 문장'),
      endsWith('passage-unwritten-lines.webp'),
    );
  });

  testWidgets('A verified illustration and archived photo share one preview', (
    tester,
  ) async {
    final source = RegisteredOriginal(
      'grapes',
      '청포도가 익는 칠월. 흰 모시 수건을 마련해 둔다.',
      citation: WikisourceWork.reviewed[1517]!.citation,
      photoId: 'archived-page',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SourceReading(
            originals: [source],
            initialOriginalId: source.id,
            transcribeLabel: '필사하기',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final picture = tester.widget<WorkIllustration>(
      find.byType(WorkIllustration),
    );
    expect(picture.asset, endsWith('passage-green-grapes.webp'));
    expect(find.text('원본 사진 보기'), findsOneWidget);
    expect(find.byType(OriginalPhoto), findsNothing);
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
    expect(find.text('소설과 긴 수필은 짧은 구절로 보여요.'), findsOneWidget);
    final query = find.byKey(const ValueKey('source-catalog-query'));
    await tester.tap(find.byKey(const ValueKey('source-catalog-short')));
    await tester.pumpAndSettle();
    for (final (title, key, file) in [
      ('별 헤는 밤', 'wikisource-work-1866', 'passage-counting-stars.webp'),
      ('봄봄', 'wikisource-work-2036', 'source-spring-farm.webp'),
      ('자화상', 'wikisource-work-1861', 'catalog-work-387749.webp'),
      (
        '비밀의 화원',
        'shorts-novel-secret-garden',
        'shorts-scene-secret-garden.webp',
      ),
    ]) {
      await tester.enterText(query, title);
      await tester.pumpAndSettle();
      final tile = find.byKey(ValueKey(key));
      expect(tile, findsOneWidget, reason: title);
      expect(
        find.descendant(of: tile, matching: find.byType(WorkIllustration)),
        findsOneWidget,
        reason: title,
      );
      expect(artwork(tile), endsWith(file));
    }

    await tester.enterText(query, '이상한 나라의 앨리스');
    await tester.pumpAndSettle();
    final alice = find.byKey(const ValueKey('translated-novel-23000'));
    expect(alice, findsOneWidget);
    expect(artwork(alice), endsWith('catalog-novel-23000-0.webp'));

    await tester.enterText(query, '셜록 홈즈');
    await tester.pumpAndSettle();
    final sherlock = find.byKey(const ValueKey('translated-novel-23022'));
    expect(sherlock, findsOneWidget);
    expect(artwork(sherlock), endsWith('catalog-novel-23022-0.webp'));
    expect(store.writes, 0);
  });
}
