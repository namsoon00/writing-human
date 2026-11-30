import '../data/model.dart';
import '../data/writing_title.dart';
import 'novel_passages.dart';
import 'representative_shelf.dart';
import 'shorts_excerpts.dart';
import 'work_illustrations.dart';

/// Reading context belongs to the reference, outside the editable passage.
class OriginalScene {
  const OriginalScene(
    this.heading,
    this.description,
    this.illustration, {
    String? preview,
    this.hasContext = true,
  }) : preview = preview ?? description;

  final String heading, description, preview;
  final String? illustration;
  final bool hasContext;

  static OriginalScene? forOriginal(RegisteredOriginal original) {
    if (!original.canTranscribe) return null;
    final writingRange = original.writingRange;
    final passage = original.text.substring(
      writingRange?.start ?? 0,
      writingRange?.end,
    );
    final curated = ShortsExcerpt.forOriginal(passage, original.citation);
    if (curated != null) {
      return OriginalScene(
        curated.title,
        curated.scene,
        curated.illustration,
        preview: curated.scenePreview,
      );
    }

    if (addedWorldWorkForPassage(passage, original.citation)
        case ShelfWorldWork(
          :final title,
          passage: NovelPassage(scene: final scene?),
          :final illustration,
        )) {
      return OriginalScene(title, scene, illustration);
    }

    if (additionalWorldScene(passage, original.citation) case (
      :final title,
      :final scene,
    )) {
      return OriginalScene(
        title,
        scene,
        passageIllustration(passage, original.citation),
      );
    }

    if (representativeKoreanScene(passage, original.citation) case (
      title: final title,
      description: final description,
    )) {
      return OriginalScene(
        title,
        description,
        passageIllustration(passage, original.citation),
      );
    }

    final title = originalWritingTitle(original);
    final illustration = passageIllustration(passage, original.citation);
    if (illustration != null && passage.trim() == unwrittenLines) {
      return OriginalScene(
        '오늘의 문장',
        '빈 줄 곁에 펼쳐 둔 책이 보여요. 아무것도 써 내려가지 못한 날에도 책과 함께한 시간은 남는다는 잔잔한 위로가 담겨요.',
        illustration,
      );
    }
    for (final (work, evidence, scene, preview) in _knownScenes) {
      if ((work == title ||
              (work == '귀천' && _hasGuicheonHeading.hasMatch(passage))) &&
          evidence.hasMatch(passage)) {
        return OriginalScene(work, scene, illustration, preview: preview);
      }
    }

    // Keep the motif and feeling distinct so the wording does not imply causation.
    const heading = '글의 분위기';
    final motif = _firstCue(_motifs, passage);
    final feeling = _firstCue(_feelings, passage, checkNegation: true);
    if (motif != null && feeling != null) {
      return OriginalScene(
        heading,
        '${motif.$2} ${feeling.$2}',
        illustration,
        preview: '${motif.$3}에 ${feeling.$3}이 묻어나요.',
      );
    }
    if ((motif ?? feeling) case final cue?) {
      return OriginalScene(heading, cue.$2, illustration);
    }

    final start = writingRange?.start ?? 0;
    if (start > 0) {
      final before = original.text.substring(0, start).trimRight();
      final sentence = _completeSentence
          .allMatches(before)
          .lastOrNull
          ?.group(0)
          ?.trim();
      if (sentence != null &&
          sentence.length >= 8 &&
          sentence.length <= 75 &&
          RegExp(r'[가-힣A-Za-z]').hasMatch(sentence)) {
        return OriginalScene('앞선 문장', sentence, illustration);
      }
    }

    final lines = passage.split('\n').where((line) => line.trim().isNotEmpty);
    if (lines.take(2).length == 2 &&
        lines.every((line) => _dialogueLine.hasMatch(line.trimLeft()))) {
      return OriginalScene(heading, '인물의 말이 이어지며 장면이 대화로 펼쳐져요.', illustration);
    }
    return OriginalScene(
      heading,
      '이 글만으로는 앞뒤 상황을 알기 어려워요.',
      illustration,
      preview: '맥락을 알기 어려워요.',
      hasContext: false,
    );
  }
}

final _completeSentence = RegExp(r'[^.!?。！？\n]+[.!?。！？]+[”’」』"]*');
final _dialogueLine = RegExp(r'^[“「『"—]');
final _hasGuicheonHeading = RegExp(
  r'^\s*귀천[\s|｜:·—]*(?:\(?歸天\)?[\s|｜:·—]*)?(?:천상병|나\s*하늘)',
);

