part of 'cafe_world.dart';

/// A second real mesh room; the concept photograph is never used as a backdrop.
extension _CourtyardGeometry on CafeWorld {
  void _oval(
    CafePoint center,
    CafePoint radius,
    Color color, {
    List<CafeFace>? into,
    double yaw = 0,
    int segments = 12,
    int rings = 6,
    CafeTarget? target,
    int layer = 2,
    CafeSurface? surface,
  }) {
    final output = into ?? faces;
    CafePoint rotate(CafePoint p) => CafePoint(
      p.x * math.cos(yaw) - p.z * math.sin(yaw),
      p.y,
      p.x * math.sin(yaw) + p.z * math.cos(yaw),
    );
    CafePoint at(double u, double v) =>
        center +
        rotate(
          CafePoint(
            math.cos(u) * math.cos(v) * radius.x,
            math.sin(v) * radius.y,
            math.sin(u) * math.cos(v) * radius.z,
          ),
        );
    for (var i = 0; i < segments; i++) {
      for (var j = 0; j < rings; j++) {
        final a = i * 2 * math.pi / segments,
            b = (i + 1) * 2 * math.pi / segments,
            c = -math.pi / 2 + j * math.pi / rings,
            d = -math.pi / 2 + (j + 1) * math.pi / rings;
        var points = [at(a, c), at(a, d), at(b, d), at(b, c)];
        // Keep outward normals even at the poles, where a quad may degenerate.
        final normal =
            (points[0] + points[1] + points[2] + points[3]) * .25 - center;
        if ((points[1] - points[0]).cross(points[2] - points[0]).dot(normal) <
            0) {
          points = points.reversed.toList();
        }
        output.add(
          CafeFace(
            points,
            color,
            doubleSided: true,
            layer: layer,
            surface: surface,
            target: target ?? _target,
            vertexNormals: points.map((p) => (p - center).normalized).toList(),
            textureCoordinates: points.map((p) {
              final delta = p - center;
              final local = CafePoint(
                delta.x * math.cos(yaw) + delta.z * math.sin(yaw),
                delta.y,
                -delta.x * math.sin(yaw) + delta.z * math.cos(yaw),
              );
              return Offset(
                (local.x + local.z * .37) / .45,
                (local.y + local.z * .29) / .45,
              );
            }).toList(),
          ),
        );
      }
    }
  }

  void _leaf(CafePoint start, CafePoint tip, double width, Color color) {
    final along = (tip - start).normalized;
    final side = along.cross(const CafePoint(0, 1, .1)).normalized * width;
    CafePoint at(double t, double sideSign) =>
        CafePoint.lerp(start, tip, t) +
        side * (sideSign * math.sin(t * math.pi)) +
        CafePoint(0, .012 * math.sin(t * math.pi), 0);
    for (final sign in [-1.0, 1.0]) {
      for (var i = 0; i < 2; i++) {
        final a = i / 2, b = (i + 1) / 2;
        quad(
          CafePoint.lerp(start, tip, a),
          at(a, sign),
          at(b, sign),
          CafePoint.lerp(start, tip, b),
          color,
          doubleSided: true,
        );
      }
    }
  }

