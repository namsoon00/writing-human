part of 'cafe_world.dart';

extension _CafeInterior on CafeWorld {
  void _readingCorner() {
    final seat = CafeCamera.seated(CafeSeat.shared);
    _loungeChair(
      CafeWorld.readingChairId,
      CafeSeat.shared.label,
      seat.position.x,
      seat.position.z,
      seat.yaw,
    );
    _loungeChair(
      CafeWorld.companionChairId,
      '두 번째 독서 의자',
      -3.25,
      2.77,
      1.19,
      accent: 1,
    );

    const x = -2.39, z = 3.14, radius = .25;
    final footprint = Rect.fromCenter(
      center: const Offset(x, z),
      width: radius * 2,
      height: radius * 2,
    );
    _object(
      'reading.teaTable',
      '독서 자리의 찻상',
      CafeObjectKind.floor,
      const CafePoint(x, 0, z),
      () {
        obstacles.add(footprint);
        if (!_model(
          CafeModel.sideTable,
          const CafePoint(x, 0, z),
          const CafePoint(.50, .436, .50),
        )) {
          _roundedSlab(
            x,
            z,
            radius * 2,
            radius * 2,
            top: .436,
            thickness: .040,
            radius: .235,
            topCellSize: .13,
          );
          for (final angle in [0.0, math.pi * 2 / 3, math.pi * 4 / 3]) {
            final k = CafePoint(math.cos(angle), 0, math.sin(angle));
            const pivot = CafePoint(x, 0, z);
            _rod(
              pivot + k * .19 + const CafePoint(0, .010, 0),
              pivot + k * .12 + const CafePoint(0, .405, 0),
              .025,
              CafeWorld.oak,
              surface: CafeSurface.oak,
              sides: 7,
            );
          }
        }
        shadow(x, z, .29, .29, strength: .11);
        _cupItem(
          'reading.cup',
          '독서 자리 찻잔',
          x - .020,
          .436,
          z - .035,
          support: footprint.deflate(.058),
          filled: false,
        );
      },
    );
  }

  void _loungeChair(
    String id,
    String label,
    double x,
    double z,
    double yaw, {
    int accent = 0,
  }) {
    final origin = CafePoint(x, 0, z);
    _target = CafeTarget.shared;
    _object(
      id,
      label,
      CafeObjectKind.floor,
      origin,
      () {
        final start = faces.length;
        final fabric = const [
          Color(0xff797d5d),
          Color(0xff88664e),
          Color(0xffb3a18a),
        ][space.accent(id, fallback: accent)];
        final wood = [
          CafeWorld.dark,
          CafeWorld.oak,
          const Color(0xff514b41),
        ][space.finish(id, fallback: 1)];
        void cushion(
          double side,
          double depth,
          double width,
          double length,
          double top,
          double thickness,
        ) {
          _roundedSlab(
            x + side,
            z + depth,
            width,
            length,
            top: top,
            thickness: thickness,
            radius: .051,
            topCellSize: .15,
            cornerSteps: reducedDetail ? 3 : 6,
            surface: CafeSurface.cord,
            color: fabric,
          );
        }

        if (!_model(
          CafeModel.loungeChair,
          origin,
          const CafePoint(.76, .82, .73),
          tint: Color.lerp(const Color(0xffffffff), fabric, .37)!,
          heightAt: (h) => h < .46
              ? h / .46 * CafeBody.chairSeatHeight
              : CafeBody.chairSeatHeight +
                    (h - .46) / .54 * (.82 - CafeBody.chairSeatHeight),
        )) {
          for (final dx in [-.28, .28]) {
            for (final dz in [-.26, .27]) {
              _rod(
                origin + CafePoint(dx * 1.10, .015, dz * 1.08),
                origin + CafePoint(dx, .24, dz),
                .028,
                wood,
                surface: CafeSurface.oak,
                sides: 8,
              );
            }
          }
          cushion(0, 0, .72, .69, .345, .14);
          cushion(0, -.054, .58, .48, CafeBody.chairSeatHeight, .087);
          cushion(0, .27, .69, .21, .82, .49);
          for (final side in [-.302, .302]) {
            cushion(side, .011, .168, .62, .55, .244);
          }
          for (final face in faces.skip(start)) {
            if (face.surface == CafeSurface.cord) face.materialTint = fabric;
          }
        }
        _rotateItemFaces(start, origin, yaw);
        final c = math.cos(yaw).abs(), s = math.sin(yaw).abs();
        obstacles.add(
          Rect.fromCenter(
            center: Offset(x, z),
            width: .78 * c + .76 * s,
            height: .78 * s + .76 * c,
          ),
        );
        shadow(x, z, .45, .42, strength: .10);
      },
      yaw: yaw,
      seat: CafeSeat.shared,
      defaultFinish: 1,
    );
    _target = null;
  }

