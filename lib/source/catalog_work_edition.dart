import 'dart:convert';

import 'restored_catalog.dart';

part 'catalog_original_editions.dart';
part 'catalog_bilingual_editions.dart';

class FullWorkChapter {
  const FullWorkChapter(
    this.title,
    this.paragraphs, {
    this.illustrations = const {},
  });

  final String title;
  final List<String> paragraphs;
  // Zero-based paragraph indices. The illustration follows the text.
  final Map<int, String> illustrations;
}

enum CatalogEditionKind { original, licensed, editorial, automatic }

/// A section of an edition. The part key identifies the same text in a bundle
/// or a downloaded release. The installation path is only a bundle locator.
class CatalogEditionPart {
  const CatalogEditionPart(
    this.key, {
    this.assetDirectory = 'assets/full_works',
    this.illustrationDirectory = 'assets/images',
  });

  final String key;

  final String assetDirectory, illustrationDirectory;

  String get bundledAsset => '$assetDirectory/$key.json';

  List<FullWorkChapter> decode(String body) {
    final payload = jsonDecode(body);
    if (payload is! List || payload.isEmpty) {
      throw const FormatException('Expected a non-empty chapter list.');
    }
    final scenes = _worldScenes[key] ?? const <(int, int, String)>[];
    return [
      for (final (index, item) in payload.indexed)
        _decodeChapter(item as Map<String, dynamic>, index, scenes),
    ];
  }

  FullWorkChapter _decodeChapter(
    Map<String, dynamic> chapter,
    int index,
    List<(int, int, String)> scenes,
  ) {
    final paragraphs = List<String>.from(chapter['paragraphs'] as List);
    final illustrations = <int, String>{
      for (final (chapter, paragraph, art) in scenes)
        if (chapter == index) paragraph: 'assets/images/$art.webp',
      for (final MapEntry(:key, :value)
          in (chapter['illustrations'] as Map<String, dynamic>? ?? {}).entries)
        int.parse(key): '$illustrationDirectory/${value as String}',
    };
    if (paragraphs.isEmpty ||
        illustrations.keys.any(
          (index) => index < 0 || index >= paragraphs.length,
        )) {
      throw const FormatException(
        'Invalid chapter paragraphs or illustration position.',
      );
    }
    return FullWorkChapter(
      chapter['title'] as String,
      paragraphs,
      illustrations: illustrations,
    );
  }
}

/// A catalog edition stores citation and edition identity independently of
/// where its ordered text parts are loaded from.
class CatalogWorkEdition {
  const CatalogWorkEdition._({
    required this.workKey,
    required this.citation,
    required this.source,
    required this.kind,
    required this.parts,
    required this.bookmarkKey,
    this.license,
    this.language,
    this.otherVolumes = const [],
  });

  static const schemaVersion = 1;
  static const koreanDemianWorkKey = 'world-demian';
  // Only the private edition builder supplies the flag and the checked assets.
  static const hasKoreanDemian = bool.fromEnvironment(
    'WRITING_HUMAN_KOREAN_DEMIAN',
  );

  final String workKey, citation;
  final CatalogEditionKind kind;
  final Uri source, bookmarkKey;
  final Uri? license;
  final String? language;
  final List<CatalogEditionPart> parts;
  final List<(String, Uri)> otherVolumes;

  String get key =>
      '$workKey/${kind == CatalogEditionKind.original ? 'original' : 'ko'}';

  static Iterable<String> get bundledWorkKeys sync* {
    yield* _originalEditions.keys;
    yield* _companionOriginals.keys;
    yield* restoredBooks.keys.where(
      (key) =>
          !_originalEditions.containsKey(key) &&
          !_companionOriginals.containsKey(key),
    );
  }

  static String? originalLanguage(String key) =>
      (_originalEditions[key] ?? _companionOriginals[key])?.language ??
      restoredBooks[key]?.language;

  static bool prefersTranslation(String key) =>
      _worldEditions.containsKey(key) ||
      restoredBooks.containsKey(key) ||
      key == 'world-last-leaf' ||
      (key == koreanDemianWorkKey && hasKoreanDemian);

