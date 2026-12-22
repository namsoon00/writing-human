import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_home.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/source/novel_passages.dart';
import 'package:writing_human/source/original_scene.dart';
import 'package:writing_human/source/representative_shelf.dart';
import 'package:writing_human/source/restored_catalog.dart';
import 'package:writing_human/source/shelf_source_catalog.dart';
import 'package:writing_human/source/wikisource_preview.dart';
import 'package:writing_human/source/work_illustrations.dart';
import 'package:writing_human/ui/original_photo.dart';
import 'package:writing_human/ui/source_reading.dart';
import 'package:writing_human/ui/work_illustration.dart';
import 'package:writing_human/ui/source_intake_home.dart';
import 'package:writing_human/ui/catalog_work_row.dart';

import 'source_intake_test.dart'
    show FakeIntake, open, openRegistration, openSourceSearch;
import 'widget_test.dart' show MemoryStore;

void main() {
  test('Representative works have distinct bundled illustrations', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(
      representativeKoreanWorks.where((work) => !work.prose),
      hasLength(19),
    );
    expect(
      representativeKoreanWorks.where((work) => work.prose),
      hasLength(10),
    );
    expect(
      representativeWorldWorks.map((work) => work.title).toSet(),
      hasLength(39),
    );
    final illustrations = [
      for (final work in koreanCatalogWorks) reviewedWorkIllustration(work),
      for (final work in representativeWorldWorks)
        passageIllustration(work.passage.text, work.passageCitation),
    ];
    expect(illustrations.toSet(), hasLength(135));
    for (final asset in illustrations) {
      expect(asset, isNotNull);
      expect((await rootBundle.load(asset!)).lengthInBytes, greaterThan(0));
    }
  });

  test(
    'Previously text-only poems show their art in shelves and reading',
    () async {
      for (final id in [-1, -2, -3, -4, 1970]) {
        final work = WikisourceWork.reviewed[id]!;
        final art = reviewedWorkIllustration(work)!;
        final key = koreanShelfSourceKey(id);
        expect(sourceBookArtwork(key, cover: true), art);
        final chapter = (await shelfSourceEditions(key)!.initial.load()).single;
        expect(chapter.illustrations, {chapter.paragraphs.length - 1: art});
        final body = chapter.paragraphs.join('\n\n');
        expect(passageIllustration(body, work.citation), art);
        expect(passageIllustration('$body 다른 글', work.citation), isNull);
      }
    },
  );

  test(
    'Every available world edition includes a bundled illustration',
    () async {
      for (final work in representativeWorldWorks) {
        final editions = shelfSourceEditions(work.key);
        if (editions == null) {
          expect(work.readingNote, isTrue, reason: work.title);
          continue;
        }
        for (final edition in [editions.initial, ?editions.alternate]) {
          final chapters = await edition.load();
          final artwork = chapters
              .expand((chapter) => chapter.illustrations.values)
              .toSet();
          expect(
            artwork,
            isNotEmpty,
            reason: '${work.title} ${edition.editionLabel}',
          );
          for (final asset in artwork) {
            expect(
              (await rootBundle.load(asset)).lengthInBytes,
              greaterThan(0),
              reason: asset,
            );
          }
        }
      }
    },
  );

  test('New world editions restore their scene and art with exact credits', () {
    final editions = representativeWorldWorks
        .where((work) => work.illustration != null)
        .toList();
    expect(editions, hasLength(32));
    expect(
      editions.where((work) => work.readingNote).map((work) => work.title),
      ['어린 왕자', '데미안'],
    );

    for (final work in editions) {
      final saved = RegisteredOriginal(
        work.key,
        work.passage.text,
        citation: work.passageCitation,
      );
      expect(originalIllustration(saved), work.illustration);
      final scene = OriginalScene.forOriginal(saved);
      expect(scene?.heading, work.title);
      final current = curatedWorldShelfPassages(work)
          .where(
            (entry) =>
                entry.label == work.passage.label &&
                entry.text == work.passage.text,
          )
          .firstOrNull;
      expect(scene?.description, current?.scene ?? work.passage.scene);
      expect(scene?.illustration, work.illustration);
      expect(passageIllustration('다른 본문', work.passageCitation), isNull);
      expect(passageIllustration(work.passage.text, work.title), isNull);
    }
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

  test('Previously saved translations retain their scene after an edit', () {
    const text =
        '신들이 그대 마음이 바라는 것을 주기를, 남편과 집과 서로 마음을 같이하는 행복을 주기를 바랍니다. '
        '남자와 여자가 한마음으로 집을 꾸리는 일보다 더 좋고 든든한 것은 없으니까요.';
    final work = representativeWorldWorks.singleWhere(
      (work) => work.key == 'world-odyssey',
    );
    final passage = worldShelfPassages(
      work,
    ).singleWhere((passage) => passage.label == '한마음으로 집을 꾸릴 때');
    final oldCitation = shelfPassageCitation(
      work.citation,
      passage,
    ).replaceFirst('180–185행', '180–184행');
    expect(passage.text, isNot(text));
    expect(worldPassageScene(text, oldCitation)?.scene, passage.scene);
    expect(worldPassageScene('$text 다른 문장', oldCitation), isNull);
  });

  test(
    'World works keep their featured scene and use the selected edition',
    () {
      final excerpts = representativeWorldWorks.where(
        (work) => !work.readingNote,
      );
      final newWorks = {
        '동방박사의 선물': 4,
        '키다리 아저씨': 5,
        '알프스 소녀 하이디': 4,
        '눈의 여왕': 5,
        '은하철도의 밤': 5,
        '고향': 4,
        '피노키오의 모험': 4,
        '마지막 수업': 4,
        '돈키호테': 8,
        '장자': 8,
        '맹자': 8,
        '오디세이아': 8,
        '난중일기': 8,
      };
      const reviewedWorkCounts = {
        'translated-novel-23022': 37,
        'world-i-am-a-cat': 24,
        'shorts-novel-little-women': 33,
      };
      for (final work in excerpts) {
        final passages = worldShelfPassages(work);
        final originalCount =
            reviewedWorkCounts[work.key] ?? newWorks[work.title];
        final restored = restoredBooks[work.key];
        final count = restored == null
            ? originalCount
            : (originalCount ?? 0) + restored.passages.length;
        expect(
          passages,
          hasLength(count ?? inInclusiveRange(4, 6)),
          reason: work.title,
        );
        expect(passages.first, same(work.passage));
        expect(
          passages.map((p) => p.label).toSet(),
          hasLength(passages.length),
        );
        expect(passages.map((p) => p.text).toSet(), hasLength(passages.length));
      }
      for (final MapEntry(key: title, value: count) in newWorks.entries) {
        final work = excerpts.singleWhere((work) => work.title == title);
        final passages = worldShelfPassages(work).take(count);
        expect(passages, hasLength(count), reason: title);
        for (final passage in passages) {
          final credit = shelfPassageCitation(work.citation, passage);
          expect(
            credit,
            startsWith('$title · ${work.author} · 직접 번역 · https://'),
          );
          final saved = RegisteredOriginal(
            work.key,
            passage.text,
            citation: credit,
          );
          expect(OriginalScene.forOriginal(saved)?.heading, title);
          final current = curatedWorldShelfPassages(work)
              .where(
                (entry) =>
                    entry.label == passage.label && entry.text == passage.text,
              )
              .firstOrNull;
          expect(
            OriginalScene.forOriginal(saved)?.description,
            current?.scene ?? passage.scene,
          );
        }
      }
      final women = excerpts.singleWhere((work) => work.title == '작은 아씨들');
      final passage = worldShelfPassages(women)[1];
      final credit = shelfPassageCitation(women.citation, passage);
      expect(credit, contains('/chapter-1 · 선물이 없는 크리스마스'));
      expect(worldPassageScene(passage.text, credit)?.scene, passage.scene);
      expect(worldPassageScene(passage.text, women.passageCitation), isNull);
      for (final note in representativeWorldWorks.where(
        (work) => work.readingNote,
      )) {
        expect(worldShelfPassages(note), hasLength(1));
      }
    },
  );

  test('The selected scenes use only the named passage and its context', () {
    final scene = representativeKoreanPassage(1923, [
      '앞서 읽던 문단.',
      '느 집엔 이거 없지?',
      '난 감자 안 먹는다.',
      '나는 고개도 돌리지 않고 물러섰다.',
      '다른 장면.',
    ]);
    expect(scene?.label, '점순이가 내민 감자');
    expect(scene?.text, '느 집엔 이거 없지?\n\n난 감자 안 먹는다.\n\n나는 고개도 돌리지 않고 물러섰다.');
    expect(representativeKoreanPassage(1923, ['느 집엔 이거 없지?']), isNull);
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

  testWidgets('An archived photo takes priority over catalog illustrations', (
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
    expect(find.byType(WorkIllustration), findsNothing);
    expect(find.text('원본 사진 보기'), findsOneWidget);
    expect(find.byType(OriginalPhoto), findsOneWidget);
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
    expect(find.byType(SourceIntakeHome), findsOneWidget);
    expect(find.text('사진 찍기').hitTestable(), findsOneWidget);
    await openSourceSearch(tester);
    final recommendations = find.byWidgetPredicate(
      (widget) =>
          widget is CatalogWorkRow &&
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('intake-work-'),
    );
    expect(recommendations, findsNWidgets(3));
    expect(
      List.generate(3, (i) => artwork(recommendations.at(i))).toSet(),
      hasLength(3),
    );
    final query = find.byKey(const ValueKey('source-catalog-query'));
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

    await tester.tap(find.byKey(const ValueKey('shorts-novel-secret-garden')));
    await tester.pumpAndSettle();
    final entireWork = find.text('작품 전체 보기');
    expect(entireWork.hitTestable(), findsOneWidget);
    final reader = find.byKey(const ValueKey('full-work-page'));
    await tester.runAsync(() async {
      await tester.tap(entireWork);
      await tester.pump();
      for (var frame = 0; frame < 100 && reader.evaluate().isEmpty; frame++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 30));
      }
    });
    await tester.pumpAndSettle();
    await tester.tap(reader);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('읽기 도구').hitTestable());
    await tester.pumpAndSettle();
    final edition = find.byKey(const ValueKey('full-work-edition'));
    expect(
      find.descendant(of: edition, matching: find.text('한국어 번역')),
      findsOneWidget,
    );
    await tester.runAsync(() async {
      await tester.tap(edition);
      final englishText = find.textContaining('When Mary Lennox');
      for (
        var frame = 0;
        frame < 150 && englishText.evaluate().isEmpty;
        frame++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 30));
      }
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('When Mary Lennox'), findsOneWidget);
    await tester.tap(reader);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('읽던 대목으로 돌아가기').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('작품 목록'));
    await tester.pumpAndSettle();

    await tester.enterText(query, '이상한 나라의 앨리스');
    await tester.pumpAndSettle();
    final alice = find.byKey(const ValueKey('translated-novel-23000'));
    expect(alice, findsOneWidget);
    expect(artwork(alice), endsWith('catalog-novel-23000-2.webp'));

    await tester.enterText(query, '셜록 홈즈');
    await tester.pumpAndSettle();
    final sherlock = find.byKey(const ValueKey('translated-novel-23022'));
    expect(sherlock, findsOneWidget);
    expect(artwork(sherlock), endsWith('catalog-novel-23022-3.webp'));
    await tester.tap(find.widgetWithText(ChoiceChip, '세계문학'));
    await tester.pumpAndSettle();
    await tester.enterText(query, '오즈의 마법사');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('shorts-novel-wizard-of-oz')),
      findsOneWidget,
    );
    await tester.enterText(query, '미야자와 겐지');
    await tester.pumpAndSettle();
    final galaxy = find.byKey(
      const ValueKey('world-night-on-the-galactic-railroad'),
    );
    expect(galaxy, findsOneWidget);
    expect(
      artwork(galaxy),
      endsWith('world-shelf-night-on-the-galactic-railroad.webp'),
    );
    await tester.enterText(query, '생텍쥐페리');
    await tester.pumpAndSettle();
    final prince = find.byKey(const ValueKey('world-the-little-prince'));
    expect(prince, findsOneWidget);
    expect(artwork(prince), endsWith('world-shelf-the-little-prince.webp'));
    expect(find.textContaining('프랑스어 판본'), findsOneWidget);
    await tester.tap(prince);
    await tester.pumpAndSettle();
    expect(find.text('프랑스어 원문 미리 읽기'), findsOneWidget);
    expect(find.text('프랑스어 원고와 삽화'), findsOneWidget);
    expect(find.text('기다리며 가까워지는 일'), findsNothing);
    expect(find.text('필사하기'), findsNothing);
    await tester.tap(find.byTooltip('작품 목록'));
    await tester.pumpAndSettle();
    expect(prince, findsOneWidget);
    expect(tester.widget<TextField>(query).controller?.text, '생텍쥐페리');
    expect(store.writes, 0);
  });
}