  void _writingPendant(
    String id,
    double x,
    double z, {
    required double radius,
  }) {
    _object(id, '필사 테이블 펜던트', CafeObjectKind.light, CafePoint(x, 2.44, z), () {
      final gain = space.light(id);
      final finish = gain > 0
          ? Color.lerp(
              const Color(0xffd1b390),
              const Color(0xffffe9c9),
              gain.clamp(0.0, 1.0),
            )!
          : const Color(0xffbaaa8e);
      pendantLights.add(CafePoint(x, 2.13, z));
      pendantGains.add(gain * .53);
      if (!_model(
        CafeModel.pendantShade,
        CafePoint(x, 2.114, z),
        CafePoint(radius * 2, .82, radius * 2),
        tint: gain > 0 ? const Color(0xffffffff) : finish,
      )) {
        cylinder(x, 2.737, z, .011, .43, CafeWorld.dark, sides: 6);
        cylinder(x, 2.923, z, .048, .032, CafeWorld.brass, sides: 10);
        _turned(
          x,
          z,
          [
            (2.115, radius * .34),
            (2.142, radius * .56),
            (2.193, radius * .86),
            (2.292, radius),
            (2.386, radius * .90),
            (2.477, radius * .62),
            (2.515, radius * .24),
          ],
          finish,
          sides: reducedDetail ? 12 : 20,
          unlit: gain > 0,
        );
      }
      cylinder(
        x,
        2.117,
        z,
        radius * .35,
        .012,
        gain > 0 ? const Color(0xfffff0d8) : finish,
        sides: 12,
        unlit: gain > 0,
      );
    });
  }

