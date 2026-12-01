import 'dart:convert';

import 'package:flutter/services.dart';

import 'wikisource_preview.dart';

class FullWorkChapter {
  const FullWorkChapter(this.title, this.paragraphs);

  final String title;
  final List<String> paragraphs;
}

class CatalogFullWork {
  const CatalogFullWork(this.citation, this.source, this.load, {this.license});

  final String citation;
  final Uri source;
  final Future<List<FullWorkChapter>> Function() load;
  final Uri? license;

  static CatalogFullWork? korean(
    WikisourceWork work,
    Future<List<String>?> Function() loadParagraphs,
  ) {
    if (!_koreanEditions.contains(work.pageId)) return null;
    return CatalogFullWork(work.citation, work.url, () async {
      final paragraphs = await loadParagraphs();
      return paragraphs == null
          ? const []
          : [FullWorkChapter(work.title, paragraphs)];
    });
  }

  static CatalogFullWork? world(String key) {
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
    final id = _worldEditions[key];
    if (id == null) return null;
    return CatalogFullWork(
      'Dao Consulting (lib.txid.uk) 한국어판 · CC BY 4.0\nEPUB의 본문을 앱 읽기 형식으로 옮겼습니다.',
      Uri.https('lib.txid.uk', '/book/$id'),
      () => _loadEdition('$id'),
      license: Uri.https('creativecommons.org', '/licenses/by/4.0/deed.ko'),
    );
  }

  static Future<List<FullWorkChapter>> _loadEdition(String asset) async {
    final json = await rootBundle.loadString('assets/full_works/$asset.json');
    return (jsonDecode(json) as List<dynamic>)
        .map((item) {
          final chapter = item as Map<String, dynamic>;
          return FullWorkChapter(
            chapter['title'] as String,
            List<String>.from(chapter['paragraphs'] as List<dynamic>),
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
