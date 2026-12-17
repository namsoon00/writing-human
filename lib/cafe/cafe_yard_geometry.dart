part of 'cafe_world.dart';

extension _FrontYardGeometry on CafeWorld {
  CafePoint _verandaPoint(double x, double y, double z) {
    final point = CafePoint(x, y, z);
    return courtyard ? point : CafeWorld._fromYard(point);
  }

  void _verandaStructure() {
    const seam = CafeWorld._yardDoorZ;
    const fascia = seam + CafeWorld._verandaEaveDepth;
    const depth = .24;
    void timber(
      double x,
      double y,
      double z,
      double width,
      double height,
      double length, {
      bool trim = false,
    }) {
      final center = _verandaPoint(x, y, z);
      box(
        center.x,
        center.y,
        center.z,
        courtyard ? width : length,
        height,
        courtyard ? length : width,
        trim ? CafeWorld.oak : CafeWorld.dark,
        wood: true,
        layer: 1,
      );
    }

    final frameStart = faces.length;
    final previousTarget = _target;
    _target = courtyard ? CafeTarget.cafeReturn : CafeTarget.courtyard;
    final z = seam + (courtyard ? -depth / 2 : depth / 2);
    for (final x in [-2.21, 2.21]) {
      timber(x, 1.38, z, .22, 2.76, depth);
      timber(x * .955, 1.38, z, .035, 2.76, depth, trim: true);
    }
    timber(0, 2.85, z, 4.64, .20, depth);
    timber(0, 2.74, z, 4.24, .035, depth, trim: true);
    for (var i = frameStart; i < faces.length; i++) {
      faces[i].part = 'veranda.frame';
    }
    _target = previousTarget;

    if (!courtyard) return;
    final eaveStart = faces.length;
    timber(0, 2.80, fascia + .07, 4.68, .16, .14);
    timber(0, 2.91, (fascia + seam) / 2, 4.64, .11, seam - fascia);
    const boards = 12;
    const boardDepth = (seam - fascia) / boards;
    for (var i = 0; i < boards; i++) {
      timber(
        0,
        2.837,
        fascia + (i + .5) * boardDepth,
        4.62,
        .036,
        boardDepth - .006,
        trim: true,
      );
    }
    for (final x in [-2.25, 2.25]) {
      const postZ = 2.03;
      timber(x, 1.485, postZ, .18, 2.75, .18);
      box(
        x,
        .056,
        postZ,
        .23,
        .112,
        .23,
        const Color(0xff968a79),
        surface: CafeSurface.fieldstone,
        layer: 1,
      );
      obstacles.add(
        Rect.fromCenter(center: Offset(x, postZ), width: .21, height: .21),
      );
    }
    for (var i = eaveStart; i < faces.length; i++) {
      faces[i].part = 'veranda.eave';
    }
  }

  void _verandaPaving() {
    // A narrow path meets a straight landing under the outer edge of the roof.
    // At the house the room boundary still cuts through the same row of stone.
    const width = 2.30;
    const edge = CafeWorld._verandaEaveDepth;
    const rows = [
      (CafeWorld._verandaOuterDepth, edge, .675),
      (edge, -.95, width),
      (-.95, -.47, width),
      (-.47, .15, width),
    ];
    const mortar = .007;
    for (final (row, (near, far, halfWidth)) in rows.indexed) {
      void stone(
        double left,
        double right, {
        required bool joint,
        double tone = 0,
      }) {
        final inset = joint ? 0.0 : mortar;
        final start = courtyard ? near + inset : math.max(0.0, near + inset);
        final end = courtyard ? math.min(0.0, far - inset) : far - inset;
        if (end <= start) return;
        final corners = [
          (left * halfWidth, start),
          (left * halfWidth, end),
          (right * halfWidth, end),
          (right * halfWidth, start),
        ];
        faces.add(
          CafeFace(
            [
              for (final (x, z) in corners)
                _verandaPoint(x, joint ? .012 : .018, CafeWorld._yardDoorZ + z),
            ],
            Color.lerp(
              CafeWorld._verandaStone,
              CafeWorld.dark,
              joint ? .15 : tone,
            )!,
            surface: CafeSurface.limestone,
            part: CafeWorld.verandaPaving,
            layer: 0,
            textureCoordinates: [
              for (final (x, z) in corners)
                Offset(x / 1.8, (CafeWorld._yardDoorZ + z) / 1.8),
            ],
          ),
        );
      }

      stone(-1, 1, joint: true);
      final joints = row == 0
          ? const [-1.0, 0.0, 1.0]
          : row.isEven
          ? const [-1.0, -.60, -.20, .20, .60, 1.0]
          : const [-1.0, -.80, -.40, 0.0, .40, .80, 1.0];
      for (var tile = 0; tile < joints.length - 1; tile++) {
        stone(
          joints[tile] + mortar,
          joints[tile + 1] - mortar,
          joint: false,
          tone: ((row * 13 + tile * 7) % 6) * .017,
        );
      }
    }
  }