  void _centralBookshelf() {
    const center = -1.33, z = 3.63, width = 1.57;
    const spineColors = [
      Color(0xffd7c8aa),
      Color(0xff8a9279),
      Color(0xffa07865),
      Color(0xff667478),
      Color(0xffc9ac84),
    ];
    _target = CafeTarget.bookshelf;
    obstacles.add(
      Rect.fromCenter(
        center: const Offset(center, z),
        width: width,
        height: .42,
      ),
    );
    final textured = _model(
      CafeModel.bookshelf,
      const CafePoint(center, 0, z),
      const CafePoint(width, 1.86, .42),
      heightAt: (y) {
        const source = [0.0, .35, .50, .65, 1.0];
        const target = [0.0, .475, .925, 1.375, 1.86];
        for (var i = 1; i < source.length; i++) {
          if (y <= source[i]) {
            return target[i - 1] +
                (target[i] - target[i - 1]) *
                    (y - source[i - 1]) /
                    (source[i] - source[i - 1]);
          }
        }
        return target.last;
      },
    );
    if (!textured) {
      for (final side in [-1, 1]) {
        box(
          center + side * .757,
          .93,
          z,
          .056,
          1.86,
          .42,
          CafeWorld.oak,
          wood: true,
        );
      }
      box(center, .935, 3.82, 1.51, 1.86, .036, CafeWorld.dark, wood: true);
      box(center, .20, z, 1.50, .40, .37, CafeWorld.oak, wood: true);
    }
    for (final (index, y) in [.45, .90, 1.35, 1.85].indexed) {
      if (!textured) {
        box(center, y, z, 1.57, .051, .42, CafeWorld.oak, wood: true);
      }
      if (index == 3) break;
      final strip = y + (index == 2 ? .466 : .416);
      quad(
        CafePoint(center - .68, strip, 3.48),
        CafePoint(center + .68, strip, 3.48),
        CafePoint(center + .68, strip, 3.51),
        CafePoint(center - .68, strip, 3.51),
        const Color(0xfff9d9a2),
        unlit: true,
        doubleSided: true,
      );
      for (var book = 0; book < 10; book++) {
        if (index == 1 && book >= 4 && book <= 6) continue;
        final x = center - .65 + .133 * book;
        final height = textured && index == 2
            ? .135 + .014 * (book % 3)
            : .23 + .026 * ((book + index * 2) % 4);
        final cloth = spineColors[(book + index * 2) % spineColors.length];
        final thick = .085 + .008 * (book % 3);
        if (!(writingDesk && reducedDetail) &&
            _model(
              CafeModel.closedBook,
              CafePoint(x - thick / 2, y + .025 + height / 2, 3.59),
              CafePoint(.217, thick, height),
              axis: const CafePoint(1, 0, 0),
              tint: _clothModelTint(cloth),
              include: reducedDetail ? (_, n) => n.z < -.28 || n.y > .50 : null,
            )) {
          continue;
        }
        final spineStart = faces.length;
        box(
          x,
          y + .025 + height / 2,
          3.59,
          .085 + .008 * (book % 3),
          height,
          .217,
          cloth,
          surface: CafeSurface.cord,
        );
        for (final face in faces.skip(spineStart)) {
          face.materialTint = cloth;
        }
      }
      if (index == 1) {
        if (!_model(
          CafeModel.budVase,
          CafePoint(center, y + .028, 3.65),
          const CafePoint(.16, .24, .15),
        )) {
          _turned(
            center,
            3.65,
            [
              (y + .028, .068),
              (y + .074, .090),
              (y + .167, .086),
              (y + .247, .045),
              (y + .268, .045),
            ],
            const Color(0xffe2d0ad),
            sides: reducedDetail ? 8 : 12,
          );
        }
      }
    }
    _target = null;
  }

  void _centralRoomLights() {
    // Recessed coves brighten the room beyond each lamp's pool on the table.
    const glow = Color(0xfff7ddb8);
    for (final side in [-1.0, 1.0]) {
      final edge = side * 3.80;
      final lip = side * 3.70;
      box(-1.59, 2.825, edge, 5.32, .057, .16, CafeWorld.oak, wood: true);
      quad(
        CafePoint(-4.22, 2.865, lip),
        CafePoint(1.04, 2.865, lip),
        CafePoint(1.04, 2.865, edge),
        CafePoint(-4.22, 2.865, edge),
        glow,
        unlit: true,
        doubleSided: true,
      );
      for (final x in [-3.04, -1.06, .53]) {
        wallLights.add(CafePoint(x, 2.66, side * 3.47));
        wallGains.add(.83);
      }
    }
    // A separate wall wash reveals the book spines from a standing view.
    for (final z in [-2.83, -1.63, 3.04]) {
      wallLights.add(CafePoint(.22, 1.88, z));
      wallGains.add(.56);
    }
  }

