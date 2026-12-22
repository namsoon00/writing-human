import 'package:http/http.dart' as http;

import 'cafe_recommended_books.dart';
import 'catalog_full_work.dart';
import 'representative_shelf.dart';
import 'work_illustrations.dart';
import 'wikisource_preview.dart';

String koreanShelfSourceKey(int id) => 'wikisource-$id';

typedef ShelfSourceEditions = ({
  CatalogFullWork initial,
  CatalogFullWork? alternate,
});

ShelfSourceEditions? shelfSourceEditions(String key) {
  const prefix = 'wikisource-';
  if (key.startsWith(prefix)) {
    final id = int.tryParse(key.substring(prefix.length));
    final cafeKey = switch (id) {
      1515 => 'seo-si',
      featuredSourcePageId => 'azaleas',
      _ => null,
    };
    if (cafeKey != null) {
      return (
        initial: cafeRecommendedBooks
            .firstWhere((book) => book.key == cafeKey)
            .edition,
        alternate: null,
      );
    }
    final work = WikisourceWork.reviewed[id];
    if (work == null) return null;
    final edition = CatalogFullWork.korean(work, () async {
      final client = http.Client();
      try {
        return await work.load(client);
      } finally {
        client.close();
      }
    });
    return edition == null ? null : (initial: edition, alternate: null);
  }
  final translation = CatalogFullWork.translation(key);
  final original = CatalogFullWork.original(key);
  final initial = translation ?? original;
  return initial == null
      ? null
      : (initial: initial, alternate: translation == null ? null : original);
}

int sourceBookCover(String key) {
  const prefix = 'wikisource-';
  if (key.startsWith(prefix)) {
    final work =
        WikisourceWork.reviewed[int.tryParse(key.substring(prefix.length))];
    if (work != null) return work.prose ? 0 : 1;
  }
  return switch (key) {
    'world-happy-prince' => 1,
    'world-last-leaf' => 2,
    _ => key.codeUnits.fold(0, (sum, unit) => sum + unit) % 3,
  };
}

final _worldShelfWorks = {
  for (final work in representativeWorldWorks) work.key: work,
};

String? sourceBookArtwork(String key, {bool cover = false}) {
  final mark = switch (key) {
    'world-happy-prince' => 'assets/images/spine-swallow.webp',
    'world-last-leaf' => 'assets/images/spine-ivy-leaf.webp',
    'world-treasure-island' => 'assets/images/spine-sailboat.webp',
    'shorts-novel-secret-garden' => 'assets/images/spine-garden-door.webp',
    'wikisource-1866' => 'assets/images/spine-counting-stars.webp',
    'wikisource-1508' => 'assets/images/spine-azalea.webp',
    'wikisource-1923' => 'assets/images/spine-camellia.webp',
    _ => null,
  };
  if (!cover && mark != null) return mark;
  const prefix = 'wikisource-';
  if (key.startsWith(prefix)) {
    final id = int.tryParse(key.substring(prefix.length));
    final work = WikisourceWork.reviewed[id];
    return work == null ? mark : reviewedWorkIllustration(work) ?? mark;
  }
  final work = _worldShelfWorks[key];
  if (work == null) return mark;
  final featured = featuredWorldPassage(work);
  return work.illustration ??
      passageIllustration(
        featured.text,
        shelfPassageCitation(work.citation, featured),
      ) ??
      passageIllustration(work.passage.text, work.passageCitation) ??
      mark;
}
