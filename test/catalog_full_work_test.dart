import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/source/cafe_recommended_books.dart';
import 'package:writing_human/source/catalog_bookmark.dart';
import 'package:writing_human/source/catalog_full_work.dart';
import 'package:writing_human/source/catalog_passage_position.dart';
import 'package:writing_human/source/representative_shelf.dart';
import 'package:writing_human/source/restored_catalog.dart';
import 'package:writing_human/source/work_illustrations.dart';
import 'package:writing_human/ui/catalog_full_work_page.dart';
import 'package:writing_human/ui/catalog_reading_layout.dart';
import 'package:writing_human/ui/paper_passage_underline.dart';
import 'package:writing_human/ui/work_illustration.dart';

final _workPage = find.byKey(const ValueKey('full-work-page'));

Future<void> _toggleTools(WidgetTester tester) async {
  await tester.tap(_workPage);
  await tester.pumpAndSettle();
}

Future<void> _revealTools(WidgetTester tester) async {
  if (find.byTooltip('읽기 도구').hitTestable().evaluate().isEmpty) {
    await _toggleTools(tester);
  }
}

Future<void> _openTools(WidgetTester tester) async {
  await _revealTools(tester);
  await tester.tap(find.byTooltip('읽기 도구').hitTestable());
  await tester.pumpAndSettle();
}

Future<void> _openContents(WidgetTester tester) async {
  await tester.tap(find.byTooltip('목차').hitTestable());
  await tester.pumpAndSettle();
}

Future<void> _closePanel(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
  await tester.pumpAndSettle();
}

class _Bookmarks extends CatalogBookmarkStore {
  final data = <Uri, CatalogBookmark>{};

  @override
  Future<CatalogBookmark?> load(Uri edition) async => data[edition];