  void _yardRibbon(
    List<CafePoint> points,
    double width,
    Color color,
    String part, {
    bool closed = false,
    bool squareEnd = false,
    double height = .014,
    CafeSurface surface = CafeSurface.plain,
  }) {
    final n = points.length - (closed ? 1 : 0);
    CafePoint side(int i) {
      // The stone path ends against the veranda's straight edge.
      if (squareEnd && i == n - 1) return CafePoint(width / 2, 0, 0);
      final a = points[closed ? (i - 1) % n : math.max(0, i - 1)];
      final b = points[closed ? (i + 1) % n : math.min(n - 1, i + 1)];
      final d = (b - a).normalized;
      return CafePoint(d.z, 0, -d.x) * (width / 2);
    }

    CafePoint at(int i, double sign) {
      final edge = part == 'yard.earth'
          ? 1 + .025 * math.sin(i * 2.7) + .018 * math.cos(i * .91)
          : 1.0;
      final p = points[i] + side(i) * (sign * edge);
      return CafePoint(p.x, height, p.z);
    }

    for (var i = 0; i + 1 < points.length; i++) {
      final p = [at(i, -1), at(i + 1, -1), at(i + 1, 1), at(i, 1)];
      faces.add(
        CafeFace(
          p,
          weather == CafeWeather.rain
              ? Color.lerp(color, const Color(0xff596965), .18)!
              : color,
          surface: surface,
          materialTint:
              weather == CafeWeather.rain && surface == CafeSurface.earth
              ? const Color(0xffc5bcb0)
              : const Color(0xffffffff),
          layer: 1,
          part: part,
          textureCoordinates: p
              .map((q) => Offset(q.x / 1.8, q.z / 1.8))
              .toList(),
        ),
      );
      if (part == 'yard.earth') {
        for (final sign in [-1.0, 1.0]) {
          final a = at(i, sign), b = at(i + 1, sign);
          final fringe =
              (a + b) * .5 +
              side(i).normalized *
                  (sign * (.03 + .025 * (1 + math.sin(i * 3.7))));
          var edge = [
            a,
            b,
            fringe,
          ].map((p) => CafePoint(p.x, .010, p.z)).toList();
          if ((edge[1] - edge[0]).cross(edge[2] - edge[0]).y < 0) {
            edge = edge.reversed.toList();
          }
          faces.add(
            CafeFace(
              edge,
              color,
              surface: CafeSurface.earth,
              materialTint: weather == CafeWeather.rain
                  ? const Color(0xffbcb6a8)
                  : const Color(0xffe5e3ca),
              layer: 1,
              part: 'yard.earth.edge',
            ),
          );
        }
      }
      if (part == 'yard.stone' && i.isEven) {
        final a = at(i, -1),
            b = at(i, 1),
            d = (points[i + 1] - points[i]).normalized * .008;
        faces.add(
          CafeFace(
            [a, a + d, b + d, b],
            const Color(0xffc1b59d),
            layer: 1,
            part: 'yard.stone.joint',
          ),
        );
      }
    }
  }

  void _limestonePathTiles() {
    if (!models.meshes.containsKey(CafeModel.pathStone)) return;
    final route = CafeYard.stone
        .where((p) => p.z > -6.5 && p.z < 1.34)
        .toList();
    var next = .28;
    for (var i = 1; i < route.length; i++) {
      final a = route[i - 1], b = route[i], delta = b - a;
      final length = delta.length;
      final direction = delta * (1 / length);
      final across = CafePoint(direction.z, 0, -direction.x);
      final angle = math.atan2(across.z, across.x);
      while (next < length) {
        final center = a + direction * next;
        for (final sign in [-1, 1]) {
          _model(
            CafeModel.pathStone,
            center + across * (sign * .333) + const CafePoint(0, .0234, 0),
            const CafePoint(.664, .004, .524),
            turn: angle,
            layer: 1,
            include: (_, normal) => normal.y > .38,
          );
        }
        next += .54;
      }
      next -= length;
    }
  }

  void _yardTree(
    double x,
    double z,
    double h,
    int seed, {
    bool blossom = false,
  }) {
    final p = CafePoint(x, 0, z);
    final id = 'garden.canopy.${(x * 100).round()}.${(z * 100).round()}';
    var modeledCanopy = false;
    _object(id, blossom ? '뜰의 꽃나무' : '뜰의 나무', CafeObjectKind.garden, p, () {
      obstacles.add(
        Rect.fromCenter(center: Offset(x, z), width: .42, height: .42),
      );
      // The far boundary uses the existing painted foliage in the compact
      // scene. Keep the pond, pavilion and visible approach fully modeled.
      if (!reducedDetail || x > -11 || (blossom && z > -2.6)) {
        modeledCanopy = _gardenTreeModel(p, h, seed, blossom: blossom);
      }
      if (modeledCanopy) {
        shadow(x + .3, z - .1, h * .38, h * .30, strength: .10, y: .018);
        return;
      }
      _rod(
        p,
        p + CafePoint(.04, h * .58, .01),
        .065,
        const Color(0xff7c6852),
        sides: 10,
        surface: CafeSurface.walnut,
      );
      for (var i = 0; i < 5; i++) {
        final a = seed + i * 2.4;
        _rod(
          p + CafePoint(0, h * .38, 0),
          p +
              CafePoint(
                math.cos(a) * .45,
                h * (.55 + i * .04),
                math.sin(a) * .42,
              ),
          .018,
          const Color(0xff7c6852),
          sides: 6,
        );
      }
      shadow(x + .3, z - .1, h * .38, h * .3, strength: .10, y: .018);
    }, type: CafeItemType.plant);
    if (modeledCanopy) return;
    final anchor = objects[id]!.pivot;
    plants.add(
      CafePlant(
        anchor,
        h * .75,
        h,
        CafeSurface.tree,
        flip: seed.isEven,
        objectId: id,
      ),
    );
    if (blossom && season != CafeSeason.winter) {
      plants.add(
        CafePlant(
          anchor + const CafePoint(0, .6, 0),
          3.1,
          2.9,
          CafeSurface.blossom,
          objectId: id,
        ),
      );
    }
  }

