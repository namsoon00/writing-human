part of 'catalog_work_edition.dart';

typedef _OriginalEdition = ({
  String asset,
  String language,
  String credit,
  String link,
});

const _originalEditions = <String, _OriginalEdition>{
  'shorts-novel-secret-garden': (
    asset: 'secret-garden',
    language: '영어',
    credit: 'Project Gutenberg 17396 · 1911년판 삽화 M. L. Kirk',
    link: 'https://www.gutenberg.org/ebooks/17396',
  ),
  'world-happy-prince': (
    asset: 'happy-prince',
    language: '영어',
    credit: 'Project Gutenberg 30120 · 찰스 로빈슨 삽화판',
    link: 'https://www.gutenberg.org/ebooks/30120',
  ),
  'world-anne-of-green-gables': (
    asset: 'anne-of-green-gables',
    language: '영어',
    credit: 'Project Gutenberg 45',
    link: 'https://www.gutenberg.org/ebooks/45',
  ),
  'world-i-am-a-cat': (
    asset: 'i-am-a-cat',
    language: '일본어',
    credit: '아오조라 문고 · 본문 한자 표기',
    link: 'https://www.aozora.gr.jp/cards/000148/files/789_14547.html',
  ),
  'world-what-men-live-by': (
    asset: 'what-men-live-by',
    language: '러시아어',
    credit: 'Русская виртуальная библиотека · 톨스토이 전집 제10권',
    link: 'https://rvb.ru/tolstoy/01text/vol_10/01text/0245.htm',
  ),
  'world-eighty-days': (
    asset: 'eighty-days',
    language: '프랑스어',
    credit: 'Project Gutenberg 46541 · 에첼 삽화판, 드뇌빌·베네트',
    link: 'https://www.gutenberg.org/ebooks/46541',
  ),
  'world-metamorphosis': (
    asset: 'metamorphosis',
    language: '독일어',
    credit: 'Project Gutenberg 22367 · Kurt Wolff 1917년판',
    link: 'https://www.gutenberg.org/ebooks/22367',
  ),
  'world-gift-of-the-magi': (
    asset: 'gift-of-the-magi',
    language: '영어',
    credit: 'Project Gutenberg 7256',
    link: 'https://www.gutenberg.org/ebooks/7256',
  ),
  'world-daddy-long-legs': (
    asset: 'daddy-long-legs',
    language: '영어',
    credit: 'Project Gutenberg 157',
    link: 'https://www.gutenberg.org/ebooks/157',
  ),
  'world-heidi': (
    asset: 'heidi',
    language: '독일어',
    credit: 'Project Gutenberg 7511·7512 · 1부와 2부',
    link: 'https://www.gutenberg.org/ebooks/7511',
  ),
  'world-snow-queen': (
    asset: 'snow-queen',
    language: '덴마크어',
    credit: '덴마크어 위키문헌 · 일곱 이야기',
    link: 'https://da.wikisource.org/wiki/Sneedronningen',
  ),
  'world-night-on-the-galactic-railroad': (
    asset: 'night-on-the-galactic-railroad',
    language: '일본어',
    credit: '아오조라 문고 · 본문 한자 표기',
    link: 'https://www.aozora.gr.jp/cards/000081/files/456_15050.html',
  ),
  'world-hometown-lu-xun': (
    asset: 'hometown-lu-xun',
    language: '중국어',
    credit: '중국어 위키문헌 · 1921년판',
    link: 'https://zh.wikisource.org/wiki/故鄉',
  ),
  'world-pinocchio': (
    asset: 'pinocchio',
    language: '이탈리아어',
    credit: 'Project Gutenberg 52484 · Bemporad 1902년판',
    link: 'https://www.gutenberg.org/ebooks/52484',
  ),
  'world-the-last-lesson': (
    asset: 'the-last-lesson',
    language: '프랑스어',
    credit: '프랑스어 위키문헌 · Contes du lundi 1880년판',
    link:
        'https://fr.wikisource.org/wiki/Les_Contes_du_lundi/La_Dernière_classe',
  ),
  'world-don-quixote': (
    asset: 'don-quixote',
    language: '스페인어',
    credit: '미겔 데 세르반테스 · Project Gutenberg 2000 · 1605년 1부와 1615년 2부',
    link: 'https://www.gutenberg.org/ebooks/2000',
  ),
  'world-zhuangzi': (
    asset: 'zhuangzi',
    language: '한문',
    credit: '장자 · 중국어 위키문헌 전사본 · 내편·외편·잡편 33편 · 문단 정리',
    link: 'https://zh.wikisource.org/wiki/莊子',
  ),
  'world-mencius': (
    asset: 'mencius',
    language: '한문',
    credit: '맹자 · 중국어 위키문헌 전사본 · 7편 상·하 · 문단과 장 번호 정리',
    link: 'https://zh.wikisource.org/w/index.php?oldid=2636978',
  ),
  'world-odyssey': (
    asset: 'odyssey',
    language: '고대 그리스어',
    credit:
        '호메로스 · A. T. Murray 1919년판 · Perseus Digital Library 전사본 · 행과 문단 정리',
    link:
        'https://github.com/PerseusDL/canonical-greekLit/blob/6d5136fa5a7b50578a054e2217be0cab6badc935/data/tlg0012/tlg002/tlg0012.tlg002.perseus-grc2.xml',
  ),
  'world-nanjung-ilgi': (
    asset: 'nanjung-ilgi',
    language: '한문',
    credit: '이순신 · 1795년 이충무공전서 권5–8 · 중국어 위키문헌 전사본 · 연도별 정리',
    link: 'https://zh.wikisource.org/wiki/李忠武公全書',
  ),
};

const _originalEditionLicenses = {
  'world-zhuangzi',
  'world-mencius',
  'world-odyssey',
  'world-nanjung-ilgi',
};

const _originalEditionVolumes = {
  'world-don-quixote': ['original-don-quixote-1', 'original-don-quixote-2'],
};