  /// Small coplanar patches avoid an entire wall print sharing one depth key.
  /// UVs are interpolated with the mesh so signs stay intact at oblique angles.
  void _subdividePrints() {
    final prints = faces
        .where((f) => f.sign || f.surface == CafeSurface.artwork)
        .toList();
    faces.removeWhere((f) => f.sign || f.surface == CafeSurface.artwork);
    for (final face in prints) {
      if (face.points.length != 4) {
        faces.add(face);
        continue;
      }
      final p = face.points;
      final uv =
          face.textureCoordinates ??
          [
            Offset(0, (face.signRow + 1) / CafeSignAtlas.rows),
            Offset(1, (face.signRow + 1) / CafeSignAtlas.rows),
            Offset(1, face.signRow / CafeSignAtlas.rows),
            Offset(0, face.signRow / CafeSignAtlas.rows),
          ];
      final patch =
          (face.normal.y.abs() > .8 ? .025 : .10) * (_distantInterior ? 2 : 1);
      final nx = ((p[1] - p[0]).length / patch).ceil();
      final ny = ((p[3] - p[0]).length / patch).ceil();
      CafePoint at(double u, double v) => CafePoint.lerp(
        CafePoint.lerp(p[0], p[1], u),
        CafePoint.lerp(p[3], p[2], u),
        v,
      );
      Offset tex(double u, double v) => Offset.lerp(
        Offset.lerp(uv[0], uv[1], u),
        Offset.lerp(uv[3], uv[2], u),
        v,
      )!;
      for (var x = 0; x < nx; x++) {
        for (var y = 0; y < ny; y++) {
          final u = x / nx, v = y / ny, uu = (x + 1) / nx, vv = (y + 1) / ny;
          faces.add(
            CafeFace(
              [at(u, v), at(uu, v), at(uu, vv), at(u, vv)],
              face.color,
              materialTint: face.materialTint,
              sign: face.sign,
              surface: face.surface,
              signRow: face.signRow,
              objectId: face.objectId,
              part: face.part,
              modelMaterial: face.modelMaterial,
              artIndex: face.artIndex,
              target: face.target,
              unlit: face.unlit,
              layer: face.layer,
              doubleSided: face.doubleSided,
              textureCoordinates: [
                tex(u, v),
                tex(uu, v),
                tex(uu, vv),
                tex(u, vv),
              ],
            ),
          );
        }
      }
    }
  }

  void _compactWallFinishes() {
    const left = CafeLayout.gardenWall, right = CafeLayout.shelfWall;
    const span = CafeLayout.halfSpan;
    const mid = (left + right) / 2, length = right - left - .03;
    for (final x in [left + .025, right - .025]) {
      box(x, 2.905, 0, .035, .028, span * 2 - .04, const Color(0xffb5a48b));
    }
    for (final z in [-span + .025, span - .025]) {
      box(mid, 2.905, z, length, .028, .035, const Color(0xffb5a48b));
      box(mid, .46, z, length, .87, .045, CafeWorld.dark, wood: true);
      box(mid, .92, z, length, .058, .085, CafeWorld.oak, wood: true);
      for (var i = 0; i < 10; i++) {
        final x = left + .29 + i * .55;
        final face = z + (z < 0 ? .032 : -.032);
        box(x, .45, face, .024, .66, .022, CafeWorld.oak, wood: true);
      }
    }
    for (final z in [-CafeLayout.sideWindow, CafeLayout.sideWindow]) {
      box(
        left + .11,
        .36,
        z,
        .05,
        .33,
        1.42,
        CafeWorld.wall,
        surface: CafeSurface.plaster,
      );
      box(left + .14, .53, z, .07, .023, 1.44, CafeWorld.oak, wood: true);
      box(left + .14, .18, z, .07, .023, 1.44, CafeWorld.dark, wood: true);
    }
    _sconce(-1.68, 1.98, -span + .10);
    _sconce(-2.14, 2.03, span - .10, front: false);
  }