  bool _gardenTreeModel(
    CafePoint base,
    double height,
    int seed, {
    bool blossom = false,
  }) {
    final model = switch (season) {
      CafeSeason.spring when blossom => CafeModel.blossomTree,
      CafeSeason.autumn when !seed.isEven => CafeModel.mapleTree,
      CafeSeason.winter when !seed.isEven || blossom => CafeModel.winterTree,
      _ when seed.isEven && !blossom => CafeModel.pineTree,
      _ => CafeModel.greenTree,
    };
    return _model(
      model,
      base,
      CafePoint(height * .81, height, height * .67),
      layer: 1,
      turn: seed * .53,
      doubleSided: true,
    );
  }

  void _yardFlowerBed(CafePoint p, int index, double width, double height) {
    final id = 'garden.bed.$index';
    _object(id, '뜰의 꽃', CafeObjectKind.garden, p, () {
      if (index % (reducedDetail ? 11 : 6) == 0 &&
          season != CafeSeason.winter &&
          _model(
            CafeModel.daisy,
            p,
            CafePoint(width * .62, height, .50),
            turn: index * 1.83,
            doubleSided: true,
          )) {
        return;
      }
      // A small physical sprig anchors the painted bed for ray picking.
      _rod(p, p + const CafePoint(.02, .23, 0), .008, CafeWorld.sage, sides: 4);
      for (final x in [-.08, .08]) {
        for (final z in [-.07, .07]) {
          final tip = p + CafePoint(x, .18, z);
          quad(
            tip + const CafePoint(-.050, 0, 0),
            tip + const CafePoint(0, -.012, .042),
            tip + const CafePoint(.050, 0, 0),
            tip + const CafePoint(0, .013, -.042),
            season == CafeSeason.winter
                ? const Color(0xffe7e2dd)
                : const Color(0xffe9dfb7),
            doubleSided: true,
          );
        }
      }
    }, type: CafeItemType.plant);
    plants.add(
      CafePlant(
        objects[id]!.pivot,
        width,
        height,
        CafeSurface.flowers,
        flip: index.isEven,
        objectId: id,
      ),
    );
  }

  void _yardSeat(double x, double z, {CafeTarget? target, double width = 1.8}) {
    _target = target;
    final seatTop = target == CafeTarget.trailRest
        ? CafeBody.chairSeatHeight
        : .46;
    if (!_model(
      target == CafeTarget.barefoot
          ? CafeModel.shoeRack
          : CafeModel.gardenBench,
      CafePoint(x, 0, z),
      CafePoint(width, seatTop, .58),
    )) {
      for (var i = 0; i < 4; i++) {
        _roundedSlab(
          x,
          z + (i - 1.5) * .13,
          width,
          .12,
          top: seatTop,
          thickness: .07,
          radius: .025,
        );
      }
      for (final dx in [-width * .36, width * .36]) {
        for (final dz in [-.19, .19]) {
          _rod(
            CafePoint(x + dx, .025, z + dz),
            CafePoint(x + dx, seatTop - .03, z + dz),
            .04,
            CafeWorld.dark,
            surface: CafeSurface.walnut,
            sides: 8,
          );
        }
      }
    }
    obstacles.add(
      Rect.fromCenter(center: Offset(x, z), width: width, height: .58),
    );
    _target = null;
  }

