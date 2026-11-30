import 'novel_passages.dart';
import 'wikisource_preview.dart';

const _night = 'assets/images/source-starry-night.webp';
const _spring = 'assets/images/source-spring-farm.webp';
const _flowers = 'assets/images/cafe-art-botanical.webp';
const _water = 'assets/images/cafe-art-pond.webp';
const _page = 'assets/images/cafe-art-book.webp';
const _sunset = 'assets/images/shorts-scene-sunset.webp';

final _titleMotifs = [
  (RegExp(r'노을|황혼|낙조|저녁|가을|낙엽|단풍'), _sunset),
  (RegExp(r'별|달빛|달맞이|밤|새벽'), _night),
  (RegExp(r'꽃|모란|장미|국화|난초|제비꽃'), _flowers),
  (RegExp(r'소낙비|소나기|빗물|빗소리|비 오는|강가|바다|연못|개울'), _water),
  (RegExp(r'봄|산골|밭|들판|고향'), _spring),
];

String reviewedWorkIllustration(WikisourceWork work) {
  final dedicated = switch (work.pageId) {
    featuredSourcePageId => 'assets/images/source-azalea.webp',
    1515 || 1866 => _night,
    2036 => _spring,
    2584 => _flowers,
    _ => null,
  };
  if (dedicated != null) return dedicated;
  for (final (keyword, asset) in _titleMotifs) {
    if (keyword.hasMatch(work.title)) return asset;
  }
  return switch (work.catalogInfo?.genre) {
    WikisourceGenre.poem => _flowers,
    WikisourceGenre.essay => _water,
    _ => _page,
  };
}

String translatedWorkIllustration(TranslatedNovel work) => switch (work.id) {
  23178 => 'assets/images/shorts-scene-wizard-of-oz.webp',
  22996 => 'assets/images/shorts-scene-christmas-carol.webp',
  23000 => _flowers,
  _ => _page,
};
