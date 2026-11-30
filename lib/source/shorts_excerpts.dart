/// Excerpts, translations and illustrations produced for 하루 한 줄 필사.
class ShortsExcerpt {
  const ShortsExcerpt({
    required this.id,
    required this.title,
    required this.author,
    required this.label,
    required this.text,
    required this.scene,
    required this.scenePreview,
    required this.sourceUrl,
    this.readingLines,
  });

  final String id, title, author, label, text, scene, scenePreview, sourceUrl;
  final List<String>? readingLines;

  String get citation => '$title · $author · 직접 번역 · $sourceUrl';
  String get illustration => 'assets/images/shorts-scene-$id.webp';

  static ShortsExcerpt? forOriginal(String text, String citation) =>
      shortsExcerpts
          .where(
            (entry) =>
                entry.text == text &&
                '${entry.citation} · ${entry.label}' == citation,
          )
          .firstOrNull;
}

const shortsExcerpts = [
  ShortsExcerpt(
    id: 'secret-garden',
    title: '비밀의 화원',
    author: '프랜시스 호지슨 버넷',
    label: '다가오는 봄',
    text: '봄은 빗속에 햇살이 비치고, 햇살 속에 비가 내리고, 땅 밑에서 새싹들이 올라올 준비를 하는 거야.',
    readingLines: [
      '봄은 빗속에',
      '햇살이 비치고,',
      '햇살 속에 비가 내리고,',
      '땅 밑에서 새싹들이 올라올',
      '준비를 하는 거야.',
    ],
    scene:
        '메리는 방 안의 콜린에게 비와 햇살이 번갈아 드는 봄을 그려 줘요. 아직 보이지 않는 새싹을 기다리는 말에 봄을 맞는 설렘이 번져요.',
    scenePreview: '메리의 봄 이야기에는 새싹을 기다리는 설렘이 담겨요.',
    sourceUrl:
        'https://standardebooks.org/ebooks/frances-hodgson-burnett/the-secret-garden/text/chapter-13',
  ),
  ShortsExcerpt(
    id: 'little-women',
    title: '작은 아씨들',
    author: '루이자 메이 올컷',
    label: '내 배를 모는 법',
    text: '지금까진 날씨가 좋았어. 얼마나 오래갈진 모르지만 폭풍이 두렵진 않아. 내 배를 모는 법을 배우고 있으니까.',
    readingLines: [
      '지금까진 날씨가 좋았어.',
      '얼마나 오래갈진 모르지만',
      '폭풍이 두렵진 않아.',
      '내 배를 모는 법을',
      '배우고 있으니까.',
    ],
    scene:
        '에이미는 가족에게 결혼 생활을 항해에 빗대어 말해요. 바람이 거세져도 제 손으로 배를 몰겠다는 단단한 자신감이 느껴져요.',
    scenePreview: '에이미는 바람이 거세도 제 삶의 키를 놓지 않아요.',
    sourceUrl:
        'https://standardebooks.org/ebooks/louisa-may-alcott/little-women/text/chapter-44',
  ),
  ShortsExcerpt(
    id: 'wizard-of-oz',
    title: '오즈의 마법사',
    author: 'L. 프랭크 바움',
    label: '집만 한 곳은 없으니까',
    text:
        '우리 집이 아무리 쓸쓸하고 잿빛이어도, 우리는 세상에서 가장 아름다운 곳보다 우리 집에서 살고 싶어. 집만 한 곳은 없으니까.',
    readingLines: [
      '우리 집이 아무리',
      '쓸쓸하고 잿빛이어도,',
      '우리는 세상에서 가장',
      '아름다운 곳보다',
      '우리 집에서 살고 싶어.',
      '집만 한 곳은 없으니까.',
    ],
    scene:
        '허수아비는 이렇게 아름다운 곳을 두고 왜 잿빛 캔자스로 돌아가려는지 물어요. 도로시의 대답에는 익숙한 집을 향한 그리움이 묻어나요.',
    scenePreview: '도로시는 잿빛 캔자스의 자기 집을 그리워해요.',
    sourceUrl:
        'https://standardebooks.org/ebooks/l-frank-baum/the-wonderful-wizard-of-oz/text/chapter-4',
  ),
  ShortsExcerpt(
    id: 'pride-and-prejudice',
    title: '오만과 편견',
    author: '제인 오스틴',
    label: '지난 일을 떠올릴 때',
    text: '지난 일은 떠올렸을 때 마음이 즐거워지는 것만 생각해요.',
    readingLines: ['지난 일은 떠올렸을 때', '마음이 즐거워지는 것만', '생각해요.'],
    scene:
        '다아시가 예전에 쓴 편지의 모진 말을 후회하자 엘리자베스가 답해요. 기쁜 기억을 간직하자는 말에 상대를 편하게 해 주려는 다정함이 묻어나요.',
    scenePreview: '엘리자베스는 기쁜 일을 떠올리라며 다아시의 후회를 달래요.',
    sourceUrl:
        'https://standardebooks.org/ebooks/jane-austen/pride-and-prejudice/text/chapter-58',
  ),
  ShortsExcerpt(
    id: 'christmas-carol',
    title: '크리스마스 캐럴',
    author: '찰스 디킨스',
    label: '마음에 간직한 크리스마스',
    text: '크리스마스를 마음에 간직하고, 일 년 내내 그 마음을 지키려고 애쓰겠습니다.',
    readingLines: ['크리스마스를', '마음에 간직하고,', '일 년 내내 그 마음을', '지키려고 애쓰겠습니다.'],
    scene:
        '자기 묘비를 마주한 스크루지는 크리스마스의 마음을 일 년 내내 지키겠다고 다짐해요. 다가올 죽음에 대한 두려움이 삶을 바꾸겠다는 결심으로 이어져요.',
    scenePreview: '자기 묘비 앞에서 스크루지는 삶을 바꾸겠다고 다짐해요.',
    sourceUrl:
        'https://standardebooks.org/ebooks/charles-dickens/a-christmas-carol/text/chapter-4',
  ),
];