  static CatalogWorkEdition? original(String key) {
    final edition = _originalEditions[key] ?? _companionOriginals[key];
    if (edition == null) {
      final restored = restoredBooks[key];
      if (restored == null || restored.language == null) return null;
      final source = Uri.parse(restored.source);
      return CatalogWorkEdition._(
        workKey: key,
        citation: '${restored.language} 원문 · ${restored.credit}',
        source: source,
        language: restored.language,
        kind: CatalogEditionKind.original,
        bookmarkKey: source,
        parts: [CatalogEditionPart('original-${restored.id}')],
        license: restored.originalLicense == null
            ? null
            : Uri.parse(restored.originalLicense!),
      );
    }
    final source = Uri.parse(edition.link);
    return CatalogWorkEdition._(
      workKey: key,
      citation: '${edition.language} 원문 · ${edition.credit}',
      source: source,
      kind: CatalogEditionKind.original,
      parts: List.unmodifiable(
        (_originalEditionVolumes[key] ?? ['original-${edition.asset}']).map(
          CatalogEditionPart.new,
        ),
      ),
      bookmarkKey: key == 'world-last-leaf'
          ? source.replace(fragment: 'original')
          : source,
      license: _originalEditionLicenses.contains(key)
          ? Uri.https('creativecommons.org', '/licenses/by-sa/4.0/deed.ko')
          : null,
      language: edition.language,
      otherVolumes: [
        if (key == 'world-heidi')
          ('2부 판본 열기', Uri.https('www.gutenberg.org', '/ebooks/7512')),
      ],
    );
  }

  static CatalogWorkEdition? translation(String key) {
    if (key == koreanDemianWorkKey && hasKoreanDemian) {
      final source = Uri.https(
        'www.gutenberg.org',
        '/cache/epub/41907/pg41907-images.html',
      );
      return CatalogWorkEdition._(
        workKey: key,
        citation: '쓰는 인간 한국어 번역 · 헤르만 헤세 · S. Fischer 독일어판 (1921)',
        source: source,
        kind: CatalogEditionKind.editorial,
        parts: const [
          CatalogEditionPart(
            'ko',
            assetDirectory: 'assets/native_catalog/demian',
            illustrationDirectory: 'assets/native_catalog/demian',
          ),
        ],
        bookmarkKey: source.replace(fragment: 'writing-human-ko'),
      );
    }
    final restored = restoredBooks[key];
    if (restored != null) {
      final source = Uri.parse(restored.koreanSource);
      return CatalogWorkEdition._(
        workKey: key,
        citation: restored.koreanCredit,
        otherVolumes: [
          for (final (title, url) in restored.links) (title, Uri.parse(url)),
        ],
        source: source,
        kind: restored.translatedByWritingHuman
            ? CatalogEditionKind.editorial
            : CatalogEditionKind.licensed,
        parts: [CatalogEditionPart('ko-${restored.id}')],
        bookmarkKey: source.replace(fragment: 'korean-translation'),
        license: restored.license == null ? null : Uri.parse(restored.license!),
      );
    }
    if (key == 'world-last-leaf') {
      final source = Uri.https(
        'standardebooks.org',
        '/ebooks/o-henry/short-fiction/text/the-last-leaf',
      );
      return CatalogWorkEdition._(
        workKey: key,
        citation: '쓰는 인간 한국어 번역 · Standard Ebooks 영문 판본',
        source: source,
        kind: CatalogEditionKind.editorial,
        parts: const [CatalogEditionPart('last-leaf')],
        bookmarkKey: source,
      );
    }
    final original = _originalEditions[key];
    final licensedId = _newKoreanEditions[key] ?? _worldEditions[key];
    if (licensedId != null) {
      final source = Uri.https('lib.txid.uk', '/book/$licensedId');
      return CatalogWorkEdition._(
        workKey: key,
        citation: switch (key) {
          'world-happy-prince' =>
            '서원득(다오컨설팅), lib.txid.uk 한국어판 · CC BY 4.0\n'
                'EPUB에서 본문을 옮기고 쓰는 인간에서 두 대목을 교정했습니다.',
          'translated-novel-23000' =>
            'Dao Consulting (lib.txid.uk) 한국어판 · CC BY 4.0\n'
                '쓰는 인간에서 머리시와 열두 장을 원문과 대조해 교정했습니다.',
          'translated-novel-23022' =>
            'Dao Consulting (lib.txid.uk) 한국어판 · CC BY 4.0\n'
                '쓰는 인간에서 〈보헤미아 스캔들〉부터 〈구릿빛 너도밤나무〉까지 열두 편을 모두 원문과 대조해 교정했습니다.',
          'shorts-novel-wizard-of-oz' =>
            'Dao Consulting (lib.txid.uk) 한국어판 · CC BY 4.0\n'
                '쓰는 인간에서 서문과 스물네 장을 원문과 대조해 교정했습니다.',
          'world-treasure-island' =>
            'Dao Consulting (lib.txid.uk) 한국어판 · CC BY 4.0\n'
                '쓰는 인간에서 머리시, 헌사, 서른네 장과 각주를 원문과 대조해 교정했습니다.',
          'world-anne-of-green-gables' =>
            'Dao Consulting (lib.txid.uk) 한국어판 · CC BY 4.0\n'
                '쓰는 인간에서 서른여덟 장을 원문과 대조해 교정했습니다.',
          'world-eighty-days' =>
            'Dao Consulting (lib.txid.uk) 한국어판 · CC BY 4.0\n'
                '쓰는 인간에서 서른일곱 장을 프랑스어 원문과 대조해 교정했습니다.',
          'shorts-novel-little-women' =>
            'Dao Consulting (lib.txid.uk) 한국어판 · CC BY 4.0\n'
                '쓰는 인간에서 머리시와 1~16장을 영어 원문과 대조해 교정했습니다.',
          'shorts-novel-christmas-carol' =>
            'Dao Consulting (lib.txid.uk) 한국어판 · CC BY 4.0\n'
                '쓰는 인간에서 다섯 악장을 원문과 대조해 교정했습니다.',
          _ =>
            'Dao Consulting (lib.txid.uk) 한국어판 · CC BY 4.0\n'
                'EPUB의 본문을 앱 읽기 형식으로 옮겼습니다.',
        },
        source: source,
        kind: CatalogEditionKind.licensed,
        parts: [
          CatalogEditionPart(
            _newKoreanEditions.containsKey(key)
                ? 'ko-${original!.asset}'
                : '$licensedId',
          ),
        ],
        bookmarkKey: source,
        license: Uri.https('creativecommons.org', '/licenses/by/4.0/deed.ko'),
      );
    }
    if (original == null || !_directTranslations.contains(key)) {
      return null;
    }
    final source = Uri.parse(original.link);
    return CatalogWorkEdition._(
      workKey: key,
      citation: key == 'world-i-am-a-cat'
          ? '쓰는 인간 한국어판 · ${original.credit}\n'
                '전 11장을 일본어 원문과 대조해 교정했습니다.'
          : '쓰는 인간 한국어 번역 · ${original.credit}',
      source: source,
      kind: CatalogEditionKind.editorial,
      parts: List.unmodifiable([CatalogEditionPart('ko-${original.asset}')]),
      bookmarkKey: source.replace(fragment: 'korean-translation'),
    );
  }
}

