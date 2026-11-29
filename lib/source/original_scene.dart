import '../data/model.dart';
import '../data/writing_title.dart';
import 'shorts_excerpts.dart';

/// Reading context belongs to the reference, outside the editable passage.
class OriginalScene {
  const OriginalScene(this.heading, this.description, this.illustration);

  final String heading, description, illustration;

  static OriginalScene? forOriginal(RegisteredOriginal original) {
    if (!original.canTranscribe) return null;
    final curated = ShortsExcerpt.forOriginal(original.text, original.citation);
    if (curated != null) {
      return OriginalScene(curated.title, curated.scene, curated.illustration);
    }

    final title = originalWritingTitle(original);
    final writingRange = original.writingRange;
    final passage = original.text.substring(
      writingRange?.start ?? 0,
      writingRange?.end,
    );
    for (final (work, evidence, scene, image) in _knownScenes) {
      if (work == title && evidence.hasMatch(passage)) {
        return OriginalScene(title, scene, image);
      }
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
        return OriginalScene('앞선 문장', sentence, _book);
      }
    }

    // These are motifs present in the selected passage. They do not infer
    // missing plot, identify the speaker or label the author's intentions.
    final head = title.isEmpty ? '글 속 단서' : title;
    var first = passage.length;
    OriginalScene? clue;
    for (final (pattern, description, image) in _motifs) {
      final match = pattern.firstMatch(passage);
      if (match != null && match.start < first) {
        first = match.start;
        clue = OriginalScene(head, description, image);
      }
    }
    if (clue != null) return clue;

    final lines = passage.split('\n').where((line) => line.trim().isNotEmpty);
    if (lines.take(2).length == 2 &&
        lines.every((line) => _dialogueLine.hasMatch(line.trimLeft()))) {
      return OriginalScene(head, '말을 주고받는 장면이 이어져요.', _book);
    }
    return OriginalScene(head, '원문에 담긴 앞뒤 상황을 알기 어려워요.', _book);
  }
}

const _book = 'assets/images/cafe-art-book.webp';
const _flowers = 'assets/images/cafe-art-botanical.webp';
const _landscape = 'assets/images/cafe-art-pond.webp';
const _sunset = 'assets/images/shorts-scene-sunset.webp';

final _completeSentence = RegExp(r'[^.!?。！？\n]+[.!?。！？]+[”’」』"]*');
final _dialogueLine = RegExp(r'^[“「『"—]');

final _knownScenes = <(String, RegExp, String, String)>[
  (
    '어린 왕자',
    RegExp(r'(슬프|슬플|슬퍼|슬픔).*(해\s*지|해가\s*지|노을|일몰)', dotAll: true),
    '어린 왕자는 작은 별에서 의자를 옮겨 노을을 여러 번 봐요.',
    _sunset,
  ),
  (
    '별 헤는 밤',
    RegExp(r'별.*이름', dotAll: true),
    '밤하늘의 별을 헤며 그리운 사람들의 이름을 떠올려요.',
    _sunset,
  ),
  (
    '진달래꽃',
    RegExp(r'진달래꽃.*뿌리', dotAll: true),
    '떠나는 사람을 말없이 보내며 가는 길에 진달래꽃을 뿌리겠다고 해요.',
    _flowers,
  ),
  (
    '청포도',
    RegExp(r'청포도.*손님', dotAll: true),
    '청포도가 익는 칠월, 기다리던 손님이 찾아오는 모습을 그려요.',
    _flowers,
  ),
];

final _motifs = <(RegExp, String, String)>[
  (RegExp(r'노을|일몰|해\s*지는|해가\s*지는|저녁빛'), '저녁빛과 저무는 해가 떠오르는 표현이 있어요.', _sunset),
  (
    RegExp(r'빗소리|빗방울|빗줄기|비가\s*(오|내리|그치)|비를\s*맞'),
    '비가 내리는 날의 풍경을 떠올릴 수 있어요.',
    _landscape,
  ),
  (RegExp(r'밤하늘|별빛|별자리|달빛|보름달'), '밤하늘을 떠올리게 하는 표현이 있어요.', _sunset),
  (RegExp(r'눈송이|함박눈|첫눈|눈이\s*(쌓|내리)'), '눈 내리는 풍경을 떠올리게 하는 표현이 있어요.', _landscape),
  (RegExp(r'꽃잎|꽃이\s*피|새싹|진달래|장미|화원'), '꽃이나 식물이 글 속 풍경을 그리는 단서가 돼요.', _flowers),
  (RegExp(r'숲속|나뭇잎|나무\s*사이|뒤뜰|마당|정원'), '나무와 풀 가까이에서 볼 수 있는 풍경이 나와요.', _flowers),
  (RegExp(r'파도|물결|물가|강물|바닷가|연못'), '물가의 풍경을 떠올리게 하는 표현이 있어요.', _landscape),
  (RegExp(r'편지|안부|답장'), '편지나 안부가 글의 상황을 읽는 단서가 돼요.', _book),
  (RegExp(r'그리워|그리움|그리운|떠나간|떠난\s*사람'), '누군가나 지나간 때를 그리워하는 말이 나와요.', _book),
  (RegExp(r'이별|헤어지|작별'), '헤어짐을 떠올리게 하는 말이 나와요.', _book),
];
