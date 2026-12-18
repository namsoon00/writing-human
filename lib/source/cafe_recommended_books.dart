import 'catalog_full_work.dart';
import 'wikisource_preview.dart';
import 'work_illustrations.dart';

class CafeRecommendedBook {
  CafeRecommendedBook(this.key, this.title, this.author, this.cover);

  final String key, title, author;
  final int cover;

  late final CatalogFullWork edition = switch (key) {
    'seo-si' => _poem(WikisourceWork.reviewed[1515]!, _seoSi),
    'azaleas' => _poem(
      WikisourceWork.reviewed[featuredSourcePageId]!,
      featuredSourceStanzas,
    ),
    _ => (CatalogFullWork.translation(key) ?? CatalogFullWork.original(key))!,
  };

  String get editionLabel => switch (key) {
    'seo-si' || 'azaleas' => '한국어 원문',
    _ => edition.editionLabel,
  };
}

// Four books on the first three shelves and five on the last one.
final cafeRecommendedBooks = List<CafeRecommendedBook>.unmodifiable([
  CafeRecommendedBook('seo-si', '서시', '윤동주', 1),
  CafeRecommendedBook('azaleas', '진달래꽃', '김소월', 0),
  CafeRecommendedBook('world-last-leaf', '마지막 잎새', '오 헨리', 2),
  CafeRecommendedBook('shorts-novel-christmas-carol', '크리스마스 캐럴', '찰스 디킨스', 1),
  CafeRecommendedBook('translated-novel-23000', '이상한 나라의 앨리스', '루이스 캐럴', 2),
  CafeRecommendedBook('shorts-novel-wizard-of-oz', '오즈의 마법사', '라이먼 프랭크 바움', 0),
  CafeRecommendedBook('shorts-novel-little-women', '작은 아씨들', '루이자 메이 올컷', 1),
  CafeRecommendedBook(
    'shorts-novel-pride-and-prejudice',
    '오만과 편견',
    '제인 오스틴',
    2,
  ),
  CafeRecommendedBook('world-treasure-island', '보물섬', '로버트 루이스 스티븐슨', 0),
  CafeRecommendedBook('translated-novel-23022', '셜록 홈즈의 모험', '아서 코난 도일', 1),
  CafeRecommendedBook('world-jane-eyre', '제인 에어', '샬럿 브론테', 2),
  CafeRecommendedBook('shorts-novel-secret-garden', '비밀의 화원', '프랜시스 호지슨 버넷', 0),
  CafeRecommendedBook('world-anne-of-green-gables', '빨간 머리 앤', '루시 모드 몽고메리', 1),
  CafeRecommendedBook('world-daddy-long-legs', '키다리 아저씨', '진 웹스터', 2),
  CafeRecommendedBook('world-happy-prince', '행복한 왕자', '오스카 와일드', 0),
  CafeRecommendedBook('world-gift-of-the-magi', '크리스마스 선물', '오 헨리', 1),
  CafeRecommendedBook('world-metamorphosis', '변신', '프란츠 카프카', 2),
]);

/// Use the visitor's calendar date so a book stays on the desk all day.
int cafeDailyBookIndex(DateTime date) {
  final day = DateTime.utc(date.year, date.month, date.day);
  return day.difference(DateTime.utc(2026)).inDays %
      cafeRecommendedBooks.length;
}

int cafeRecommendedBookIndex(int row, int slot) => row * 4 + slot;

final _booksByObject = {
  for (var row = 0; row < 4; row++)
    for (var slot = 0; slot < (row == 3 ? 5 : 4); slot++)
      'shelf.recommendations.$row.$slot':
          cafeRecommendedBooks[cafeRecommendedBookIndex(row, slot)],
};

CafeRecommendedBook? cafeRecommendedBookForObject(String id) =>
    _booksByObject[id];

CatalogFullWork _poem(WikisourceWork work, List<String> stanzas) =>
    CatalogFullWork(
      work.citation,
      work.url,
      () async => [
        FullWorkChapter(
          work.title,
          stanzas,
          illustrations: {
            if (reviewedWorkIllustration(work) case final artwork?)
              stanzas.length - 1: artwork,
          },
        ),
      ],
    );

// The checked Wikisource transcription in revision 387685 (PD-old-70).
const _seoSi = [
  '죽는 날까지 하늘을 우르러\n한점 부끄럼이 없기를,\n잎새에 이는 바람에도\n나는 괴로워했다.\n별을 노래하는 마음으로\n모든 죽어가는것을 사랑해야지\n그리고 나한테 주어진 길을\n걸어가야겠다.',
  '오늘 밤에도 별이 바람에 스치운다.',
];
