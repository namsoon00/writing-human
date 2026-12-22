import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'novel_passages.dart';
import 'shorts_excerpts.dart';
import 'restored_catalog.dart';
import 'wikisource_preview.dart';

part 'world_shelf_excerpts.dart';
part 'world_shelf_classics.dart';
part 'world_shelf_new_translations.dart';
part 'world_shelf_additional_passages.dart';
part 'korean_shelf_additional_passages.dart';
part 'korean_shelf_poem_scenes.dart';
part 'catalog_passage_editorial.dart';
part 'catalog_passage_editorial_data.dart';

final representativeKoreanWorks = List<WikisourceWork>.unmodifiable([
  for (final id in const [
    -1, -2, -3, -4, // 김영랑, 김명순, 나혜석, 정지용
    1515, 1866, 1861, // 윤동주
    1508, 1879, 1521, 1970, // 김소월
    1513, 3646, 1526, // 한용운
    1517, 3669, // 이육사
    2921, 3044, 2910,
    1923, 2036, // 김유정
    2370, 2369, // 현진건
    2584, 1884, 17174, 1889, 1370, 17185,
  ])
    WikisourceWork.reviewed[id]!,
]);

// The illustrated recommendations retain their curated set. All newly
// collected poems are available in the searchable works shelf.
final koreanCatalogWorks = List<WikisourceWork>.unmodifiable([
  ...representativeKoreanWorks,
  ...WikisourceWork.expandedPoems.values,
]);

class _KoreanScene {
  const _KoreanScene(this.label, this.description, this.start, {this.end});
  final String label, description, start;
  final String? end;
}

const _koreanScenes = <int, _KoreanScene>{
  1923: _KoreanScene(
    '점순이가 내민 감자',
    '점순이가 봄 감자를 내밀고, 소년은 그 마음을 눈치채지 못해요.',
    '느 집엔 이거 없지?',
    end: '나는 고개도 돌리지 않고',
  ),
  2036: _KoreanScene(
    '논에서 벌어진 일',
    '일하던 논에서 배가 아프다고 드러눕자 장인님이 달려와요.',
    '배가 좀 아파서유',
  ),
  2370: _KoreanScene(
    '설렁탕을 들고 집으로',
    '김 첨지가 아내에게 줄 설렁탕을 사 들고 집에 돌아와요.',
    '취중에도 설렁탕을',
  ),
  2369: _KoreanScene(
    '한밤중의 웃음소리',
    '세 학생이 한밤중에 들려온 소리를 따라 복도를 지나 사감실 앞에 멈춰요.',
    '우리 구경 가볼까',
    end: '소리나는 방은 어렵지 않게 찾을 수 있었다',
  ),
  2584: _KoreanScene(
    '달빛 아래 메밀밭',
    '밤길의 산허리를 하얀 메밀꽃과 달빛이 덮고 있어요.',
    '짐승 같은 달의 숨소리',
  ),
  1884: _KoreanScene(
    '칠성문 밖 빈민굴',
    '복녀 부부가 농사를 짓던 때와 성 밖 빈민굴에 오게 된 뒤의 삶을 돌아봐요.',
    '이 세상의 모든 비극과 활극',
  ),
  17174: _KoreanScene(
    '화염 속에서 들린 음악',
    '화자는 악보를 따라 피아노를 치며 그 음악이 불러온 격정을 떠올려요.',
    '화염! 화염!',
  ),
  1889: _KoreanScene(
    '불길 속으로',
    '삼룡이는 불이 난 집에서 주인을 밖으로 옮기고 다시 안으로 향해요.',
    '주인을업어다가',
  ),
  1370: _KoreanScene(
    '정오의 사이렌',
    '정오의 사이렌을 들은 화자는 자신에게 있었던 날개를 떠올려요.',
    '이때 뚜우 하고 정오 사이렌',
    end: '한 번만 더 날아 보자꾸나.',
  ),
  17185: _KoreanScene(
    '아주머니가 돌보던 날들',
    '화자는 병든 아저씨를 아주머니가 밤낮으로 간호하던 일을 이야기해요.',
    '아주머니는 불철주',
  ),
};

String? representativeKoreanPreview(int id) => _koreanScenes[id]?.description;

({String title, String description})? representativeKoreanScene(
  String text,
  String citation,
) {
  final poem = _poemScenesByCitation[citation];
  if (poem != null) return poem;
  for (final work in representativeKoreanWorks.where((work) => work.prose)) {
    for (final scene in [
      _koreanScenes[work.pageId]!,
      ...?_additionalKoreanScenes[work.pageId],
    ]) {
      if (citation != '${work.citation} · 발췌 · ${scene.label}') continue;
      final reviewed =
          _catalogEditorial[(_koreanWorkKey(work.pageId), scene.label)];
      if (reviewed?.text != null && text == reviewed!.text) {
        return (
          title: work.title,
          description: reviewed.scene ?? scene.description,
        );
      }
      if (text.contains(scene.start) &&
          (scene.end == null || text.contains(scene.end!))) {
        return (
          title: work.title,
          description: reviewed?.text == null
              ? reviewed?.scene ?? scene.description
              : scene.description,
        );
      }
    }
  }
  return null;
}