  void _framedPrint(
    double x,
    double y,
    double z,
    double w,
    double h,
    int row, {
    bool front = true,
    bool personal = false,
    String? itemId,
    String? label,
  }) {
    final id = itemId ?? (personal ? 'ritual.memory' : 'frame.${x}_$z');
    _object(
      id,
      label ??
          (personal
              ? '내가 남긴 문장'
              : '${front ? '\uC548\uCABD \uC561\uC790' : '\uCD9C\uC785\uAD6C \uC561\uC790'} \u00B7 ${['\uC78E\uACFC \uAC00\uC9C0', '\uBB3C\uACB0\uACFC \uBE5B', '\uCC45\uACFC \uC5F0\uD544'][space.art[id] ?? row]}'),
      CafeObjectKind.frame,
      CafePoint(x, y, z),
      () {
        final s = front ? 1.0 : -1.0,
            style = space.frames[id] ?? 0,
            matStyle = space.mats[id] ?? 0;
        final index = space.art[id] ?? row,
            aspect = [.75, 4.0 / 3.0, .8][index];
        final rim = .022,
            outer = Rect.fromCenter(center: Offset(x, y), width: w, height: h);
        final inner = outer.deflate(rim);
        final maxW = w * (matStyle == 2 ? .82 : .72),
            maxH = h * (matStyle == 2 ? .82 : .72);
        final aw = math.min(maxW, maxH * aspect), ah = aw / aspect;
        final opening = Rect.fromCenter(
          center: Offset(x, y + .008),
          width: aw,
          height: ah,
        );
        List<Offset> corners(Rect r) => [
          r.topLeft,
          r.topRight,
          r.bottomRight,
          r.bottomLeft,
        ];
        CafePoint point(Offset p, double depth) =>
            CafePoint(p.dx, p.dy, z + s * depth);
        void strip(
          List<CafePoint> p,
          Color color, {
          bool wood = false,
          CafeGrain grain = CafeGrain.x,
          CafeSurface? surface,
        }) {
          faces.add(
            CafeFace(
              front ? p : p.reversed.toList(),
              color,
              wood: wood,
              surface: surface,
              grain: grain,
            ),
          );
        }

        final a = corners(outer), b = corners(inner), c = corners(opening);
        final woodColor = style == 1
            ? CafeWorld.oak
            : style == 2
            ? const Color(0xff483f35)
            : CafeWorld.dark;
        final mat = matStyle == 1
            ? const Color(0xfff2eee4)
            : const Color(0xffe7decc);
        final importedFrame = _model(
          CafeModel.pictureFrame,
          CafePoint(x, y - h / 2, z + s * .018),
          CafePoint(w, h, .030),
          turn: front ? 0 : math.pi,
          tint: Color.lerp(const Color(0xffffffff), woodColor, .26)!,
          include: (p, _) =>
              (p.x - x).abs() > w * .37 || (p.y - y).abs() > h * .37,
        );
        for (var i = 0; i < 4; i++) {
          final j = (i + 1) % 4, grain = i.isEven ? CafeGrain.x : CafeGrain.y;
          // Mitred trapezoids meet exactly at each corner; side returns supply depth.
          if (!importedFrame) {
            strip(
              [
                point(a[i], .034),
                point(a[j], .034),
                point(b[j], .034),
                point(b[i], .034),
              ],
              woodColor,
              wood: style != 2,
              grain: grain,
            );
            strip(
              [
                point(a[i], -.008),
                point(a[j], -.008),
                point(a[j], .034),
                point(a[i], .034),
              ],
              woodColor,
              wood: style != 2,
              grain: grain,
            );
            strip(
              [
                point(b[i], .034),
                point(b[j], .034),
                point(b[j], .023),
                point(b[i], .023),
              ],
              woodColor,
              wood: style != 2,
              grain: grain,
            );
          }
          strip([
            point(b[i], .022),
            point(b[j], .022),
            point(c[j], .022),
            point(c[i], .022),
          ], mat);
          final inset = corners(opening.deflate(.004));
          strip([
            point(c[i], .022),
            point(c[j], .022),
            point(inset[j], .012),
            point(inset[i], .012),
          ], const Color(0xffc9bca5));
        }
        final art = opening.deflate(.004), p = corners(art);
        faces.add(
          CafeFace(
            front
                ? [
                    point(p[0], .011),
                    point(p[1], .011),
                    point(p[2], .011),
                    point(p[3], .011),
                  ]
                : [
                    point(p[1], .011),
                    point(p[0], .011),
                    point(p[3], .011),
                    point(p[2], .011),
                  ],
            CafeWorld.cream,
            surface: CafeSurface.artwork,
            artIndex: personal ? null : index,
            part: personal ? 'ritual.print' : null,
            textureCoordinates: personal
                ? const [
                    Offset(.25, .75),
                    Offset(.75, .75),
                    Offset(.75, .50),
                    Offset(.25, .50),
                  ]
                : const [
                    Offset(0, 1),
                    Offset(1, 1),
                    Offset(1, 0),
                    Offset(0, 0),
                  ],
          ),
        );
        // Narrow rear shadow strips avoid an opaque backing that could hide the art.
        for (final xx in [x - w / 2 - .009, x + w / 2 + .009]) {
          box(
            xx,
            y - .006,
            z - s * .014,
            .016,
            h + .024,
            .002,
            const Color(0x20453626),
          );
        }
      },
    );
    final pose = space.pose(id);
    objects[id]!.defaultArtwork = row;
    objects[id]!.frameBounds = Rect.fromCenter(
      center: Offset(x + pose.x, y + pose.y),
      width: w,
      height: h,
    );
  }

