part of 'cafe_world.dart';

extension _StoneGarden on CafeWorld {
  static const _stackTable = CafePoint(1.23, .49, -6.60);
  static const _stoneRadii = [
    CafePoint(.115, .048, .086),
    CafePoint(.095, .042, .072),
    CafePoint(.075, .034, .061),
    CafePoint(.053, .028, .043),
  ];

  void _stoneGarden() {
    const stone = Color(0xffaca594), cap = Color(0xff8b8978);
    const tower = CafePoint(.55, 0, -7.59);
    _object('garden.pagoda', '작은 석탑', CafeObjectKind.garden, tower, () {
      _stoneTier(tower, 0, .06, .44, .40, stone);
      _stoneTier(tower, .06, .12, .35, .31, stone);
      for (var i = 0; i < 3; i++) {
        final base = .12 + i * .125;
        final width = .248 - i * .040;
        _stoneTier(tower, base, base + .079, width * .70, width * .64, stone);
        _stoneTier(tower, base + .079, base + .124, width, width * .68, cap);
      }
      cylinder(tower.x, .494, tower.z, .034, .052, stone, sides: 8);
      obstacles.add(
        Rect.fromCenter(
          center: Offset(tower.x, tower.z),
          width: .44,
          height: .44,
        ),
      );
    });
    const lantern = CafePoint(.48, 0, -6.98);
    _object(
      'lamp.yard.stone',
      '석등',
      CafeObjectKind.light,
      lantern + const CafePoint(0, .41, 0),
      () {
        _stoneTier(lantern, 0, .07, .33, .28, stone);
        _stoneTier(lantern, .07, .30, .14, .11, stone);
        _stoneTier(lantern, .30, .35, .25, .24, cap);
        final gain = 1.65 * space.light('lamp.yard.stone');
        _lanternGlass(
          lantern.x,
          lantern.z,
          .35,
          .52,
          .073,
          gain > 0 ? 'yard.lantern.glass' : 'yard.lantern.off',
        );
        for (final dx in [-.083, .083]) {
          for (final dz in [-.083, .083]) {
            box(
              lantern.x + dx,
              .437,
              lantern.z + dz,
              .037,
              .174,
              .037,
              stone,
              surface: CafeSurface.fieldstone,
            );
          }
        }
        _stoneTier(lantern, .524, .56, .33, .30, cap);
        _stoneTier(lantern, .56, .64, .30, .09, stone);
        cylinder(lantern.x, .64, lantern.z, .035, .035, cap, sides: 8);
        wallLights.add(lantern + const CafePoint(0, .43, 0));
        wallGains.add(gain);
        obstacles.add(
          Rect.fromCenter(
            center: Offset(lantern.x, lantern.z),
            width: .33,
            height: .33,
          ),
        );
      },
    );
    final stack = space.stackedStones;
    _object(
      CafeWorld.stoneStackId,
      stack < CafeSpace.stoneStackLimit ? '돌탑 쌓기' : '완성한 돌탑',
      CafeObjectKind.garden,
      _stackTable,
      () {
        box(
          _stackTable.x,
          .205,
          _stackTable.z,
          .69,
          .41,
          .38,
          stone,
          surface: CafeSurface.fieldstone,
        );
        box(
          _stackTable.x,
          .448,
          _stackTable.z,
          .98,
          .084,
          .57,
          cap,
          surface: CafeSurface.fieldstone,
        );
        cylinder(
          _stackTable.x - .24,
          .49,
          _stackTable.z,
          .154,
          .024,
          stone,
          sides: 14,
        );
        for (var i = 0; i < _stoneRadii.length; i++) {
          final first = faces.length;
          final radii = _stoneRadii[i];
          _oval(
            i < stack ? _placedStone(i) : _looseStone(i),
            radii,
            const [
              Color(0xff9b9180),
              Color(0xffbbb1a4),
              Color(0xff8d9286),
              Color(0xffc7b299),
            ][i],
            yaw: .18 + i * 1.1,
            segments: 12,
            rings: 5,
            surface: CafeSurface.fieldstone,
          );
          for (var j = first; j < faces.length; j++) {
            faces[j].part = i == stack
                ? 'stone.next'
                : i < stack
                ? 'stone.placed'
                : 'stone.loose';
          }
        }
        obstacles.add(
          Rect.fromCenter(
            center: Offset(_stackTable.x, _stackTable.z),
            width: .98,
            height: .57,
          ),
        );
      },
      type: CafeItemType.stoneStack,
    );
  }

  CafePoint _looseStone(int index) =>
      _stackTable +
      CafePoint(
        index.isEven ? .045 : .303,
        _stoneRadii[index].y,
        index < 2 ? -.132 : .126,
      );

  CafePoint _placedStone(int index) {
    var y = .514;
    for (var i = 0; i < index; i++) {
      y += _stoneRadii[i].y * 2 - .005;
    }
    return CafePoint(
      _stackTable.x - .24 + (index.isEven ? -.013 : .011) * index / 3,
      y + _stoneRadii[index].y,
      _stackTable.z + (index.isEven ? .007 : -.011) * index / 3,
    );
  }

  Iterable<CafeFace> _presentStoneStack(CafeUseFrame use, double yaw) sync* {
    final count = space.stackedStones;
    final t = cafeContactProgress(use);
    final offset = count == CafeSpace.stoneStackLimit
        ? const CafePoint(0, 0, 0)
        : _useRotate(_placedStone(count) - _looseStone(count), yaw, 0) * t +
              CafePoint(0, .15 * math.sin(t * math.pi), 0);
    for (final face in facesForObject(CafeWorld.stoneStackId)) {
      yield face.part == 'stone.next'
          ? _useFace(face, (point) => point + offset, (normal) => normal)
          : face;
    }
  }

  void _stoneTier(
    CafePoint center,
    double bottom,
    double top,
    double bottomWidth,
    double topWidth,
    Color color,
  ) {
    List<CafePoint> ring(double y, double width) => [
      for (final offset in const [
        Offset(-1, -1),
        Offset(1, -1),
        Offset(1, 1),
        Offset(-1, 1),
      ])
        CafePoint(
          center.x + offset.dx * width / 2,
          y,
          center.z + offset.dy * width / 2,
        ),
    ];
    final low = ring(bottom, bottomWidth), high = ring(top, topWidth);
    for (var i = 0; i < 4; i++) {
      final j = (i + 1) % 4;
      quad(
        low[i],
        high[i],
        high[j],
        low[j],
        color,
        surface: CafeSurface.fieldstone,
      );
    }
    quad(
      high[0],
      high[3],
      high[2],
      high[1],
      color,
      surface: CafeSurface.fieldstone,
    );
  }
}