  @override
  Future<void> save(Uri edition, CatalogBookmark bookmark) async {
    data[edition] = bookmark;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('A one-page poem and its artwork stay vertically centered', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final work = CatalogFullWork(
      '시',
      Uri.https('example.org', '/poem'),
      () async => const [
        FullWorkChapter(
          '짧은 시',
          ['첫 행\n둘째 행'],
          illustrations: {0: 'assets/images/source-azalea.webp'},
        ),
      ],
      isPoem: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogFullWorkPage(
            title: '짧은 시',
            author: '작가',
            work: work,
            bookmarks: _Bookmarks(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final text = tester.getRect(find.text('첫 행\n둘째 행'));
    final illustration = tester.getRect(find.byType(WorkIllustration));
    final page = tester.getRect(_workPage);
    expect((text.top + illustration.bottom) / 2, closeTo(page.center.dy, 10));
    expect(find.byKey(const ValueKey('full-work-page-number')), findsOneWidget);
  });

  const classicEndings = {
    'world-don-quixote': (128, 'Fin'),
    'world-zhuangzi': (33, '悲夫！'),
    'world-mencius': (14, '則亦無有乎爾'),
    'world-odyssey': (24, 'Μέντορι εἰδομένη'),
    'world-nanjung-ilgi': (7, '空手來告'),
  };

  test(
    'The published excerpts resolve to the matching edition chapter',
    () async {
      for (final (key, chapter) in [
        ('world-pinocchio', 2),
        ('world-eighty-days', 2),
        ('world-heidi', 12),
      ]) {
        final work = representativeWorldWorks.singleWhere(
          (work) => work.key == key,
        );
        final passage = (
          text: work.passage.text,
          citation: work.passageCitation,
        );
        for (final edition in [
          CatalogFullWork.translation(key)!,
          CatalogFullWork.original(key)!,
        ]) {
          expect(
            catalogOpeningChapter(edition, await edition.load(), passage),
            chapter,
            reason: key,
          );
        }
      }
      final pinocchio = representativeWorldWorks.singleWhere(
        (work) => work.key == 'world-pinocchio',
      );
      final late = worldShelfPassages(pinocchio).last;
      final translation = CatalogFullWork.translation(pinocchio.key)!;
      expect(
        catalogOpeningChapter(translation, await translation.load(), (
          text: late.text,
          citation: shelfPassageCitation(pinocchio.citation, late),
        )),
        34,
      );
    },
  );

  testWidgets('A saved bookmark takes precedence over the opening passage', (
    tester,
  ) async {
    final source = Uri.https('example.com', 'book');
    const first = '처음부터 열린 첫 번째 장의 문장입니다.';
    const excerpt = '고른 대목을 찾아서 두 번째 장에서 시작합니다.';
    const saved = '이전에 읽던 세 번째 장이 여기에 있습니다.';
    final book = CatalogFullWork(
      '판본',
      source,
      () async => const [
        FullWorkChapter('첫 장', [first]),
        FullWorkChapter('두 번째 장', [excerpt]),
        FullWorkChapter('세 번째 장', [saved]),
      ],
    );
    final bookmarks = _Bookmarks();

    Future<void> open() async {
      await tester.pumpWidget(
        MaterialApp(
          home: CatalogFullWorkPage(
            title: '작품',
            author: '작가',
            work: book,
            bookmarks: bookmarks,
            openingPassage: (text: excerpt, citation: '판본'),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open();
    expect(find.text(excerpt), findsOneWidget);
    expect(find.text(first), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await bookmarks.save(source, (chapter: 2, offset: 0, fontSize: 18));
    await open();
    expect(find.text(saved), findsOneWidget);
    expect(find.text(excerpt), findsNothing);
  });

  test(
    'All recommended café editions include their full bundled text',
    () async {
      expect(cafeRecommendedBooks, hasLength(17));
      for (final book in cafeRecommendedBooks) {
        final chapters = await book.edition.load();
        expect(chapters, isNotEmpty, reason: book.title);
        expect(
          chapters.every((chapter) => chapter.paragraphs.isNotEmpty),
          isTrue,
          reason: book.title,
        );
        if (book.key == 'seo-si' || book.key == 'azaleas') {
          expect(
            chapters.single.illustrations.keys,
            orderedEquals([chapters.single.paragraphs.length - 1]),
            reason: book.title,
          );
        }
      }
      final novel = cafeRecommendedBookForObject('shelf.recommendations.1.0')!;
      expect(await novel.edition.load(), hasLength(greaterThan(1)));
    },
  );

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
      final illustrations = text.expand((chapter) {
        expect(
          chapter.illustrations.keys,
          everyElement(inInclusiveRange(0, chapter.paragraphs.length - 1)),
        );
        return chapter.illustrations.values;
      }).toList();
      expect(illustrations, isNotEmpty, reason: entry.key);
      for (final asset in illustrations) {
        expect((await rootBundle.load(asset)).lengthInBytes, greaterThan(0));
      }
      if (entry.key != 'world-last-leaf') {
        expect(work.license, isNotNull);
        expect(work.citation, contains('Dao Consulting'));
      }
    }
    final story = await CatalogFullWork.world('world-last-leaf')!.load();
    expect(story.single.paragraphs, hasLength(55));
    expect(CatalogFullWork.world('world-the-little-prince'), isNull);
  });

  test(
    'Little Women keeps the illustrations, excerpts and old reading positions',
    () async {
      const key = 'shorts-novel-little-women';
      final korean = CatalogFullWork.translation(key)!;
      final english = CatalogFullWork.original(key)!;
      final koreanChapters = await korean.load();
      final englishChapters = await english.load();
      final first = koreanChapters[1];
      final christmas = koreanChapters[2];
      final laurence = koreanChapters[3];
      final burdens = koreanChapters[4];
      final neighborly = koreanChapters[5];
      final palace = koreanChapters[6];
      final humiliation = koreanChapters[7];
      final apollyon = koreanChapters[8];
      final vanityFair = koreanChapters[9];
      final pickwick = koreanChapters[10];
      final experiments = koreanChapters[11];
      final camp = koreanChapters[12];
      final castles = koreanChapters[13];
      final secrets = koreanChapters[14];
      final telegram = koreanChapters[15];
      final letters = koreanChapters[16];
      final work = representativeWorldWorks.singleWhere(
        (item) => item.key == key,
      );
      final passages = worldShelfPassages(work);
      const hearth = 'assets/images/little-women-chapter-one-hearth.webp';

      const dawn = 'assets/images/little-women-chapter-two-dawn.webp';
      const curtain = 'assets/images/little-women-chapter-three-curtain.webp';
      const winter = 'assets/images/little-women-chapter-four-winter-path.webp';
      const window = 'assets/images/little-women-chapter-five-open-window.webp';
      const piano = 'assets/images/little-women-chapter-six-first-notes.webp';
      const parcel =
          'assets/images/little-women-chapter-seven-lime-parcel.webp';
      const reconciliation =
          'assets/images/little-women-chapter-eight-reconciliation.webp';
      const roses = 'assets/images/little-women-chapter-nine-roses.webp';
      const postOffice =
          'assets/images/little-women-chapter-ten-post-office.webp';
      const porch = 'assets/images/little-women-chapter-eleven-porch.webp';
      const campArt = 'assets/images/little-women-chapter-twelve-camp.webp';

      const busyBees =
          'assets/images/little-women-chapter-thirteen-busy-bees.webp';
      const manuscript =
          'assets/images/little-women-chapter-fourteen-manuscript.webp';
      const hairArt = 'assets/images/little-women-chapter-fifteen-jo-hair.webp';
      const pansies = 'assets/images/little-women-chapter-sixteen-pansies.webp';
      expect(korean.citation, contains('머리시와 1~16장을 영어 원문과 대조'));
      expect(koreanChapters.first.paragraphs.single.split('\n'), hasLength(12));
      expect(koreanChapters, hasLength(48));
      expect(englishChapters, hasLength(47));
      expect(first.paragraphs, hasLength(99));
      expect(englishChapters.first.paragraphs, hasLength(94));
      expect(first.illustrations, {5: hearth});
      expect(englishChapters.first.illustrations, {4: hearth});
      expect((await rootBundle.load(hearth)).lengthInBytes, isPositive);
      expect(christmas.paragraphs, hasLength(76));
      expect(englishChapters[1].paragraphs, hasLength(74));
      expect(christmas.paragraphs[47].split('\n'), hasLength(8));
      expect(christmas.paragraphs[49].split('\n'), hasLength(6));
      expect(christmas.illustrations, {3: dawn});
      expect(englishChapters[1].illustrations, {3: dawn});
      expect((await rootBundle.load(dawn)).lengthInBytes, isPositive);
      expect(laurence.paragraphs, hasLength(129));
      expect(englishChapters[2].paragraphs, hasLength(124));
      expect(laurence.illustrations, {38: curtain});
      expect(englishChapters[2].illustrations, {38: curtain});
      expect((await rootBundle.load(curtain)).lengthInBytes, isPositive);
      expect(burdens.paragraphs, hasLength(67));
      expect(englishChapters[3].paragraphs, hasLength(70));
      expect(burdens.illustrations, {17: winter});
      expect(englishChapters[3].illustrations, {20: winter});
      expect((await rootBundle.load(winter)).lengthInBytes, isPositive);
      expect(burdens.paragraphs[17], endsWith('바람에 날아가려는 모자를 붙잡았다.'));
      expect(burdens.paragraphs.last, endsWith('그 말을 마음에 새겼다.'));
      expect(neighborly.paragraphs, hasLength(131));
      expect(englishChapters[4].paragraphs, hasLength(135));
      expect(neighborly.illustrations, {12: window});
      expect(englishChapters[4].illustrations, {13: window});
      expect((await rootBundle.load(window)).lengthInBytes, isPositive);
      expect(neighborly.paragraphs[43], contains('떨리는 입술'));
      expect(neighborly.paragraphs.last, endsWith('재미있겠다는 듯 말했다.'));
      expect(palace.paragraphs, hasLength(47));
      expect(englishChapters[5].paragraphs, hasLength(44));
      expect(palace.illustrations, {16: piano});
      expect(englishChapters[5].illustrations, {16: piano});
      expect((await rootBundle.load(piano)).lengthInBytes, isPositive);
      expect(palace.paragraphs[16], contains('사랑하는 벗의 목소리'));
      expect(palace.paragraphs.last, endsWith('정말 세상이 끝나려나 봐!”'));
      expect(humiliation.paragraphs, hasLength(61));
      expect(englishChapters[6].paragraphs, hasLength(59));
      expect(humiliation.illustrations, {15: parcel});
      expect(englishChapters[6].illustrations, {15: parcel});
      expect((await rootBundle.load(parcel)).lengthInBytes, isPositive);
      expect(humiliation.paragraphs[15], contains('축축한 갈색 종이 꾸러미'));
      expect(humiliation.paragraphs[49], contains('더 부드러운 방법보다'));
      expect(englishChapters[6].paragraphs[48], contains('a bolder method'));
      expect(humiliation.paragraphs.last, endsWith('웃으면서 이야기가 끝났다.'));
      expect(apollyon.paragraphs, hasLength(94));
      expect(englishChapters[7].paragraphs, hasLength(91));
      expect(apollyon.illustrations, {93: reconciliation});
      expect(englishChapters[7].illustrations, {90: reconciliation});
      expect((await rootBundle.load(reconciliation)).lengthInBytes, isPositive);
      expect(apollyon.paragraphs[41], contains('화를 품은 채 해를 넘기지 마렴'));
      expect(apollyon.paragraphs[70], contains('사십 년을 애썼는데'));
      expect(apollyon.paragraphs.last, endsWith('그동안의 일을 모두 용서하고 잊었다.'));
      expect(vanityFair.paragraphs, hasLength(150));
      expect(englishChapters[8].paragraphs, hasLength(143));
      expect(vanityFair.illustrations, {27: roses});
      expect(englishChapters[8].illustrations, {27: roses});
      expect((await rootBundle.load(roses)).lengthInBytes, isPositive);
      expect(vanityFair.paragraphs[27], endsWith('드레스도 이제는 그리 초라해 보이지 않았다.'));
      expect(vanityFair.paragraphs[120], contains('화려하지 않아도 집은 좋은 곳이에요.'));
      expect(vanityFair.paragraphs.last, endsWith('꼭 그렇게 할게요!”'));
      expect(pickwick.paragraphs, hasLength(107));
      expect(englishChapters[9].paragraphs, hasLength(71));
      expect(pickwick.illustrations, {103: postOffice});
      expect(englishChapters[9].illustrations, {67: postOffice});
      expect((await rootBundle.load(postOffice)).lengthInBytes, isPositive);
      expect(
        pickwick.paragraphs
            .sublist(7, 17)
            .expand((stanza) => stanza.split('\n')),
        hasLength(40),
      );
      expect(
        pickwick.paragraphs
            .sublist(58, 64)
            .expand((stanza) => stanza.split('\n')),
        hasLength(24),
      );
      expect(pickwick.paragraphs[42], contains('기회의 발목'));
      expect(pickwick.paragraphs[94], contains('기회의 발목'));
      expect(pickwick.paragraphs[103], contains('지붕이 열리도록'));
      expect(pickwick.paragraphs.last, endsWith('꿈에도 모른 채로 말이다.'));
      expect(experiments.paragraphs, hasLength(82));
      expect(englishChapters[10].paragraphs, hasLength(83));
      expect(experiments.illustrations, {67: porch});
      expect(englishChapters[10].illustrations, {68: porch});
      expect((await rootBundle.load(porch)).lengthInBytes, isPositive);
      expect(experiments.paragraphs[58].split('\n'), hasLength(4));
      expect(experiments.paragraphs[58], contains('6월 7일'));
      expect(experiments.paragraphs[55], contains('점심 모임'));
      expect(experiments.paragraphs[67], contains('꽃이 햇빛을 향하듯'));
      expect(experiments.paragraphs[78], contains('셔츠 여러 벌'));
      expect(experiments.paragraphs.last, endsWith('그 말을 마음에 새겼다.'));
      expect(camp.paragraphs, hasLength(195));
      expect(englishChapters[11].paragraphs, hasLength(185));
      expect(camp.illustrations, {47: campArt});
      expect(englishChapters[11].illustrations, {43: campArt});
      expect((await rootBundle.load(campArt)).lengthInBytes, isPositive);
      expect(camp.paragraphs[12], contains('그 진심을 마음 깊이 믿는다'));
      expect(camp.paragraphs[47], contains('점심 준비'));
      expect(camp.paragraphs[56], contains('케이트의 공을 건드리지 않고'));
      expect(camp.paragraphs[178], contains('베스는 자신을 잊었다'));
      expect(camp.paragraphs[186].split('\n'), hasLength(2));
      expect(camp.paragraphs.last, contains('진심으로 동의합니다'));
      expect(castles.paragraphs, hasLength(93));
      expect(englishChapters[12].paragraphs, hasLength(93));
      expect(castles.illustrations, {5: busyBees});
      expect(englishChapters[12].illustrations, {5: busyBees});
      expect((await rootBundle.load(busyBees)).lengthInBytes, isPositive);
      expect(castles.paragraphs[5], contains('자작나무 뒤로 그리움이 가득한 얼굴'));
      expect(castles.paragraphs[51], contains('내가 죽은 뒤에도 잊히지 않을'));
      expect(castles.paragraphs.last, endsWith('사랑하는 할아버지께는 나밖에 없으니까.”'));
      expect(secrets.paragraphs, hasLength(127));
      expect(englishChapters[13].paragraphs, hasLength(124));
      expect(secrets.illustrations, {2: manuscript});
      expect(englishChapters[13].illustrations, {2: manuscript});
      expect((await rootBundle.load(manuscript)).lengthInBytes, isPositive);
      expect(secrets.paragraphs[2], contains('산뜻한 붉은 리본으로 원고를 묶었다'));
      expect(secrets.paragraphs[62], contains('누군가 자신을 믿어 준다는 것은 언제나 기쁜 일이었다'));
      expect(secrets.paragraphs[120], contains('네가?'));
      expect(secrets.paragraphs.last, endsWith('그 행복을 향한 첫걸음처럼 느껴졌으니까.'));
      expect(telegram.paragraphs, hasLength(81));
      expect(englishChapters[14].paragraphs, hasLength(78));
      expect(telegram.illustrations, {48: hairArt});
      expect(englishChapters[14].illustrations, {46: hairArt});
      expect((await rootBundle.load(hairArt)).lengthInBytes, isPositive);
      expect(telegram.paragraphs.sublist(18, 22), [
        '“마치 부인께.',
        '“남편분이 위독하십니다. 즉시 와 주십시오.',
        '“S. 헤일,',
        '“블랭크 병원, 워싱턴”',
      ]);
      expect(telegram.paragraphs[46], contains('머리카락이 모두 짧게 잘려'));
      expect(telegram.paragraphs[71], contains('할 수만 있다면 내일이라도 다시 그렇게 할 거야'));
      expect(telegram.paragraphs.last, endsWith('구름 뒤에는 언제나 빛이 있단다.”'));
      expect(letters.paragraphs, hasLength(61));
      expect(englishChapters[15].paragraphs, hasLength(56));
      expect(letters.illustrations, {45: pansies});
      expect(englishChapters[15].illustrations, {45: pansies});
      expect((await rootBundle.load(pansies)).lengthInBytes, isPositive);
      expect(
        letters.paragraphs
            .sublist(38, 42)
            .map((stanza) => stanza.split('\n').length),
        [6, 6, 6, 6],
      );
      expect(
        englishChapters[15].paragraphs
            .sublist(38, 42)
            .map((stanza) => stanza.split('\n').length),
        [6, 6, 6, 6],
      );
      expect(letters.paragraphs[43], contains('눌러 말린 팬지꽃 몇 송이'));
      expect(letters.paragraphs[47], contains('corroberate'));
      expect(letters.paragraphs[47], contains('contradick'));
      expect(letters.paragraphs.last, '“제임스 로런스 올림.”');
      expect(
        laurence.paragraphs[70],
        contains('Quel nom a cette jeune demoiselle'),
      );
      expect(laurence.paragraphs[56], contains('시어도어'));
      expect(
        koreanChapters[44].illustrations.values,
        contains('assets/images/shorts-scene-little-women.webp'),
      );
      expect(first.paragraphs[17], contains('어후력'));
      expect(first.paragraphs.last, endsWith('그 익숙한 자장가를 여전히 좋아했다.'));

      for (final (label, sourceText, chapter) in [
        ('선물이 없는 크리스마스', first.paragraphs.take(4).join('\n\n'), 1),
        ('우리 앞에 놓인 길', first.paragraphs[87], 1),
        ('새벽에 펼친 책', christmas.paragraphs[3], 2),
        ('작은 꾸러미에 담긴 마음', christmas.paragraphs[38], 2),
        ('그냥 조, 그냥 로리', laurence.paragraphs.sublist(52, 55).join('\n\n'), 3),
        ('아무도 없는 복도', laurence.paragraphs.sublist(95, 97).join('\n\n'), 3),
        ('힘있고 뜻이 분명한 말', burdens.paragraphs[17], 4),
        ('모퉁이를 돌기 전에', burdens.paragraphs[14], 4),
        ('창문 너머의 식탁', neighborly.paragraphs[43], 5),
        ('우린 서로 이웃이잖아요', neighborly.paragraphs[47], 5),
        ('마음껏 두드리렴', palace.paragraphs.sublist(11, 13).join('\n\n'), 6),
        ('겁이 나기 전에', palace.paragraphs.sublist(41, 43).join('\n\n'), 6),
        ('라임으로 갚는 빚', humiliation.paragraphs[10], 7),
        ('재주를 빛내는 말과 태도', humiliation.paragraphs.skip(58).join('\n\n'), 7),
        ('화를 품은 채 해를 넘기지 마렴', apollyon.paragraphs[41], 8),
        ('사십 년을 애썼는데', apollyon.paragraphs[70], 8),
        ('장미를 나누고 난 뒤', vanityFair.paragraphs[27], 9),
        ('화려하지 않아도 좋은 곳', vanityFair.paragraphs[120], 9),
        ('함께 걷는 문학의 길', pickwick.paragraphs.sublist(15, 17).join('\n\n'), 10),
        ('우리가 내어 줄 자리', pickwick.paragraphs[89], 10),
        ('웃음으로 끝난 점심', experiments.paragraphs[55], 11),
        ('하루를 보람 있고 즐겁게', experiments.paragraphs[80], 11),
        ('끈기 있고 용감하게', camp.paragraphs[12], 12),
        ('남을 즐겁게 하려는 마음', camp.paragraphs[178], 12),
        ('잊히지 않을 꿈', castles.paragraphs[51], 13),
        ('곁에 머물자', castles.paragraphs[92], 13),
        ('믿어 주는 기쁨', secrets.paragraphs[62], 14),
        ('행복을 향한 첫걸음', secrets.paragraphs[126], 14),
        ('다시 그럴 거야', telegram.paragraphs[71], 15),
        ('구름 뒤의 빛', telegram.paragraphs[80], 15),
        ('하루하루 힘써 할 일', letters.paragraphs[41], 16),
        ('팬지꽃을 보내며', letters.paragraphs[43], 16),
      ]) {
        final excerpt = passages.singleWhere((item) => item.label == label);
        expect(
          sourceText,
          startsWith(excerpt.text.replaceFirst(RegExp(r'”$'), '')),
        );
        final opening = (
          citation: shelfPassageCitation(work.citation, excerpt),
          text: excerpt.text,
        );
        expect(catalogOpeningChapter(korean, koreanChapters, opening), chapter);
        expect(
          catalogOpeningChapter(english, englishChapters, opening),
          chapter - 1,
        );
      }

      final hatPassage = passages.singleWhere(
        (item) => item.label == '힘있고 뜻이 분명한 말',
      );
      const savedHatText =
          '“나는 힘있고 뜻이 분명한 말이 좋아.” 조는 그렇게 대답하며 머리 위로 훌쩍 뛰어올라 날아가려는 모자를 붙잡았다.';
      expect(
        worldPassageScene(
          savedHatText,
          shelfPassageCitation(work.citation, hatPassage),
        ),
        (title: work.title, scene: hatPassage.scene!),
      );

      final revisions = korean.textRevisions;
      expect(revisions.currentVersion, 17);
      expect(english.textRevisions.currentVersion, 1);
      for (final (chapter, earlierOffset, precedingParagraphs) in [
        (1, 3807, 34),
        (2, 3602, 29),
        (3, 7225, 76),
        (4, 9645, 40),
        (5, 6463, 56),
        (6, 4819, 21),
        (7, 4398, 36),
        (8, 9249, 71),
        (9, 9602, 68),
        (10, 7518, 89),
        (11, 11078, 67),
        (12, 21031, 178),
        (13, 5609, 51),
        (14, 4722, 62),
        (15, 9600, 71),
        (16, 7154, 43),
      ]) {
        final revisedOffset =
            koreanChapters[chapter].paragraphs
                .take(precedingParagraphs)
                .join('\n\n')
                .length +
            2;
        for (var version = 1; version <= chapter; version++) {
          final bookmarks = _Bookmarks();
          final CatalogBookmark saved = (
            chapter: chapter,
            offset: earlierOffset,
            fontSize: 24,
          );
          final oldKey = revisions.positionKey(korean.bookmarkKey, version);
          await bookmarks.save(oldKey, saved);
          expect(await bookmarks.loadPosition(korean.bookmarkKey, revisions), (
            chapter: chapter,
            offset: revisedOffset,
            fontSize: 24,
          ));
          expect(await bookmarks.load(oldKey), saved);
        }
      }
      expect(revisions.migrateOffset(400, chapter: 17, from: 16), 400);
    },
  );

  test('I Am a Cat keeps revised excerpts, art and bookmarks', () async {
    const key = 'world-i-am-a-cat';
    final korean = CatalogFullWork.translation(key)!;
    final japanese = CatalogFullWork.original(key)!;
    final koreanChapters = await korean.load();
    final japaneseChapters = await japanese.load();
    final chapter = koreanChapters.first;
    final text = chapter.paragraphs.join('\n\n');
    final work = representativeWorldWorks.singleWhere(
      (work) => work.key == key,
    );
    final passages = worldShelfPassages(work);

    expect(koreanChapters, hasLength(11));
    expect(japaneseChapters, hasLength(11));
    expect(chapter.paragraphs, hasLength(33));
    expect(japaneseChapters.first.paragraphs, hasLength(33));
    expect(chapter.paragraphs[1], contains('반질반질한 게 꼭 주전자 같았다.'));
    expect(chapter.paragraphs[5], contains('소화제인 다카디아스타제'));
    expect(chapter.paragraphs[22], contains('그때마다 5전씩'));
    expect(chapter.paragraphs[22], contains('1엔 50전쯤'));
    final secondChapter = koreanChapters[1];
    final secondText = secondChapter.paragraphs.join('\n\n');
    expect(secondChapter.paragraphs, hasLength(152));
    expect(japaneseChapters[1].paragraphs, hasLength(152));
    expect(secondChapter.paragraphs[18], contains('네 번째 진리'));
    expect(secondChapter.paragraphs[86], contains('오치 도후가 아니라 오치 고치'));
    expect(secondChapter.paragraphs[125], contains('네 시 십오 분 전'));
    expect(secondChapter.paragraphs[137], contains('나무 묘예신녀'));
    expect(korean.isAutomaticTranslation, isFalse);
    expect(korean.citation, contains('전 11장을 일본어 원문과 대조'));
    expect(japanese.textRevisions.currentVersion, 1);
    expect(korean.textRevisions.currentVersion, 12);
    expect(text, contains(work.passage.text));

    for (final label in ['인간의 얼굴을 처음 보다', '고양이가 본 선생님']) {
      final excerpt = passages.singleWhere((passage) => passage.label == label);
      expect(text, contains(excerpt.text));
      final opening = (
        citation: shelfPassageCitation(work.citation, excerpt),
        text: excerpt.text,
      );
      expect(catalogOpeningChapter(korean, koreanChapters, opening), 0);
      expect(catalogOpeningChapter(japanese, japaneseChapters, opening), 0);
    }
    final thirdChapter = koreanChapters[2];
    final thirdText = thirdChapter.paragraphs.join('\n\n');
    expect(thirdChapter.paragraphs, hasLength(31));
    expect(japaneseChapters[2].paragraphs, hasLength(31));
    const art = 'assets/images/i-am-a-cat-chapter-three-gift.webp';
    expect(thirdChapter.illustrations, {0: art});
    expect(japaneseChapters[2].illustrations, {0: art});
    expect((await rootBundle.load(art)).lengthInBytes, isPositive);
    for (final label in ['고양이 앞으로 온 선물', '말 못 하는 고양이']) {
      final excerpt = passages.singleWhere((passage) => passage.label == label);
      expect(thirdText, contains(excerpt.text));
      final opening = (
        citation: shelfPassageCitation(work.citation, excerpt),
        text: excerpt.text,
      );
      expect(catalogOpeningChapter(korean, koreanChapters, opening), 2);
      expect(catalogOpeningChapter(japanese, japaneseChapters, opening), 2);
    }
    for (final label in ['고양이의 일기', '미케코에게 가는 길']) {
      final excerpt = passages.singleWhere((passage) => passage.label == label);
      expect(secondText, contains(excerpt.text));
      final opening = (
        citation: shelfPassageCitation(work.citation, excerpt),
        text: excerpt.text,
      );
      expect(catalogOpeningChapter(korean, koreanChapters, opening), 1);
      expect(catalogOpeningChapter(japanese, japaneseChapters, opening), 1);
    }

    final bookmarks = _Bookmarks();
    await bookmarks.save(korean.bookmarkKey, (
      chapter: 0,
      offset: 8498,
      fontSize: 20,
    ));
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      (chapter: 0, offset: text.indexOf(chapter.paragraphs[22]), fontSize: 20),
    );
    await bookmarks.save(korean.bookmarkKey, (
      chapter: 1,
      offset: 18939,
      fontSize: 22,
    ));
    final migratedSecond = (
      chapter: 1,
      offset: secondText.indexOf(secondChapter.paragraphs[25]),
      fontSize: 22.0,
    );
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      migratedSecond,
    );
    final secondEdition = korean.textRevisions.positionKey(
      korean.bookmarkKey,
      2,
    );
    await bookmarks.save(secondEdition, (
      chapter: 1,
      offset: 18939,
      fontSize: 22,
    ));
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      migratedSecond,
    );
    const thirdPreviousBoundaries = [
      0,
      893,
      2489,
      2950,
      3541,
      3892,
      6630,
      7272,
      7600,
      8650,
      9034,
      9142,
      9431,
      10090,
      10293,
      11746,
      12473,
      13262,
      14718,
      15683,
      16076,
      18189,
      18981,
      20585,
      22060,
      22460,
      23302,
      24878,
      25835,
      26596,
      26947,
      31808,
    ];
    var thirdOffset = 0;
    final thirdUpdatedBoundaries = [
      for (final paragraph in thirdChapter.paragraphs)
        (thirdOffset += paragraph.length + 2) - paragraph.length - 2,
      thirdText.length,
    ];
    for (final version in [1, 2, 3]) {
      expect(
        thirdPreviousBoundaries.map(
          (offset) => korean.textRevisions.migrateOffset(
            offset,
            chapter: 2,
            from: version,
          ),
        ),
        thirdUpdatedBoundaries,
        reason: 'old edition version $version',
      );
    }
    final thirdEdition = korean.textRevisions.positionKey(
      korean.bookmarkKey,
      3,
    );
    await bookmarks.save(thirdEdition, (
      chapter: 2,
      offset: thirdPreviousBoundaries[23],
      fontSize: 24,
    ));
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      (chapter: 2, offset: thirdUpdatedBoundaries[23], fontSize: 24),
    );
    final fourthChapter = koreanChapters[3];
    final fourthText = fourthChapter.paragraphs.join('\n\n');
    expect(fourthChapter.paragraphs, hasLength(208));
    expect(japaneseChapters[3].paragraphs, hasLength(208));
    const garden = 'assets/images/i-am-a-cat-chapter-four-garden.webp';
    expect(fourthChapter.illustrations, {5: garden});
    expect(japaneseChapters[3].illustrations, {5: garden});
    expect((await rootBundle.load(garden)).lengthInBytes, isPositive);
    for (final label in ['가네다 저택은 내 담배다', '금박을 입혀 주고 싶은 마음']) {
      final excerpt = passages.singleWhere((passage) => passage.label == label);
      expect(fourthText, contains(excerpt.text));
      final opening = (
        citation: shelfPassageCitation(work.citation, excerpt),
        text: excerpt.text,
      );
      expect(catalogOpeningChapter(korean, koreanChapters, opening), 3);
      expect(catalogOpeningChapter(japanese, japaneseChapters, opening), 3);
    }

    final oldLocations = {
      2761: fourthChapter.paragraphs[5],
      10962: fourthChapter.paragraphs[75],
      17181: fourthChapter.paragraphs[148],
      20772: fourthChapter.paragraphs[182],
      25162: fourthChapter.paragraphs[207],
    };
    for (final version in [1, 2, 3, 4]) {
      for (final MapEntry(key: offset, value: paragraph)
          in oldLocations.entries) {
        expect(
          korean.textRevisions.migrateOffset(offset, chapter: 3, from: version),
          fourthText.indexOf(paragraph),
        );
      }
      expect(
        korean.textRevisions.migrateOffset(25448, chapter: 3, from: version),
        fourthText.length,
      );
    }

    final fourthEdition = korean.textRevisions.positionKey(
      korean.bookmarkKey,
      4,
    );
    await bookmarks.save(fourthEdition, (
      chapter: 3,
      offset: 10962,
      fontSize: 24,
    ));
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      (
        chapter: 3,
        offset: fourthText.indexOf(fourthChapter.paragraphs[75]),
        fontSize: 24,
      ),
    );
    final fifthChapter = koreanChapters[4];
    final fifthText = fifthChapter.paragraphs.join('\n\n');
    expect(fifthChapter.paragraphs, hasLength(215));
    expect(japaneseChapters[4].paragraphs, hasLength(215));
    const lamplight = 'assets/images/i-am-a-cat-chapter-five-lamplight.webp';
    expect(fifthChapter.illustrations, {6: lamplight});
    expect(japaneseChapters[4].illustrations, {6: lamplight});
    expect((await rootBundle.load(lamplight)).lengthInBytes, isPositive);
    for (final label in ['활자로 만든 수면제', '일하기 위해 쉬는 시간']) {
      final excerpt = passages.singleWhere((passage) => passage.label == label);
      expect(fifthText, contains(excerpt.text));
      final opening = (
        citation: shelfPassageCitation(work.citation, excerpt),
        text: excerpt.text,
      );
      expect(catalogOpeningChapter(korean, koreanChapters, opening), 4);
      expect(catalogOpeningChapter(japanese, japaneseChapters, opening), 4);
    }

    final fifthChapterOldPositions = {
      2196: fifthChapter.paragraphs[6],
      4587: fifthChapter.paragraphs[11],
      15048: fifthChapter.paragraphs[141],
      18729: fifthChapter.paragraphs[203],
      26495: fifthChapter.paragraphs[214],
    };
    for (final version in [1, 2, 3, 4, 5]) {
      for (final MapEntry(key: offset, value: paragraph)
          in fifthChapterOldPositions.entries) {
        expect(
          korean.textRevisions.migrateOffset(offset, chapter: 4, from: version),
          fifthText.indexOf(paragraph),
        );
      }
      expect(
        korean.textRevisions.migrateOffset(26703, chapter: 4, from: version),
        fifthText.length,
      );
    }

    final fifthEdition = korean.textRevisions.positionKey(
      korean.bookmarkKey,
      5,
    );
    await bookmarks.save(fifthEdition, (
      chapter: 4,
      offset: 15048,
      fontSize: 24,
    ));
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      (
        chapter: 4,
        offset: fifthText.indexOf(fifthChapter.paragraphs[141]),
        fontSize: 24,
      ),
    );
    final sixthChapter = koreanChapters[5];
    final sixthText = sixthChapter.paragraphs.join('\n\n');
    expect(sixthChapter.paragraphs, hasLength(48));
    expect(japaneseChapters[5].paragraphs, hasLength(48));
    const panama = 'assets/images/i-am-a-cat-chapter-six-panama.webp';
    expect(sixthChapter.illustrations, {7: panama});
    expect(japaneseChapters[5].illustrations, {7: panama});
    expect((await rootBundle.load(panama)).lengthInBytes, isPositive);
    for (final label in ['스스로 피워 놓은 불', '서쪽으로 기우는 해']) {
      final excerpt = passages.singleWhere((passage) => passage.label == label);
      expect(sixthText, contains(excerpt.text));
      final opening = (
        citation: shelfPassageCitation(work.citation, excerpt),
        text: excerpt.text,
      );
      expect(catalogOpeningChapter(korean, koreanChapters, opening), 5);
      expect(catalogOpeningChapter(japanese, japaneseChapters, opening), 5);
    }

    final sixthChapterOldPositions = {
      4736: sixthChapter.paragraphs[7],
      8205: sixthChapter.paragraphs[12],
      15886: sixthChapter.paragraphs[20],
      21144: sixthChapter.paragraphs[28],
      23035: sixthChapter.paragraphs[47],
    };
    for (final version in [1, 2, 3, 4, 5, 6]) {
      for (final MapEntry(key: offset, value: paragraph)
          in sixthChapterOldPositions.entries) {
        expect(
          korean.textRevisions.migrateOffset(offset, chapter: 5, from: version),
          sixthText.indexOf(paragraph),
        );
      }
      expect(
        korean.textRevisions.migrateOffset(23641, chapter: 5, from: version),
        sixthText.length,
      );
    }

    final sixthEdition = korean.textRevisions.positionKey(
      korean.bookmarkKey,
      6,
    );
    await bookmarks.save(sixthEdition, (
      chapter: 5,
      offset: 15886,
      fontSize: 24,
    ));
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      (
        chapter: 5,
        offset: sixthText.indexOf(sixthChapter.paragraphs[20]),
        fontSize: 24,
      ),
    );
    final seventhChapter = koreanChapters[6];
    final seventhText = seventhChapter.paragraphs.join('\n\n');
    expect(seventhChapter.paragraphs, hasLength(59));
    expect(japaneseChapters[6].paragraphs, hasLength(59));
    const bathhouse = 'assets/images/i-am-a-cat-chapter-seven-bathhouse.webp';
    expect(seventhChapter.illustrations, {2: bathhouse});
    expect(japaneseChapters[6].illustrations, {2: bathhouse});
    expect((await rootBundle.load(bathhouse)).lengthInBytes, isPositive);
    for (final (label, paragraph) in [
      ('처음 보는 것의 즐거움', 2),
      ('옷을 벗어도 남는 차이', 10),
    ]) {
      final excerpt = passages.singleWhere((passage) => passage.label == label);
      expect(seventhChapter.paragraphs[paragraph], contains(excerpt.text));
      final opening = (
        citation: shelfPassageCitation(work.citation, excerpt),
        text: excerpt.text,
      );
      expect(catalogOpeningChapter(korean, koreanChapters, opening), 6);
      expect(catalogOpeningChapter(japanese, japaneseChapters, opening), 6);
    }

