part of 'representative_shelf.dart';

/// A recommendation is ready to stand on its own. A scene is offered when
/// browsing the work, and a retired excerpt remains available for old notes.
enum CatalogPassageKind { recommended, scene, retired }

class _PassageEditorial {
  const _PassageEditorial(
    this.kind, {
    this.text,
    this.scene,
    this.illustration,
  });

  final CatalogPassageKind kind;
  final String? text, scene, illustration;

  NovelPassage? apply(NovelPassage original) {
    if (kind == CatalogPassageKind.retired) return null;
    final selection = text;
    if (selection != null && !original.text.contains(selection)) return null;
    if (selection == null && scene == null) return original;
    return NovelPassage(
      original.label,
      selection ?? original.text,
      scene: scene ?? original.scene,
      readingLines: selection == null || selection == original.text
          ? original.readingLines
          : null,
      citation: original.citation,
    );
  }
}

const _recommend = _PassageEditorial(CatalogPassageKind.recommended);
const _sceneOnly = _PassageEditorial(CatalogPassageKind.scene);
const _retired = _PassageEditorial(CatalogPassageKind.retired);

// For works with especially strong alternatives to the old opening excerpt.
const _editorialFeaturedLabels = {
  'translated-novel-23000': '체셔 고양이에게 길을 묻다',
  'translated-novel-23022': '보스콤 계곡의 미스터리 · 보는 각도를 바꾸면',
  'world-don-quixote': '자유롭게 태어났어요',
  'world-odyssey': '날마다 돌아가고 싶다',
  'world-the-last-lesson': '종이 위에 펜 소리만',
  'wikisource-2370': '추적추적 내리는 비',
};

CatalogPassageKind? catalogPassageKind(String workKey, String label) =>
    _catalogEditorial[(workKey, label)]?.kind;

int _editorialPriority(String key, String label) =>
    switch (catalogPassageKind(key, label)) {
      CatalogPassageKind.recommended =>
        label == _editorialFeaturedLabels[key] ? 0 : 1,
      CatalogPassageKind.scene || null => 2,
      CatalogPassageKind.retired => 3,
    };

List<NovelPassage> _curatePassages(String key, List<NovelPassage> originals) {
  final groups = List.generate(3, (_) => <NovelPassage>[]);
  for (final passage in originals) {
    final decision = _catalogEditorial[(key, passage.label)];
    final selected = decision == null ? passage : decision.apply(passage);
    if (selected == null) continue;
    groups[_editorialPriority(key, passage.label)].add(selected);
  }
  return List.unmodifiable(groups.expand((group) => group));
}

final _curatedWorldByKey = {
  for (final work in representativeWorldWorks)
    work.key: work.readingNote
        ? worldShelfPassages(work)
        : _curatePassages(work.key, worldShelfPassages(work)),
};

List<NovelPassage> curatedWorldShelfPassages(ShelfWorldWork work) =>
    _curatedWorldByKey[work.key] ?? const [];

NovelPassage featuredWorldPassage(ShelfWorldWork work) =>
    curatedWorldShelfPassages(work).firstOrNull ?? work.passage;

List<NovelPassage> recommendedWorldPassages(ShelfWorldWork work) => [
  for (final passage in curatedWorldShelfPassages(work))
    if (catalogPassageKind(work.key, passage.label) ==
        CatalogPassageKind.recommended)
      passage,
];

String _koreanWorkKey(int id) => 'wikisource-$id';

List<NovelPassage> curatedKoreanPassages(int id, List<String> paragraphs) =>
    _curatePassages(
      _koreanWorkKey(id),
      representativeKoreanPassages(id, paragraphs),
    );

bool hasRecommendedKoreanPassages(int id) => _catalogEditorial.entries.any(
  (entry) =>
      entry.key.$1 == _koreanWorkKey(id) &&
      entry.value.kind == CatalogPassageKind.recommended,
);

String? curatedKoreanPreview(int id) {
  final featured = _koreanScenes[id];
  if (featured == null) return null;
  final scenes = [featured, ...?_additionalKoreanScenes[id]];
  final key = _koreanWorkKey(id);
  for (var priority = 0; priority < 3; priority++) {
    for (final scene in scenes) {
      if (_editorialPriority(key, scene.label) == priority) {
        return _catalogEditorial[(key, scene.label)]?.scene ??
            scene.description;
      }
    }
  }
  return null;
}

// The reviewed short Korean selections have their text bundled so they can be
// recommended offline without fetching an entire Wikisource edition.
List<({String workKey, String text, String citation})>
get recommendedKoreanDailyPassages => [
  for (final work in representativeKoreanWorks.where((work) => work.prose))
    for (final entry in _catalogEditorial.entries)
      if (entry.key.$1 == _koreanWorkKey(work.pageId) &&
          entry.value.kind == CatalogPassageKind.recommended)
        if (entry.value.text case final text? when text.length <= 200)
          (
            workKey: entry.key.$1,
            text: text,
            citation: '${work.citation} · 발췌 · ${entry.key.$2}',
          ),
];

// Reuse an established scene illustration only for the exact shortened passage
// with its original citation. Arbitrary text with the same citation is excluded.
final _curatedArtwork = {
  for (final work in representativeWorldWorks)
    for (final passage in curatedWorldShelfPassages(work))
      (passage.text, shelfPassageCitation(work.citation, passage)):
          ?_catalogEditorial[(work.key, passage.label)]?.illustration,
  for (final work in representativeKoreanWorks.where((work) => work.prose))
    for (final entry in _catalogEditorial.entries)
      if (entry.key.$1 == _koreanWorkKey(work.pageId))
        if (entry.value.text case final text?)
          (text, '${work.citation} · 발췌 · ${entry.key.$2}'):
              ?entry.value.illustration,
};

String? curatedPassageIllustration(String text, String citation) =>
    _curatedArtwork[(text, citation)];

// Two alternate renderings of the same original scene are counted together
// when checking whether a daily transcription has already been written.
final _catalogCitationAliases = {
  for (final work in representativeWorldWorks)
    for (final passage in worldShelfPassages(work))
      if (_duplicatePassageLabels[(work.key, passage.label)] case final label?)
        shelfPassageCitation(work.citation, passage): shelfPassageCitation(
          work.citation,
          worldShelfPassages(work).firstWhere((entry) => entry.label == label),
        ),
};

const _duplicatePassageLabels = {
  ('world-don-quixote', '풍차의 팔'): '풍차와 거인',
  ('world-don-quixote', '바다에 숨은 보물'): '하늘이 준 선물',
  ('world-odyssey', '그 사람의 이야기를 들려다오'): '그 사람을 노래해 주소서',
  ('world-odyssey', '살아 있는 침상 기둥'): '뜰의 올리브나무',
};

String editorialPassageCitation(String citation) =>
    _catalogCitationAliases[citation] ?? citation;