  void _tree(double x, double z, double height, int seed) {
    final id = 'garden.tree.$seed';
    _object(
      id,
      seed == 18 ? '뜰의 왼쪽 나무' : '뜰의 오른쪽 나무',
      CafeObjectKind.garden,
      CafePoint(x, 0, z),
      () {
        obstacles.add(
          Rect.fromCenter(center: Offset(x, z), width: .42, height: .42),
        );
        if (_gardenTreeModel(CafePoint(x, 0, z), height, seed)) {
          shadow(x + .06, z + .02, .7, .65, strength: .12);
          return;
        }
        final random = math.Random(seed);
        _rod(
          CafePoint(x, .02, z),
          CafePoint(x + .07, height * .76, z + .035),
          .043,
          CafeWorld.dark,
          sides: 10,
          surface: CafeSurface.walnut,
        );
        for (var branch = 0; branch < (reducedDetail ? 10 : 17); branch++) {
          final angle = branch * 2.4 + random.nextDouble() * .55;
          final level = height * (.42 + random.nextDouble() * .31);
          final reach = .46 + random.nextDouble() * .42;
          final root = CafePoint(x + .035, level, z);
          final tip =
              root +
              CafePoint(
                math.cos(angle) * reach,
                .20 + random.nextDouble() * .40,
                math.sin(angle) * reach,
              );
          _rod(
            root,
            tip,
            .009,
            CafeWorld.dark,
            sides: 6,
            surface: CafeSurface.walnut,
          );
          for (var twig = 0; twig < (reducedDetail ? 4 : 6); twig++) {
            final base = CafePoint.lerp(
              root,
              tip,
              .32 + random.nextDouble() * .66,
            );
            final twigAngle =
                angle + (twig.isEven ? -1 : 1) * (.5 + random.nextDouble());
            final end =
                base +
                CafePoint(
                  math.cos(twigAngle) * .27,
                  .11 + random.nextDouble() * .20,
                  math.sin(twigAngle) * .27,
                );
            _rod(base, end, .003, CafeWorld.sage, sides: 4);
            for (var i = 0; i < (reducedDetail ? 3 : 5); i++) {
              final start = CafePoint.lerp(base, end, .18 + i * .18);
              final a =
                  twigAngle +
                  (i.isEven ? 1.0 : -1.0) * (.7 + random.nextDouble() * .8);
              final size = .23 + random.nextDouble() * .12;
              _leaf(
                start,
                start +
                    CafePoint(
                      math.cos(a) * size,
                      .015 + random.nextDouble() * .08,
                      math.sin(a) * size,
                    ),
                .045 + random.nextDouble() * .022,
                const [
                  [Color(0xff748366), Color(0xff8d9c79), Color(0xffa2ab83)],
                  [Color(0xff9caa81), Color(0xffbac69b), Color(0xffc8ceaa)],
                  [Color(0xff8c9890), Color(0xffa6afa5), Color(0xffbcc1b4)],
                ][space.finish(id)][(i + branch) % 3],
              );
            }
          }
        }
        shadow(x + .06, z + .02, .7, .65, strength: .12);
      },
      type: CafeItemType.plant,
    );
  }

  void _flower(double x, double z, Color color) {
    final id = 'garden.flowers.${_flowerCount++}';
    final initialFinish = color == const Color(0xffd6b5c2) ? 1 : 0;
    _object(
      id,
      '뜰의 꽃 $_flowerCount',
      CafeObjectKind.garden,
      CafePoint(x, 0, z),
      () {
        if (season != CafeSeason.winter &&
            _model(
              CafeModel.daisy,
              CafePoint(x, 0, z),
              const CafePoint(.36, .40, .36),
              turn: _flowerCount * 2.4,
              tint: _clothModelTint(
                const [
                  Color(0xffffffff),
                  Color(0xffdbb4c0),
                  Color(0xffe2cc8c),
                ][space.finish(id, fallback: initialFinish)],
              ),
              doubleSided: true,
            )) {
          return;
        }
        final random = math.Random(_flowerCount * 37);
        for (var stem = 0; stem < 5; stem++) {
          final angle = stem * 2.4;
          final base = CafePoint(
            x + math.cos(angle) * .16,
            .025,
            z + math.sin(angle) * .16,
          );
          final top =
              base + CafePoint(.025, .24 + random.nextDouble() * .15, .018);
          _rod(base, top, .003, CafeWorld.sage, sides: 5);
          _leaf(
            CafePoint.lerp(base, top, .4),
            base + const CafePoint(.12, .16, .025),
            .024,
            const Color(0xff869575),
          );
          _leaf(
            CafePoint.lerp(base, top, .6),
            base + const CafePoint(-.10, .23, -.045),
            .023,
            CafeWorld.sage,
          );
          final petal = const [
            Color(0xfff0eee0),
            Color(0xffd6b5c2),
            Color(0xffe2c996),
          ][space.finish(id, fallback: initialFinish)];
          final petals = reducedDetail ? 5 : 7;
          final segments = reducedDetail ? 2 : 4;
          for (var i = 0; i < petals; i++) {
            final a = i * math.pi * 2 / petals;
            final along = CafePoint(math.cos(a), 0, math.sin(a));
            final across = CafePoint(-math.sin(a), 0, math.cos(a));
            final points = <CafePoint>[];
            for (final sign in [-1.0, 1.0]) {
              for (var j = 0; j <= segments; j++) {
                final t = sign < 0 ? j / segments : 1 - j / segments;
                points.add(
                  top +
                      along * (.012 + .048 * t) +
                      across * (sign * .020 * math.sin(t * math.pi)) +
                      CafePoint(0, .006 + .020 * t * t, 0),
                );
              }
            }
            faces.add(CafeFace(points, petal, doubleSided: true));
          }
          _oval(
            top + const CafePoint(0, .006, 0),
            const CafePoint(.017, .008, .017),
            const Color(0xffc5a65e),
            segments: 6,
            rings: 2,
          );
        }
      },
      type: CafeItemType.plant,
      defaultFinish: initialFinish,
      footprint: Rect.fromCenter(center: Offset(x, z), width: .5, height: .5),
    );
  }