const _worldEditions = {
  'translated-novel-23000': 23000,
  'shorts-novel-wizard-of-oz': 23178,
  'translated-novel-23022': 23022,
  'shorts-novel-christmas-carol': 22996,
  'shorts-novel-little-women': 23115,
  'shorts-novel-pride-and-prejudice': 23101,
  'world-treasure-island': 23053,
  'world-jane-eyre': 23113,
};

const _catScenes = [
  (2, 0, 'i-am-a-cat-chapter-three-gift'),
  (3, 5, 'i-am-a-cat-chapter-four-garden'),
  (4, 6, 'i-am-a-cat-chapter-five-lamplight'),
  (5, 7, 'i-am-a-cat-chapter-six-panama'),
  (6, 2, 'i-am-a-cat-chapter-seven-bathhouse'),
  (7, 8, 'i-am-a-cat-chapter-eight-fence-climb'),
  (8, 11, 'i-am-a-cat-chapter-nine-study-mirror'),
  (9, 7, 'i-am-a-cat-chapter-ten-morning'),
  (10, 13, 'i-am-a-cat-chapter-eleven-go'),
];

// The chapter and paragraph coordinates refer to the bundled editions above.
const _worldScenes = {
  'ko-don-quixote': [(11, 4, 'world-shelf-don-quixote')],
  'ko-zhuangzi': [(1, 87, 'world-shelf-zhuangzi')],
  'ko-odyssey': [(12, 15, 'world-shelf-odyssey')],
  'ko-nanjung-ilgi': [(2, 122, 'world-shelf-nanjung-ilgi')],
  'ko-daodejing': [(63, 1, 'restored-daodejing')],
  'original-daodejing': [(63, 4, 'restored-daodejing')],
  'ko-analects': [(1, 10, 'restored-analects')],
  'original-analects': [(1, 10, 'restored-analects')],
  'ko-dhammapada': [(3, 11, 'restored-dhammapada')],
  'original-dhammapada': [(3, 11, 'restored-dhammapada')],
  'ko-meditations': [(3, 2, 'restored-meditations')],
  'original-meditations': [(3, 2, 'restored-meditations')],
  'ko-aesops-fables': [(0, 0, 'restored-aesops-fables')],
  'original-aesops-fables': [(0, 0, 'restored-aesops-fables')],
  'ko-frankenstein': [(3, 4, 'restored-frankenstein')],
  'original-frankenstein': [(7, 4, 'restored-frankenstein')],
  'ko-bible': [(500, 1, 'restored-bible')],
  'ko-heosaeng': [(0, 3, 'restored-heosaeng')],
  'original-heosaeng': [(0, 3, 'restored-heosaeng')],
  'ko-i-am-a-cat': _catScenes,
  'original-i-am-a-cat': _catScenes,
  '23000': [
    (1, 2, 'catalog-novel-23000-0'),
    (1, 14, 'catalog-novel-23000-1'),
    (6, 50, 'catalog-novel-23000-2'),
    (7, 0, 'catalog-novel-23000-3'),
    (8, 40, 'catalog-novel-23000-4'),
  ],
  '23178': [
    (1, 13, 'catalog-novel-23178-0'),
    (4, 5, 'catalog-novel-23178-1'),
    (5, 48, 'catalog-novel-23178-2'),
    (15, 81, 'catalog-novel-23178-3'),
    (23, 24, 'catalog-novel-23178-4'),
  ],
  '23022': [
    (0, 1, 'catalog-novel-23022-0'),
    (0, 14, 'catalog-novel-23022-1'),
    (1, 28, 'catalog-novel-23022-2'),
    (6, 0, 'catalog-novel-23022-3'),
    (7, 194, 'catalog-novel-23022-4'),
  ],
  '22996': [
    (0, 0, 'catalog-novel-22996-0'),
    (0, 14, 'catalog-novel-22996-1'),
    (2, 5, 'catalog-novel-22996-2'),
    (4, 1, 'catalog-novel-22996-3'),
    (4, 67, 'catalog-novel-22996-4'),
  ],
  '23115': [
    (1, 5, 'little-women-chapter-one-hearth'),
    (2, 3, 'little-women-chapter-two-dawn'),
    (3, 38, 'little-women-chapter-three-curtain'),
    (4, 17, 'little-women-chapter-four-winter-path'),
    (5, 12, 'little-women-chapter-five-open-window'),
    (6, 16, 'little-women-chapter-six-first-notes'),
    (7, 15, 'little-women-chapter-seven-lime-parcel'),
    (8, 93, 'little-women-chapter-eight-reconciliation'),
    (9, 27, 'little-women-chapter-nine-roses'),
    (10, 103, 'little-women-chapter-ten-post-office'),
    (11, 67, 'little-women-chapter-eleven-porch'),
    (12, 47, 'little-women-chapter-twelve-camp'),
    (13, 5, 'little-women-chapter-thirteen-busy-bees'),
    (14, 2, 'little-women-chapter-fourteen-manuscript'),
    (15, 48, 'little-women-chapter-fifteen-jo-hair'),
    (16, 45, 'little-women-chapter-sixteen-pansies'),
    (44, 5, 'shorts-scene-little-women'),
  ],
  'original-little-women': [
    (0, 4, 'little-women-chapter-one-hearth'),
    (1, 3, 'little-women-chapter-two-dawn'),
    (2, 38, 'little-women-chapter-three-curtain'),
    (3, 20, 'little-women-chapter-four-winter-path'),
    (4, 13, 'little-women-chapter-five-open-window'),
    (5, 16, 'little-women-chapter-six-first-notes'),
    (6, 15, 'little-women-chapter-seven-lime-parcel'),
    (7, 90, 'little-women-chapter-eight-reconciliation'),
    (8, 27, 'little-women-chapter-nine-roses'),
    (9, 67, 'little-women-chapter-ten-post-office'),
    (10, 68, 'little-women-chapter-eleven-porch'),
    (11, 43, 'little-women-chapter-twelve-camp'),
    (12, 5, 'little-women-chapter-thirteen-busy-bees'),
    (13, 2, 'little-women-chapter-fourteen-manuscript'),
    (14, 46, 'little-women-chapter-fifteen-jo-hair'),
    (15, 45, 'little-women-chapter-sixteen-pansies'),
  ],
  '23101': [(57, 22, 'shorts-scene-pride-and-prejudice')],
  '23053': [(5, 17, 'world-shelf-treasure-island')],
  '23113': [(24, 66, 'world-shelf-jane-eyre')],
  'last-leaf': [(0, 39, 'world-shelf-last-leaf')],
};
