import '../data/model.dart';

const firstExampleOriginal = RegisteredOriginal(
  'writing-human-first-passage-kim-yeongrang',
  '내 마음 고요히 고운 봄길 위에\n오늘 하루 하늘을 우러르고 싶다.',
  citation:
      '돌담에 속삭이는 햇발 · 김영랑 · 영랑시집(1935) · 현대 표기 · '
      'https://ko.wikisource.org/w/index.php?oldid=389080',
);

const firstExampleIllustration = 'assets/images/catalog-poem-local-1.webp';

bool isFirstExamplePassage(String text, String citation) =>
    text.trim() == firstExampleOriginal.text &&
    citation == firstExampleOriginal.citation;