  void _buildCourtyard() {
    void wall(CafePoint a, CafePoint b, CafePoint c, CafePoint d, Color color) {
      for (var i = 0; i < 6; i++) {
        for (var j = 0; j < 2; j++) {
          CafePoint at(double u, double v) => CafePoint.lerp(
            CafePoint.lerp(a, b, u),
            CafePoint.lerp(d, c, u),
            v,
          );
          quad(
            at(i / 12, j / 6),
            at((i + 1) / 12, j / 6),
            at((i + 1) / 12, (j + 1) / 6),
            at(i / 12, (j + 1) / 6),
            color,
            surface: CafeSurface.plaster,
            layer: 0,
          );
        }
      }
    }

    quad(
      const CafePoint(-4.65, -.005, -3),
      const CafePoint(-4.65, -.005, 3.1),
      const CafePoint(4.65, -.005, 3.1),
      const CafePoint(4.65, -.005, -3),
      const Color(0xffcec5b3),
      layer: -1,
    );
    for (var ix = 0; ix < 17; ix++) {
      for (var iz = 0; iz < 7; iz++) {
        final x = -4.65 + ix * .56, z = -3 + iz * .86;
        faces.add(
          CafeFace(
            [
              CafePoint(x, 0, z),
              CafePoint(x, 0, z + .86),
              CafePoint(x + .56, 0, z + .86),
              CafePoint(x + .56, 0, z),
            ],
            weather == CafeWeather.rain && z + .43 < 1.9
                ? const Color(0xffc3cec7)
                : const Color(0xfff4eddf),
            surface: CafeSurface.gravel,
            layer: 0,
            textureCoordinates: [
              Offset(x / .6, z / .6),
              Offset(x / .6, (z + .86) / .6),
              Offset((x + .56) / .6, (z + .86) / .6),
              Offset((x + .56) / .6, z / .6),
            ],
          ),
        );
      }
    }
    // Same glazed facade as the cafe, viewed from the garden side.
    for (final sign in [-1.0, 1.0]) {
      final left = sign < 0 ? -4.65 : 2.2;
      final right = sign < 0 ? -2.2 : 4.65;
      wall(
        CafePoint(left, 0, 3.165),
        CafePoint(right, 0, 3.165),
        CafePoint(right, .61, 3.165),
        CafePoint(left, .61, 3.165),
        CafeWorld.wall,
      );
    }
    for (final x in [-3.35, 3.35]) {
      for (final dx in [-1.08, 1.08]) {
        box(x + dx, 1.72, 3.165, .07, 2.25, .12, CafeWorld.dark, wood: true);
      }
      box(x, .61, 3.165, 2.20, .07, .12, CafeWorld.dark, wood: true);
      box(x, 2.83, 3.165, 2.20, .07, .12, CafeWorld.dark, wood: true);
      faces.add(
        CafeFace(
          [
            CafePoint(x - 1.02, .66, 3.164),
            CafePoint(x + 1.02, .66, 3.164),
            CafePoint(x + 1.02, 2.78, 3.164),
            CafePoint(x - 1.02, 2.78, 3.164),
          ],
          CafeWorld.cream,
          garden: true,
          unlit: true,
          layer: 1,
        ),
      );
      box(x, 1.70, 3.16, .04, 2.2, .12, CafeWorld.dark, wood: true);
    }
    for (var i = 0; i < 23; i++) {
      box(
        3.65,
        2.93,
        -2.95 + i * .265,
        1.9,
        .07,
        .07,
        CafeWorld.oak,
        wood: true,
      );
    }
    box(4.45, 1.45, -1.8, .12, 2.9, .12, CafeWorld.dark, wood: true);
    box(4.45, 1.45, 2.4, .12, 2.9, .12, CafeWorld.dark, wood: true);
    // Low stone steps through fine gravel, shared by the window and garden view.
    for (final point in [
      (0.0, .95),
      (.08, .25),
      (.25, -.45),
      (.60, -1.20),
      (1.5, -1.9),
    ]) {
      _roundedSlab(
        point.$1,
        point.$2,
        .70,
        .47,
        top: .028,
        thickness: .028,
        radius: .085,
        surface: CafeSurface.limestone,
        color: const Color(0xffd1c6b5),
      );
    }
    // A restrained climbing branch gives the far plaster wall a human scale.
    for (var i = 0; i < 5; i++) {
      final x = -2.1 + i * .58;
      _rod(
        CafePoint(x, .35, -2.87),
        CafePoint(x + .15, 1.75, -2.87),
        .005,
        CafeWorld.dark,
        sides: 6,
      );
      for (var j = 0; j < 4; j++) {
        final base = CafePoint(x + .03 + j * .025, .55 + j * .29, -2.86);
        _leaf(
          base,
          base + CafePoint(j.isEven ? .22 : -.22, .10, .035),
          .045,
          i.isEven ? const Color(0xff74856b) : const Color(0xff8c997a),
        );
      }
    }
    for (final p in [
      const CafePoint(-2.45, 0, 1.9),
      const CafePoint(.35, 0, -2.45),
    ]) {
      final id = 'lamp.garden.${p.x}_${p.z}',
          gain = space.light('lamp.garden.${p.x}_${p.z}');
      _object(id, '정원의 작은 등', CafeObjectKind.floor, p, () {
        obstacles.add(
          Rect.fromCenter(center: Offset(p.x, p.z), width: .24, height: .24),
        );
        if (!_model(
          CafeModel.gardenLantern,
          p,
          const CafePoint(.24, .43, .24),
          tint: gain > 0 ? const Color(0xffffffff) : const Color(0xff877f74),
        )) {
          cylinder(p.x, .06, p.z, .12, .12, CafeWorld.dark, sides: 16);
          for (final x in [-.075, .075]) {
            for (final z in [-.075, .075]) {
              _rod(
                p + CafePoint(x, .12, z),
                p + CafePoint(x, .37, z),
                .009,
                CafeWorld.dark,
                sides: 6,
              );
            }
          }
          cylinder(
            p.x,
            .245,
            p.z,
            .065,
            .23,
            gain > 0 ? const Color(0xffffd596) : const Color(0xffa99776),
            unlit: gain > 0,
            sides: 16,
          );
          _turned(p.x, p.z, [
            (.365, .15),
            (.38, .15),
            (.43, .025),
          ], CafeWorld.dark);
        }
        if (models.meshes.containsKey(CafeModel.gardenLantern)) {
          _lanternGlass(
            p.x,
            p.z,
            .145,
            .322,
            .081,
            gain > 0 ? 'yard.lantern.glass' : 'yard.lantern.off',
          );
        }
        pendantLights.add(p + const CafePoint(0, .28, 0));
        pendantGains.add(gain * (space.home.mood == 0 ? .18 : .8));
      }, type: CafeItemType.lamp);
    }
    // A planted bank and pond are a single blocked region, never a walking tile.
    obstacles.add(const Rect.fromLTWH(-3.45, -.9, 2.55, 3.35));
    final random = math.Random(22012);
    _target = CafeTarget.pond;
    const center = CafeLayout.pond;
    CafePoint contour(double angle, double radius, double y) => CafePoint(
      center.x + math.cos(angle) * CafeLayout.pondRadiusX * radius,
      y,
      center.z + math.sin(angle) * CafeLayout.pondRadiusZ * radius,
    );
    final bed = CafePoint(center.x, .018, center.z);
    for (var i = 0; i < 36; i++) {
      final a = i * 2 * math.pi / 36, b = (i + 1) * 2 * math.pi / 36;
      const basin = Color(0xff334943), bank = Color(0xff828569);
      faces.add(
        CafeFace(
          [bed, contour(b, 1, .047), contour(a, 1, .047)],
          basin,
          part: 'pond.bed',
          layer: 0,
          vertexColors: const [basin, bank, bank],
          litVertexColors: true,
        ),
      );
      const deep = Color(0xaa527a75);
      Color shallow(double phase) => Color.lerp(
        const Color(0x668ba891),
        const Color(0x7797b3a2),
        (1 + math.sin(phase * 3 + .6)) / 2,
      )!;
      faces.add(
        CafeFace(
          [center, contour(b, 1, center.y), contour(a, 1, center.y)],
          deep,
          surface: CafeSurface.water,
          target: _target,
          layer: 1,
          vertexColors: [deep, shallow(b), shallow(a)],
          litVertexColors: true,
        ),
      );
      if (i % 2 == 0) {
        final p = contour(a, 1, center.y);
        final radii = CafePoint(
          .12 + random.nextDouble() * .075,
          .048 + random.nextDouble() * .034,
          .097 + random.nextDouble() * .058,
        );
        if (!_model(
          CafeModel.pondRock,
          p - CafePoint(0, radii.y * .85, 0),
          radii * 2,
          turn: a * .67,
          include: reducedDetail
              ? (center, normal) => center.y >= .046 || normal.y > .22
              : null,
        )) {
          _oval(
            p + const CafePoint(0, -.015, 0),
            radii,
            i % 4 == 0 ? const Color(0xffc4bcaa) : const Color(0xffa49d8d),
            segments: 16,
            rings: 8,
            surface: CafeSurface.limestone,
            yaw: a * .35,
          );
        }
      }
    }
    // Pebbles are visible through the shallower, lighter water at the bank.
    for (var i = 0; i < 32; i++) {
      final a = random.nextDouble() * math.pi * 2;
      final radius = .48 + math.sqrt(random.nextDouble()) * .45;
      final p = contour(a, radius, .020 + radius * .029);
      _oval(
        p,
        const CafePoint(.037, .009, .029),
        i.isEven ? const Color(0xffaaa488) : const Color(0xff858a75),
        segments: 6,
        rings: 2,
        layer: 1,
      );
    }
    for (final (index, p) in const [
      CafePoint(-3.06, .018, .47),
      CafePoint(-2.76, .024, 2.1),
      CafePoint(-1.36, .023, 1.63),
    ].indexed) {
      _model(
        CafeModel.reedClump,
        p,
        const CafePoint(.22, .49, .22),
        turn: index * 2.3,
        doubleSided: true,
      );
    }
    if (season != CafeSeason.winter) {
      for (final (index, p) in const [
        CafePoint(-2.60, 0, 1.05),
        CafePoint(-2.36, 0, .73),
        CafePoint(-2.77, 0, .84),
        CafePoint(-1.70, 0, 1.18),
      ].indexed) {
        _model(
          CafeModel.lilyPad,
          CafePoint(p.x, center.y + .003, p.z),
          CafePoint(.17 + index * .019, .013, .15 + index * .018),
          turn: index * 2.4,
          doubleSided: true,
        );
      }
    }
    _target = null;
    _tree(-3.15, -1.55, 2.55, 18);
    _tree(3.25, -2.05, 2.30, 29);
    for (var i = 0; i < 18; i++) {
      final x = -3.7 + random.nextDouble() * 3.2,
          z = -1.3 + random.nextDouble() * 3.7;
      // Flowers stay on the banks, leaving the water readable.
      if (((x - CafeLayout.pond.x) / 1.03) * ((x - CafeLayout.pond.x) / 1.03) +
              ((z - 1.0) / 1.35) * ((z - 1.0) / 1.35) <
          1) {
        continue;
      }
      _flower(
        x,
        z,
        i % 4 == 0 ? const Color(0xffd6b5c2) : const Color(0xfff0eee0),
      );
      _flower(x + .07, z + .04, const Color(0xfff0eee0));
    }
    _buildFrontYard();
    // Separate plant groups keep the same quiet border, with real petals in 3D.
    for (var i = 0; i < 10; i++) {
      _flower(-4.0 + i * .84, -2.63 + (i % 3) * .07, const Color(0xfff0eee0));
    }
    for (final p in [(-3.8, -1.5), (3.9, -1.7)]) {
      _flower(p.$1, p.$2, const Color(0xffd6b5c2));
    }
    _target = CafeTarget.bench;
    const seatTop = CafeBody.chairSeatHeight;
    if (!_model(
      CafeModel.gardenBench,
      const CafePoint(4.02, 0, -.05),
      const CafePoint(2.88, seatTop, .74),
      turn: math.pi / 2,
    )) {
      for (final x in [3.76, 4.32]) {
        for (final z in [-1.31, 1.21]) {
          box(x, .18, z, .09, .36, .10, CafeWorld.dark, wood: true);
        }
      }
      box(
        4.02,
        seatTop - .105,
        -.05,
        .62,
        .10,
        2.84,
        CafeWorld.dark,
        wood: true,
      );
      box(4.0, seatTop - .035, -.05, .74, .07, 2.87, CafeWorld.sage);
      box(4.43, seatTop + .29, -.05, .14, .64, 2.9, CafeWorld.sage);
      box(4.28, seatTop + .20, -1.05, .19, .38, .42, CafeWorld.cream);
    }
    obstacles.add(const Rect.fromLTWH(3.63, -1.5, .87, 2.9));
    _target = null;
    final bounds = CafeWorld.tableBounds(CafeSeat.garden);
    _object(
      'garden.table',
      '뜰의 필사 테이블',
      CafeObjectKind.garden,
      const CafePoint(3.13, 0, .58),
      () {
        _writingSurface(bounds, target: CafeTarget.gardenDesk);
        _target = CafeTarget.gardenDesk;
        _noteItem(
          'garden.book',
          '뜰의 노트',
          3.26,
          .773,
          .55,
          support: bounds.deflate(.015),
        );
        _pencilItem(
          'garden.pen',
          '뜰의 연필',
          3.12,
          .805,
          .23,
          support: bounds.deflate(.015),
        );
        _target = CafeTarget.tea;
        _cupItem(
          'garden.cup',
          '뜰의 찻잔',
          3.22,
          .76,
          .93,
          support: bounds.deflate(.015),
          filled: space.gardenTea,
        );
        _target = null;
      },
      type: CafeItemType.table,
    );
    _pendant(3.28, .62, radius: .17);
    // The same open veranda bay, seen from the garden side.
    _target = CafeTarget.cafeReturn;
    faces.add(
      CafeFace(
        const [
          CafePoint(-2.10, 0, 3.16),
          CafePoint(2.10, 0, 3.16),
          CafePoint(2.10, 2.74, 3.16),
          CafePoint(-2.10, 2.74, 3.16),
        ],
        CafeWorld.cream,
        garden: true,
        unlit: true,
        layer: 1,
        target: _target,
      ),
    );
    // Only the upright opening is a destination. The shared paving stays walkable.
    _target = CafeTarget.bell;
    box(2.53, 1.9, 3.05, .30, .08, .22, CafeWorld.dark, wood: true);
    if (!_model(
      CafeModel.gardenBell,
      const CafePoint(2.48, 1.49, 3.03),
      const CafePoint(.153, .37, .15),
    )) {
      cylinder(
        2.48,
        1.65,
        3.03,
        .075,
        .16,
        CafeWorld.brass,
        topRadius: .025,
        sides: 16,
      );
      cylinder(2.48, 1.5, 3.03, .008, .21, CafeWorld.dark, sides: 6);
      cylinder(2.48, 1.835, 2.99, .006, .09, CafeWorld.brass, sides: 6);
    }
    _target = null;
  }
}

