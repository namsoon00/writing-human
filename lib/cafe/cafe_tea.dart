import 'dart:ui';

enum CafeTeaFamily {
  green('녹차', true),
  roasted('볶은 차', true),
  white('백차', true),
  oolong('우롱차', true),
  black('홍차', true),
  dark('흑차', true),
  herbal('허브차', false);

  const CafeTeaFamily(this.label, this.caffeinated);
  final String label;
  final bool caffeinated;
}

/// Names are saved in CafeSpace. The recipes are first-infusion starting
/// points for loose tea, separate from the shortened time in the cafe.
enum CafeTea {
  saejak(
    CafeTeaFamily.green,
    '제주 세작',
    '한국 제주',
    '풋잎, 견과, 은은한 꽃향',
    '봄의 어린 찻잎을 쪄서 덖은 제주 녹차예요. 가볍게 구운 견과 향 뒤에 어린 잎의 단맛이 남아요.',
    '70도 · 1분 30초',
    '끓인 물을 미리 데운 잔에 한 번 옮겨 식혀 보세요.',
    '오설록 세작 우리기 안내',
    Color(0xffb5a359),
    9,
  ),
  sencha(
    CafeTeaFamily.green,
    '센차',
    '일본 교토 우지',
    '푸른 잎, 감칠맛, 은근한 단맛',
    '찻잎을 증기로 쪄 산화를 억제한 뒤 말아 말려요. 잎과 바다를 떠올리게 하는 향이 나기도 해요.',
    '80도 · 1분',
    '더 부드럽게 마시고 싶으면 같은 잎에 조금 더 식힌 물을 써 보세요.',
    '교토 차 생산자 우지차 안내',
    Color(0xffa2ad59),
    8,
  ),
  green(
    CafeTeaFamily.green,
    '실론 녹차',
    '스리랑카',
    '싱그러운 풀, 산뜻한 끝맛',
    '실론은 스리랑카의 옛 이름이에요. 실론 차에는 홍차와 녹차가 모두 있으며, 이 잔에는 녹차를 담아요.',
    '79~85도 · 2~3분',
    '풀 향 뒤에 떫은맛이 강하면 물 온도를 조금 낮추거나 일찍 따라 보세요.',
    'TeaSource 실론 녹차·우리기 안내',
    Color(0xffb3a66a),
    10,
  ),
  hojicha(
    CafeTeaFamily.roasted,
    '호지차',
    '일본 교토',
    '구운 밤, 장작, 캐러멜',
    '녹차 잎이나 줄기를 볶아 만들어요. 갈색 물빛과 따뜻한 볶은 향은 이 과정에서 생겨요.',
    '90~100도 · 30초',
    '향을 먼저 맡고 한 모금 마셔 보세요. 짧게 우려도 볶은 향이 또렷해요.',
    '일본 농림수산성·JETRO 일본 녹차 안내',
    Color(0xffa6693b),
    7,
  ),
  genmaicha(
    CafeTeaFamily.roasted,
    '현미 녹차',
    '일본',
    '볶은 현미, 고소한 밥, 풋잎',
    '녹차에 볶은 현미를 섞어요. 간혹 하얗게 튀어 오른 쌀알도 담겨 있어요.',
    '90~100도 · 30초',
    '뜨거운 물로 짧게 우려 쌀의 고소한 향과 녹차의 뒷맛을 함께 느껴 보세요.',
    '일본 농림수산성·JETRO 일본 녹차 안내',
    Color(0xffbd9b53),
    7,
  ),
  whitePeony(
    CafeTeaFamily.white,
    '백모단',
    '중국 푸젠',
    '건초, 배, 옅은 꽃향',
    '어린 싹과 잎을 시들리고 말려 만든 백차예요. 잎 사이에서 흰 솜털이 붙은 싹을 발견할 수 있어요.',
    '79~85도 · 2~3분',
    '잎의 부피가 큰 편이에요. 숟가락으로 눌러 담기보다 무게를 재면 다음 잔과 비교하기 쉬워요.',
    'TeaSource 백차·우리기 안내',
    Color(0xffd5b865),
    10,
  ),
  baozhong(
    CafeTeaFamily.oolong,
    '문산 포종차',
    '대만 북부 문산',
    '흰꽃, 어린 잎, 맑은 단맛',
    '길고 느슨하게 말린 잎을 쓰는 우롱차예요. 대만 문산의 포종차는 맑은 꽃향을 중심으로 맛봐요.',
    '91도 · 3~4분',
    '처음에는 뜨거운 잔의 꽃향을, 식은 뒤에는 단맛을 살펴보세요.',
    '대만 차 및 음료 연구소·TeaSource 우리기 안내',
    Color(0xffc3aa56),
    11,
  ),
  dongDing(
    CafeTeaFamily.oolong,
    '동정 우롱',
    '대만 난터우 루구',
    '구운 견과, 곡물, 단맛',
    '잎을 둥글게 말아 만든 우롱차예요. 볶은 정도에 따라 꽃향이 두드러지는 잔과 견과 향이 짙은 잔이 있어요.',
    '91도 · 3~4분',
    '다관에 잎이 펼쳐질 여유를 주세요. 첫 잔의 볶은 향과 다음 잔의 단맛을 비교해 보세요.',
    '대만 차 및 음료 연구소·TeaSource 우리기 안내',
    Color(0xffad793c),
    11,
  ),
  black(
    CafeTeaFamily.black,
    '윈난 홍차',
    '중국 윈난',
    '맥아, 꿀, 말린 과일',
    '윈난은 홍차도 만드는 산지예요. 잎과 어린 싹이 섞인 홍차에서는 붉은 물빛과 구수한 단향을 만날 수 있어요.',
    '100도 · 3~4분',
    '아무것도 섞지 않은 첫 모금에서 꿀처럼 남는 향을 느껴 보세요.',
    'TeaSource 윈난 홍차·우리기 안내',
    Color(0xffa46b36),
    12,
  ),
  darjeeling(
    CafeTeaFamily.black,
    '다르질링',
    '인도 서벵골 다르질링',
    '꽃, 포도, 가벼운 떫은맛',
    '히말라야 기슭의 차예요. 수확 철에 따라 맛이 달라지고, 두 번째 수확의 일부에서는 잘 익은 포도 같은 향이 나요.',
    '100도 · 3~4분',
    '포장에 수확 철이 적혀 있으면 두 잔을 비교해 보세요. 봄 차는 제품별 안내를 먼저 따르는 편이 좋아요.',
    '인도 차위원회·TeaSource 우리기 안내',
    Color(0xffb6763c),
    11,
  ),
  puer(
    CafeTeaFamily.dark,
    '숙보이차',
    '중국 윈난',
    '젖은 나무, 흙, 짙은 단맛',
    '찻잎을 쌓아 발효하는 과정을 거친 흑차예요. 진한 갈색 물빛에 오래된 나무를 닮은 향이 감돌아요.',
    '100도 · 2~3분',
    '서양식 다관에서는 이 시간으로 시작해 보세요. 작은 다구를 쓸 때는 짧게 여러 번 우리기도 해요.',
    'TeaSource 보이차·우리기 안내',
    Color(0xff795443),
    12,
  ),
  rooibos(
    CafeTeaFamily.herbal,
    '루이보스',
    '남아프리카공화국 세더버그',
    '말린 나무, 꿀, 부드러운 단맛',
    '남아프리카의 루이보스 식물을 말려 우려요. 붉은 루이보스의 잔은 붉은 호박빛이에요.',
    '100도 · 4~6분',
    '잎이 잘게 부서지기 쉬워 촘촘한 거름망을 쓰면 마시기 편해요.',
    '남아프리카 루이보스 협의회·TeaSource 우리기 안내',
    Color(0xffaa6141),
    13,
  );