final _knownScenes = <(String, RegExp, String, String)>[
  (
    '어린 왕자',
    RegExp(r'(슬프|슬플|슬퍼|슬픔).*(해\s*지|해가\s*지|노을|일몰)', dotAll: true),
    '어린 왕자는 작은 별에서 의자를 옮겨 여러 번 노을을 바라봐요. 슬픈 날마다 같은 풍경에 조용히 마음을 기대는 장면이에요.',
    '슬픈 날이면 어린 왕자는 노을에 마음을 기대요.',
  ),
  (
    '별 헤는 밤',
    RegExp(r'별.*이름', dotAll: true),
    '밤하늘의 별을 하나씩 헤며 멀리 있는 사람들의 이름을 불러 봐요. 별빛이 맑을수록 그 이름들이 있는 곳은 더 멀게 느껴져요.',
    '별을 헤는 동안 멀리 있는 이름들이 하나씩 떠올라요.',
  ),
  (
    '진달래꽃',
    RegExp(r'진달래꽃.*뿌리', dotAll: true),
    '떠나는 사람의 발밑에 진달래를 뿌려 주겠다고 해요. 꽃을 놓아 주는 다정한 손길 뒤로 차마 드러내지 않는 이별의 슬픔이 느껴져요.',
    '진달래를 뿌리는 손길에 말 못 할 이별이 담겨요.',
  ),
  (
    '청포도',
    RegExp(r'청포도.*손님', dotAll: true),
    '청포도가 익는 칠월, 화자는 오래 기다려 온 손님을 맞을 자리를 그려요. 푸른 포도와 흰 모시 수건에 조심스러운 기대가 묻어나요.',
    '청포도가 익는 칠월, 기다리던 손님을 맞을 마음이에요.',
  ),
  (
    '귀천',
    RegExp(r'하늘로\s*돌아가.*(?:이슬|노을|소풍)', dotAll: true),
    '화자는 이슬과 노을을 벗 삼아 하늘로 돌아가는 모습을 그려요. 삶을 한 번의 소풍처럼 돌아보는 말에 세상을 향한 담담하고 다정한 작별이 담겨요.',
    '세상을 한 번의 소풍처럼 돌아보는 다정한 작별이에요.',
  ),
];

typedef _Cue = (RegExp, String, String);

final _negation = RegExp(r'(?:[가-힣]{0,2}지\s*(?:않|못)|(?:은|는|이|가)\s*없)');

_Cue? _firstCue(List<_Cue> cues, String text, {bool checkNegation = false}) {
  var first = text.length;
  _Cue? found;
  for (final cue in cues) {
    for (final match in cue.$1.allMatches(text)) {
      if (match.start >= first) break;
      if (checkNegation && _negation.matchAsPrefix(text, match.end) != null) {
        continue;
      }
      first = match.start;
      found = cue;
      break;
    }
  }
  return found;
}

final _motifs = <_Cue>[
  (
    RegExp(r'노을|일몰|해\s*지는|해가\s*지는|저녁빛'),
    '해가 저무는 저녁빛이 글의 한 장면을 물들여요.',
    '저무는 저녁빛',
  ),
  (
    RegExp(r'빗소리|빗방울|빗줄기|비가\s*(오|내리)|비를\s*맞'),
    '비가 내리는 날의 풍경이 소리나 물기를 따라 다가와요.',
    '비 오는 풍경',
  ),
  (RegExp(r'비가\s*(그치|그쳤)|비가\s*갠'), '비가 그치고 난 뒤의 빛과 공기를 떠올리게 해요.', '비 갠 풍경'),
  (RegExp(r'밤하늘|별빛|별자리|달빛|보름달'), '밤하늘과 그 위에 떠 있는 빛이 글의 시선을 끌어요.', '밤의 빛'),
  (
    RegExp(r'눈송이|함박눈|첫눈(?!에)|눈이\s*(쌓|내리)'),
    '내리는 눈을 따라 계절이 눈앞에 그려져요.',
    '눈 내리는 풍경',
  ),
  (
    RegExp(r'꽃잎|꽃이\s*피|새싹|진달래|장미|화원'),
    '꽃과 식물의 모습으로 글 속 풍경이 조금씩 펼쳐져요.',
    '꽃이 놓인 풍경',
  ),
  (RegExp(r'숲속|나뭇잎|나무\s*사이|뒤뜰|앞마당|정원'), '나무나 풀을 가까이 바라보듯 풍경이 그려져요.', '초록 풍경'),
  (RegExp(r'파도|물결|물가|강물|바닷가|연못'), '물결과 물가가 글 속 풍경의 중심에 있어요.', '물가 풍경'),
  (RegExp(r'편지|안부|답장'), '편지와 안부를 통해 사람 사이의 거리가 느껴져요.', '안부를 건네는 말'),
];

final _feelings = <_Cue>[
  (RegExp(r'그리워|그리웠|그리움|그리운'), '곁에 없는 사람이나 지난날을 자꾸 돌아보는 마음이 묻어나요.', '그리움'),
  (RegExp(r'쓸쓸|외로|적막|고독'), '홀로 남은 듯한 쓸쓸함이 문장에 배어 있어요.', '쓸쓸함'),
  (RegExp(r'이별|헤어지|작별'), '누군가를 떠나보내는 순간의 여운이 남아요.', '헤어짐의 여운'),
  (RegExp(r'두렵|두려|겁이\s*나|무서웠'), '마음을 놓기 어려운 두려움이 문장에 배어 있어요.', '두려움'),
  (RegExp(r'설레|설렘|기대했|기대하는'), '다가올 일을 기다리는 마음이 문장을 밝게 해요.', '설렘'),
  (RegExp(r'안도|마음이\s*놓|다행'), '걱정을 한숨 내려놓는 듯한 안도감이 느껴져요.', '안도감'),
  (RegExp(r'슬펐|슬프|슬퍼|슬픔|슬플'), '슬픔을 말로 꺼내 놓는 순간이에요.', '슬픔'),
  (RegExp(r'기뻤|기쁘|기쁨|행복했'), '마음이 밝아지는 순간의 기쁨이 느껴져요.', '기쁨'),
];
