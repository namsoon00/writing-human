import 'package:flutter/services.dart';

import 'catalog_work_edition.dart';
import 'catalog_text_revisions.dart';
import 'wikisource_preview.dart';
import 'work_illustrations.dart';

export 'catalog_work_edition.dart';

typedef CatalogEditionPartReader =
    Future<String> Function(
      CatalogWorkEdition edition,
      CatalogEditionPart part,
    );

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
    this.isPoem = false,
    this.edition,
  });

  final String citation;
  final Uri source;
  final Future<List<FullWorkChapter>> Function() load;
  final Uri? license, bookmarkId;
  final bool isAutomaticTranslation;
  final bool isPoem;
  final CatalogWorkEdition? edition;

  Uri get bookmarkKey => bookmarkId ?? source;
  CatalogTextRevisions get textRevisions {
    final parts = edition?.parts;
    return parts != null && parts.length == 1
        ? CatalogTextRevisions.forPart(parts.single.key)
        : const CatalogTextRevisions.none();
  }

  final String? language;
  final List<(String, Uri)> otherVolumes;

  String get editionLabel => switch (language) {
    final language? => '$language 원문',
    null when isAutomaticTranslation => '한국어 자동 번역',
    null => '한국어 번역',
  };

  static String? originalLanguage(String key) =>
      CatalogWorkEdition.originalLanguage(key);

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
    }, isPoem: !work.prose);
  }

  static CatalogFullWork? world(String key) =>
      CatalogWorkEdition.prefersTranslation(key)
      ? translation(key)
      : original(key);

  static CatalogFullWork? original(String key) {
    final edition = CatalogWorkEdition.original(key);
    return edition == null ? null : CatalogFullWork.fromEdition(edition);
  }

  static CatalogFullWork? translation(String key) {
    final edition = CatalogWorkEdition.translation(key);
    return edition == null ? null : CatalogFullWork.fromEdition(edition);
  }

  factory CatalogFullWork.fromEdition(
    CatalogWorkEdition edition, {
    CatalogEditionPartReader? readPart,
  }) {
    return CatalogFullWork(
      edition.citation,
      edition.source,
      () async {
        final volumes = await Future.wait(
          edition.parts.map((part) async {
            final text =
                await (readPart?.call(edition, part) ??
                    rootBundle.loadString(part.bundledAsset));
            return part.decode(text);
          }),
        );
        return [for (final volume in volumes) ...volume];
      },
      license: edition.license,
      language: edition.language,
      otherVolumes: edition.otherVolumes,
      bookmarkId: edition.bookmarkKey,
      isAutomaticTranslation: edition.kind == CatalogEditionKind.automatic,
      edition: edition,
    );
  }
}

// These Korean prose editions were checked for the public web catalog.
const _koreanEditions = {1923, 2036, 2370, 2369, 2584, 1884, 17174, 1889, 1370};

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
