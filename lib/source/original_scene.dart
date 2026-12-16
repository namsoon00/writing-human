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
    if (!original.canTranscribe ||
        original.photoId != null ||
        original.citation.trim().isEmpty) {
      return null;
    }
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
      if (work == title && evidence.hasMatch(passage)) {
        return OriginalScene(work, scene, illustration, preview: preview);
      }
    }
    if (illustration == null) return null;
    return OriginalScene(title, '', illustration, hasContext: false);
  }
}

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