  // The silhouette stands beyond the retaining wall in courtyard metres.
  // Both the window camera and the walking camera see these same buildings.
  void _yardCity() {
    const stone = Color(0xff9b9b96);
    const glass = Color(0xff788a94);
    const masonry = Color(0xffa09182);
    const brick = Color(0xff8b7467);
    const window = Color(0xff839da8);
    final buildings = [
      (-35.0, -38.0, 8.0, 7.0, 13.0, glass),
      (-26.0, -49.0, 6.8, 7.5, 21.0, stone),
      (-22.0, -31.0, 7.5, 5.0, 7.2, masonry),
      (-14.0, -42.0, 7.0, 7.0, 15.5, glass),
      (-9.0, -28.0, 7.5, 5.5, 6.4, brick),
      (-3.0, -48.0, 5.0, 6.5, 22.5, glass),
      (-19.5, -51.0, 4.6, 6.0, 17.9, stone),
      (-10.5, -58.0, 4.1, 5.4, 24.8, glass),
      (-6.4, -38.5, 4.0, 5.0, 12.1, masonry),
      (1.8, -52.0, 5.0, 6.2, 17.8, stone),
      (7.1, -49.0, 5.4, 6.5, 24.0, glass),
      (10.4, -34.5, 4.6, 5.0, 12.4, brick),
      (16.7, -55.0, 5.3, 5.6, 22.0, glass),
      (3.0, -31.0, 7.0, 6.8, 9.6, masonry),
      (12.0, -43.0, 8.0, 6.0, 17.5, glass),
      (17.0, -29.0, 5.8, 6.0, 7.8, stone),
      (24.0, -38.0, 7.0, 8.0, 13.3, masonry),
      (22.0, -13.0, 5.4, 9.0, 8.3, glass),
      (-31.0, -16.0, 5.0, 8.0, 9.0, stone),
    ];
    for (var index = 0; index < buildings.length; index++) {
      final (streetX, streetZ, width, depth, towerHeight, material) =
          buildings[index];
      final x = streetX * 1.32, z = streetZ * 1.53 - 7;
      final height = towerHeight * .67;
      final color = Color.lerp(material, const Color(0xffb0b4ab), .32)!;
      _object(
        'city.building.$index',
        '담장 밖 건물',
        CafeObjectKind.architecture,
        CafePoint(x, 0, z),
        () {
          final start = faces.length;
          box(x, height / 2 - .7, z, width, height, depth, color, layer: 0);
          if (height > 12.7) {
            box(
              x,
              height - .43,
              z - .3,
              width * .55,
              .62,
              depth * .58,
              Color.lerp(color, stone, .26)!,
              layer: 0,
            );
          }
          for (final face in faces.skip(start)) {
            face.part = 'city.building';
          }
          final front = z + depth / 2 + .012;
          final bandSpacing = z < -62 ? 2.14 : 1.73;
          final floors = (height / bandSpacing).floor();
          final bays = reducedDetail || z < -62 ? 2 : 3;
          for (var floor = 1; floor <= floors; floor++) {
            final sill = floor * bandSpacing - 1.18;
            for (var bay = 0; bay < bays; bay++) {
              final left = x - width * .40 + width * .80 * bay / bays;
              final right = left + width * .58 / bays;
              faces.add(
                CafeFace(
                  [
                    CafePoint(left, sill, front),
                    CafePoint(right, sill, front),
                    CafePoint(right, sill + .73, front),
                    CafePoint(left, sill + .73, front),
                  ],
                  window,
                  layer: 0,
                  part: (floor * 17 + bay * 7 + index * 11) % 9 < 4
                      ? (height > 14 && (floor + bay) % 3 == 0
                            ? 'city.window.cool'
                            : 'city.window')
                      : 'city.glass',
                ),
              );
            }
          }
        },
      );
    }
    for (var i = -6; i <= 3; i++) {
      final left = i * 3.2;
      quad(
        CafePoint(left, .005, -25.7),
        CafePoint(left, .005, -21.6),
        CafePoint(left + 3.2, .005, -21.6),
        CafePoint(left + 3.2, .005, -25.7),
        const Color(0xff888076),
        layer: 0,
      );
    }
    _streetLamp(-9.4, -23.3);
    _streetLamp(4.6, -23.7);
  }

  void _streetLamp(double x, double z) {
    const metal = Color(0xff454345);
    box(x, 1.28, z, .083, 2.56, .083, metal, layer: 0);
    box(x + .14, 2.58, z, .39, .065, .10, metal, layer: 0);
    box(x + .31, 2.49, z, .18, .11, .13, metal, layer: 0);
    _lanternGlass(x + .31, z, 2.415, 2.47, .063, 'city.lamp.glass');
    wallLights.add(CafePoint(x + .31, 2.42, z));
    wallGains.add(4.2);
  }

  void _lanternGlass(
    double x,
    double z,
    double bottom,
    double top,
    double half,
    String part, {
    Color color = const Color(0xff9b8469),
  }) {
    final corners = [
      Offset(x - half, z - half),
      Offset(x + half, z - half),
      Offset(x + half, z + half),
      Offset(x - half, z + half),
    ];
    for (var i = 0; i < corners.length; i++) {
      final a = corners[i], b = corners[(i + 1) % corners.length];
      faces.add(
        CafeFace(
          [
            CafePoint(a.dx, bottom, a.dy),
            CafePoint(b.dx, bottom, b.dy),
            CafePoint(b.dx, top, b.dy),
            CafePoint(a.dx, top, a.dy),
          ],
          color,
          doubleSided: true,
          part: part,
        ),
      );
    }
  }