NovelPassage? representativeKoreanPassage(int id, List<String> paragraphs) {
  final scene = _koreanScenes[id];
  return scene == null ? null : _fromKoreanEdition(scene, paragraphs);
}

List<NovelPassage> representativeKoreanPassages(
  int id,
  List<String> paragraphs,
) {
  final featured = representativeKoreanPassage(id, paragraphs);
  final seen = {if (featured != null) featured.text};
  return [
    ?featured,
    for (final scene in _additionalKoreanScenes[id] ?? const <_KoreanScene>[])
      if (_fromKoreanEdition(scene, paragraphs) case final passage?)
        if (seen.add(passage.text)) passage,
  ];
}

NovelPassage? _fromKoreanEdition(_KoreanScene scene, List<String> paragraphs) {
  final first = paragraphs.indexWhere((part) => part.contains(scene.start));
  if (first < 0) return null;
  final end = scene.end;
  final last = end == null
      ? first
      : paragraphs.indexWhere((part) => part.contains(end), first);
  if (last < first) return null;
  return NovelPassage(
    scene.label,
    paragraphs.getRange(first, last + 1).join('\n\n'),
    scene: scene.description,
  );
}

class ShelfEditionLink {
  const ShelfEditionLink(this.label, this.credit, this.url, {this.copyLabel});

  final String label, credit, url;
  final String? copyLabel;
}

typedef ShelfExternalEditions = ({String label, List<ShelfEditionLink> links});

class ShelfWorldWork {
  const ShelfWorldWork(
    this.key,
    this.title,
    this.author,
    this.citation,
    this.passage, {
    this.illustration,
    this.externalEditions,
  });

  final String key, title, author, citation;
  final NovelPassage passage;
  final String? illustration;
  final ShelfExternalEditions? externalEditions;
  bool get readingNote => externalEditions != null;

  String get passageCitation => shelfPassageCitation(citation, passage);
}

String shelfPassageCitation(String citation, NovelPassage passage) =>
    '${passage.citation ?? citation} · ${passage.label}';

ShelfWorldWork _translated(
  int id,
  String label, {
  bool firstParagraph = false,
}) {
  final work = translatedNovels.firstWhere((entry) => entry.id == id);
  final passage = work.passages.firstWhere((entry) => entry.label == label);
  return ShelfWorldWork(
    'translated-novel-$id',
    work.title,
    work.author,
    work.citation,
    firstParagraph
        ? NovelPassage(
            label,
            passage.text.split('\n\n').first,
            scene: passage.scene,
          )
        : passage,
  );
}

ShelfWorldWork _shorts(String id) {
  final work = shortsExcerpts.firstWhere((entry) => entry.id == id);
  return ShelfWorldWork(
    'shorts-novel-$id',
    work.title,
    work.author,
    work.citation,
    NovelPassage(
      work.label,
      work.text,
      scene: work.scene,
      readingLines: work.readingLines,
    ),
  );
}

ShelfWorldWork _shelfEdition(
  String id,
  String title,
  String author,
  String source,
  NovelPassage passage, {
  ShelfExternalEditions? externalEditions,
}) => ShelfWorldWork(
  'world-$id',
  title,
  author,
  externalEditions != null
      ? '$title · $author · 쓰는 인간 감상 글 · $source'
      : '$title · $author · 직접 번역 · $source',
  passage,
  illustration: 'assets/images/world-shelf-$id.webp',
  externalEditions: externalEditions,
);

ShelfWorldWork? addedWorldWorkForPassage(String text, String citation) =>
    representativeWorldWorks
        .where(
          (work) =>
              work.illustration != null &&
              _matchesWorldPassage(work, work.passage, text, citation),
        )
        .firstOrNull;

bool _matchesWorldPassage(
  ShelfWorldWork work,
  NovelPassage passage,
  String text,
  String citation,
) {
  final currentCitation = shelfPassageCitation(work.citation, passage);
  if (currentCitation == citation && passage.text == text) return true;
  final previous = _previousClassicPassages[(work.key, passage.label)];
  if (previous == null || (previous.$2 ?? currentCitation) != citation) {
    return false;
  }
  return sha256.convert(utf8.encode(text)).toString() == previous.$1;
}

