import '../data/model.dart' show RegisteredOriginal;
import 'catalog_full_work.dart';
import 'work_illustrations.dart';

typedef CatalogOpeningPassage = ({String text, String citation});

final _spaces = RegExp(r'\s+');
final _numberedTitle = RegExp(
  r'^(?:chapter\s+|stave\s+|제\s*)?([0-9]+|[IVXLCDM]+)(?:[ .:·、]|[장악권편]|$)',
  caseSensitive: false,
);
final _numberedSource = RegExp(
  r'^(?:chapter[-_]|capitolo_|letter_)([0-9]+|[IVXLCDM]+)$',
  caseSensitive: false,
);

// These citations point to the complete original, so the reviewed chapter
// comes from the passage's source location in the bundled editions.
const _reviewedChapters = {
  ('translated-novel-23022', '기이한 공고'): 2,
  ('translated-novel-23022', '백과사전을 쓰는 일'): 2,
  ('translated-novel-23022', '평범한 사건'): 2,
  ('translated-novel-23022', '소설보다 기이한 삶'): 3,
  ('translated-novel-23022', '손으로 쓴 편지'): 3,
  ('translated-novel-23022', '작은 일의 단서'): 3,
  ('translated-novel-23022', '기차 안의 신문'): 4,
  ('translated-novel-23022', '보는 각도를 바꾸면'): 4,
  ('translated-novel-23022', '햇빛이 드는 창'): 4,
  ('translated-novel-23022', '창문을 두드리는 비바람'): 5,
  ('translated-novel-23022', '난로 앞의 푸른 연기'): 5,
  ('translated-novel-23022', '머릿속 작은 다락'): 5,
  ('translated-novel-23022', '등대를 향하는 새들'): 6,
  ('translated-novel-23022', '함께 가는 사람'): 6,
  ('translated-novel-23022', '마른 잉크와 압지'): 6,
  ('translated-novel-23022', '낡은 모자'): 7,
  ('translated-novel-23022', '본 것에서 생각하기'): 7,
  ('translated-novel-23022', '추운 밤의 발소리'): 7,
  ('translated-novel-23022', '서리의 봄길'): 8,
  ('translated-novel-23022', '사건의 단서'): 8,
  ('translated-novel-23022', '같은 것을 보고도'): 8,
  ('translated-novel-23022', '진실에 닿는 한 걸음'): 9,
  ('translated-novel-23022', '말 한 마리'): 9,
  ('translated-novel-23022', '복도의 시계'): 9,
  ('translated-novel-23022', '신문에 둘러싸인 오후'): 10,
  ('translated-novel-23022', '우유 속의 송어'): 10,
  ('translated-novel-23022', '종이의 뒷면'): 10,
  ('translated-novel-23022', '눈 덮인 베이커가'): 11,
  ('translated-novel-23022', '눈 위의 이야기'): 11,
  ('translated-novel-23022', '남은 것이 진실'): 11,
  ('translated-novel-23022', '안개 낀 베이커가'): 12,
  ('translated-novel-23022', '햄프셔의 봄'): 12,
  ('translated-novel-23022', '손수건 속 거울'): 12,
  ('world-i-am-a-cat', '인간의 얼굴을 처음 보다'): 1,
  ('world-i-am-a-cat', '고양이가 본 선생님'): 1,
  ('world-i-am-a-cat', '고양이의 일기'): 2,
  ('world-i-am-a-cat', '미케코에게 가는 길'): 2,
  ('world-i-am-a-cat', '고양이 앞으로 온 선물'): 3,
  ('world-i-am-a-cat', '말 못 하는 고양이'): 3,
  ('world-i-am-a-cat', '가네다 저택은 내 담배다'): 4,
  ('world-i-am-a-cat', '금박을 입혀 주고 싶은 마음'): 4,
  ('world-i-am-a-cat', '활자로 만든 수면제'): 5,
  ('world-i-am-a-cat', '일하기 위해 쉬는 시간'): 5,
  ('world-i-am-a-cat', '스스로 피워 놓은 불'): 6,
  ('world-i-am-a-cat', '서쪽으로 기우는 해'): 6,
  ('world-i-am-a-cat', '처음 보는 것의 즐거움'): 7,
  ('world-i-am-a-cat', '옷을 벗어도 남는 차이'): 7,
  ('world-i-am-a-cat', '지루함을 견디는 일'): 8,
  ('world-i-am-a-cat', '제 빵을 자르는 법'): 8,
  ('world-i-am-a-cat', '너무 가까이 보면'): 9,
  ('world-i-am-a-cat', '이겼다고 여길 때'): 9,
  ('world-i-am-a-cat', '기대를 확인하는 일'): 10,
  ('world-i-am-a-cat', '한밤의 산책'): 10,
  ('world-i-am-a-cat', '한밤의 수정 궁전'): 11,
  ('world-i-am-a-cat', '마음 밑바닥의 소리'): 11,
  ('world-i-am-a-cat', '뜻밖에 찾아온 평온'): 11,
  ('world-what-men-live-by', '첫 번째로 깨달은 말'): 11,
  ('world-what-men-live-by', '일 년을 신을 장화'): 11,
  ('world-what-men-live-by', '사람을 살게 하는 것'): 12,
  ('world-metamorphosis', '날이면 날마다 출장'): 1,
  ('world-metamorphosis', '바이올린이 들릴 때'): 3,
  ('world-metamorphosis', '새벽 세 시가 울릴 때'): 3,
  ('world-snow-queen', '얼음 궁전에서 만난 카이'): 7,
  ('world-snow-queen', '산산이 부서진 거울'): 1,
  ('world-snow-queen', '강에 띄운 빨간 구두'): 3,
  ('world-snow-queen', '게르다가 이미 가진 힘'): 6,
  ('world-snow-queen', '장미가 피어 있는 집'): 7,
};

