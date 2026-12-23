import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../data/model.dart';
import 'first_transcription.dart';
import 'representative_shelf.dart';
import 'shorts_excerpts.dart';
import 'wikisource_preview.dart';

part 'catalog_illustrations.dart';
part 'expanded_poem_illustrations.dart';

const _azalea = 'assets/images/source-azalea.webp';
const _prelude = 'assets/images/source-starry-night.webp';
const _springFarm = 'assets/images/source-spring-farm.webp';
const _sunset = 'assets/images/shorts-scene-sunset.webp';
const _countingStars = 'assets/images/passage-counting-stars.webp';
const _grapes = 'assets/images/passage-green-grapes.webp';
const _dew = 'assets/images/passage-return-to-heaven.webp';
const _buckwheat = 'assets/images/passage-buckwheat-moon.webp';
const _whiteRabbit = 'assets/images/passage-white-rabbit.webp';
const _unwritten = 'assets/images/passage-unwritten-lines.webp';

const unwrittenLines = '아무것도 적지 않은 줄도 책을 펼쳐 둔 시간이었다.';
const _dailyCitation = '쓰는 인간 · 오늘의 문장';

// A catalog card represents a whole work, rather than every excerpt from it.
String? reviewedWorkIllustration(WikisourceWork work) =>
    _bundledPoemArt[work.pageId] ??
    _catalogWorkArt[work.revisionId] ??
    switch (work.pageId) {
      featuredSourcePageId => _azalea,
      1515 => _prelude,
      1866 => _countingStars,
      1517 => _grapes,
      2036 => _springFarm,
      _ => null,
    };

final _guicheonHeading = RegExp(
  r'^\s*귀천[\s|｜:·—]*(?:\(?歸天\)?[\s|｜:·—]*)?(?:천상병|나\s*하늘)',
);
final _catalogSpacing = RegExp(r'[ \t\r\n\u00a0\u3000]+');
final _wikiEdition = RegExp(
  r'https://ko\.wikisource\.org/w/index\.php\?oldid=(\d+)(?:[\s&]|$)',
);
final _novelEdition = RegExp(r'https://lib\.txid\.uk/book/(\d+)(?:[\s/]|$)');

String? _editionArtwork(String text, String citation) {
  final wiki = _wikiEdition.firstMatch(citation)?.group(1);
  final novel = wiki == null
      ? _novelEdition.firstMatch(citation)?.group(1)
      : null;
  final source = wiki != null
      ? 'wiki-$wiki'
      : novel != null
      ? 'novel-$novel'
      : citation;
  final artworks = _catalogPassageArt[source];
  if (artworks == null) return null;
  final content = text.replaceAll(_catalogSpacing, '');
  return artworks[sha256.convert(utf8.encode(content)).toString()];
}

final _spacing = RegExp(r'\s+');

String? originalIllustration(RegisteredOriginal original) =>
    original.photoId != null || original.citation.trim().isEmpty
    ? null
    : passageIllustration(
        original.text.substring(
          original.writingRange?.start ?? 0,
          original.writingRange?.end,
        ),
        original.citation,
      );

final _illustratedBundledPoemsByCitation = {
  for (final work in koreanCatalogWorks)
    if (work.bundledStanzas != null && _bundledPoemArt.containsKey(work.pageId))
      work.citation: work,
};

String? _bundledPoemIllustration(String text, String citation) {
  final work = _illustratedBundledPoemsByCitation[citation];
  if (work == null) return null;
  final original = work.bundledStanzas!.join('\n\n');
  if (text.replaceAll(_catalogSpacing, '') !=
      original.replaceAll(_catalogSpacing, '')) {
    return null;
  }
  return _bundledPoemArt[work.pageId];
}

/// Only attach art when the excerpt identifies the illustrated scene.
String? passageIllustration(String text, String citation) {
  if (isFirstExamplePassage(text, citation)) return firstExampleIllustration;
  if (curatedPassageIllustration(text, citation) case final artwork?) {
    return artwork;
  }
  if (ShortsExcerpt.forOriginal(text, citation) case final excerpt?) {
    return excerpt.illustration;
  }
  if (addedWorldWorkForPassage(text, citation)?.illustration
      case final artwork?) {
    return artwork;
  }
  if (_bundledPoemIllustration(text, citation) case final artwork?) {
    return artwork;
  }
  if (_editionArtwork(text, citation) case final artwork?) return artwork;
  if (citation == _dailyCitation && text.trim() == unwrittenLines) {
    return _unwritten;
  }
  final title = citation.split(' · ').first.trim();
  final words = text.replaceAll(_spacing, '');
  if ((title == '귀천' || _guicheonHeading.hasMatch(text)) &&
      words.contains('하늘로돌아가') &&
      (words.contains('이슬') || words.contains('노을') || words.contains('소풍'))) {
    return _dew;
  }
  return switch (title) {
    '진달래꽃'
        when words.contains('진달래꽃') &&
            (words.contains('뿌리') || words.contains('약산')) =>
      _azalea,
    '서시' when words.contains('별을노래') && words.contains('부끄럼') => _prelude,
    '별 헤는 밤'
        when words.contains('별') &&
            words.contains('가을') &&
            (words.contains('이름') || words.contains('추억')) =>
      _countingStars,
    '청포도' when words.contains('청포도') && words.contains('모시') => _grapes,
    '봄봄'
        when citation.endsWith(' · 논에서 벌어진 일') &&
            words.contains('장인') &&
            RegExp(r'논에|논을|모를내|모를심').hasMatch(words) =>
      _springFarm,
    '메밀꽃 필 무렵'
        when citation.endsWith(' · 달빛 아래 메밀밭') &&
            (words.contains('메밀꽃') ||
                words.contains('메밀밭') && words.contains('꽃')) &&
            (words.contains('달빛') || words.contains('달의숨소리')) =>
      _buckwheat,
    '이상한 나라의 앨리스'
        when citation.endsWith(' · 흰 토끼를 따라') &&
            words.contains('토끼') &&
            (words.contains('늦겠어') || words.contains('조끼')) =>
      _whiteRabbit,
    '어린 왕자' when RegExp(r'(?:슬프|슬플|슬퍼|슬픔).*(?:해지|해가지|노을|일몰)').hasMatch(words) =>
      _sunset,
    _ => null,
  };
}
