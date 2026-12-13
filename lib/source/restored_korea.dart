part of 'restored_catalog.dart';

const _heosaengSource =
    'https://ko.wikisource.org/wiki/Special:PermanentLink/415296';
const _bibleSource = 'https://bible.nante.app/downloads/';
const _bibleCredit =
    'Nante Studio · 읽기 쉬운 한국어 성경 · 2026년 9월 29일 열린 번역 · '
    '영어 World English Bible 개신교판에서 옮김 · CC0 1.0';

const _koreaBooks = <RestoredBook>[
  RestoredBook(
    id: 'bible',
    searchTerms: ['기독교', '구약', '신약', '시편', '잠언', '개역한글판'],
    title: '읽기 쉬운 한국어 성경',
    author: 'Nante Studio 옮김',
    language: null,
    source: _bibleSource,
    credit: _bibleCredit,
    koreanSource: _bibleSource,
    koreanCredit: _bibleCredit,
    license: 'https://creativecommons.org/publicdomain/zero/1.0/',
    links: [('개역한글판 읽기', 'https://www.bible.com/ko/bible/88/GEN.1.KRV')],
    passages: [
      (
        label: '잔잔한 물가',
        text: '주님은 나를 푸른 풀밭에 눕게 하시고, 잔잔한 물가로 이끄신다.',
        scene: '목자를 따라가던 양이 풀과 물 곁에서 쉬는 모습을 노래해요.',
        location: '시편 23편 2절',
      ),
      (
        label: '발의 등불',
        text: '주님의 말씀은 제 발의 등불이요, 제 길의 빛입니다.',
        scene: '시인은 앞길을 비추는 등불에 말씀을 견주어요.',
        location: '시편 119편 105절',
      ),
      (
        label: '부드러운 대답',
        text: '부드러운 대답은 분노를 가라앉히지만, 거친 말은 분노를 일으킨다.',
        scene: '말을 주고받는 두 사람이 대답 한마디로 어떻게 달라지는지 보여 줘요.',
        location: '잠언 15장 1절',
      ),
    ],
  ),
  RestoredBook(
    id: 'heosaeng',
    translatedByWritingHuman: true,
    searchTerms: ['한국 고전 소설', '열하일기', '옥갑야화'],
    title: '허생전',
    author: '박지원',
    language: '한문',
    source: _heosaengSource,
    credit: '박지원 · 열하일기 〈옥갑야화〉 중 허생 이야기와 후일담 · 한국어 위키문헌 전사',
    koreanSource: _heosaengSource,
    koreanCredit:
        '쓰는 인간 작가 번역 · 열하일기 〈옥갑야화〉 허생 이야기와 후일담 · 위키문헌 한문 전사에서 직접 옮김 · CC BY-SA 4.0',
    originalLicense: 'https://creativecommons.org/licenses/by-sa/4.0/',
    license: 'https://creativecommons.org/licenses/by-sa/4.0/',
    passages: [
      (
        label: '살구나무를 향한 문',
        text: '우물가에 늙은 살구나무 한 그루가 있고 사립문은 그 나무를 향해 열렸다.',
        scene: '윤영이 허생 이야기를 시작하며 남산 아래 그의 집부터 보여 줘요.',
        location: '옥갑야화 · 묵적동의 집',
      ),
      (
        label: '칠 년째 덮은 책',
        text: '“아깝구나. 본디 십 년을 읽기로 했는데 이제 겨우 칠 년이구나.”',
        scene: '바느질로 생계를 잇던 아내의 말을 듣고 허생이 책을 덮어요.',
        location: '옥갑야화 · 집을 나서는 날',
      ),
      (
        label: '빈 섬에서',
        text: '“덕 있는 이에게 사람들이 모이는 법이오. 내게 덕이 없을까 두려울 뿐, 사람이 없음을 무엇 하러 걱정하겠소.”',
        scene: '사공은 빈 섬에서 누구와 살겠느냐고 묻고 허생은 자신의 덕을 돌아봐요.',
        location: '옥갑야화 · 사공과의 문답',
      ),
    ],
  ),
];
