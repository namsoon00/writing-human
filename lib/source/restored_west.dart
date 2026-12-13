part of 'restored_catalog.dart';

const _westBooks = <RestoredBook>[
  RestoredBook(
    id: "meditations",
    searchTerms: ['스토아 철학', '서양 철학'],
    title: "명상록",
    author: "마르쿠스 아우렐리우스",
    language: "고대 그리스어",
    source:
        "https://github.com/PerseusDL/canonical-greekLit/blob/daa9bbe6fd77ade271b9fd90838dddd1edb6ea55/data/tlg0562/tlg001/tlg0562.tlg001.perseus-grc2.xml",
    credit:
        "J. H. Leopold 1908년판 · Perseus Digital Library (https://www.perseus.tufts.edu/) · 12권 · 원문 절 번호와 문단 정리",
    koreanSource: "https://lib.txid.uk/book/24355",
    koreanCredit:
        "서원득(다오컨설팅), lib.txid.uk 한국어판 · CC BY 4.0 · 조지 롱 영어판을 옮긴 12권·미주 · EPUB을 읽기 형식으로 정리하고 필사 구절 두 대목을 원문과 대조해 새로 옮겼습니다.",
    license: "https://creativecommons.org/licenses/by/4.0/",
    originalLicense: "https://creativecommons.org/licenses/by-sa/4.0/",
    passages: [
      (
        label: "자기 안으로 돌아갈 때",
        text:
            "사람들은 물러나 쉴 곳을 찾는다. 시골집이나 바닷가나 산을. 너도 곧잘 그런 곳을 간절히 그린다. 하지만 그 생각은 얼마나 소박한가. 마음만 먹으면 어느 때라도 너 자신 안으로 물러날 수 있는데.",
        scene: "황제는 바닷가와 산으로 떠나고 싶은 날, 마음이 쉴 곳을 어디서 찾을지 스스로에게 물어요.",
        location: "제4권 3절",
      ),
      (
        label: "닮지 않는 일",
        text: "가장 훌륭한 복수는 그 사람을 닮지 않는 것이다.",
        scene: "보복할 방법을 헤아리던 마음을 단 한 문장으로 돌려세워요.",
        location: "제6권 6절",
      ),
    ],
  ),
  RestoredBook(
    id: "aesops-fables",
    translatedByWritingHuman: true,
    title: "이솝 우화",
    author: "이솝",
    language: "영어",
    source: "https://www.gutenberg.org/ebooks/34588",
    credit:
        "앨프리드 칼데콧 영어 선집 · Macmillan 1883년판 우화 20편 · 책장 삽화 〈여우와 까마귀〉 랜돌프 칼데콧 · Project Gutenberg 34588",
    koreanSource: "https://www.gutenberg.org/ebooks/34588",
    koreanCredit: "1883년 앨프리드 칼데콧 영어판 우화 20편을 쓰는 인간에서 한국어로 옮겼습니다.",
    passages: [
      (
        label: "목테의 값",
        text: "그렇다면 내 친구 중에는 아무도 그런 대접을 받지 않기를. 목에 테를 두르는 건 굶주림만큼이나 괴로운 일이니까.",
        scene: "윤이 나는 개의 털을 바라보던 늑대의 눈이 목테에서 멈춰요.",
        location: "개와 늑대",
      ),
      (
        label: "물에 비친 뿔",
        text:
            "내가 참 어리석었구나. 못 미덥다던 바로 그 다리가 나를 살려 주고 있었는데. 그토록 믿었던 뿔 때문에 내가 죽는구나.",
        scene: "샘에서 자랑스러워하던 뿔이 숲에서는 가지에 얽혀요.",
        location: "물에 비친 모습을 본 수사슴",
      ),
    ],
  ),
  RestoredBook(
    id: "frankenstein",
    title: "프랑켄슈타인",
    author: "메리 셸리",
    language: "영어",
    source: "https://standardebooks.org/ebooks/mary-shelley/frankenstein",
    credit: "Standard Ebooks · 1831년 개정판 · Mary Shelley · 서문·편지 4통·24장·미주",
    koreanSource: "https://lib.txid.uk/book/22997",
    koreanCredit:
        "서원득(다오컨설팅), lib.txid.uk 한국어판 · CC BY 4.0 · 편지 4통과 본문 24장 · EPUB을 읽기 형식으로 정리하고 필사 구절 두 대목을 원문과 대조해 새로 옮겼습니다.",
    license: "https://creativecommons.org/licenses/by/4.0/",
    originalLicense: "https://creativecommons.org/publicdomain/zero/1.0/",
    passages: [
      (
        label: "기쁨을 나눌 사람",
        text:
            "마거릿, 제게는 벗이 없습니다. 성공에 가슴이 뜨거워질 때 그 기쁨을 나눌 이도, 실망이 덮쳐올 때 낙담한 저를 붙들어 줄 이도 없습니다.",
        scene: "항해를 앞둔 월턴은 누이 마거릿에게 탐험 준비를 알리다가 속내를 털어놓아요.",
        location: "편지 2",
      ),
      (
        label: "창조주에게 건네는 말",
        text:
            "기억하십시오. 나는 당신이 지은 존재입니다. 나는 당신의 아담이어야 했습니다. 그런데 나는 차라리 타락한 천사에 가깝습니다. 아무 잘못도 없는데 당신이 기쁨 밖으로 내몬 천사 말입니다.",
        scene: "빙하 위에서 창조주와 마주 선 피조물은 아담과 타락한 천사를 차례로 불러내요.",
        location: "제10장",
      ),
    ],
  ),
  RestoredBook(
    id: "don-quixote",
    title: "돈키호테",
    author: "미겔 데 세르반테스",
    language: "스페인어",
    source: "https://www.gutenberg.org/ebooks/2000",
    credit: "Project Gutenberg 2000 · 스페인어 1·2부",
    koreanSource: "https://lib.txid.uk/book/24371",
    koreanCredit:
        "서원득(다오컨설팅), lib.txid.uk 한국어판 · CC BY 4.0 · 존 옴즈비 영어판을 옮긴 1·2부 · 본문 52장과 74장 및 부속 글 · EPUB을 읽기 형식으로 정리하고 필사 구절 두 대목을 원문과 대조해 새로 옮겼습니다.",
    license: "https://creativecommons.org/licenses/by/4.0/",
    passages: [
      (
        label: "풍차의 팔",
        text:
            "“나리, 잘 보세요.” 산초가 대답했다. “저기 보이는 건 거인이 아니라 풍차예요. 팔처럼 보이는 건 날개고요. 바람이 그걸 돌리면 맷돌이 돌아갑니다.”",
        scene: "들판에 선 풍차를 보며 산초가 돈키호테에게 날개와 맷돌 이야기를 해요.",
        location: "1부 8장",
      ),
      (
        label: "바다에 숨은 보물",
        text:
            "산초, 자유는 하늘이 사람들에게 내려 준 가장 귀한 선물 가운데 하나일세. 땅이 품은 보물도 바다가 감춘 보물도 거기에 견줄 수는 없지.",
        scene: "성을 떠나 다시 탁 트인 들로 나온 돈키호테가 산초에게 자유의 값을 말해요.",
        location: "2부 58장",
      ),
    ],
  ),
  RestoredBook(
    id: "odyssey",
    title: "오디세이아",
    author: "호메로스",
    language: "고대 그리스어",
    source:
        "https://github.com/PerseusDL/canonical-greekLit/blob/6d5136fa5a7b50578a054e2217be0cab6badc935/data/tlg0012/tlg002/tlg0012.tlg002.perseus-grc2.xml",
    credit:
        "A. T. Murray 1919년판 · Perseus Digital Library (https://www.perseus.tufts.edu/) · 24권",
    koreanSource: "https://lib.txid.uk/book/24366",
    koreanCredit:
        "서원득(다오컨설팅), lib.txid.uk 한국어판 · CC BY 4.0 · 윌리엄 컬런 브라이언트 영어 운문판을 옮긴 24권 및 서문 · EPUB을 읽기 형식으로 정리하고 필사 구절 두 대목을 원문과 대조해 새로 옮겼습니다.",
    license: "https://creativecommons.org/licenses/by/4.0/",
    originalLicense: "https://creativecommons.org/licenses/by-sa/4.0/",
    passages: [
      (
        label: "그 사람을 노래해 주소서",
        text:
            "뮤즈여, 그 사람의 이야기를 들려주소서. 꾀 많은 그가\n트로이아의 거룩한 성을 무너뜨리고 얼마나 멀리 떠돌았는지.\n많은 이의 도시를 보고 그 마음을 알았으며,\n제 목숨을 건지고 전우들을 고향에 데려가려\n바다 위에서 얼마나 쓰라린 일을 마음에 견뎠는지.",
        scene: "첫 노래는 떠돌던 한 사람과 그가 데려오려 애쓴 전우들을 함께 불러요.",
        location: "제1권 1–5행",
      ),
      (
        label: "살아 있는 침상 기둥",
        text: "울 안에는 잎이 긴 올리브나무 한 그루가 자랐소.\n한창 싱싱하게 우거져 그 굵기가 기둥만 했지.",
        scene: "페넬로페가 침상을 옮기라고 하자 오디세우스는 두 사람만 아는 나무를 떠올려요.",
        location: "제23권 190–191행",
      ),
    ],
  ),
];
