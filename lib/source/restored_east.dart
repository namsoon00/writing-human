part of 'restored_catalog.dart';

const _eastBooks = <RestoredBook>[
  RestoredBook(
    id: 'daodejing',
    searchTerms: ['중국 철학', '도가'],
    title: '도덕경',
    author: '노자',
    language: '한문',
    source: 'https://zh.wikisource.org/w/index.php?oldid=14096719',
    credit: '중국어 위키문헌 · 왕필본 경문 81장 · 주석 제외, 문단 정리',
    koreanSource: 'https://otteok.com/tao/1/',
    koreanCredit:
        '오떡닷컴 한국어판 · CC BY 4.0 · 장 단위로 정리. 11장 및 64장의 아름드리나무 대목은 쓰는 인간이 왕필본에서 새로 옮겼습니다.',
    license: 'https://creativecommons.org/licenses/by/4.0/',
    originalLicense: 'https://creativecommons.org/licenses/by-sa/4.0/',
    passages: [
      (
        label: '빈 곳의 쓰임',
        text:
            '서른 개 바큇살이 바퀴통 하나에 모인다. 그 가운데가 비어 있어 수레를 쓸 수 있다. 흙을 빚어 그릇을 만든다. 그 속이 비어 있어 그릇을 쓸 수 있다. 문과 창을 내어 방을 만든다. 그 안이 비어 있어 방을 쓸 수 있다. 그러니 있는 것이 이로움을 주는 것은 없는 것이 쓰임을 내어 주기 때문이다.',
        scene: '수레와 그릇과 방에서 사람이 실제로 쓰는 자리가 어디인지 돌아봅니다.',
        location: '11장',
      ),
      (
        label: '발아래서 시작되는 길',
        text:
            '두 팔로 안을 나무도 터럭만 한 싹에서 자라고, 아홉 층 누대도 흙을 쌓아 올리는 데서 일어서며, 천 리 길도 발아래서 시작된다.',
        scene: '나무와 누대와 길이 처음 생기는 자리를 차례로 짚습니다.',
        location: '64장',
      ),
    ],
  ),
  RestoredBook(
    id: 'analects',
    searchTerms: ['중국 철학', '유교'],
    title: '논어',
    author: '공자와 제자들',
    language: '한문',
    source: 'https://zh.wikisource.org/wiki/論語/全覽',
    credit: '중국어 위키문헌 · 통행본 20편 · 편과 절 구분 유지, 교감 주석 제외',
    koreanSource: 'https://otteok.com/analects/1/',
    koreanCredit:
        '오떡닷컴 한국어판 · CC BY 4.0 · 각 절의 문단을 묶었습니다. 학이 3절과 위정 11절은 쓰는 인간이 한문에서 새로 옮겼습니다. 판본에 따라 절을 나누는 위치가 다릅니다.',
    license: 'https://creativecommons.org/licenses/by/4.0/',
    originalLicense: 'https://creativecommons.org/licenses/by-sa/4.0/',
    passages: [
      (
        label: '말과 낯빛',
        text: '공자가 말했다. “말을 그럴듯하게 꾸미고 낯빛을 보기 좋게 짓는 데에는 인이 드물다.”',
        scene: '공자는 사람의 말투와 얼굴빛만으로 그 속의 마음을 헤아릴 수 있는지 묻습니다.',
        location: '학이 3절',
      ),
      (
        label: '옛것을 다시 익히는 일',
        text: '공자가 말했다. “전에 익힌 것을 되짚어 새것을 알게 된다면, 그런 이는 남의 스승이 될 만하다.”',
        scene: '스승의 자격을 이야기하며, 이미 배운 것에 다시 마음을 기울이는 일을 듭니다.',
        location: '위정 11절',
      ),
    ],
  ),
  RestoredBook(
    id: 'dhammapada',
    searchTerms: ['불교', '불경', '붓다'],
    title: '법구경',
    author: '초기불교 전승',
    language: '팔리어',
    source:
        'https://github.com/suttacentral/bilara-data/tree/7c7e20eaccc418d431568ac9e27fbcdd1562f5bf/root/pli/ms/sutta/kn/dhp',
    credit: 'SuttaCentral · Mahāsaṅgīti 팔리어판 · 26품 423게 · 게송별 행 구분, 품의 끝맺음말 제외',
    koreanSource: 'https://otteok.com/dhammapada/1/',
    koreanCredit:
        '오떡닷컴 한국어판 · CC BY 4.0 · 26품 423게, 합송된 게송의 번호 범위를 유지했습니다. 5게와 81게는 쓰는 인간이 팔리어에서 새로 옮겼습니다.',
    license: 'https://creativecommons.org/licenses/by/4.0/',
    originalLicense: 'https://creativecommons.org/publicdomain/zero/1.0/',
    passages: [
      (
        label: '원한이 가라앉는 자리',
        text: '이 세상에서 원한은 원한으로 가라앉은 적이 없다. 원한을 품지 않아야 가라앉는다. 이는 예부터 이어 온 법이다.',
        scene: '모욕과 다툼을 되새기는 마음을 이야기한 뒤, 그 원한이 어떻게 잦아드는지 말합니다.',
        location: '쌍의 품 · 5게',
      ),
      (
        label: '한 덩이 바위',
        text: '한 덩이 바위가 바람에도 움직이지 않듯, 슬기로운 이들은 나무라는 말에도 기리는 말에도 흔들리지 않는다.',
        scene: '바람을 받는 바위에 빗대어 남의 말을 듣는 마음을 그립니다.',
        location: '지혜로운 이의 품 · 81게',
      ),
    ],
  ),
];