  const CafeTea(
    this.family,
    this.label,
    this.origin,
    this.aroma,
    this.story,
    this.brew,
    this.tip,
    this.reference,
    this.color,
    this.cafeSeconds,
  );

  final CafeTeaFamily family;
  final String label, origin, aroma, story, brew, tip, reference;
  final Color color;
  final int cafeSeconds;

  Color get dryColor => switch (family) {
    CafeTeaFamily.green => const Color(0xff586143),
    CafeTeaFamily.roasted => const Color(0xff815434),
    CafeTeaFamily.white => const Color(0xff9c9070),
    CafeTeaFamily.oolong => const Color(0xff666043),
    CafeTeaFamily.black => const Color(0xff51382c),
    CafeTeaFamily.dark => const Color(0xff423529),
    CafeTeaFamily.herbal => const Color(0xffa15838),
  };
}

class CafeDeskTea {
  const CafeDeskTea({
    this.leaves,
    this.readyAt,
    this.remaining = 0,
    this.cupTea,
  });

  static const cupId = 'desk.window.cup';
  static const potId = 'desk.window.teapot';
  static const kettleId = 'desk.window.kettle';
  static const wasteId = 'desk.window.teaWaste';
  static const leafDishId = 'desk.window.teaLeaves';
  static const cupCapacity = 3;
  static const potCapacity = 6;

