import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/source/representative_shelf.dart';
import 'package:writing_human/source/work_illustrations.dart';
import 'package:writing_human/source/wikisource_preview.dart';

void main() {
  ShelfWorldWork work(String key) =>
      representativeWorldWorks.singleWhere((work) => work.key == key);

  test(
    'Reviewed catalog keeps exact excerpts and retires only discovery rows',
    () {
      var originalCount = 0;
      var visibleCount = 0;
      var retiredCount = 0;
      for (final work in representativeWorldWorks.where(
        (item) => !item.readingNote,
      )) {
        final raw = worldShelfPassages(work);
        final curated = curatedWorldShelfPassages(work);
        originalCount += raw.length;
        visibleCount += curated.length;
        expect(curated, isNotEmpty);
        for (final passage in raw) {
          final kind = catalogPassageKind(work.key, passage.label);
          expect(kind, isNotNull, reason: '${work.key} ${passage.label}');
          final visible = curated
              .where((p) => p.label == passage.label)
              .firstOrNull;
          final citation = shelfPassageCitation(work.citation, passage);
          // The saved source still recognizes a scene even after it is retired.
          expect(worldPassageScene(passage.text, citation), isNotNull);
          if (kind == CatalogPassageKind.retired) {
            retiredCount++;
            expect(visible, isNull, reason: passage.label);
            continue;
          }
          expect(visible, isNotNull, reason: passage.label);
          expect(passage.text.contains(visible!.text), isTrue);
          expect(shelfPassageCitation(work.citation, visible), citation);
          expect(worldPassageScene(visible.text, citation), isNotNull);
          final artwork = passageIllustration(passage.text, citation);
          if (artwork != null) {
            expect(passageIllustration(visible.text, citation), artwork);
          }
        }
        var scenesStarted = false;
        for (final passage in curated) {
          final kind = catalogPassageKind(work.key, passage.label);
          if (kind == CatalogPassageKind.scene) scenesStarted = true;
          if (scenesStarted) expect(kind, CatalogPassageKind.scene);
        }
      }
      expect(originalCount, 247);
      expect(visibleCount, 220);
      expect(retiredCount, 27);
      expect(
        featuredWorldPassage(work('translated-novel-23000')).label,
        '체셔 고양이에게 길을 묻다',
      );
      expect(
        featuredWorldPassage(work('translated-novel-23022')).label,
        contains('보는 각도를 바꾸면'),
      );
      expect(
        featuredWorldPassage(work('world-don-quixote')).label,
        '자유롭게 태어났어요',
      );
      expect(featuredWorldPassage(work('world-odyssey')).label, '날마다 돌아가고 싶다');
    },
  );

  test('Korean curation retires the old opening and keeps the saved context', () {
    const old = '“배가 좀 아파서유!”하고 풀 위에 슬며시 쓰러지니까 장인님은 약이 올랐다.';
    const thought =
        '모를 붓다가 가만히 생각을 해보니까 또 싱겁다. 이 벼가 자라서 점순이가 먹고 좀 큰다면 모르지만 그렇지도 못한 걸 내 심어서 뭘하는 거냐. 해마다 앞으로 축 불거지는 장인님의 아랫배(가 너무 먹는 걸 모르고 냇병이라나, 그 배)를 불리기 위하여 심곤 조금도 싶지 않다.';
    final work = WikisourceWork.reviewed[2036]!;
    final selected = curatedKoreanPassages(work.pageId, [old, thought]);
    expect(selected.single.label, '모를 붓다가 든 생각');
    expect(selected.single.text, thought);
    expect(curatedKoreanPreview(work.pageId), contains('누구인지'));
    expect(
      representativeKoreanScene(old, '${work.citation} · 발췌 · 논에서 벌어진 일'),
      isNotNull,
    );
    expect(
      recommendedKoreanDailyPassages.any((p) => p.text == thought),
      isTrue,
    );
    expect(recommendedKoreanDailyPassages, hasLength(10));
  });

  test('Alternate renderings of the same scene share a history identity', () {
    final novel = work('world-don-quixote');
    final originals = worldShelfPassages(novel);
    final old = originals.singleWhere((p) => p.label == '바다에 숨은 보물');
    final retained = curatedWorldShelfPassages(
      novel,
    ).singleWhere((p) => p.label == '하늘이 준 선물');
    expect(
      editorialPassageCitation(shelfPassageCitation(novel.citation, old)),
      shelfPassageCitation(novel.citation, retained),
    );
    expect(
      curatedWorldShelfPassages(novel).any((p) => p.label == old.label),
      isFalse,
    );
  });
}