extension CafeCourtyardMotion on CafeWorld {
  bool showsPondMotion(CafeCamera camera) {
    final delta = CafeLayout.pond - camera.position;
    return delta.dot(delta) < 81 && delta.dot(camera.forward) > -1.6;
  }

  List<CafeFace> animatedFaces(
    double time, {
    bool teaFilled = false,
    bool pondMotion = true,
    double? bellAt,
    double? teaAt,
  }) {
    if (!courtyard) return const [];
    final result = <CafeFace>[];
    for (var i = 0; pondMotion && i < 3; i++) {
      final t = time * .17 + i * 2.1;
      final p = CafePoint(
        CafeLayout.pond.x + math.cos(t) * (.4 + i * .04),
        .061 + .005 * math.sin(t + i),
        CafeLayout.pond.z + math.sin(t) * (.72 - i * .12),
      );
      final yaw = math.atan2(math.cos(t) * .72, -math.sin(t) * .44);
      final color = i == 2 ? const Color(0xffe6dfbb) : const Color(0xffd29648);
      final imported = _model(
        CafeModel.goldfish,
        p - const CafePoint(0, .028, 0),
        const CafePoint(.227, .056, .082),
        turn: yaw + .05 * math.sin(time * 4 + i),
        tint: i == 2 ? const Color(0xffe8dfc1) : const Color(0xffffffff),
        into: result,
        layer: 1,
        doubleSided: true,
      );
      if (!imported) {
        _oval(
          p,
          const CafePoint(.105, .016, .035),
          color,
          into: result,
          layer: 1,
          yaw: yaw,
          segments: 10,
          rings: 4,
        );
      }
      CafePoint rotate(double x, double y, double z) =>
          p +
          CafePoint(
            x * math.cos(yaw) - z * math.sin(yaw),
            y,
            x * math.sin(yaw) + z * math.cos(yaw),
          );
      final swing = math.sin(time * 2 + i) * .015;
      if (!imported) {
        result.add(
          CafeFace(
            [
              rotate(-.075, 0, 0),
              rotate(-.16, .006, .045 + swing),
              rotate(-.15, 0, -.045 + swing),
            ],
            color,
            doubleSided: true,
            layer: 1,
          ),
        );
      }
      // Short wakes fade behind the fish, at the shared water surface.
      final progress = (time * .29 + i / 3) % 1;
      final radius = .09 + progress * .09;
      final height = CafeLayout.pond.y + .003;
      CafePoint wake(double a, double width) {
        final at = rotate(-.06 - math.cos(a) * radius, 0, math.sin(a) * width);
        return CafePoint(at.x, height, at.z);
      }

      final pigment = Color.fromRGBO(228, 239, 212, .24 * (1 - progress));
      for (var j = -2; j < 2; j++) {
        final a = j * .39, b = (j + 1) * .39;
        final points = [
          wake(a, radius * .74),
          wake(b, radius * .74),
          wake(b, radius * .74 + .008),
          wake(a, radius * .74 + .008),
        ];
        if (!points.every(CafeLayout.inPond)) continue;
        result.add(CafeFace(points, pigment, unlit: true, doubleSided: true));
      }
    }
    if (teaFilled) {
      final c = const CafePoint(3.22, .88, .93);
      for (var i = 0; i < 16; i++) {
        final a = i * math.pi / 8, b = (i + 1) * math.pi / 8;
        result.add(
          CafeFace(
            [
              c,
              c + CafePoint(math.cos(b) * .057, 0, math.sin(b) * .057),
              c + CafePoint(math.cos(a) * .057, 0, math.sin(a) * .057),
            ],
            const Color(0xff98704a),
            unlit: true,
          ),
        );
      }
      if (teaAt != null && time - teaAt < 18) {
        for (var i = 0; i < 5; i++) {
          final phase = (time * .15 + i * .2) % 1;
          final p =
              c + CafePoint(math.sin(time + i) * .014, .03 + phase * .2, 0);
          result.add(
            CafeFace(
              [
                p + const CafePoint(-.009, 0, 0),
                p + const CafePoint(.009, 0, 0),
                p + const CafePoint(.005, .04, 0),
                p + const CafePoint(-.005, .04, 0),
              ],
              Color.fromRGBO(245, 239, 221, .15 * (1 - phase)),
              unlit: true,
              doubleSided: true,
            ),
          );
        }
      }
    }
    if (bellAt != null && time - bellAt < 4) {
      final d = time - bellAt;
      _oval(
        CafePoint(2.48 + math.sin(d * 6) * .035 * math.exp(-d), 1.47, 3.03),
        const CafePoint(.013, .018, .013),
        CafeWorld.brass,
        into: result,
        segments: 6,
        rings: 3,
      );
    }
    return result;
  }
}