  void _sconce(double x, double y, double z, {bool front = true}) {
    final id = 'lamp.wall.${x}_$z';
    _object(
      id,
      '벽 조명',
      CafeObjectKind.light,
      CafePoint(x, y, z),
      () => _sconceMesh(x, y, z, front: front),
    );
  }

  void _sconceMesh(double x, double y, double z, {bool front = true}) {
    final gain = space.light(_buildingObject!);
    wallLights.add(CafePoint(x, y + .19, z + (front ? .18 : -.18)));
    wallGains.add(gain);
    final s = front ? 1.0 : -1.0;
    if (!_model(
      CafeModel.wallSconce,
      CafePoint(x, y - .105, z + s * .087),
      const CafePoint(.21, .31, .22),
      turn: front ? math.pi / 2 : -math.pi / 2,
      tint: gain > 0 ? const Color(0xffffffff) : const Color(0xffb5aba0),
    )) {
      box(x, y, z, .09, .22, .04, CafeWorld.brass);
      box(x, y - .03, z + s * .08, .025, .025, .16, CafeWorld.brass);
      cylinder(
        x,
        y + .04,
        z + s * .16,
        .10,
        .19,
        CafeWorld.cream,
        topRadius: .075,
        sides: 16,
      );
      cylinder(
        x,
        y + .139,
        z + s * .16,
        .073,
        .006,
        gain == 0 ? const Color(0xffa79c81) : const Color(0xffffe1ab),
        sides: 16,
        unlit: gain != 0,
      );
    }
    // A feathered, wall-bound light pool drawn beneath solid fixtures.
    for (var band = gain == 0 ? 0 : 6; band > 0; band--) {
      final radius = band / 6;
      final points = <CafePoint>[];
      for (var i = 0; i < 24; i++) {
        final a = i * math.pi / 12;
        points.add(
          CafePoint(
            x + math.cos(a) * .38 * radius,
            y + .17 + math.sin(a) * .56 * radius,
            z + (front ? -.080 : .080),
          ),
        );
      }
      faces.add(
        CafeFace(
          points,
          const Color(0xffffdda0).withValues(alpha: .018 * gain),
          unlit: true,
          layer: 1,
          doubleSided: true,
        ),
      );
    }
  }

  Color _teaColor(String id) =>
      (id == CafeDeskTea.cupId ? space.deskTea.cupTea?.color : null) ??
      const [Color(0xff684b32), Color(0xff49372d), Color(0xffa18c56)][space
          .accent(id)];

