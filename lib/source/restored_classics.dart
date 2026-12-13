part of 'restored_catalog.dart';

const _classicsBooks = <RestoredBook>[
  RestoredBook(
    id: 'zhuangzi',
    title: '장자',
    author: '장주',
    language: '한문',
    source: 'https://zh.wikisource.org/wiki/莊子',
    credit: '중국어 위키문헌 · 내편·외편·잡편 33편',
    koreanSource: 'https://otteok.com/zhuangzi/1/',
    koreanCredit:
        '오떡닷컴 한국어판 · 허버트 자일스 영어판에서 옮김 · CC BY 4.0 · 내편·외편·잡편을 33편으로 구분하고 소요유 첫머리와 제물론 마지막 문단은 쓰는 인간이 한문에서 옮겼습니다.',
    license: 'https://creativecommons.org/licenses/by/4.0/',
    passages: [],
  ),
  RestoredBook(
    id: 'nanjung-ilgi',
    translatedByWritingHuman: true,
    title: '난중일기',
    author: '이순신',
    language: '한문',
    source: 'https://zh.wikisource.org/wiki/李忠武公全書',
    credit: '위키문헌 · 이충무공전서',
    koreanSource: 'https://zh.wikisource.org/wiki/李忠武公全書',
    koreanCredit:
        '쓰는 인간 직접 번역 · 중국어 위키문헌 전사 · 이충무공전서 권5–8, 1592–1598년 1,594문단 · 전서본에 날짜나 글이 빠진 곳은 그 자리에 표시했습니다. · CC BY-SA 4.0',
    license: 'https://creativecommons.org/licenses/by-sa/4.0/',
    passages: [],
  ),
];
