/// Excerpts, translations and illustrations produced for 하루 한 줄 필사.
class ShortsExcerpt {
  const ShortsExcerpt({
    required this.id,
    required this.title,
    required this.author,
    required this.label,
    required this.text,
    required this.scene,
    required this.sourceUrl,
  });

  final String id, title, author, label, text, scene, sourceUrl;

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
    scene: '방 안에 있는 콜린에게 메리가 다가오는 봄을 설명해요.',
    sourceUrl:
        'https://standardebooks.org/ebooks/frances-hodgson-burnett/the-secret-garden/text/chapter-13',
  ),
  ShortsExcerpt(
    id: 'little-women',
    title: '작은 아씨들',
    author: '루이자 메이 올컷',
    label: '내 배를 모는 법',
    text: '지금까진 날씨가 좋았어. 얼마나 오래갈진 모르지만 폭풍이 두렵진 않아. 내 배를 모는 법을 배우고 있으니까.',
    scene: '에이미가 가족에게 결혼 생활을 배를 모는 일에 빗대어 이야기해요.',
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
    scene: '허수아비가 왜 캔자스로 돌아가려는지 묻자 도로시는 집이 좋다고 말해요.',
    sourceUrl:
        'https://standardebooks.org/ebooks/l-frank-baum/the-wonderful-wizard-of-oz/text/chapter-4',
  ),
  ShortsExcerpt(
    id: 'pride-and-prejudice',
    title: '오만과 편견',
    author: '제인 오스틴',
    label: '지난 일을 떠올릴 때',
    text: '지난 일은 떠올렸을 때 마음이 즐거워지는 것만 생각해요.',
    scene: '다아시가 예전에 쓴 편지를 후회하자 엘리자베스가 답해요.',
    sourceUrl:
        'https://standardebooks.org/ebooks/jane-austen/pride-and-prejudice/text/chapter-58',
  ),
  ShortsExcerpt(
    id: 'christmas-carol',
    title: '크리스마스 캐럴',
    author: '찰스 디킨스',
    label: '마음에 간직한 크리스마스',
    text: '크리스마스를 마음에 간직하고, 일 년 내내 그 마음을 지키려고 애쓰겠습니다.',
    scene: '자기 묘비를 본 스크루지는 앞으로 어떻게 살지 이야기해요.',
    sourceUrl:
        'https://standardebooks.org/ebooks/charles-dickens/a-christmas-carol/text/chapter-4',
  ),
];