  void _yardBoundary() {
    final random = math.Random(28112026);
    void panel(double x1, double z1, double x2, double z2) {
      final a = CafePoint(x1, 0, z1), b = CafePoint(x2, 0, z2);
      final length = (b - a).length, axis = (b - a).normalized;
      if (models.meshes.containsKey(CafeModel.gardenWall)) {
        final segments = (length / (reducedDetail ? 4.6 : 2.65)).ceil();
        final middle = (a + b) * .5;
        const yardCenter = CafePoint(-6.0, 0, -8.0);
        final side = CafePoint(-axis.z, 0, axis.x);
        final inward = side.dot(yardCenter - middle) > 0 ? side : side * -1;

        final span = length / segments;
        final angle = math.atan2(axis.z, axis.x);
        for (var i = 0; i < segments; i++) {
          _model(
            CafeModel.gardenWall,
            a + axis * ((i + .5) * span),
            CafePoint(span + .025, CafeYard.wallHeight, .41),
            turn: angle + (i.isOdd ? math.pi : 0),
            layer: 0,
            include: reducedDetail
                ? (_, n) => n.dot(inward) > .42 || n.y > .56
                : null,
          );
        }
        return;
      }
      // Recessed mortar fills the wall, while real stones make its silhouette.
      final start = faces.length;
      box(
        (x1 + x2) / 2,
        .335,
        (z1 + z2) / 2,
        axis.x.abs() > .5 ? length : .24,
        .67,
        axis.x.abs() > .5 ? .24 : length,
        const Color(0xffaaa493),
        surface: CafeSurface.plaster,
        layer: 0,
      );
      for (final f in faces.skip(start)) {
        f.part = 'yard.wall.mortar';
      }
      for (var row = 0; row < 3; row++) {
        var offset = 0.0;
        while (offset < length - .02) {
          final cap = row == 2;
          final width = math.min(
            (offset == 0 && row == 1 ? .32 : .64) + random.nextDouble() * .42,
            length - offset,
          );
          final height = cap ? .14 : .30 + random.nextDouble() * .035;
          final y = cap
              ? CafeYard.wallHeight - .07
              : .17 + row * .32 + (random.nextDouble() - .5) * .015;
          _yardFieldstone(
            a + axis * (offset + width / 2) + CafePoint(0, y, 0),
            axis,
            math.max(.02, width - .012),
            height,
            cap ? .44 : .37 + random.nextDouble() * .04,
            random,
            cap: cap,
          );
          offset += width;
        }
      }
    }

    final left = CafeYard.bounds.left - .2,
        right = CafeYard.bounds.right + .2,
        top = CafeYard.bounds.top - .2;
    panel(left, top, -7.25, top);
    panel(-4.75, top, right, top);
    panel(left, top, left, 3.165);
    panel(right, top, right, 3.165);
    panel(left, 3.165, -4.65, 3.165);
    panel(4.65, 3.165, right, 3.165);
    // The original open entry stays clear, with low timber leaves folded inside.
    for (final x in [-7.25, -4.75]) {
      if (_model(
        CafeModel.gardenGate,
        CafePoint(x, 0, top + .465),
        const CafePoint(.82, .77, .08),
        turn: math.pi / 2,
      )) {
        continue;
      }
      for (var j = 0; j < 5; j++) {
        box(
          x,
          .35,
          top + .18 + j * .15,
          .055,
          .66,
          .11,
          CafeWorld.oak,
          wood: true,
        );
      }
    }
  }

  void _yardCafeShell() {
    // Same building, with an exterior roof and side walls beyond the glazing.
    for (final x in [-5.08, 5.08]) {
      faces.add(
        CafeFace(
          [
            CafePoint(x, 0, 3.18),
            CafePoint(x, 0, 11.95),
            CafePoint(x, 3.02, 11.95),
            CafePoint(x, 3.02, 3.18),
          ],
          CafeWorld.wall,
          doubleSided: true,
          surface: CafeSurface.plaster,
          layer: 0,
        ),
      );
    }
    faces.add(
      CafeFace(
        const [
          CafePoint(-5.08, 0, 11.95),
          CafePoint(5.08, 0, 11.95),
          CafePoint(5.08, 3.02, 11.95),
          CafePoint(-5.08, 3.02, 11.95),
        ],
        CafeWorld.wall,
        doubleSided: true,
        surface: CafeSurface.plaster,
        layer: 0,
      ),
    );
    if (!_model(
      CafeModel.cafeRoof,
      const CafePoint(0, 2.955, 7.58),
      const CafePoint(10.62, 1.18, 9.31),
      layer: 1,
    )) {
      for (final s in [-1.0, 1.0]) {
        faces.add(
          CafeFace(
            [
              CafePoint(0, 4.05, 2.95),
              CafePoint(s * 5.3, 3.0, 2.95),
              CafePoint(s * 5.3, 3.0, 12.2),
              CafePoint(0, 4.05, 12.2),
            ],
            const Color(0xff716657),
            doubleSided: true,
            layer: 1,
            part: 'yard.roof',
          ),
        );
        for (var i = 1; i < 12; i++) {
          final x = s * i * .42, y = 4.05 - x.abs() * .198 + .012;
          _rod(
            CafePoint(x, y, 2.94),
            CafePoint(x, y, 12.2),
            .012,
            const Color(0xff8e806c),
            sides: 5,
          );
        }
      }
      faces.add(
        CafeFace(
          const [
            CafePoint(-5.08, 3.0, 3.17),
            CafePoint(5.08, 3.0, 3.17),
            CafePoint(0, 4.02, 3.17),
          ],
          CafeWorld.wall,
          doubleSided: true,
          surface: CafeSurface.plaster,
          layer: 1,
        ),
      );
    }
    const fascia = CafeWorld._yardDoorZ + CafeWorld._verandaEaveDepth;
    box(0, 2.80, fascia - .018, 1.44, .19, .04, CafeWorld.dark, wood: true);
    faces.add(
      CafeFace(
        const [
          CafePoint(.67, 2.723, fascia - .041),
          CafePoint(-.67, 2.723, fascia - .041),
          CafePoint(-.67, 2.877, fascia - .041),
          CafePoint(.67, 2.877, fascia - .041),
        ],
        CafeWorld.cream,
        sign: true,
        unlit: true,
        doubleSided: true,
        layer: 2,
      ),
    );
  }