  void _cup(
    double x,
    double bottom,
    double z, {
    double radius = .052,
    bool filled = true,
  }) {
    final id = _buildingObject ?? '';
    final amount = space.amount(id, fallback: filled ? 3 : 0);
    final colorIndex = space.finish(id, fallback: space.mug);
    final saucer = [
      CafeWorld.cream,
      const Color(0xffb18a70),
      CafeWorld.sage,
    ][colorIndex];
    shadow(
      x,
      z,
      radius * 1.43,
      radius * 1.43,
      y: bottom + .001,
      strength: .08,
      layer: 2,
    );
    if (_model(
      _teaSetModel(CafeModel.teaCup),
      CafePoint(x, bottom + .013, z),
      CafePoint(radius * 2, .089, radius * 2),
      tint: writingDesk
          ? const Color(0xffffffff)
          : Color.lerp(const Color(0xffffffff), saucer, .64)!,
      component: 'vessel',
      tintAt: writingDesk && id == CafeDeskTea.cupId
          ? (point, normal) =>
                _teaWellTint(point, normal, radius: radius * .96, height: .089)
          : null,
    )) {
      _model(
        _teaSetModel(CafeModel.saucer),
        CafePoint(x, bottom, z),
        CafePoint(radius * 2.8, .015, radius * 2.8),
        tint: writingDesk
            ? const Color(0xffffffff)
            : Color.lerp(const Color(0xffffffff), saucer, .55)!,
        component: 'vessel.saucer',
      );
      if (amount > 0 || !writingDesk || id != CafeDeskTea.cupId) {
        _cupLiquid(x, bottom, z, radius, amount, id);
      }
      return;
    }
    // Only the exposed annulus is opaque: a full cap under the cup can sort
    // across its foot and produce teeth in close painter-order views.
    cylinder(
      x,
      bottom + .006,
      z,
      radius * 1.40,
      .012,
      saucer,
      sides: 28,
      topFace: false,
    );
    for (var i = 0; i < 28; i++) {
      final a = i * math.pi / 14, b = (i + 1) * math.pi / 14;
      CafePoint at(double r, double t) => CafePoint(
        x + math.cos(t) * radius * r,
        bottom + .012,
        z + math.sin(t) * radius * r,
      );
      quad(at(.69, b), at(1.40, b), at(1.40, a), at(.69, a), saucer);
    }
    final vesselStart = faces.length;
    final ceramic = [
      CafeWorld.cream,
      const Color(0xffb18a70),
      CafeWorld.sage,
    ][colorIndex];
    _turned(x, z, [
      (bottom + .013, radius * .70),
      (bottom + .022, radius * .80),
      (bottom + .055, radius * .94),
      (bottom + .089, radius),
      (bottom + .102, radius),
    ], ceramic);
    _cupLiquid(x, bottom, z, radius, amount, id);
    for (var i = 0; i < 28; i++) {
      final a = i * math.pi / 14, b = (i + 1) * math.pi / 14;
      CafePoint edge(double t, double r) =>
          CafePoint(x + math.cos(t) * r, bottom + .102, z + math.sin(t) * r);
      quad(
        edge(a, radius),
        edge(a, radius * .87),
        edge(b, radius * .87),
        edge(b, radius),
        ceramic,
      );
    }
    for (var i = 0; i < 28; i++) {
      final a = i * math.pi / 14, b = (i + 1) * math.pi / 14;
      CafePoint inner(double t, double h, double r) => CafePoint(
        x + math.cos(t) * radius * r,
        bottom + h,
        z + math.sin(t) * radius * r,
      );
      for (var band = 0; band < 4; band++) {
        final u = band / 4, v = (band + 1) / 4;
        quad(
          inner(a, .102 - u * .067, .87 - u * .22),
          inner(a, .102 - v * .067, .87 - v * .22),
          inner(b, .102 - v * .067, .87 - v * .22),
          inner(b, .102 - u * .067, .87 - u * .22),
          ceramic,
        );
      }
    }
    // Open arch seated into the ceramic wall, clear of the inside of the cup.
    final rings = reducedDetail ? 6 : 8;
    final segments = reducedDetail ? 16 : 24;
    double reach(double t) =>
        radius * (.985 - .171 * t) - .001 + .042 * math.sin(math.pi * t);
    CafePoint normal(double t, double q) =>
        CafePoint(
              .053,
              -radius * .171 + .042 * math.pi * math.cos(math.pi * t),
              0,
            ).normalized *
            math.cos(q) +
        const CafePoint(0, 0, 1) * math.sin(q);
    CafePoint handle(double t, double q) {
      final offset = normal(t, q) * .0048;
      final h = .085 - .053 * t + offset.y;
      final cavity = radius * (.87 - ((.102 - h) / .067).clamp(0, 1) * .22);
      return CafePoint(
        x + math.max(cavity + .001, reach(t) + offset.x),
        bottom + h,
        z + offset.z,
      );
    }

    for (var i = 0; i < segments; i++) {
      for (var j = 0; j < rings; j++) {
        final a = i / segments, b = (i + 1) / segments;
        final u = j * math.pi * 2 / rings, v = (j + 1) * math.pi * 2 / rings;
        var points = [handle(a, u), handle(b, u), handle(b, v), handle(a, v)];
        var normals = [normal(a, u), normal(b, u), normal(b, v), normal(a, v)];
        if ((points[1] - points[0])
                .cross(points[2] - points[0])
                .dot(normals[0]) <
            0) {
          points = points.reversed.toList();
          normals = normals.reversed.toList();
        }
        faces.add(
          CafeFace(
            points,
            ceramic,
            vertexNormals: normals,
            target: _target,
            part: 'vessel.handle',
          ),
        );
      }
    }
    for (final f in faces.skip(vesselStart)) {
      f.part ??= 'vessel';
    }
  }

