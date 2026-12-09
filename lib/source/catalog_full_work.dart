import 'dart:convert';

import 'package:flutter/services.dart';

import 'wikisource_preview.dart';
import 'work_illustrations.dart';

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

class CatalogFullWork {
  const CatalogFullWork(
    this.citation,
    this.source,
    this.load, {
    this.license,
    this.language,
    this.otherVolumes = const [],
    this.bookmarkId,
    this.isAutomaticTranslation = false,
  });

  final String citation;
  final Uri source;
  final Future<List<FullWorkChapter>> Function() load;
  final Uri? license, bookmarkId;
  final bool isAutomaticTranslation;

  Uri get bookmarkKey => bookmarkId ?? source;
  final String? language;
  final List<(String, Uri)> otherVolumes;

  String get editionLabel => switch (language) {
    final language? => '$language 원문',
    null when isAutomaticTranslation => '한국어 자동 번역',
    null => '한국어 번역',
  };

  static String? originalLanguage(String key) =>
      (_originalEditions[key] ?? _companionOriginals[key])?.language;

  static CatalogFullWork? korean(
    WikisourceWork work,
    Future<List<String>?> Function() loadParagraphs,
  ) {
    final reviewed = work.prose
        ? _koreanEditions.contains(work.pageId)
        : WikisourceWork.reviewed.containsKey(work.pageId);
    if (!reviewed) return null;
    return CatalogFullWork(work.citation, work.url, () async {
      final paragraphs = await loadParagraphs();
      if (paragraphs == null) return const [];
      final scene = _koreanScenes[work.pageId];
      final art = reviewedWorkIllustration(work);
      final index = switch (scene) {
        final phrase? => paragraphs.indexWhere((line) => line.contains(phrase)),
        null when !work.prose => paragraphs.length - 1,
        null => -1,
      };
      return [
        FullWorkChapter(
          work.title,
          paragraphs,
          illustrations: {if (art != null && index >= 0) index: art},
        ),
      ];
    });
  }

  static CatalogFullWork? world(String key) =>
      _worldEditions.containsKey(key) || key == 'world-last-leaf'
      ? translation(key)
      : original(key);

  static CatalogFullWork? original(String key) {
    final edition = _originalEditions[key] ?? _companionOriginals[key];
    if (edition == null) return null;
    return CatalogFullWork(
      '${edition.language} 원문 · ${edition.credit}',
      Uri.parse(edition.link),
      () async {
        final volumes = _originalEditionVolumes[key];
        if (volumes == null) return _loadEdition('original-${edition.asset}');
        return [
          for (final volume in await Future.wait(volumes.map(_loadEdition)))
            ...volume,
        ];
      },
      license: _originalEditionLicenses.contains(key)
          ? Uri.parse('https://creativecommons.org/licenses/by-sa/4.0/deed.ko')
          : null,
      language: edition.language,
      bookmarkId: key == 'world-last-leaf'
          ? Uri.parse(edition.link).replace(fragment: 'original')
          : null,
      otherVolumes: [
        if (key == 'world-heidi')
          ('2부 판본 열기', Uri.https('www.gutenberg.org', '/ebooks/7512')),
      ],
    );
  }

  static CatalogFullWork? translation(String key) {
    if (key == 'world-last-leaf') {
      return CatalogFullWork(
        '쓰는 인간 한국어 번역 · Standard Ebooks 영문 판본',
        Uri.https(
          'standardebooks.org',
          '/ebooks/o-henry/short-fiction/text/the-last-leaf',
        ),
        () => _loadEdition('last-leaf'),
      );
    }
    final original = _originalEditions[key];
    final licensedId = _newKoreanEditions[key];
    if (licensedId != null && original != null) {
      return _licensedTranslation(licensedId, 'ko-${original.asset}');
    }
    final id = _worldEditions[key];
    if (id != null) return _licensedTranslation(id, '$id');
    final automatic = _automaticTranslations.contains(key);
    if (original == null ||
        (!automatic && !_directTranslations.contains(key))) {
      return null;
    }
    final source = Uri.parse(original.link);
    final method = automatic ? '자동 번역' : '번역';
    return CatalogFullWork(
      '쓰는 인간 한국어 $method · ${original.credit}',
      source,
      () => _loadEdition('ko-${original.asset}'),
      bookmarkId: source.replace(fragment: 'korean-translation'),
      isAutomaticTranslation: automatic,
    );
  }

  static CatalogFullWork _licensedTranslation(
    int id,
    String asset,
  ) => CatalogFullWork(
    'Dao Consulting (lib.txid.uk) 한국어판 · CC BY 4.0\nEPUB의 본문을 앱 읽기 형식으로 옮겼습니다.',
    Uri.https('lib.txid.uk', '/book/$id'),
    () => _loadEdition(asset),
    license: Uri.https('creativecommons.org', '/licenses/by/4.0/deed.ko'),
  );

  static Future<List<FullWorkChapter>> _loadEdition(String asset) async {
    final json = await rootBundle.loadString('assets/full_works/$asset.json');
    return (jsonDecode(json) as List<dynamic>).indexed
        .map((entry) {
          final (index, item) = entry;
          final chapter = item as Map<String, dynamic>;
          final artByParagraph =
              chapter['illustrations'] as Map<String, dynamic>?;
          return FullWorkChapter(
            chapter['title'] as String,
            List<String>.from(chapter['paragraphs'] as List<dynamic>),
            illustrations: {
              for (final (chapter, paragraph, art)
                  in _worldScenes[asset] ?? const <(int, int, String)>[])
                if (chapter == index) paragraph: 'assets/images/$art.webp',
              if (artByParagraph != null)
                for (final MapEntry(:key, :value) in artByParagraph.entries)
                  int.parse(key): 'assets/images/$value',
            },
          );
        })
        .toList(growable: false);
  }
}

// These Korean prose editions were checked for the public web catalog.
const _koreanEditions = {1923, 2036, 2370, 2369, 2584, 1884, 17174, 1889, 1370};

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

// These phrases are from the pinned Korean Wikisource editions.
const _koreanScenes = {
  1923: '나는 고개도 돌리지 않고',
  2036: '배가 좀 아파서유',
  2370: '취중에도 설렁탕을',
  2369: '소리나는 방은 어렵지 않게 찾을 수 있었다',
  2584: '짐승 같은 달의 숨소리',
  1884: '이 세상의 모든 비극과 활극',
  17174: '화염! 화염!',
  1889: '주인을업어다가',
  1370: '한 번만 더 날아 보자꾸나.',
};

// The chapter and paragraph coordinates refer to the bundled editions above.
const _worldScenes = {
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
  '23115': [(44, 5, 'shorts-scene-little-women')],
  '23101': [(57, 22, 'shorts-scene-pride-and-prejudice')],
  '23053': [(5, 17, 'world-shelf-treasure-island')],
  '23113': [(24, 66, 'world-shelf-jane-eyre')],
  'last-leaf': [(0, 39, 'world-shelf-last-leaf')],
};