  void _yardLantern(double x, double z, {({String id, String label})? item}) {
    final gain = item == null ? 1.5 : 1.5 * space.light(item.id);
    void build() {
      if (!_model(
        CafeModel.gardenLantern,
        CafePoint(x, 0, z),
        const CafePoint(.24, .46, .24),
        tint: gain > 0 ? const Color(0xffffffff) : const Color(0xff877f74),
      )) {
        box(x, .07, z, .20, .14, .20, CafeWorld.dark, wood: true);
        _lanternGlass(
          x,
          z,
          .14,
          .35,
          .077,
          gain > 0 ? 'yard.lantern.glass' : 'yard.lantern.off',
        );
        const brass = Color(0xff876b48);
        box(
          x,
          .37,
          z,
          .24,
          .045,
          .24,
          item == null ? const Color(0xff71604c) : brass,
          surface: item == null ? null : CafeSurface.brass,
        );
        if (item != null) {
          // A folded brass strap reads as one handle even at phone size.
          void strap(double left, double bottom, double right, double top) {
            quad(
              CafePoint(x + left, bottom, z),
              CafePoint(x + right, bottom, z),
              CafePoint(x + right, top, z),
              CafePoint(x + left, top, z),
              brass,
              doubleSided: true,
              surface: CafeSurface.brass,
            );
          }

          strap(-.044, .392, -.031, .448);
          strap(.031, .392, .044, .448);
          strap(-.044, .448, .044, .460);
        }
      }
      if (models.meshes.containsKey(CafeModel.gardenLantern)) {
        _lanternGlass(
          x,
          z,
          .145,
          .322,
          .081,
          gain > 0 ? 'yard.lantern.glass' : 'yard.lantern.off',
        );
      }
      wallLights.add(CafePoint(x, .29, z));
      wallGains.add(gain);
      obstacles.add(
        Rect.fromCenter(center: Offset(x, z), width: .22, height: .22),
      );
    }

    if (item == null) {
      build();
    } else {
      _object(
        item.id,
        item.label,
        CafeObjectKind.light,
        CafePoint(x, .24, z),
        build,
      );
    }
  }

  void _winterBanks() {
    const frost = Color(0xffb6bba7);
    final random = math.Random(232);
    for (final side in [-21.45, 7.35]) {
      for (var i = 0; i < 16; i++) {
        final z = -20 + i * 1.31;
        final width = .11 + .26 * random.nextDouble();
        final length = .30 + .56 * random.nextDouble();
        faces.add(
          CafeFace(
            [
              CafePoint(side - width, .004, z + length * .42),
              CafePoint(side - width * .47, .004, z + length),
              CafePoint(side + width * .83, .004, z + length * .78),
              CafePoint(side + width, .004, z + length * .15),
              CafePoint(side + width * .28, .004, z),
            ],
            frost,
            doubleSided: true,
            part: 'yard.frost',
            layer: 0,
          ),
        );
      }
    }
  }