    final seventhEdition = korean.textRevisions.positionKey(
      korean.bookmarkKey,
      7,
    );
    await bookmarks.save(seventhEdition, (
      chapter: 6,
      offset: 21052,
      fontSize: 24,
    ));
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      (
        chapter: 6,
        offset: seventhText.indexOf(seventhChapter.paragraphs[8]),
        fontSize: 24,
      ),
    );
    final eighthChapter = koreanChapters[7];
    final eighthText = eighthChapter.paragraphs.join('\n\n');
    expect(eighthChapter.paragraphs, hasLength(183));
    expect(japaneseChapters[7].paragraphs, hasLength(183));
    const bambooFence =
        'assets/images/i-am-a-cat-chapter-eight-fence-climb.webp';
    expect(eighthChapter.illustrations, {8: bambooFence});
    expect(japaneseChapters[7].illustrations, {8: bambooFence});
    expect((await rootBundle.load(bambooFence)).lengthInBytes, isPositive);
    for (final (label, paragraph) in [('지루함을 견디는 일', 2), ('제 빵을 자르는 법', 170)]) {
      final excerpt = passages.singleWhere((passage) => passage.label == label);
      expect(eighthChapter.paragraphs[paragraph], contains(excerpt.text));
      final opening = (
        citation: shelfPassageCitation(work.citation, excerpt),
        text: excerpt.text,
      );
      expect(catalogOpeningChapter(korean, koreanChapters, opening), 7);
      expect(catalogOpeningChapter(japanese, japaneseChapters, opening), 7);
    }

    final eighthEdition = korean.textRevisions.positionKey(
      korean.bookmarkKey,
      8,
    );
    await bookmarks.save(eighthEdition, (
      chapter: 7,
      offset: 14916,
      fontSize: 24,
    ));
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      (
        chapter: 7,
        offset: eighthText.indexOf(eighthChapter.paragraphs[17]),
        fontSize: 24,
      ),
    );
    final ninthChapter = koreanChapters[8];
    final ninthText = ninthChapter.paragraphs.join('\n\n');
    expect(ninthChapter.paragraphs, hasLength(230));
    expect(japaneseChapters[8].paragraphs, hasLength(230));
    const studyMirror =
        'assets/images/i-am-a-cat-chapter-nine-study-mirror.webp';
    expect(ninthChapter.illustrations, {11: studyMirror});
    expect(japaneseChapters[8].illustrations, {11: studyMirror});
    expect((await rootBundle.load(studyMirror)).lengthInBytes, isPositive);
    for (final (label, paragraph) in [('너무 가까이 보면', 14), ('이겼다고 여길 때', 207)]) {
      final excerpt = passages.singleWhere((passage) => passage.label == label);
      expect(ninthChapter.paragraphs[paragraph], contains(excerpt.text));
      final opening = (
        citation: shelfPassageCitation(work.citation, excerpt),
        text: excerpt.text,
      );
      expect(catalogOpeningChapter(korean, koreanChapters, opening), 8);
      expect(catalogOpeningChapter(japanese, japaneseChapters, opening), 8);
    }

    final ninthEdition = korean.textRevisions.positionKey(
      korean.bookmarkKey,
      9,
    );
    await bookmarks.save(ninthEdition, (
      chapter: 8,
      offset: 10530,
      fontSize: 24,
    ));
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      (
        chapter: 8,
        offset: ninthText.indexOf(ninthChapter.paragraphs[22]),
        fontSize: 24,
      ),
    );
    final tenthChapter = koreanChapters[9];
    final tenthText = tenthChapter.paragraphs.join('\n\n');
    expect(tenthChapter.paragraphs, hasLength(418));
    expect(japaneseChapters[9].paragraphs, hasLength(418));
    const morning = 'assets/images/i-am-a-cat-chapter-ten-morning.webp';
    expect(tenthChapter.illustrations, {7: morning});
    expect(japaneseChapters[9].illustrations, {7: morning});
    expect((await rootBundle.load(morning)).lengthInBytes, isPositive);
    for (final (label, paragraph) in [('기대를 확인하는 일', 2), ('한밤의 산책', 337)]) {
      final excerpt = passages.singleWhere((passage) => passage.label == label);
      expect(tenthChapter.paragraphs[paragraph], contains(excerpt.text));
      final opening = (
        citation: shelfPassageCitation(work.citation, excerpt),
        text: excerpt.text,
      );
      expect(catalogOpeningChapter(korean, koreanChapters, opening), 9);
      expect(catalogOpeningChapter(japanese, japaneseChapters, opening), 9);
    }

    final tenthEdition = korean.textRevisions.positionKey(
      korean.bookmarkKey,
      10,
    );
    await bookmarks.save(tenthEdition, (
      chapter: 9,
      offset: 16547,
      fontSize: 24,
    ));
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      (
        chapter: 9,
        offset: tenthText.indexOf(tenthChapter.paragraphs[94]),
        fontSize: 24,
      ),
    );
    final eleventhChapter = koreanChapters.last;
    final eleventhText = eleventhChapter.paragraphs.join('\n\n');
    expect(eleventhChapter.paragraphs, hasLength(668));
    expect(japaneseChapters.last.paragraphs, hasLength(668));
    expect(eleventhChapter.paragraphs.last, endsWith('고맙다, 고맙다.'));
    expect(eleventhChapter.paragraphs[663], contains('까마귀 간자 양반'));
    expect(koreanChapters[6].paragraphs[1], contains('까마귀 간자 양반'));
    expect(koreanChapters[5].paragraphs[2], contains('부인, 구샤미 군은'));
    expect(koreanChapters[8].paragraphs[187], contains('탐정이라는'));
    expect(eleventhChapter.paragraphs[446], contains('형사는 형사고 탐정은 탐정'));
    const go = 'assets/images/i-am-a-cat-chapter-eleven-go.webp';
    expect(eleventhChapter.illustrations, {13: go});
    expect(japaneseChapters.last.illustrations, {13: go});
    expect((await rootBundle.load(go)).lengthInBytes, isPositive);
    for (final (label, paragraph) in [
      ('한밤의 수정 궁전', 374),
      ('마음 밑바닥의 소리', 657),
      ('뜻밖에 찾아온 평온', 667),
    ]) {
      final excerpt = passages.singleWhere((passage) => passage.label == label);
      expect(eleventhChapter.paragraphs[paragraph], contains(excerpt.text));
      final opening = (
        citation: shelfPassageCitation(work.citation, excerpt),
        text: excerpt.text,
      );
      expect(catalogOpeningChapter(korean, koreanChapters, opening), 10);
      expect(catalogOpeningChapter(japanese, japaneseChapters, opening), 10);
    }

    final eleventhEdition = korean.textRevisions.positionKey(
      korean.bookmarkKey,
      11,
    );
    await bookmarks.save(eleventhEdition, (
      chapter: 5,
      offset: 3329,
      fontSize: 24,
    ));
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      (
        chapter: 5,
        offset: koreanChapters[5].paragraphs.take(4).join('\n\n').length + 2,
        fontSize: 24,
      ),
    );
    await bookmarks.save(eleventhEdition, (
      chapter: 10,
      offset: 21835,
      fontSize: 24,
    ));
    expect(
      await bookmarks.loadPosition(korean.bookmarkKey, korean.textRevisions),
      (
        chapter: 10,
        offset: eleventhText.indexOf(eleventhChapter.paragraphs[374]),
        fontSize: 24,
      ),
    );
  });

  test(
    'Every original-language shelf edition reaches its last chapter',
    () async {
      const endings = {
        'shorts-novel-secret-garden': (27, 'Master Colin!'),
        'world-happy-prince': (1, 'shall praise me'),
        'world-anne-of-green-gables': (38, 'whispered Anne softly'),
        'world-i-am-a-cat': (11, 'ありがたいありがたい'),
        'world-what-men-live-by': (12, 'кроме семейных, не было'),
        'world-eighty-days': (37, 'le Tour du Monde?'),
        'world-metamorphosis': (3, 'ihren jungen Körper dehnte'),
        'world-gift-of-the-magi': (1, 'They are the magi.'),
        'world-daddy-long-legs': (89, 'know how?'),
        'world-heidi': (23, 'was er an uns getan hat'),
        'world-snow-queen': (7, 'velsignede Sommer'),
        'world-night-on-the-galactic-railroad': (9, '街の方へ走りました'),
        'world-hometown-lu-xun': (1, '也便成了路'),
        'world-pinocchio': (36, 'un ragazzino perbene'),
        'world-the-last-lesson': (1, 'allez-vous-en.'),
        'translated-novel-23000': (12, 'happy summer days'),
        'shorts-novel-wizard-of-oz': (25, 'home again'),
        'translated-novel-23022': (12, 'private school at Walsall'),
        'shorts-novel-christmas-carol': (6, 'God bless Us, Every One'),
        'shorts-novel-little-women': (47, 'my girls'),
        'shorts-novel-pride-and-prejudice': (61, 'means of uniting them'),
        'world-treasure-island': (34, 'Pieces of eight'),
        'world-jane-eyre': (40, 'Amen; even so come, Lord Jesus'),
        'world-last-leaf': (1, 'the last leaf fell'),
        ...classicEndings,
      };
      expect(
        representativeWorldWorks
            .where(
              (work) =>
                  CatalogFullWork.originalLanguage(work.key) != null &&
                  (!restoredBooks.containsKey(work.key) ||
                      classicEndings.containsKey(work.key)),
            )
            .map((work) => work.key),
        unorderedEquals(endings.keys),
      );
      var illustrations = 0;
      final sources = <Uri>{};
      for (final MapEntry(key: key, value: (chapterCount, lastLine))
          in endings.entries) {
        final work = CatalogFullWork.original(key)!;
        expect(work.citation, startsWith('${work.language} 원문'));
        expect(sources.add(work.source), isTrue, reason: key);
        final chapters = await work.load();
        expect(chapters, hasLength(chapterCount), reason: key);
        final end = chapters.last.paragraphs.reversed.take(2).join(' ');
        expect(end, contains(lastLine), reason: key);
        if (key == 'world-daddy-long-legs') {
          expect(
            chapters.expand((chapter) => chapter.paragraphs),
            hasLength(1004),
          );
          expect(chapters[1].title, contains('24th September'));
          expect(
            chapters
                .skip(1)
                .map((chapter) => chapter.paragraphs.join('\n\n').length),
            everyElement(lessThan(7000)),
          );
        }
        var workIllustrations = 0;
        for (final chapter in chapters) {
          expect(chapter.paragraphs, isNotEmpty, reason: key);
          for (final MapEntry(key: index, value: asset)
              in chapter.illustrations.entries) {
            expect(index, inInclusiveRange(0, chapter.paragraphs.length - 1));
            expect(
              (await rootBundle.load(asset)).lengthInBytes,
              greaterThan(0),
            );
            workIllustrations++;
          }
        }
        expect(workIllustrations, greaterThan(0), reason: key);
        illustrations += workIllustrations;
      }
      expect(illustrations, greaterThanOrEqualTo(25));
      expect(
        CatalogFullWork.world('world-heidi')!.otherVolumes.single.$2.path,
        '/ebooks/7512',
      );
    },
  );

  test(
    'Restored shelf entries open their credited Korean text and selected passages',
    () async {
      const readingUnits = {
        'world-bible': 1189,
        'world-dhammapada': 26,
        'world-analects': 20,
        'world-daodejing': 81,
        'world-meditations': 13,
        'world-aesops-fables': 20,
        'world-frankenstein': 28,
        'world-heosaeng': 1,
        'world-don-quixote': 133,
        'world-odyssey': 25,
        'world-zhuangzi': 33,
        'world-nanjung-ilgi': 7,
      };
      for (final entry in readingUnits.entries) {
        final key = entry.key;
        final book = restoredBooks[key]!;
        final shelf = representativeWorldWorks.singleWhere(
          (work) => work.key == key,
        );
        final korean = CatalogFullWork.translation(key)!;
        expect(korean.source, Uri.parse(book.koreanSource));
        expect(CatalogFullWork.world(key)!.bookmarkKey, korean.bookmarkKey);
        final chapters = await korean.load();
        expect(chapters.length, entry.value, reason: shelf.title);
        final paragraphs = chapters
            .expand((chapter) => chapter.paragraphs)
            .toList();
        for (final excerpt in book.passages) {
          final choice = worldShelfPassages(
            shelf,
          ).singleWhere((p) => p.label == excerpt.label);
          expect(choice.text, excerpt.text);
          expect(
            paragraphs.any((p) => p.contains(choice.text)),
            isTrue,
            reason: '${book.title} · ${excerpt.label}',
          );
          expect(choice.citation, contains(excerpt.location));
        }
        if (book.language != null) {
          final original = CatalogFullWork.original(key)!;
          expect(original.bookmarkKey, isNot(korean.bookmarkKey));
          expect(await original.load(), isNotEmpty);
        }
      }
      final bible = CatalogFullWork.translation('world-bible')!;
      expect(bible.otherVolumes.single.$1, '개역한글판 읽기');
    },
  );

  test('The five classics have separately credited Korean excerpts', () async {
    final korean = RegExp(r'[가-힣]');
    final works = representativeWorldWorks.where(
      (work) => classicEndings.containsKey(work.key),
    );
    expect(works, hasLength(5));
    for (final work in works) {
      final passages = worldShelfPassages(work).take(8);
      expect(passages, hasLength(8), reason: work.title);
      expect(passages.map((passage) => passage.text).toSet(), hasLength(8));
      for (final passage in passages) {
        expect(passage.text, matches(korean));
        expect(passage.scene, isNotEmpty);
        expect(
          shelfPassageCitation(work.citation, passage),
          contains('직접 번역 · https://'),
        );
      }
      expect(CatalogFullWork.original(work.key)?.language, isNotNull);
      expect(
        CatalogFullWork.translation(work.key),
        work.key == 'world-mencius' ? isNull : isNotNull,
      );
    }

    final quixote = await CatalogFullWork.original('world-don-quixote')!.load();
    expect(quixote[52].title, startsWith('1부 52장'));
    expect(quixote[53].title, '2부 머리말');
    expect(quixote.last.title, startsWith('2부 74장'));
    final diary = await CatalogFullWork.original('world-nanjung-ilgi')!.load();
    final koreanDiary = await CatalogFullWork.translation(
      'world-nanjung-ilgi',
    )!.load();
    expect(koreanDiary.map((c) => c.title), diary.map((c) => c.title));
    expect(
      koreanDiary.map((c) => c.paragraphs.length),
      diary.map((c) => c.paragraphs.length),
    );
    for (final chapter in koreanDiary) {
      expect(chapter.paragraphs, everyElement(matches(korean)));
    }
    expect(diary.map((chapter) => chapter.title.split('년').first), [
      for (var year = 1592; year <= 1598; year++) '$year',
    ]);
  });

  test(
    'Edition identity and chapter order survive a different content reader',
    () async {
      final bundled = CatalogFullWork.original('world-don-quixote')!;
      final edition = bundled.edition!;
      final responses = {
        for (final part in edition.parts) part.key: Completer<String>(),
      };
      final requested = <String>[];
      final replacement = CatalogFullWork.fromEdition(
        edition,
        readPart: (requestedEdition, part) {
          expect(requestedEdition.key, 'world-don-quixote/original');
          requested.add(part.key);
          return responses[part.key]!.future;
        },
      );
      final loading = replacement.load();
      expect(requested, ['original-don-quixote-1', 'original-don-quixote-2']);
      responses['original-don-quixote-2']!.complete(
        '[{"title":"2부","paragraphs":["다음 장"]}]',
      );
      responses['original-don-quixote-1']!.complete(
        '[{"title":"1부","paragraphs":["첫 장"],"illustrations":{"0":"world-shelf-don-quixote.webp"}}]',
      );
      final chapters = await loading;
      expect(chapters.map((chapter) => chapter.title), ['1부', '2부']);
      expect(chapters.first.illustrations, {
        0: 'assets/images/world-shelf-don-quixote.webp',
      });
      expect(replacement.bookmarkKey, bundled.bookmarkKey);
      expect(replacement.citation, bundled.citation);
    },
  );

  test('An invalid volume fails the complete edition read', () async {
    final edition = CatalogWorkEdition.original('world-don-quixote')!;
    final work = CatalogFullWork.fromEdition(
      edition,
      readPart: (edition, part) async => part == edition.parts.first
          ? '[{"title":"1부","paragraphs":["첫 장"]}]'
          : '[]',
    );
    await expectLater(work.load(), throwsFormatException);
  });

  test('A corrected translation restores the older bookmark once', () async {
    final work = CatalogFullWork.translation('world-hometown-lu-xun')!;
    final bookmarks = _Bookmarks();
    final revisions = work.textRevisions;
    final old = (chapter: 0, offset: 8400, fontSize: 21.0);
    await bookmarks.save(work.bookmarkKey, old);

    final restored = await bookmarks.loadPosition(work.bookmarkKey, revisions);
    final updatedText = (await work.load()).single.paragraphs.join('\n\n');
    expect(restored, (
      chapter: 0,
      offset: updatedText.indexOf('나는 누워 배 밑으로 흐르는 물소리를 들었다.'),
      fontSize: 21.0,
    ));
    expect(restored!.offset, 8406);

    await bookmarks.save(
      revisions.positionKey(work.bookmarkKey, revisions.currentVersion),
      restored,
    );
    expect(await bookmarks.loadPosition(work.bookmarkKey, revisions), restored);
    expect(await bookmarks.load(work.bookmarkKey), old);
    expect(
      await bookmarks.loadPosition(
        CatalogFullWork.original('world-hometown-lu-xun')!.bookmarkKey,
        CatalogFullWork.original('world-hometown-lu-xun')!.textRevisions,
      ),
      isNull,
    );
  });

  test(
    'A revised outside translation retains its credit and license',
    () async {
      final work = CatalogFullWork.translation('world-happy-prince')!;
      final text = (await work.load()).single.paragraphs;

      expect(work.source.toString(), 'https://lib.txid.uk/book/24259');
      expect(work.citation, contains('서원득(다오컨설팅)'));
      expect(work.citation, contains('두 대목을 교정'));
      expect(
        work.license.toString(),
        'https://creativecommons.org/licenses/by/4.0/deed.ko',
      );
      expect(text[10], contains('집에 있는 걸 좋아하는 건 알겠어'));
      expect(text[34], contains('궁정 무도회'));
    },
  );

  test(
    'Alice preserves the licensed edition and revised reading position',
    () async {
      const key = 'translated-novel-23000';
      final translation = CatalogFullWork.translation(key)!;
      final chapters = await translation.load();
      final bookmarks = _Bookmarks();

      expect(translation.citation, contains('Dao Consulting (lib.txid.uk)'));
      expect(translation.citation, contains('머리시와 열두 장을 원문과 대조'));
      expect(
        translation.license.toString(),
        'https://creativecommons.org/licenses/by/4.0/deed.ko',
      );
      expect(chapters, hasLength(13));
      expect(chapters.expand((chapter) => chapter.paragraphs), hasLength(798));
      expect(chapters[0].paragraphs[2], contains('일 분에 한 번보다 더 자주'));
      expect(chapters[3].paragraphs[3], contains('영국인들은 곧 그에게 굴복하였다'));
      expect(chapters[8].paragraphs[19], contains('아직 어린아이잖소'));
      expect(chapters[12].paragraphs[56], contains('형을 먼저 선고하고, 평결은 나중이다'));

      await bookmarks.save(translation.bookmarkKey, (
        chapter: 8,
        offset: 2306,
        fontSize: 20,
      ));
      final restored = await bookmarks.loadPosition(
        translation.bookmarkKey,
        translation.textRevisions,
      );
      expect(restored, (
        chapter: 8,
        offset: chapters[8].paragraphs
            .join('\n\n')
            .indexOf(chapters[8].paragraphs[22]),
        fontSize: 20,
      ));
      expect(restored!.offset, 2314);
      final original = CatalogFullWork.original(key)!;
      expect(original.textRevisions.currentVersion, 1);
      expect(
        await bookmarks.loadPosition(
          original.bookmarkKey,
          original.textRevisions,
        ),
        isNull,
      );
    },
  );

  test(
    'The first Holmes story has reviewed excerpts and preserves bookmarks',
    () async {
      const key = 'translated-novel-23022';
      final translation = CatalogFullWork.translation(key)!;
      final original = CatalogFullWork.original(key)!;
      final chapters = await translation.load();
      final first = chapters.first;
      final text = first.paragraphs.join('\n\n');
      final work = representativeWorldWorks.singleWhere(
        (work) => work.key == key,
      );
      final passages = worldShelfPassages(
        work,
      ).where((passage) => passage.label.startsWith('보헤미아의 스캔들'));

      expect(chapters, hasLength(12));
      expect(first.paragraphs, hasLength(263));
      expect(first.paragraphs[138], contains('열한 시 삼십오 분'));
      expect(first.paragraphs[33], contains('received를 문장 맨 끝'));
      expect(first.illustrations.keys, unorderedEquals([1, 14]));
      expect(translation.citation, contains('〈보헤미아 스캔들〉부터 〈구릿빛 너도밤나무〉까지'));
      expect(translation.license.toString(), contains('/licenses/by/4.0/'));
      expect(passages, hasLength(4));

      for (final passage in passages) {
        final credit = shelfPassageCitation(work.citation, passage);
        expect(credit, contains('Dao Consulting'));
        expect(credit, contains('쓰는 인간 교정'));
        expect(
          text,
          contains(
            passage.text
                .replaceFirst(RegExp(r'^“'), '')
                .replaceFirst(RegExp(r'”$'), ''),
          ),
        );
        expect(
          catalogOpeningChapter(translation, chapters, (
            text: passage.text,
            citation: credit,
          )),
          0,
        );
      }
      expect(
        passageIllustration(
          passages.first.text,
          shelfPassageCitation(work.citation, passages.first),
        ),
        endsWith('catalog-novel-23022-0.webp'),
      );

      final bookmarks = _Bookmarks();
      await bookmarks.save(translation.bookmarkKey, (
        chapter: 0,
        offset: 20491,
        fontSize: 20,
      ));
      expect(
        await bookmarks.loadPosition(
          translation.bookmarkKey,
          translation.textRevisions,
        ),
        (chapter: 0, offset: text.indexOf(first.paragraphs[218]), fontSize: 20),
      );
      await bookmarks.save(translation.bookmarkKey, (
        chapter: 8,
        offset: 300,
        fontSize: 20,
      ));
      expect(
        await bookmarks.loadPosition(
          translation.bookmarkKey,
          translation.textRevisions,
        ),
        (chapter: 8, offset: 300, fontSize: 20),
      );
      expect(original.textRevisions.currentVersion, 1);
      expect(translation.textRevisions.currentVersion, 13);
    },
  );

  test(
    'Holmes stories two through twelve keep excerpts and earlier bookmarks',
    () async {
      const key = 'translated-novel-23022';
      final korean = CatalogFullWork.translation(key)!;
      final english = CatalogFullWork.original(key)!;
      final koreanChapters = await korean.load();
      final englishChapters = await english.load();
      final copperBeeches = koreanChapters[11];
      expect(copperBeeches.title, '구릿빛 너도밤나무');
      expect(copperBeeches.paragraphs, hasLength(214));
      expect(englishChapters[11].paragraphs, hasLength(211));
      expect(copperBeeches.paragraphs[62], contains('석 달에 30파운드, 곧 연 120파운드'));
      expect(copperBeeches.paragraphs[120], contains('잘 짠 고급 모직'));
      expect(copperBeeches.paragraphs[120], contains('등받이가 창을 향한 의자'));
      expect(copperBeeches.paragraphs[122], contains('거울 조각을 손수건에 감춰'));
      expect(copperBeeches.paragraphs[146], contains('천창'));
      expect(copperBeeches.paragraphs[203], contains('심한 열병을 앓고 여섯 주'));
      expect(copperBeeches.paragraphs[213], contains('월솔의 사립학교 교장'));
      final berylCoronet = koreanChapters[10];
      expect(berylCoronet.title, '녹주석 보관');
      expect(berylCoronet.paragraphs, hasLength(222));
      expect(englishChapters[10].paragraphs, hasLength(222));
      expect(berylCoronet.paragraphs[27], contains('녹주석이 서른아홉 개'));
      expect(berylCoronet.paragraphs[66], contains('녹주석 세 개가 박힌 금테'));
      expect(berylCoronet.paragraphs[136], contains('나무 의족'));
      expect(berylCoronet.paragraphs[146], contains('서른여섯 개의 보석'));
      expect(berylCoronet.paragraphs[189], contains('4,000파운드'));
      expect(berylCoronet.paragraphs[212], contains('둥근 걸 보니 나무 의족'));
      expect(berylCoronet.paragraphs[213], contains('장화 자국 위에 맨발 자국'));
      final engineersThumb = koreanChapters[8];
      final nobleBachelor = koreanChapters[9];
      expect(nobleBachelor.title, '귀족 독신자의 모험');
      expect(nobleBachelor.paragraphs, hasLength(228));
      expect(englishChapters[9].paragraphs, hasLength(226));
      expect(nobleBachelor.paragraphs[18], contains('로버트 세인트사이먼'));
      expect(nobleBachelor.paragraphs[92], contains('제의실'));
      expect(nobleBachelor.paragraphs[106], contains('남의 광구를 가로챈다'));
      expect(nobleBachelor.paragraphs[167], contains('F. H. M.'));
      expect(nobleBachelor.paragraphs[175], contains('10월 4일. 객실 8실링'));
      expect(nobleBachelor.paragraphs[218], '⁂');
      expect(nobleBachelor.paragraphs[221], contains('남의 광구를 가로챈다'));
      expect(nobleBachelor.paragraphs[225], contains('고든 광장 226번지'));
      expect(engineersThumb.title, '기술자의 엄지손가락');
      expect(engineersThumb.paragraphs, hasLength(176));
      expect(englishChapters[8].paragraphs, hasLength(176));
      expect(engineersThumb.paragraphs[2], contains('열차 차장'));
      expect(engineersThumb.paragraphs[67], contains('밤 11시 15분'));
      expect(engineersThumb.paragraphs[87], contains('역을 옮겨 다른 열차'));
      expect(engineersThumb.paragraphs[95], contains('불투명 유리'));
      expect(engineersThumb.paragraphs[115], contains('고무 패킹'));
      expect(engineersThumb.paragraphs[134], contains('실종. 이달 9일'));
      expect(engineersThumb.paragraphs[155], contains('6마일 가서 6마일 돌아온'));
      expect(engineersThumb.paragraphs[172], contains('지상 3층의 창턱'));
      final speckledBand = koreanChapters[7];
      expect(speckledBand.title, '얼룩무늬 띠의 모험');
      expect(speckledBand.paragraphs, hasLength(254));
      expect(speckledBand.paragraphs[16], contains('여섯 시 이십 분'));
      expect(speckledBand.paragraphs[63], contains('밴드(band)'));
      expect(speckledBand.paragraphs[115], contains('칠백오십 파운드를 넘지 않아'));
      expect(speckledBand.paragraphs[151], contains('이어지는 철사'));
      expect(
        speckledBand.illustrations[194],
        endsWith('catalog-novel-23022-4.webp'),
      );
      final blueCarbuncle = koreanChapters[6];
      expect(blueCarbuncle.title, '푸른 카벙클의 모험');
      expect(blueCarbuncle.paragraphs, hasLength(214));
      expect(blueCarbuncle.paragraphs[60], contains('코스모폴리탄 호텔 보석 도난 사건'));
      expect(blueCarbuncle.paragraphs[140], contains('거래 내역을 찾을 쪽수'));
      expect(blueCarbuncle.paragraphs[145], contains('7실링 6펜스에 매입'));
      expect(blueCarbuncle.paragraphs[147], contains('12실링에 판매'));
      expect(
        blueCarbuncle.illustrations[0],
        endsWith('catalog-novel-23022-3.webp'),
      );
      final work = representativeWorldWorks.singleWhere(
        (work) => work.key == key,
      );
      final revisions = korean.textRevisions;
      final bookmarks = _Bookmarks();
      expect(revisions.migrateOffset(18643, chapter: 7, from: 8), 18627);
      const stories = [
        (1, '붉은 머리 연맹', 12888, 12775, 136, 2),
        (2, '신원 확인 사건', 14418, 14379, 115, 2),
        (3, '보스콤 계곡의 미스터리', 19953, 19222, 174, 3),
        (4, '다섯 개의 오렌지 씨앗', 13593, 12872, 116, 4),
        (5, '입술 비뚤어진 사나이', 15270, 14805, 114, 5),
        (6, '푸른 카벙클', 11403, 10219, 99, 6),
        (7, '얼룩무늬 띠', 19554, 18627, 202, 7),
        (8, '기술자의 엄지손가락', 19327, 17120, 155, 9),
        (9, '귀족 독신자', 13216, 11763, 171, 10),
        (10, '녹주석 보관', 15587, 13591, 156, 11),
        (11, '구릿빛 너도밤나무', 18181, 15733, 146, 12),
      ];

      for (final (chapter, title, oldOffset, newOffset, paragraph, version)
          in stories) {
        final paragraphs = koreanChapters[chapter].paragraphs;
        final text = paragraphs.join('\n\n');
        final excerpts = worldShelfPassages(
          work,
        ).where((passage) => passage.label.startsWith('$title · '));
        expect(excerpts, hasLength(3));
        for (final passage in excerpts) {
          final citation = shelfPassageCitation(work.citation, passage);
          expect(citation, contains('쓰는 인간 교정'));
          expect(text, contains(passage.text.replaceFirst(RegExp(r'”$'), '')));
          final opening = (text: passage.text, citation: citation);
          expect(
            catalogOpeningChapter(korean, koreanChapters, opening),
            chapter,
          );
          expect(
            catalogOpeningChapter(english, englishChapters, opening),
            chapter,
          );
          final artFile = switch (passage.label) {
            '붉은 머리 연맹 · 기이한 공고' => 'catalog-novel-23022-2.webp',
            '푸른 카벙클 · 낡은 모자' => 'catalog-novel-23022-3.webp',
            '얼룩무늬 띠 · 사건의 단서' => 'catalog-novel-23022-4.webp',
            _ => null,
          };
          if (artFile != null) {
            expect(
              passageIllustration(passage.text, citation),
              endsWith(artFile),
            );
          }
        }

        final oldKey = revisions.positionKey(korean.bookmarkKey, version);
        final oldBookmark = (
          chapter: chapter,
          offset: oldOffset,
          fontSize: 20.0,
        );
        await bookmarks.save(oldKey, oldBookmark);
        expect(text.indexOf(paragraphs[paragraph]), newOffset);
        expect(await bookmarks.loadPosition(korean.bookmarkKey, revisions), (
          chapter: chapter,
          offset: newOffset,
          fontSize: 20.0,
        ));
        expect(await bookmarks.load(oldKey), oldBookmark);
      }
    },
  );

  test(
    'Daddy-Long-Legs preserves all letters and their reading position',
    () async {
      const key = 'world-daddy-long-legs';
      final translation = CatalogFullWork.translation(key)!;
      final original = CatalogFullWork.original(key)!;
      final korean = await translation.load();
      final english = await original.load();

      expect(translation.isAutomaticTranslation, isFalse);
      expect(translation.citation, '쓰는 인간 한국어 번역 · Project Gutenberg 157');
      expect(
        translation.bookmarkKey,
        original.source.replace(fragment: 'korean-translation'),
      );
      expect(original.textRevisions.currentVersion, 1);
      expect(korean, hasLength(89));
      for (var index = 0; index < korean.length; index++) {
        expect(
          korean[index].paragraphs,
          hasLength(english[index].paragraphs.length),
        );
      }
      expect(korean.first.paragraphs[1], contains('고아원에서 제일 나이가 많다는'));
      expect(korean[74].paragraphs.last, contains('맥브라이드 야영지에서 주워 온 네잎클로버'));
      expect(korean.last.paragraphs[12], contains('내가 키다리 아저씨라는 걸 정말 몰랐니?'));
      expect(korean.last.paragraphs.last, contains('제가 쓴 첫 연애편지예요'));

      final bookmarks = _Bookmarks();
      await bookmarks.save(translation.bookmarkKey, (
        chapter: 88,
        offset: 2793,
        fontSize: 20,
      ));
      expect(
        await bookmarks.loadPosition(
          translation.bookmarkKey,
          translation.textRevisions,
        ),
        (
          chapter: 88,
          offset: korean.last.paragraphs
              .join('\n\n')
              .indexOf(korean.last.paragraphs[13]),
          fontSize: 20,
        ),
      );
    },
  );

  test(
    'The Secret Garden restores both letters and reading positions',
    () async {
      const key = 'shorts-novel-secret-garden';
      final translation = CatalogFullWork.translation(key)!;
      final original = CatalogFullWork.original(key)!;
      final korean = await translation.load();
      final english = await original.load();

      expect(translation.isAutomaticTranslation, isFalse);
      expect(
        translation.citation,
        startsWith('쓰는 인간 한국어 번역 · Project Gutenberg 17396'),
      );
      expect(
        translation.bookmarkKey,
        original.source.replace(fragment: 'korean-translation'),
      );
      expect(english, hasLength(27));
      expect(korean, hasLength(27));
      expect(korean.expand((chapter) => chapter.paragraphs), hasLength(2130));
      for (var index = 0; index < korean.length; index++) {
        expect(
          korean[index].paragraphs,
          hasLength(english[index].paragraphs.length),
        );
      }

      expect(english[8].paragraphs[57], contains('My Dear Dickon:'));
      expect(english[8].paragraphs[57], contains('Martha Phœbe Sowerby'));
      expect(english[26].paragraphs[24], contains('Dear Sir:'));
      expect(english[26].paragraphs[24], contains('Your obedient servant,'));
      expect(korean[8].paragraphs[57], contains('마사 피비 사워비'));
      expect(korean[26].paragraphs[24], contains('크레이븐 어른께'));
      expect(korean[26].paragraphs[24], contains('수전 사워비'));
      expect(korean.last.paragraphs.last, endsWith('바로 콜린 도련님이었다!'));

      final bookmarks = _Bookmarks();
      for (final (edition, chapters, offset) in [
        (original, english, 13641),
        (translation, korean, 6859),
      ]) {
        final paragraphs = chapters[8].paragraphs;
        await bookmarks.save(edition.bookmarkKey, (
          chapter: 8,
          offset: offset,
          fontSize: 20,
        ));
        expect(
          await bookmarks.loadPosition(
            edition.bookmarkKey,
            edition.textRevisions,
          ),
          (
            chapter: 8,
            offset: paragraphs.take(58).join('\n\n').length + 2,
            fontSize: 20,
          ),
        );
      }
    },
  );

  test(
    'Anne preserves its licensed edition and existing reading position',
    () async {
      const key = 'world-anne-of-green-gables';
      final original = CatalogFullWork.original(key)!;
      final translation = CatalogFullWork.translation(key)!;
      final korean = await translation.load();

      expect(korean, hasLength(38));
      expect(korean.expand((chapter) => chapter.paragraphs), hasLength(1802));
      expect(original.textRevisions.currentVersion, 1);
      expect(translation.license?.path, '/licenses/by/4.0/deed.ko');
      expect(
        translation.bookmarkKey.toString(),
        'https://lib.txid.uk/book/23625',
      );
      expect(translation.citation, contains('서른여덟 장을 원문과 대조'));
      expect(korean[14].paragraphs[48], contains('앤 셜리(Ann Shirley)'));
      expect(korean[16].paragraphs[39], contains('주목!'));
      expect(korean.last.title, 'XXXVIII · 길이 굽는 곳');

      final bookmarks = _Bookmarks();
      await bookmarks.save(translation.bookmarkKey, (
        chapter: 14,
        offset: 8383,
        fontSize: 20,
      ));
      expect(
        await bookmarks.loadPosition(
          translation.bookmarkKey,
          translation.textRevisions,
        ),
        (
          chapter: 14,
          offset: korean[14].paragraphs.take(48).join('\n\n').length + 2,
          fontSize: 20,
        ),
      );
    },
  );

  test(
    'Heidi preserves both volumes and the Korean reading position',
    () async {
      const key = 'world-heidi';
      final original = CatalogFullWork.original(key)!;
      final translation = CatalogFullWork.translation(key)!;
      final german = await original.load();
      final korean = await translation.load();

      expect(translation.isAutomaticTranslation, isFalse);
      expect(
        translation.citation,
        '쓰는 인간 한국어 번역 · Project Gutenberg 7511·7512 · 1부와 2부',
      );
      expect(
        translation.bookmarkKey,
        original.source.replace(fragment: 'korean-translation'),
      );
      expect(original.textRevisions.currentVersion, 1);
      expect(korean, hasLength(23));
      expect(korean.expand((chapter) => chapter.paragraphs), hasLength(1541));
      for (var index = 0; index < korean.length; index++) {
        expect(
          korean[index].paragraphs,
          hasLength(german[index].paragraphs.length),
        );
      }
      expect(korean.first.paragraphs[4], contains('더워요'));
      expect(korean[13].paragraphs[13].split('\n'), hasLength(5));
      expect(korean[13].paragraphs[13], startsWith('“금빛 해는'));
      expect(korean[14].title, '2부 · 여행 채비');
      expect(korean.last.paragraphs.last, contains('찬양하고 감사하는 노래'));

      final bookmarks = _Bookmarks();
      await bookmarks.save(translation.bookmarkKey, (
        chapter: 13,
        offset: 2474,
        fontSize: 20,
      ));
      expect(
        await bookmarks.loadPosition(
          translation.bookmarkKey,
          translation.textRevisions,
        ),
        (
          chapter: 13,
          offset: korean[13].paragraphs.take(26).join('\n\n').length + 2,
          fontSize: 20,
        ),
      );
    },
  );

  test('Eighty Days preserves both editions and Korean bookmarks', () async {
    const key = 'world-eighty-days';
    final original = CatalogFullWork.original(key)!;
    final translation = CatalogFullWork.translation(key)!;
    final french = await original.load();
    final korean = await translation.load();

    expect(french, hasLength(37));
    expect(korean, hasLength(37));
    expect(french.expand((chapter) => chapter.paragraphs), hasLength(1985));
    expect(korean.expand((chapter) => chapter.paragraphs), hasLength(1651));
    expect(original.textRevisions.currentVersion, 1);
    expect(
      translation.bookmarkKey.toString(),
      'https://lib.txid.uk/book/23054',
    );
    expect(translation.license?.path, '/licenses/by/4.0/deed.ko');
    expect(translation.citation, contains('프랑스어 원문과 대조해 교정'));
    expect(korean[2].paragraphs[59], contains('1,920'));
    expect(korean[6].paragraphs[39], allOf(contains('수요일'), contains('리버풀')));
    expect(korean[16].paragraphs[10], contains('망고스틴'));
    expect(korean[25].paragraphs[19], contains('오후 세 시'));
    expect(korean[32].paragraphs[29], contains('770해리'));
    expect(korean[33].paragraphs[10], contains('2분 빠른'));
    expect(korean[35].paragraphs[7], contains('여덟 시 25분'));

    final bookmarks = _Bookmarks();
    for (final (chapter, paragraph, oldOffset) in [
      (6, 39, 1791),
      (25, 19, 3246),
    ]) {
      await bookmarks.save(translation.bookmarkKey, (
        chapter: chapter,
        offset: oldOffset,
        fontSize: 20,
      ));
      expect(
        await bookmarks.loadPosition(
          translation.bookmarkKey,
          translation.textRevisions,
        ),
        (
          chapter: chapter,
          offset:
              korean[chapter].paragraphs.take(paragraph).join('\n\n').length +
              2,
          fontSize: 20,
        ),
      );
    }
  });

  test(
    'Pinocchio restores the circus poster and both reading positions',
    () async {
      const key = 'world-pinocchio';
      final original = CatalogFullWork.original(key)!;
      final translation = CatalogFullWork.translation(key)!;
      final italian = await original.load();
      final korean = await translation.load();

      expect(italian, hasLength(36));
      expect(korean, hasLength(36));
      expect(italian.expand((chapter) => chapter.paragraphs), hasLength(1749));
      expect(korean.expand((chapter) => chapter.paragraphs), hasLength(1749));
      expect(translation.isAutomaticTranslation, isFalse);
      expect(translation.citation, contains('쓰는 인간 한국어 번역'));
      expect(translation.citation, contains('Project Gutenberg 52484'));
      expect(
        translation.bookmarkKey,
        original.source.replace(fragment: 'korean-translation'),
      );
      expect(korean[1].title, contains('공중제비'));
      expect(korean[22].paragraphs[3].split('\n'), hasLength(5));
      expect(italian[32].paragraphs[26], contains('LA STELLA DELLA DANZA'));
      expect(korean[32].paragraphs[26], contains('춤의 별'));
      expect(korean[35].paragraphs[124], contains('금화 마흔 닢'));
      expect(korean.last.paragraphs.last, contains('반듯한 아이가 되어'));

      final bookmarks = _Bookmarks();
      for (final (edition, chapters, previousOffset) in [
        (original, italian, 5045),
        (translation, korean, 2514),
      ]) {
        await bookmarks.save(edition.bookmarkKey, (
          chapter: 32,
          offset: previousOffset,
          fontSize: 20,
        ));
        expect(
          await bookmarks.loadPosition(
            edition.bookmarkKey,
            edition.textRevisions,
          ),
          (
            chapter: 32,
            offset: chapters[32].paragraphs.take(27).join('\n\n').length + 2,
            fontSize: 20,
          ),
        );
      }
    },
  );

  test('The Wizard of Oz retains credit and bookmarks after review', () async {
    const key = 'shorts-novel-wizard-of-oz';
    final original = CatalogFullWork.original(key)!;
    final translation = CatalogFullWork.translation(key)!;
    final korean = await translation.load();

    expect(korean, hasLength(25));
    expect(korean.expand((chapter) => chapter.paragraphs), hasLength(1109));
    expect(original.textRevisions.currentVersion, 1);
    expect(translation.citation, contains('서문과 스물네 장을 원문과 대조'));
    expect(
      translation.license.toString(),
      'https://creativecommons.org/licenses/by/4.0/deed.ko',
    );
    expect(korean[11].paragraphs.first, contains('초록 대리석을 깐 보도를 걸었는데'));
    expect(korean[12].paragraphs[52], startsWith('하지만 원숭이들은 도로시에게'));
    expect(korean[21].paragraphs.first, contains('진흙 구덩이가 보이지 않아'));
    expect(korean.last.paragraphs.last, contains('다시 집에 오게 되어서 정말 기뻐요'));

    final bookmarks = _Bookmarks();
    await bookmarks.save(translation.bookmarkKey, (
      chapter: 11,
      offset: 1992,
      fontSize: 21,
    ));
    expect(
      await bookmarks.loadPosition(
        translation.bookmarkKey,
        translation.textRevisions,
      ),
      (
        chapter: 11,
        offset: korean[11].paragraphs
            .join('\n\n')
            .indexOf(korean[11].paragraphs[16]),
        fontSize: 21,
      ),
    );
  });

  test(
    'Treasure Island preserves its full edition and old bookmarks',
    () async {
      const key = 'world-treasure-island';
      final original = CatalogFullWork.original(key)!;
      final translation = CatalogFullWork.translation(key)!;
      final korean = await translation.load();

      expect(korean, hasLength(37));
      expect(korean.expand((chapter) => chapter.paragraphs), hasLength(1401));
      expect(original.textRevisions.currentVersion, 1);
      expect(
        translation.bookmarkKey.toString(),
        'https://lib.txid.uk/book/23053',
      );
      expect(original.bookmarkKey, isNot(translation.bookmarkKey));
      expect(translation.citation, contains('서른네 장과 각주를 원문과 대조'));
      expect(translation.license?.path, '/licenses/by/4.0/deed.ko');
      expect(korean[5].paragraphs[16], contains('항해용 사분의 한 점'));
      expect(korean[11].paragraphs[20], contains('8레알 은화'));
      expect(korean[28].title, '제27장 · 8레알 은화');
      expect(
        RegExp('8레알 은화').allMatches(korean[28].paragraphs[27]),
        hasLength(5),
      );
      expect(korean[35].paragraphs.last, endsWith('“8레알 은화! 8레알 은화!”'));

      final bookmarks = _Bookmarks();
      await bookmarks.save(translation.bookmarkKey, (
        chapter: 5,
        offset: 4349,
        fontSize: 21.0,
      ));
      expect(
        await bookmarks.loadPosition(
          translation.bookmarkKey,
          translation.textRevisions,
        ),
        (
          chapter: 5,
          offset: korean[5].paragraphs
              .take(20)
              .fold(0, (offset, paragraph) => offset + paragraph.length + 2),
          fontSize: 21.0,
        ),
      );
    },
  );

  test(
    'Christmas Carol restores its song and both reading positions',
    () async {
      const key = 'shorts-novel-christmas-carol';
      final original = CatalogFullWork.original(key)!;
      final translation = CatalogFullWork.translation(key)!;
      final bookmarks = _Bookmarks();

      final english = await original.load();
      final korean = await translation.load();
      expect(english, hasLength(6));
      expect(korean, hasLength(5));
      expect(korean.expand((chapter) => chapter.paragraphs), hasLength(712));
      expect(
        english[1].paragraphs[66],
        contains('God bless you, merry gentleman!\nMay nothing you dismay!'),
      );
      expect(korean[0].paragraphs[68], contains('아무것도 당신을 슬프게 하지 않기를'));
      expect(korean[3].paragraphs[32], contains('악마가 마침내 제 사람을 데려갔다지'));
      expect(korean[4].paragraphs.last, contains('유령과의 교제만큼은 일절 삼가며'));
      expect(translation.citation, contains('다섯 악장을 원문과 대조'));
      expect(
        translation.license.toString(),
        'https://creativecommons.org/licenses/by/4.0/deed.ko',
      );

      await bookmarks.save(original.bookmarkKey, (
        chapter: 1,
        offset: 15178,
        fontSize: 19,
      ));
      await bookmarks.save(translation.bookmarkKey, (
        chapter: 3,
        offset: 2562,
        fontSize: 20,
      ));
      expect(
        await bookmarks.loadPosition(
          original.bookmarkKey,
          original.textRevisions,
        ),
        (
          chapter: 1,
          offset: english[1].paragraphs
              .join('\n\n')
              .indexOf(english[1].paragraphs[67]),
          fontSize: 19,
        ),
      );
      expect(
        await bookmarks.loadPosition(
          translation.bookmarkKey,
          translation.textRevisions,
        ),
        (
          chapter: 3,
          offset: korean[3].paragraphs
              .join('\n\n')
              .indexOf(korean[3].paragraphs[33]),
          fontSize: 20,
        ),
      );
    },
  );

  test('A retranslated chapter restores the same reading paragraph', () async {
    final work = CatalogFullWork.translation('world-what-men-live-by')!;
    final bookmarks = _Bookmarks();
    final chapters = await work.load();
    await bookmarks.save(work.bookmarkKey, (
      chapter: 8,
      offset: 265,
      fontSize: 21,
    ));

    expect(work.isAutomaticTranslation, isFalse);
    expect(chapters.expand((chapter) => chapter.paragraphs), hasLength(262));
    expect(chapters.first.paragraphs[7], contains('제 형제를 미워하는 이는 거짓말쟁이다'));
    final restored = await bookmarks.loadPosition(
      work.bookmarkKey,
      work.textRevisions,
    );
    expect(restored, (
      chapter: 8,
      offset: chapters[8].paragraphs.join('\n\n').indexOf('이튿날 아침 이웃을 보러'),
      fontSize: 21,
    ));
    expect(restored!.offset, 350);
  });

  test('Snow Queen restores the recurring verse in both editions', () async {
    const key = 'world-snow-queen';
    final original = CatalogFullWork.original(key)!;
    final translation = CatalogFullWork.translation(key)!;
    final bookmarks = _Bookmarks();
    for (final (work, verse) in [
      (original, 'Roserne voxe i Dale,\nDer faae vi Barn-Jesus i Tale'),
      (translation, '골짜기엔 장미가 자라네.\n거기서 아기 예수와 이야기하네'),
    ]) {
      final chapters = await work.load();
      expect(chapters, hasLength(7));
      expect(chapters.expand((chapter) => chapter.paragraphs), hasLength(187));
      expect(chapters[1].paragraphs[12], contains(verse));
      expect(chapters[6].paragraphs[4], contains(verse));
      expect(chapters[6].paragraphs[16], contains(verse));
      expect(work.isAutomaticTranslation, isFalse);
    }

    await bookmarks.save(original.bookmarkKey, (
      chapter: 6,
      offset: 6857,
      fontSize: 20,
    ));
    final restored = await bookmarks.loadPosition(
      original.bookmarkKey,
      original.textRevisions,
    );
    expect(restored, (chapter: 6, offset: 6965, fontSize: 20));
    expect(
      await bookmarks.loadPosition(
        translation.bookmarkKey,
        translation.textRevisions,
      ),
      isNull,
    );
  });

  test(
    'Galactic Railroad preserves manuscript gaps and the rescue scene',
    () async {
      const key = 'world-night-on-the-galactic-railroad';
      final work = CatalogFullWork.translation(key)!;
      final text = await work.load();
      expect(work.isAutomaticTranslation, isFalse);
      expect(text, hasLength(9));
      expect(text.expand((chapter) => chapter.paragraphs), hasLength(449));
      expect(text[1].title, '2. 인쇄소');
      expect(text[2].paragraphs[18], contains('〔이하 몇 글자 공백〕'));
      expect(text[8].paragraphs[138], contains('원고 한 장가량이 빠져 있음'));
      final rescue = text.last.paragraphs[201];
      expect(rescue, contains('캄파넬라가 곧바로 뛰어들었어'));
      expect(rescue, contains('자네리는 가토를 붙잡았어'));

      final bookmarks = _Bookmarks();
      await bookmarks.save(work.bookmarkKey, (
        chapter: 8,
        offset: 17790,
        fontSize: 20,
      ));
      final restored = await bookmarks.loadPosition(
        work.bookmarkKey,
        work.textRevisions,
      );
      expect(restored, (
        chapter: 8,
        offset: text.last.paragraphs.join('\n\n').indexOf(rescue),
        fontSize: 20,
      ));
    },
  );

  test(
    'Metamorphosis restores the reading position after retranslation',
    () async {
      final work = CatalogFullWork.translation('world-metamorphosis')!;
      final text = await work.load();
      expect(work.isAutomaticTranslation, isFalse);
      expect(text, hasLength(3));
      expect(text.expand((chapter) => chapter.paragraphs), hasLength(97));
      expect(text[0].paragraphs[6], contains('여섯 시 사십오 분'));
      expect(text[1].paragraphs[11], contains('음악원에 보내려는'));
      final lastNight = text.last.paragraphs[28];
      expect(lastNight, contains('새벽 세 시'));

      final bookmarks = _Bookmarks();
      await bookmarks.save(work.bookmarkKey, (
        chapter: 2,
        offset: 11872,
        fontSize: 20,
      ));
      final restored = await bookmarks.loadPosition(
        work.bookmarkKey,
        work.textRevisions,
      );
      expect(restored, (
        chapter: 2,
        offset: text.last.paragraphs.join('\n\n').indexOf(lastNight),
        fontSize: 20,
      ));
    },
  );

  test('Bilingual world works keep both complete editions', () async {
    final works = representativeWorldWorks.where(
      (work) =>
          !work.readingNote &&
          !classicEndings.containsKey(work.key) &&
          !restoredBooks.containsKey(work.key),
    );
    expect(works, hasLength(24));
    final korean = RegExp(r'[가-힣]');
    for (final work in works) {
      final source = CatalogFullWork.original(work.key)!;
      final koreanEdition = CatalogFullWork.translation(work.key)!;
      expect(koreanEdition.bookmarkKey, isNot(source.bookmarkKey));
      final original = await source.load();
      final translated = await koreanEdition.load();
      expect(translated, isNotEmpty, reason: work.title);
      for (final chapter in translated) {
        expect(chapter.paragraphs, isNotEmpty, reason: work.title);
        expect(
          chapter.paragraphs.any(korean.hasMatch),
          isTrue,
          reason: '${work.title} ${chapter.title}',
        );
        expect(
          chapter.illustrations.keys,
          everyElement(inInclusiveRange(0, chapter.paragraphs.length - 1)),
          reason: work.title,
        );
      }
      expect(koreanEdition.isAutomaticTranslation, isFalse, reason: work.title);
      if (koreanEdition.source != source.source) continue;
      expect(translated, hasLength(original.length), reason: work.title);
      for (var chapter = 0; chapter < original.length; chapter++) {
        expect(
          translated[chapter].paragraphs,
          hasLength(original[chapter].paragraphs.length),
          reason: '${work.title} ${chapter + 1}',
        );
        expect(
          translated[chapter].illustrations,
          original[chapter].illustrations,
          reason: work.title,
        );
      }
    }
    expect(CatalogFullWork.original('world-the-little-prince'), isNull);
    expect(CatalogFullWork.translation('world-the-little-prince'), isNull);
    expect(CatalogFullWork.original('world-demian'), isNull);
    expect(CatalogFullWork.translation('world-demian'), isNull);
  });

  test('The illustration keeps the end of its scene on the same page', () {
    final text = List.generate(17, (i) => '장면의 ${i + 1}번째 줄').join('\n');
    final chapter = FullWorkChapter(
      '첫 장',
      [text],
      illustrations: const {0: 'scene'},
    );
    final layout = CatalogReadingLayout(
      chapter,
      width: 300,
      height: 440,
      style: const TextStyle(fontSize: 18, height: 1.5),
      scaler: TextScaler.noScaling,
      direction: TextDirection.ltr,
    );
    final last = layout.pages.last;
    expect(last.illustration, 'scene');
    expect(layout.pageText(last).split('\n').length, greaterThan(3));
    expect(
      layout.pages.map((p) => layout.text.substring(p.start, p.end)).join(),
      text,
    );
  });

  test(
    'Pages preserve every character and the illustration in a long chapter',
    () {
      final paragraphs = List.generate(
        160,
        (index) => '第$index段。空を見上げる。📖 A new line follows the heading.',
      );
      final chapter = FullWorkChapter(
        'Chapter',
        paragraphs,
        illustrations: const {92: 'illustration'},
      );
      final layout = CatalogReadingLayout(
        chapter,
        width: 320,
        height: 430,
        style: const TextStyle(fontSize: 18, height: 1.75),
        scaler: TextScaler.noScaling,
        direction: TextDirection.ltr,
      );
      expect(layout.pages, hasLength(greaterThan(20)));
      expect(
        layout.pages
            .map((page) => layout.text.substring(page.start, page.end))
            .join(),
        paragraphs.join('\n\n'),
      );
      final lastSceneLetter = paragraphs.take(93).join('\n\n').length - 1;
      expect(
        layout.pages[layout.pageAt(lastSceneLetter)].illustration,
        'illustration',
      );
    },
  );

  testWidgets(
    'Switching editions restores the matching bookmark on one route',
    (tester) async {
      final source = Uri.parse('https://example.test/edition');
      final original = CatalogFullWork(
        '영어 원문',
        source,
        () async => const [
          FullWorkChapter('CHAPTER I.', ['Earlier English text.']),
          FullWorkChapter('Chapter II.', ['Saved English chapter.']),
        ],
        language: '영어',
      );
      final korean = CatalogFullWork(
        '한국어 번역',
        source,
        () async => const [
          FullWorkChapter('I', ['한국어에서 읽던 본문.']),
          FullWorkChapter('다음 장', ['다른 한국어 본문.']),
        ],
        bookmarkId: source.replace(fragment: 'korean'),
      );
      final bookmarks = _Bookmarks()
        ..data[original.bookmarkKey] = (chapter: 1, offset: 0, fontSize: 18)
        ..data[korean.bookmarkKey] = (chapter: 0, offset: 0, fontSize: 20);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CatalogEditionReader(
              initial: korean,
              alternate: original,
              reader: (work, controls) => CatalogFullWorkPage(
                title: '작품',
                author: '작가',
                work: work,
                editionControls: controls,
                bookmarks: bookmarks,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final edition = find.byKey(const ValueKey('full-work-edition'));
      final displayedSize = find.byKey(const ValueKey('full-work-font-size'));
      expect(find.text('한국어에서 읽던 본문.'), findsOneWidget);
      expect(find.byTooltip('읽기 도구').hitTestable(), findsNothing);
      await _openTools(tester);
      expect(edition.hitTestable(), findsOneWidget);
      expect(tester.widget<Text>(displayedSize).data, '20');
      await tester.tap(edition);
      await tester.pumpAndSettle();
      expect(find.text('Saved English chapter.'), findsOneWidget);
      expect(edition.hitTestable(), findsNothing);
      await _openContents(tester);
      expect(find.text('Chapter II.'), findsOneWidget);
      await tester.tap(find.text('Chapter II.'));
      await tester.pumpAndSettle();
      await _openTools(tester);
      expect(tester.widget<Text>(displayedSize).data, '18');
      await tester.tap(edition);
      await tester.pumpAndSettle();
      expect(find.text('한국어에서 읽던 본문.'), findsOneWidget);

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await _revealTools(tester);
      await _openTools(tester);
      final bigger = find.byTooltip('글자 크게');
      expect(tester.getSize(edition).shortestSide, greaterThanOrEqualTo(48));
      expect(tester.getSize(bigger), const Size(48, 48));
      expect(tester.widget<Text>(displayedSize).data, '20');
      expect(tester.takeException(), isNull);
    },
  );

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
          body: CatalogFullWorkPage(
            title: '작품 제목',
            author: '작가',
            work: work,
            bookmarks: _Bookmarks(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('첫 장의 본문'), findsOneWidget);
    await _openContents(tester);
    await tester.tap(find.text('2장').last);
    await tester.pumpAndSettle();
    expect(find.text('둘째 장의 본문'), findsOneWidget);
    expect(find.text('첫 장의 본문'), findsNothing);
    await _openTools(tester);
    expect(find.text('라이선스 보기'), findsOneWidget);
  });

  testWidgets(
    'Pages, chapter swipes, pinch and reopening use the same bookmark',
    (tester) async {
      tester.view.physicalSize = const Size(390, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = _Bookmarks();
      final paragraphs = List.generate(
        42,
        (i) => '${i + 1}번째 문단입니다. 책장을 넘기며 깊은 숲과 멀리 보이는 들판을 읽어요.',
      );
      final work = CatalogFullWork(
        '직접 번역',
        Uri.https('example.org', '/edition'),
        () async => [
          FullWorkChapter('첫 장', paragraphs),
          FullWorkChapter('둘째 장', ['둘째 장의 첫 문장.']),
        ],
      );
      Widget reader() => MaterialApp(
        home: Scaffold(
          body: CatalogFullWorkPage(
            title: '작품',
            author: '작가',
            work: work,
            bookmarks: store,
          ),
        ),
      );
      final page = find.byKey(const ValueKey('full-work-page'));
      final number = find.byKey(const ValueKey('full-work-page-number'));
      final text = find.descendant(
        of: find.byType(SelectionArea),
        matching: find.byType(Text),
      );
      await tester.pumpWidget(reader());
      await tester.pumpAndSettle();
      final chapter = find.byKey(const ValueKey('full-work-chapter'));
      await _revealTools(tester);
      expect(find.text('작품').hitTestable(), findsOneWidget);
      expect(tester.widget<Text>(chapter).data, '첫 장');
      expect(
        tester.widget<Text>(number).data,
        matches(r'^1 / (?:[2-9]|[1-9]\d+)쪽$'),
      );
      await tester.drag(page, const Offset(-112, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(number).data, startsWith('2 /'));
      final bookmark = store.data[work.source]!;
      expect(bookmark.offset, greaterThan(0));
      final anchorText = paragraphs
          .join('\n\n')
          .substring(bookmark.offset)
          .trimLeft()
          .substring(0, 8);
      final readingText = tester.widget<Text>(text).data;
      final readingBounds = tester.getRect(text);
      expect(readingText, contains(anchorText));
      await _toggleTools(tester);
      expect(find.byTooltip('읽기 도구').hitTestable(), findsNothing);
      expect(tester.widget<Text>(number).data, startsWith('2 /'));
      expect(tester.widget<Text>(text).data, readingText);
      expect(tester.getRect(text), readingBounds);
      expect(store.data[work.source], bookmark);
      final secondPageNumber = tester.widget<Text>(number).data!;
      expect(find.text('목차').hitTestable(), findsNothing);
      final contentsButton = find.byTooltip('목차').hitTestable();
      expect(
        tester.getSize(contentsButton).shortestSide,
        greaterThanOrEqualTo(48),
      );
      await _openContents(tester);
      final contents = find.byKey(const ValueKey('full-work-chapters'));
      expect(
        find.descendant(
          of: contents,
          matching: find.text('읽는 중 · $secondPageNumber'),
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(of: contents, matching: find.text('첫 장')),
      );
      await tester.pumpAndSettle();
      expect(store.data[work.source], bookmark);
      expect(tester.widget<Text>(number).data, secondPageNumber);
      expect(find.byTooltip('읽기 도구').hitTestable(), findsNothing);
      expect(tester.getRect(text), readingBounds);

      await tester.drag(page, const Offset(112, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(number).data, startsWith('1 /'));
      await tester.drag(page, const Offset(-112, 0));
      await tester.pumpAndSettle();
      expect(store.data[work.source], bookmark);

      await tester.drag(page, const Offset(0, -105));
      await tester.pumpAndSettle();
      expect(find.text('둘째 장의 첫 문장.'), findsOneWidget);
      expect(store.data[work.source]!.chapter, 1);
      expect(tester.widget<Text>(number).data, '1 / 1쪽');
      expect(tester.widget<Text>(number).semanticsLabel, contains('둘째 장'));

      await tester.drag(page, const Offset(0, 105));
      await tester.pumpAndSettle();
      expect(store.data[work.source], bookmark);
      expect(tester.widget<Text>(number).data, startsWith('2 /'));
      expect(tester.widget<Text>(text).data, readingText);
      final anchor = bookmark.offset;
      await _revealTools(tester);
      await _openTools(tester);
      final displayedSize = find.byKey(const ValueKey('full-work-font-size'));
      expect(tester.widget<Text>(displayedSize).data, '18');
      await tester.tap(find.byTooltip('글자 크게'));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(displayedSize).data, '20');
      expect(store.data[work.source], (
        chapter: 0,
        offset: anchor,
        fontSize: 20,
      ));
      await tester.tap(find.byTooltip('글자 작게'));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(displayedSize).data, '18');
      expect(store.data[work.source]!.offset, anchor);
      await _closePanel(tester);

      final origin = tester.getCenter(page);
      final left = await tester.startGesture(
        origin - const Offset(35, 0),
        pointer: 2,
      );
      final right = await tester.startGesture(
        origin + const Offset(35, 0),
        pointer: 3,
      );
      await left.moveBy(const Offset(-29, 0));
      await right.moveBy(const Offset(29, 0));
      await left.up();
      await right.up();
      await tester.pumpAndSettle();
      expect(store.data[work.source]!.offset, anchor);
      expect(tester.widget<Text>(text).style!.fontSize, greaterThan(18));
      final active = (await store.load(work.source))!;
      final activeText = tester.widget<Text>(text).data;
      final activeNumber = tester.widget<Text>(number).data;

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(reader());
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(text).style!.fontSize, active.fontSize);
      expect(tester.widget<Text>(number).data, activeNumber);
      expect(tester.widget<Text>(text).data, activeText);
      expect(find.byTooltip('읽기 도구').hitTestable(), findsNothing);
      expect(store.data[work.source], active);
    },
  );

  testWidgets('Page number opens contents and jumps to a typed chapter page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final source = Uri.https('example.org', '/chapter-page-jump');
    final bookmarks = _Bookmarks();
    final work = CatalogFullWork(
      '판본',
      source,
      () async => [
        FullWorkChapter(
          '긴 장',
          List.generate(48, (i) => '${i + 1}번째 문단. 창가에서 읽는 문장이 이어집니다.'),
        ),
      ],
    );
    Widget reader() => MaterialApp(
      home: CatalogFullWorkPage(
        title: '읽을 책',
        author: '작가',
        work: work,
        bookmarks: bookmarks,
      ),
    );
    final number = find.byKey(const ValueKey('full-work-page-number'));
    final input = find.byKey(const ValueKey('catalog-page-jump'));
    final go = find.widgetWithText(TextButton, '이동');

    await tester.pumpWidget(reader());
    await tester.pumpAndSettle();
    expect(find.text('목차'), findsNothing);
    expect(find.byTooltip('목차').hitTestable(), findsOneWidget);
    await _openContents(tester);

    await tester.enterText(input, '999');
    await tester.tap(go);
    await tester.pumpAndSettle();
    expect(find.textContaining('까지 입력해 주세요.'), findsOneWidget);
    expect(bookmarks.data, isEmpty);

    await tester.enterText(input, '3');
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(number).data, startsWith('3 /'));
    final anchor = bookmarks.data[source]!;
    expect(anchor.offset, greaterThan(0));

    expect(find.text('목차'), findsNothing);
    await _openContents(tester);
    await tester.enterText(input, '2');
    await tester.tap(find.byTooltip('작품 읽기로 돌아가기').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byTooltip('읽기 도구').hitTestable(), findsNothing);
    expect(tester.widget<Text>(number).data, startsWith('3 /'));
    expect(bookmarks.data[source], anchor);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(reader());
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(number).data, startsWith('3 /'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('An oversized line scrolls within the chapter', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 270);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = _Bookmarks();
    final source = Uri.https('example.org', '/oversized-line');
    await store.save(source, (chapter: 0, offset: 0, fontSize: 36));
    final work = CatalogFullWork(
      '판본',
      source,
      () async => const [
        FullWorkChapter('첫 장', ['첫 문장입니다.']),
        FullWorkChapter('다음 장', ['이 장은 아직 열지 않았어요.']),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(2.8)),
          child: child!,
        ),
        home: CatalogFullWorkPage(
          title: '책',
          author: '작가',
          work: work,
          bookmarks: store,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scroll = tester.state<ScrollableState>(
      find.descendant(of: _workPage, matching: find.byType(Scrollable)),
    );
    expect(scroll.position.maxScrollExtent, greaterThan(1));

    await tester.drag(_workPage, const Offset(0, -70));
    await tester.pumpAndSettle();
    expect(scroll.position.pixels, greaterThan(0));
    expect(store.data[source]?.chapter, 0);
    expect(find.text('다음 장'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Mobile reading tools leave the page and its last line in place',
    (tester) async {
      tester.view.physicalSize = const Size(390, 668);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 32, bottom: 20);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      final lines = List.generate(30, (index) => '이것은 ${index + 1}번째 줄입니다.');
      final work = CatalogFullWork(
        '판본 설명',
        Uri.https('example.org', '/novel'),
        () async => [
          FullWorkChapter('작품', [lines.join('\n')]),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CatalogFullWorkPage(
              title: '작품',
              author: '작가',
              work: work,
              cafeCover: 2,
              editionControls: (_, _) => const SizedBox(height: 48),
              allowUnderline: true,
              bookmarks: _Bookmarks(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byKey(const ValueKey('cafe-original-book'))),
        Offset.zero & const Size(390, 668),
      );
      final body = find.textContaining(lines.first);
      final text = tester.widget<Text>(body).data!;
      final paragraph = tester.renderObject<RenderParagraph>(body);
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: text.length),
      );
      expect(
        boxes.map((box) => box.top).toSet().length,
        greaterThanOrEqualTo(13),
      );
      final page = find.byKey(const ValueKey('full-work-page'));
      expect(find.text('구절 긋기'), findsNothing);
      final readingArea = tester.getRect(page);
      expect(readingArea.top, closeTo(32, 1));
      expect(readingArea.bottom, lessThanOrEqualTo(648));
      final textArea = tester.getRect(body);
      await _revealTools(tester);
      expect(tester.getRect(body), textArea);
      await _toggleTools(tester);
      expect(find.byTooltip('읽기 도구').hitTestable(), findsNothing);
      expect(tester.getRect(page), readingArea);
      expect(tester.getRect(body), textArea);
      expect(tester.widget<Text>(body).data, text);
      await _revealTools(tester);
      final footer = find.byTooltip('다음 쪽');
      expect(
        tester.getCenter(find.text('구절 긋기')).dy,
        closeTo(tester.getCenter(footer).dy, 1),
      );
      expect(tester.widget<Text>(body).style?.fontSize, 18);
      expect(tester.widget<Text>(body).style?.height, 1.75);
      expect(
        tester.getRect(body).bottom,
        lessThan(tester.getRect(page).bottom),
      );
      expect(find.text('판본 설명'), findsNothing);
      await _openTools(tester);
      expect(find.text('판본 설명'), findsOneWidget);
      await _closePanel(tester);
      expect(tester.widget<Text>(body).data, text);
      expect(tester.getRect(page), readingArea);
      final pageNumber = find.byKey(const ValueKey('full-work-page-number'));
      final number = tester.widget<Text>(pageNumber).data;
      await _toggleTools(tester);
      expect(pageNumber.hitTestable(), findsOneWidget);
      expect(tester.widget<Text>(pageNumber).data, number);
      await _revealTools(tester);
      expect(tester.widget<Text>(pageNumber).data, number);
      expect(tester.getRect(body), textArea);

      await tester.tap(find.text('구절 긋기'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('다음 쪽'), findsNothing);
      expect(find.byTooltip('긋기 끝내기'), findsOneWidget);
      final reader = tester.renderObject<RenderParagraph>(body);
      final lastLineStart = text.lastIndexOf('\n') + 1;
      Offset under(int offset) {
        final box = reader
            .getBoxesForSelection(
              TextSelection(baseOffset: offset, extentOffset: offset + 1),
            )
            .single;
        return reader.localToGlobal(
          Offset((box.left + box.right) / 2, box.bottom),
        );
      }

      final first = under(lastLineStart);
      final last = under(text.length - 2);
      expect(first.dy, greaterThan(tester.getCenter(page).dy));
      await tester.dragFrom(first, last - first);
      await tester.pumpAndSettle();
      expect(find.text('복사'), findsOneWidget);
      expect(tester.getRect(body), textArea);
      await tester.tap(find.byTooltip('긋기 끝내기'));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(pageNumber).data, number);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('A selected excerpt offers copy without an overflow menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const passage = '마음에 남은 문장을 그대로 옮겨 씁니다.';
    final work = CatalogFullWork(
      '판본',
      Uri.https('example.org', '/copy'),
      () async => const [
        FullWorkChapter('작품', [passage]),
      ],
    );
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    Future<void> verify({required bool cafe}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CatalogFullWorkPage(
              key: ValueKey(cafe),
              title: '작품',
              author: '작가',
              work: work,
              bookmarks: _Bookmarks(),
              collectLabel: '원문 담기',
              onCollect: (_, _) async => true,
              onTranscribe: (_, _) async => true,
              onPlaceOnDesk: cafe ? (_, _) async => true : null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text(passage),
      );
      final firstGlyph = paragraph
          .getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 1),
          )
          .single;
      final touch = await tester.startGesture(
        paragraph.localToGlobal(firstGlyph.toRect().center),
      );
      const held = Duration(milliseconds: 700);
      await tester.pump(held);
      await touch.up(timeStamp: held);
      await tester.pumpAndSettle();
      expect(find.byTooltip('구절 더 보기'), findsNothing);
      for (final label in ['원문 담기', '필사하기', '복사', if (cafe) '책상에 펼치기']) {
        final button = find.widgetWithText(TextButton, label).hitTestable();
        expect(button, findsOneWidget);
        expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      }
      await tester.tap(find.widgetWithText(TextButton, '복사'));
      await tester.pumpAndSettle();
      expect(copied, passage);
      expect(tester.takeException(), isNull);
    }

    await verify(cafe: false);
    await verify(cafe: true);
  });

  testWidgets(
    'Saving a stroked excerpt preserves its underline without keeping it selected',
    (tester) async {
      tester.view.physicalSize = const Size(390, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const passage = '준비한 구절과 다음 문장입니다. 천천히 읽으며 고른 구절만 담아 둡니다.';
      const excerpt = '구절과 다음 문장입니다. 천천히 읽으며';
      final store = _Bookmarks();
      final work = CatalogFullWork(
        '한국어판 · CC BY 4.0',
        Uri.https('example.org', '/edition'),
        () async => const [
          FullWorkChapter(
            '첫 장',
            [passage, '다음 문단은 그대로 남아요.'],
            illustrations: {0: 'assets/images/world-shelf-last-leaf.webp'},
          ),
        ],
        license: Uri.https('creativecommons.org', '/licenses/by/4.0/'),
      );
      final collected = <(String, String)>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CatalogFullWorkPage(
              title: '작품',
              author: '작가',
              work: work,
              bookmarks: store,
              onCollect: (text, credit) async {
                collected.add((text, credit));
                return collected.length >= 2;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WorkIllustration), findsOneWidget);
      expect(find.text('다음 문단은 그대로 남아요.'), findsNothing);
      final body = find.text(passage);
      final paper = find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint &&
            widget.foregroundPainter is PaperPassageUnderline,
      );
      PaperPassageUnderline ink() =>
          tester.widget<CustomPaint>(paper).foregroundPainter!
              as PaperPassageUnderline;
      Offset justBelow(int index, {double gap = 2}) {
        final paragraph = tester.renderObject<RenderParagraph>(body);
        final box = paragraph
            .getBoxesForSelection(
              TextSelection(baseOffset: index, extentOffset: index + 1),
            )
            .single
            .toRect();
        return paragraph.localToGlobal(Offset(box.center.dx, box.bottom + gap));
      }

      final start = passage.indexOf(excerpt);
      final end = start + excerpt.length;
      final from = justBelow(start);
      final to = justBelow(end - 1);
      expect(to.dy, greaterThan(from.dy));
      final page = find.byKey(const ValueKey('full-work-page'));
      final number = find.byKey(const ValueKey('full-work-page-number'));
      final art = find.byType(WorkIllustration);
      final artRect = tester.getRect(art);
      final bodyRect = tester.getRect(body);
      await _revealTools(tester);
      expect(find.text('구절 긋기').hitTestable(), findsOneWidget);
      expect(tester.getRect(body), bodyRect);
      expect(tester.getRect(art), artRect);
      await _toggleTools(tester);
      expect(find.text('구절 긋기'), findsNothing);
      expect(tester.getRect(body), bodyRect);
      expect(tester.getRect(art), artRect);
      final longPress = await tester.startGesture(from);
      const held = Duration(milliseconds: 700);
      await tester.pump(held);
      await longPress.up(timeStamp: held);
      await tester.pumpAndSettle();
      expect(find.byType(SelectableRegion), findsNothing);
      expect(find.text('원문만 담기'), findsOneWidget);
      expect(find.text('구절 긋기'), findsNothing);
      await tester.tap(find.byTooltip('긋기 끝내기'));
      await tester.pumpAndSettle();
      await tester.drag(page, const Offset(-102, 0));
      await tester.pumpAndSettle();
      expect(body, findsNothing);
      expect(number.hitTestable(), findsOneWidget);
      await _revealTools(tester);
      expect(tester.widget<Text>(number).data, startsWith('2 /'));
      await tester.tap(find.byTooltip('이전 쪽'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('구절 긋기'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(
        passage.substring(ink().selection!.start, ink().selection!.end),
        '준비한 구절과 다음 문장입니다.',
      );
      await tester.tapAt(justBelow(start));
      await tester.pumpAndSettle();
      expect(ink().selection, isNull);

      final stroke = await tester.startGesture(justBelow(end - 1, gap: 10));
      await stroke.moveTo(justBelow(start, gap: 10));
      await tester.pump();
      final expected = TextRange(start: start, end: end);
      expect(ink().trace.value, expected);
      expect(ink().selection, isNull);
      await stroke.up();
      await tester.pumpAndSettle();
      expect(ink().selection, expected);
      expect(find.byType(SelectableRegion), findsNothing);

      final cancelled = await tester.startGesture(justBelow(0));
      await cancelled.moveTo(justBelow(5));
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(ink().trace.value, isNull);
      expect(ink().selection, expected);

      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.tap(find.text('복사'));
      await tester.pumpAndSettle();
      expect(copied, excerpt);
      expect(find.text('구절을 복사했어요.'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, '원문만 담기'));
      await tester.pumpAndSettle();
      expect(find.text('원문을 담지 못했어요.'), findsOneWidget);
      expect(ink().selection, expected);
      expect(ink().savedMarks, isEmpty);
      await tester.tap(find.text('다시 담기'));
      await tester.pumpAndSettle();
      expect(collected.length, 2);
      expect(collected.first, collected.last);
      expect(collected.last.$1, excerpt);
      expect(collected.last.$2, contains('작품 · 작가 · 첫 장 · 발췌'));
      expect(
        collected.last.$2,
        contains('https://creativecommons.org/licenses/by/4.0/'),
      );
      List<(int, int)> savedRanges() => [
        for (final mark in ink().savedMarks) (mark.start, mark.end),
      ];
      expect(find.text('원문을 담았어요.'), findsOneWidget);
      expect(ink().selection, isNull);
      expect(savedRanges(), [(start, end)]);
      expect(find.text('원문만 담기'), findsNothing);
      expect(find.text('구절 긋기'), findsOneWidget);

      await tester.tap(find.byTooltip('다음 쪽'));
      await tester.pumpAndSettle();
      expect(savedRanges(), isEmpty);
      await tester.tap(find.byTooltip('이전 쪽'));
      await tester.pumpAndSettle();
      expect(savedRanges(), [(start, end)]);

      await tester.tap(find.text('구절 긋기'));
      await tester.pumpAndSettle();
      const another = '준비한';
      await tester.dragFrom(
        justBelow(0),
        justBelow(another.length - 1) - justBelow(0),
      );
      await tester.pumpAndSettle();
      expect(savedRanges(), [(start, end)]);
      await tester.tap(find.widgetWithText(TextButton, '원문만 담기'));
      await tester.pumpAndSettle();
      expect(collected.last.$1, another);
      expect(savedRanges(), [(0, another.length), (start, end)]);
      await _openTools(tester);
      await tester.tap(find.byTooltip('글자 작게'));
      await tester.pumpAndSettle();
      await _closePanel(tester);
      expect(savedRanges(), [(0, another.length), (start, end)]);
      expect(tester.takeException(), isNull);
    },
  );
}