  final CafeTea? leaves, cupTea;
  final DateTime? readyAt;
  final int remaining;

  bool steeping(DateTime now) => readyAt?.isAfter(now) ?? false;

  double infusionProgress(DateTime now) {
    final seconds = leaves?.cafeSeconds;
    final ready = readyAt;
    if (seconds == null || ready == null) return 1;
    final remainingMs = ready.difference(now).inMilliseconds;
    return (1 - remainingMs / (seconds * 1000)).clamp(0.0, 1.0);
  }

  bool canAddWater(DateTime now) =>
      leaves != null && remaining == 0 && !steeping(now);
  bool canPour(DateTime now) => remaining > 0 && !steeping(now);

  CafeDeskTea withLeaves(CafeTea tea) =>
      CafeDeskTea(leaves: tea, cupTea: cupTea);

  CafeDeskTea addWater(DateTime now) => CafeDeskTea(
    leaves: leaves,
    readyAt: now.add(Duration(seconds: leaves!.cafeSeconds)),
    remaining: potCapacity,
    cupTea: cupTea,
  );

  CafeDeskTea emptyCup() =>
      CafeDeskTea(leaves: leaves, readyAt: readyAt, remaining: remaining);

  CafeDeskTea emptyPot() => CafeDeskTea(leaves: leaves, cupTea: cupTea);

  CafeDeskTea pour(int amount) => CafeDeskTea(
    leaves: leaves,
    readyAt: readyAt,
    remaining: remaining - amount,
    cupTea: leaves,
  );

  Map<String, dynamic> toJson() => {
    if (leaves != null) 'leaves': leaves!.name,
    if (cupTea != null) 'cup': cupTea!.name,
    if (readyAt != null) 'readyAt': readyAt!.millisecondsSinceEpoch,
    if (remaining > 0) 'remaining': remaining,
  };

  factory CafeDeskTea.read(Object? raw) {
    if (raw == null) return const CafeDeskTea();
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Invalid desk tea');
    }
    CafeTea? tea(String key) {
      final saved = raw[key];
      if (saved == null) return null;
      for (final tea in CafeTea.values) {
        if (saved == tea.name) return tea;
      }
      throw const FormatException('Unknown desk tea');
    }

    final leaves = tea('leaves'), cup = tea('cup');
    final at = raw['readyAt'], amount = raw['remaining'] ?? 0;
    if ((at != null && (at is! int || at < 0 || at > 8640000000000000)) ||
        amount is! int ||
        amount < 0 ||
        amount > potCapacity ||
        (amount > 0 && (leaves == null || at == null)) ||
        (at != null && leaves == null)) {
      throw const FormatException('Invalid infusion');
    }
    return CafeDeskTea(
      leaves: leaves,
      cupTea: cup,
      remaining: amount,
      readyAt: at == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(at as int),
    );
  }
}