  void _buildFrontYard() {
    final random = math.Random(2534);
    for (
      var x = CafeYard.bounds.left - .2;
      x < CafeYard.bounds.right + .2;
      x += 1.4
    ) {
      for (var z = CafeYard.bounds.top - .2; z < -2.95; z += 1.4) {
        faces.add(
          CafeFace(
            [
              CafePoint(x, -.003, z),
              CafePoint(x, -.003, z + 1.4),
              CafePoint(x + 1.4, -.003, z + 1.4),
              CafePoint(x + 1.4, -.003, z),
            ],
            Color.lerp(
              const Color(0xff8f9b75),
              const Color(0xffb1b18b),
              random.nextDouble() * .20,
            )!,
            surface: CafeSurface.lawn,
            materialTint: season.lawn,
            layer: 0,
            part: 'yard.lawn',
          ),
        );
      }
    }
    _yardRibbon(
      CafeYard.trail,
      1.30,
      const Color(0xffb9825e),
      'yard.earth',
      surface: CafeSurface.earth,
      closed: true,
    );
    _yardRibbon(
      [
        ...CafeYard.stone.takeWhile((p) => p.z < CafeWorld._verandaOuterZ),
        const CafePoint(0, 0, CafeWorld._verandaOuterZ),
      ],
      1.35,
      CafeWorld._verandaStone,
      'yard.stone',
      squareEnd: true,
      height: .023,
      surface: CafeSurface.limestone,
    );
    _limestonePathTiles();
    _yardNaturalDetails();
    if (season == CafeSeason.winter) _winterBanks();
    if (season != CafeSeason.winter &&
        models.meshes.containsKey(CafeModel.hydrangea)) {
      for (final (i, position) in const [
        CafePoint(-3.20, .006, -.75),
        CafePoint(4.83, .006, -8.95),
        CafePoint(-6.8, .006, -4.55),
      ].indexed) {
        _object(
          'garden.hydrangea.$i',
          '수국',
          CafeObjectKind.garden,
          position,
          () {
            _model(
              CafeModel.hydrangea,
              position,
              CafePoint(.72 + .09 * i, .60 + .03 * i, .63),
              turn: i * 1.9,
              tint: season == CafeSeason.autumn
                  ? const Color(0xffe3dfc9)
                  : const Color(0xffffffff),
            );
          },
          type: CafeItemType.plant,
        );
      }
    }
    _yardBoundary();
    // The two nearby lanterns take precedence over distant city lights.
    _yardLantern(-1.52, -.37, item: (id: 'lamp.yard.pond', label: '연못 황동등'));
    _yardLantern(
      3.3,
      -6.5,
      item: (id: 'lamp.yard.meditation', label: '명상 길 황동등'),
    );
    _stoneGarden();
    _yardCity();
    _yardCafeShell();
    for (final p in [(-7.2, -15.8), (-13.5, -5.5), (-14.1, -13.1)]) {
      _yardLantern(p.$1, p.$2);
    }
    for (final tree in [
      (2.4, -5.5, 4.8),
      (-1.4, -11.7, 3.5),
      (-12.8, -10.4, 3.7),
      (-16.9, -14.9, 3.3),
      (-16.8, -2.1, 3.5),
      (-20.5, -18.6, 3.3),
      (-21.2, -10.7, 3.4),
      (.5, -20.0, 2.9),
    ]) {
      _yardTree(tree.$1, tree.$2, tree.$3, (tree.$1 * 17).round());
    }
    // Planted borders and curved islands leave both routes visibly open.
    final banks = <CafePoint>[
      for (var z = -19.8; z < 2.4; z += 1.05) CafePoint(-21.25, 0, z),
      for (var x = -20.8; x < 6.7; x += 1.15) CafePoint(x, 0, -20.1),
      for (var z = -18.8; z < 1.5; z += 1.3) CafePoint(7.25, 0, z),
      for (var x = -20.2; x < -5.8; x += 1.15) CafePoint(x, 0, 2.05),
      for (final center in [
        const CafePoint(-8.5, 0, -5.8),
        const CafePoint(-12.8, 0, -10.4),
        const CafePoint(2.4, 0, -5.5),
        const CafePoint(-1.4, 0, -11.7),
      ])
        for (var i = 0; i < 10; i++)
          center +
              CafePoint(
                math.cos(i * 2.4) * (.7 + (i % 3) * .22),
                0,
                math.sin(i * 2.4) * (.6 + (i % 3) * .16),
              ),
    ];
    for (var i = 2; i + 1 < CafeYard.trail.length; i += 5) {
      final p = CafeYard.trail[i],
          d = (CafeYard.trail[i + 1] - CafeYard.trail[i - 1]).normalized;
      banks.add(p + CafePoint(d.z, 0, -d.x) * 1.25);
    }
    for (var i = 0; i < banks.length; i++) {
      final p = banks[i];
      if (CafeYard.distanceToTrail(p) < 1.0 ||
          CafeYard.distanceToStone(p) < 1.10 ||
          (p.x > 1.1 && p.z > -10.6 && p.z < -6.8) ||
          (p.x > -13 && p.x < -9.8 && p.z > -10 && p.z < -7.2)) {
        continue;
      }
      _yardFlowerBed(
        p,
        i,
        .95 + random.nextDouble() * .35,
        .36 + random.nextDouble() * .20,
      );
      if (i % 9 == 0) {
        _oval(
          p + const CafePoint(.22, .09, .1),
          const CafePoint(.30, .15, .22),
          const Color(0xffc5bda6),
          segments: 8,
          rings: 4,
          surface: CafeSurface.limestone,
        );
      }
    }
    for (final p in [
      const CafePoint(-6.7, 0, -1.1),
      const CafePoint(-11.8, 0, -.5),
    ]) {
      _yardTree(p.x, p.z, 3.4, 135, blossom: true);
    }
    for (final x in [1.3, 4.1]) {
      for (final z in [-10.25, -7.0]) {
        obstacles.add(
          Rect.fromCenter(center: Offset(x, z), width: .21, height: .21),
        );
      }
    }
    if (!_model(
      CafeModel.gardenPavilion,
      const CafePoint(2.78, 0, -8.63),
      const CafePoint(3.65, 2.76, 4.00),
      heightAt: (height) => height < .145
          ? height * .018 / .145
          : .018 + (height - .145) * (2.76 - .018) / .855,
    )) {
      // The round cushion sits on the deck beyond the through path.
      for (var i = 0; i < 14; i++) {
        _roundedSlab(
          2.8,
          -10.25 + i * .25,
          3.25,
          .235,
          top: .018,
          thickness: .018,
          radius: .03,
          topCellSize: .08,
        );
      }
      for (final x in [1.3, 4.1]) {
        for (final z in [-10.25, -7.0]) {
          _rod(
            CafePoint(x, 0, z),
            CafePoint(x, 2.35, z),
            .065,
            CafeWorld.dark,
            sides: 8,
            surface: CafeSurface.walnut,
          );
        }
        _rod(
          CafePoint(x, 2.35, -10.4),
          CafePoint(x, 2.35, -6.85),
          .065,
          CafeWorld.dark,
          sides: 8,
          surface: CafeSurface.walnut,
        );
      }
      for (var i = 0; i < 11; i++) {
        _rod(
          CafePoint(1.18, 2.40, -10.25 + i * .32),
          CafePoint(4.42, 2.40, -10.25 + i * .32),
          .035,
          CafeWorld.oak,
          sides: 6,
          surface: CafeSurface.oak,
        );
      }
    }
    const cushionHeight = .017;
    _target = CafeTarget.meditation;
    if (!_model(
      CafeModel.meditationMat,
      CafePoint(
        CafeYard.meditation.x,
        CafeBody.meditationMatTop - cushionHeight,
        CafeYard.meditation.z,
      ),
      const CafePoint(1.4, cushionHeight, 1.4),
    )) {
      _oval(
        CafePoint(
          CafeYard.meditation.x,
          CafeBody.meditationMatTop - cushionHeight,
          CafeYard.meditation.z,
        ),
        const CafePoint(.70, cushionHeight, .70),
        const Color(0xffc5b79a),
        segments: 36,
        rings: 6,
        target: CafeTarget.meditation,
        surface: CafeSurface.cord,
      );
    }
    _target = null;
    // Shoe bench and closed-tap rinse station sit off the earthen loop.
    _yardSeat(-3.0, -13.6, target: CafeTarget.barefoot, width: 1.55);
    _target = CafeTarget.barefoot;
    for (final x in [-3.25, -3.05]) {
      if (!_model(
        CafeModel.gardenSlipper,
        CafePoint(x, .105, -13.58),
        const CafePoint(.10, .064, .19),
        turn: -.18,
      )) {
        _oval(
          CafePoint(x, .10, -13.58),
          const CafePoint(.075, .045, .16),
          const Color(0xffa7815d),
          segments: 10,
          rings: 5,
        );
      }
    }
    if (!_model(
      CafeModel.seatPad,
      const CafePoint(-2.55, .4725, -13.6),
      const CafePoint(.28, .035, .38),
    )) {
      box(
        -2.55,
        .49,
        -13.6,
        .28,
        .035,
        .38,
        CafeWorld.cream,
        surface: CafeSurface.cord,
      );
    }
    _target = null;
    if (!_model(
      CafeModel.rinseBasin,
      const CafePoint(-1.80, .16, -13.60),
      const CafePoint(.59, .20, .57),
    )) {
      _turned(
        -1.8,
        -13.6,
        [(0, .22), (.2, .28), (.32, .31), (.36, .28)],
        const Color(0xffb8b09b),
        sides: 20,
      );
      cylinder(-1.8, .36, -13.6, .23, .01, const Color(0xff746e60), sides: 24);
    }
    _rod(
      const CafePoint(-1.8, .36, -13.45),
      const CafePoint(-1.8, .90, -13.45),
      .017,
      CafeWorld.brass,
      sides: 8,
    );
    _rod(
      const CafePoint(-1.8, .90, -13.45),
      const CafePoint(-1.8, .90, -13.65),
      .017,
      CafeWorld.brass,
      sides: 8,
    );
    _model(
      CafeModel.washStand,
      const CafePoint(-1.8, 0, -13.6),
      const CafePoint(.54, .165, .53),
    );
    _model(
      CafeModel.wateringCan,
      const CafePoint(-1.61, 0, -13.91),
      const CafePoint(.23, .31, .15),
      turn: -.4,
    );
    obstacles.add(const Rect.fromLTWH(-2.15, -13.95, .7, .7));
    _target = CafeTarget.trail;
    if (!_model(
      CafeModel.trailSign,
      const CafePoint(-5.65, 0, -14.5),
      const CafePoint(.36, .70, .14),
    )) {
      _rod(
        const CafePoint(-5.65, 0, -14.5),
        const CafePoint(-5.65, .65, -14.5),
        .04,
        CafeWorld.dark,
        sides: 8,
      );
      box(-5.65, .57, -14.5, .32, .22, .055, CafeWorld.oak, wood: true);
    }
    _target = null;
    // A second shaded rest stop on the long side of the loop.
    _yardSeat(-11.5, -8.55, target: CafeTarget.trailRest, width: 1.9);
    if (!_model(
      CafeModel.sideTable,
      const CafePoint(-10.2, 0, -8.4),
      const CafePoint(.65, .65, .65),
    )) {
      _roundedSlab(
        -10.2,
        -8.4,
        .65,
        .65,
        top: .65,
        thickness: .04,
        radius: .12,
      );
      _rod(
        const CafePoint(-10.2, 0, -8.4),
        const CafePoint(-10.2, .61, -8.4),
        .05,
        CafeWorld.dark,
        sides: 10,
      );
    }
    obstacles.add(const Rect.fromLTWH(-10.55, -8.75, .7, .7));
  }
}