const _translatedShelfIds = {
  'translated-novel-23000': 23000,
  'shorts-novel-wizard-of-oz': 23178,
  'translated-novel-23022': 23022,
  'shorts-novel-christmas-carol': 22996,
};

List<NovelPassage> worldShelfPassages(ShelfWorldWork work) =>
    _worldPassagesByKey[work.key] ?? [work.passage];

final _worldPassagesByKey = {
  for (final work in representativeWorldWorks)
    work.key: List<NovelPassage>.unmodifiable(_buildWorldPassages(work)),
};

Iterable<NovelPassage> _buildWorldPassages(ShelfWorldWork work) {
  final id = _translatedShelfIds[work.key];
  final translated = id == null
      ? null
      : translatedNovels.firstWhere((novel) => novel.id == id);
  final featuredLabel = switch (id) {
    23178 => '도로시가 그리워하는 집',
    _ => work.passage.label,
  };
  return [
    work.passage,
    if (translated != null)
      for (final passage in translated.passages)
        if (passage.label != featuredLabel)
          NovelPassage(
            passage.label,
            passage.text,
            scene: passage.scene,
            citation: passage.citation ?? translated.citation,
          ),
    for (final scene in [
      ...?_additionalWorldPassages[work.key],
      ...?_newWorldTranslations[work],
      ...?_classicWorldTranslations[work],
    ])
      NovelPassage(
        scene.passage.label,
        scene.passage.text,
        scene: scene.passage.scene,
        citation: '${work.title} · ${work.author} · 직접 번역 · ${scene.source}',
      ),
    if (restoredBooks[work.key] case final book?)
      for (final part in book.passages.skip(
        _existingClassicKeys.contains(work.key) ? 0 : 1,
      ))
        _restoredPassage(book, part),
  ];
}

({String title, String scene})? worldPassageScene(
  String text,
  String citation,
) {
  for (final work in representativeWorldWorks) {
    for (final passage in worldShelfPassages(work)) {
      final reviewed = _catalogEditorial[(work.key, passage.label)];
      final selected =
          reviewed?.text != null &&
          text == reviewed!.text &&
          citation == shelfPassageCitation(work.citation, passage);
      if (selected || _matchesWorldPassage(work, passage, text, citation)) {
        final description = selected || reviewed?.text == null
            ? reviewed?.scene ?? passage.scene
            : passage.scene;
        if (description != null) return (title: work.title, scene: description);
      }
    }
  }
  return null;
}

NovelPassage _restoredPassage(
  RestoredBook book,
  RestoredPassage part,
) => NovelPassage(
  part.label,
  part.text,
  scene: part.scene,
  citation:
      '${book.title} · ${book.author} · ${book.koreanCredit} · ${book.koreanSource}${book.license == null ? '' : ' · ${book.license}'} · ${part.location}',
);

final _existingClassicKeys = _classicWorldTranslations.keys
    .map((work) => work.key)
    .toSet();

final representativeWorldWorks = List<ShelfWorldWork>.unmodifiable([
  _translated(23000, '흰 토끼를 따라', firstParagraph: true),
  _shorts('wizard-of-oz'),
  _translated(23022, '푸른 카벙클 · 낡은 모자'),
  _shorts('christmas-carol'),
  _shorts('secret-garden'),
  _shorts('little-women'),
  _shorts('pride-and-prejudice'),
  ..._additionalWorldWorks,
  ..._newWorldTranslations.keys,
  ..._classicWorldTranslations.keys,
  for (final book in restoredBooks.values)
    if (!_existingClassicKeys.contains(book.key))
      ShelfWorldWork(
        book.key,
        book.title,
        book.author,
        book.koreanCredit,
        _restoredPassage(book, book.passages.first),
        illustration: 'assets/images/restored-${book.id}.webp',
      ),
  const ShelfWorldWork(
    'world-demian',
    '데미안',
    '헤르만 헤세',
    '데미안 · 헤르만 헤세 · 민음사 한국어판',
    NovelPassage(
      '작품 소개',
      '소년 싱클레어는 데미안을 만나 어른들이 가르쳐 준 선과 악을 스스로 다시 생각한다.',
      scene: '싱클레어가 자라면서 믿어 온 기준을 돌아보는 이야기예요.',
    ),
    illustration: 'assets/images/world-shelf-demian.webp',
    externalEditions: (
      label: '외부 판본 안내',
      links: [
        ShelfEditionLink(
          '한국어판 소개',
          '민음사 · 전영애 옮김',
          'https://app.minumsa.com/books/9788937460449',
        ),
        ShelfEditionLink(
          '독일어 원문 읽기',
          '프로젝트 구텐베르크 · 독일어 전문',
          'https://www.gutenberg.org/ebooks/41907',
          copyLabel: '독일어 원문 링크 복사',
        ),
      ],
    ),
  ),
]);
