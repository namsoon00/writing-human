part of 'cafe_world.dart';

extension CafeStoneGarden on CafeWorld {
  static const _stackTable = CafePoint(1.23, .49, -6.60);
  static const _stoneRadii = [
    CafePoint(.115, .048, .086),
    CafePoint(.095, .042, .072),
    CafePoint(.075, .034, .061),
    CafePoint(.053, .028, .043),
  ];

  void _stoneGarden() {
    const stone = Color(0xffaca594), cap = Color(0xff8b8978);
    const tower = CafePoint(.39, 0, -7.87);
    const towerBase = .74;
    _object(CafeWorld.stonePagodaId, '작은 석탑', CafeObjectKind.garden, tower, () {
      if (!_model(
        CafeModel.stonePagoda,
        tower,
        const CafePoint(.68, 1.10, .68),
      )) {
        _stoneTier(tower, 0, .11, towerBase, .66, stone);
        _stoneTier(tower, .11, .23, .60, .52, stone);
        for (var i = 0; i < 3; i++) {
          final base = .23 + i * .255;
          final width = .43 - i * .070;
          _stoneTier(tower, base, base + .161, width * .70, width * .64, stone);
          _stoneTier(tower, base + .161, base + .255, width, width * .68, cap);
        }
        cylinder(tower.x, 1.0475, tower.z, .057, .105, stone, sides: 8);
      }
      obstacles.add(
        Rect.fromCenter(
          center: Offset(tower.x, tower.z),
          width: towerBase,
          height: towerBase,
        ),
      );
    });
    const lantern = CafePoint(.36, 0, -6.99);
    const lanternBase = .44, glassBottom = .46, glassTop = .695;
    const lightHeight = (glassBottom + glassTop) / 2;
    _object(
      CafeWorld.stoneLanternId,
      '석등',
      CafeObjectKind.light,
      lantern + const CafePoint(0, lightHeight, 0),
      () {
        final imported = _model(
          CafeModel.stoneLantern,
          lantern,
          const CafePoint(.45, .925, .45),
        );
        if (!imported) {
          _stoneTier(lantern, 0, .095, lanternBase, .37, stone);
          _stoneTier(lantern, .095, .39, .19, .15, stone);
          _stoneTier(lantern, .39, glassBottom, .34, .32, cap);
        }
        final gain = 1.65 * space.light(CafeWorld.stoneLanternId);
        final lit = gain > 0;
        _lanternGlass(
          lantern.x,
          lantern.z,
          glassBottom,
          glassTop,
          imported ? .063 : .098,
          lit ? 'yard.lantern.glass' : 'yard.lantern.off',
          color: lit ? const Color(0xffd7b280) : const Color(0xff8d8275),
        );
        if (!imported) {
          for (final dx in [-.111, .111]) {
            for (final dz in [-.111, .111]) {
              box(
                lantern.x + dx,
                lightHeight,
                lantern.z + dz,
                .050,
                glassTop - glassBottom,
                .050,
                stone,
                surface: CafeSurface.fieldstone,
              );
            }
          }
          _stoneTier(lantern, glassTop, .75, lanternBase, .40, cap);
          _stoneTier(lantern, .75, .855, .40, .12, stone);
          cylinder(lantern.x, .8775, lantern.z, .047, .045, cap, sides: 8);
        }
        wallLights.add(lantern + const CafePoint(0, lightHeight, 0));
        wallGains.add(gain);
        obstacles.add(
          Rect.fromCenter(
            center: Offset(lantern.x, lantern.z),
            width: lanternBase,
            height: lanternBase,
          ),
        );
      },
    );
    final stack = space.stackedStones;
    _object(
      CafeWorld.stoneStackId,
      '돌탑 쌓기',
      CafeObjectKind.garden,
      _stackTable,
      () {
        if (!_model(
          CafeModel.stoneTable,
          CafePoint(_stackTable.x, 0, _stackTable.z),
          const CafePoint(.98, .49, .57),
        )) {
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
        }
        cylinder(
          _stackTable.x - .24,
          .49,
          _stackTable.z + .095,
          .154,
          .024,
          stone,
          sides: 14,
        );
        for (var i = 0; i < _stoneRadii.length; i++) {
          final first = faces.length;
          final radii = _stoneRadii[i];
          final center = i < stack ? _placedStone(i) : _looseStone(i);
          if (!_model(
            CafeModel.pebble,
            center - CafePoint(0, radii.y, 0),
            radii * 2,
            turn: .18 + i * 1.1,
          )) {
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
          }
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
        index.isEven ? .035 : .275,
        _stoneRadii[index].y,
        index < 2 ? .004 : .195,
      );

  CafePoint _placedStone(int index) {
    var y = .514;
    for (var i = 0; i < index; i++) {
      y += _stoneRadii[i].y * 2 - .005;
    }
    return CafePoint(
      _stackTable.x - .24 + (index.isEven ? -.013 : .011) * index / 3,
      y + _stoneRadii[index].y,
      _stackTable.z + .095 + (index.isEven ? .007 : -.011) * index / 3,
    );
  }

  CafePoint stoneStackApproach(CafeObject tray) =>
      tray.pivot + _useRotate(const CafePoint(.065, 1.13, .55), tray.yaw, 0);

  CafePoint _stoneTravel(int index, double progress) {
    final t = CafeBody.ease((progress - .24) / .52);
    return (_placedStone(index) - _looseStone(index)) * t +
        CafePoint(0, .13 * math.sin(t * math.pi), 0);
  }

  CafePoint? stoneInHand(CafeUseFrame use, CafeObject tray) {
    final index = space.stackedStones;
    if (use.kind != CafeUseKind.stackStone ||
        index >= CafeSpace.stoneStackLimit) {
      return null;
    }
    final local = _looseStone(index) - _stackTable;
    return tray.pivot +
        _useRotate(local + _stoneTravel(index, use.progress), tray.yaw, 0);
  }

  Iterable<CafeFace> _presentStoneStack(
    CafeUseFrame use,
    CafeObject tray,
  ) sync* {
    final index = space.stackedStones;
    final offset = index == CafeSpace.stoneStackLimit
        ? const CafePoint(0, 0, 0)
        : _useRotate(_stoneTravel(index, use.progress), tray.yaw, 0);
    for (final face in facesForObject(tray.id)) {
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