  void _cupLiquid(
    double x,
    double bottom,
    double z,
    double radius,
    int amount,
    String id,
  ) {
    final start = faces.length;
    cylinder(
      x,
      bottom + (amount > 0 ? .038 + amount * .061 / 3 : .034),
      z,
      radius * (amount == 0 ? .65 : .70 + amount * .048),
      .004,
      amount > 0 ? _teaColor(id) : const Color(0xffc6bba6),
      sides: 24,
    );
    for (final face in faces.skip(start)) {
      face.part = 'drink';
    }
    if (writingDesk && amount > 0 && id == CafeDeskTea.cupId) {
      final liquidRadius = radius * (.70 + amount * .048);
      final y = bottom + .040 + amount * .061 / 3 + .0003;
      final tint = Color.lerp(_teaColor(id), const Color(0xfff7e6bc), .35)!;
      CafePoint edge(double angle, double r) =>
          CafePoint(x + math.cos(angle) * r, y, z + math.sin(angle) * r);
      // A narrow reflection along the inside of the rim moves with the tea.
      for (var i = 0; i < 7; i++) {
        final a = -.38 + i * .20, b = a + .20;
        faces.add(
          CafeFace(
            [
              edge(a, liquidRadius * .83),
              edge(b, liquidRadius * .83),
              edge(b, liquidRadius * .86),
              edge(a, liquidRadius * .86),
            ],
            tint,
            part: 'drink',
            doubleSided: true,
          ),
        );
      }
    }
  }

  void _pencil(double x, double y, double z) {
    final lacquer = [
      CafeWorld.dark,
      CafeWorld.sage,
      const Color(0xffa07560),
    ][space.finish(_buildingObject ?? '')];
    // Hexagonal lacquered shaft, exposed cedar and a graphite point.
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3, b = (i + 1) * math.pi / 3;
      CafePoint at(double xx, double angle, double radius) => CafePoint(
        xx,
        y + math.cos(angle) * radius,
        z + math.sin(angle) * radius,
      );
      quad(
        at(x - .11, a, .007),
        at(x + .11, a, .007),
        at(x + .11, b, .007),
        at(x - .11, b, .007),
        lacquer,
      );
      quad(
        at(x + .11, a, .007),
        at(x + .13, a, .002),
        at(x + .13, b, .002),
        at(x + .11, b, .007),
        const Color(0xffbea27c),
      );
      faces.add(
        CafeFace(
          [
            at(x + .13, a, .002),
            CafePoint(x + .139, y, z),
            at(x + .13, b, .002),
          ],
          const Color(0xff3c3c34),
          target: _target,
        ),
      );
    }
    _oval(
      CafePoint(x - .122, y, z),
      const CafePoint(.013, .0068, .0068),
      const Color(0xffcbb39a),
      segments: 12,
      rings: 6,
    );
    box(x - .085, y + .007, z, .027, .002, .012, CafeWorld.brass);
  }
}