int? _number(String? value) {
  if (value == null) return null;
  final decimal = int.tryParse(value);
  if (decimal != null) return decimal;
  const digits = {
    'I': 1,
    'V': 5,
    'X': 10,
    'L': 50,
    'C': 100,
    'D': 500,
    'M': 1000,
  };
  var total = 0, next = 0;
  for (final character in value.toUpperCase().split('').reversed) {
    final digit = digits[character];
    if (digit == null) return null;
    total += digit < next ? -digit : digit;
    next = digit;
  }
  return total > 0 ? total : null;
}

int? _uniqueChapter(
  List<FullWorkChapter> chapters,
  bool Function(FullWorkChapter) matches,
) {
  int? found;
  for (final (index, chapter) in chapters.indexed) {
    if (!matches(chapter)) continue;
    if (found != null) return null;
    found = index;
  }
  return found;
}

/// The cited chapter can be shared by different translations of the passage.
int? catalogOpeningChapter(
  CatalogFullWork work,
  List<FullWorkChapter> chapters,
  CatalogOpeningPassage passage,
) {
  final workKey = work.edition?.workKey;
  final fields = passage.citation.split(' · ');
  final link = fields.map(RegisteredOriginal.webLink).nonNulls.firstOrNull;
  final file = link?.pathSegments.lastOrNull;
  final reviewed = _reviewedChapters[(workKey, fields.last)];
  final number =
      reviewed ??
      _number(switch (workKey) {
        'world-eighty-days' => link?.fragment,
        'world-heidi' when link?.host == 'akfoerster.de' => RegExp(
          r'^([0-9]+)\.html$',
        ).firstMatch(file ?? '')?.group(1),
        'world-night-on-the-galactic-railroad' => RegExp(
          r'^midashi([1-9])0$',
        ).firstMatch(link?.fragment ?? '')?.group(1),
        _ => _numberedSource.firstMatch(file ?? '')?.group(1),
      });
  if (number != null && number >= 1) {
    final named = _uniqueChapter(
      chapters,
      (chapter) => chapter.title
          .split(' · ')
          .any(
            (part) =>
                _number(_numberedTitle.firstMatch(part)?.group(1)) == number,
          ),
    );
    if (named != null) return named;
    if (number <= chapters.length &&
        (reviewed != null ||
            workKey == 'world-heidi' ||
            workKey == 'world-night-on-the-galactic-railroad' ||
            (workKey == 'shorts-novel-little-women' &&
                chapters.length == 47))) {
      return number - 1;
    }
    if (workKey == 'shorts-novel-christmas-carol' && chapters.length == 6) {
      // The English edition starts with a preface before the five staves.
      if (number <= 5) return number;
    }
  }

  if (fields.length > 1) {
    final section = fields[fields.length - 2];
    final heading = switch (workKey) {
      'world-don-quixote' => RegExp(r'^[12]부 [0-9]+장$').stringMatch(section),
      'world-odyssey' => RegExp(r'^[0-9]+권(?= )').stringMatch(section),
      'world-nanjung-ilgi' => RegExp(r'^[0-9]{4}년(?= )').stringMatch(section),
      'world-zhuangzi' => section,
      'world-mencius' => RegExp(
        r'^(.+? [상하]) [0-9]+장$',
      ).firstMatch(section)?.group(1)?.replaceAll(' ', ''),
      _ => null,
    };
    if (heading != null) {
      final named = _uniqueChapter(chapters, (chapter) {
        final parts = chapter.title.split(' · ');
        return parts.first == heading ||
            (parts.length > 1 && parts[1].split(' ').first == heading);
      });
      if (named != null) return named;
    }
  }

  final firstParagraph = passage.text.trim().split('\n\n').first;
  final phrase = firstParagraph.replaceAll(_spaces, '');
  if (phrase.length >= 16) {
    final exact = _uniqueChapter(
      chapters,
      (chapter) => chapter.paragraphs.any(
        (paragraph) => paragraph.replaceAll(_spaces, '').contains(phrase),
      ),
    );
    if (exact != null) return exact;
  }

  final artwork = passageIllustration(passage.text, passage.citation);
  return artwork == null
      ? null
      : _uniqueChapter(
          chapters,
          (chapter) => chapter.illustrations.containsValue(artwork),
        );
}
