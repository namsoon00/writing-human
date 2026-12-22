part of 'cafe_world.dart';

extension CafeTeaGeometry on CafeWorld {
  // The lid rests on the tray beside the pot between infusions.
  // The lid has its own clear position between the front vessels.
  CafePoint get _teaLidRest => compactWritingDesk
      ? const CafePoint(.155, -.091, .088)
      : const CafePoint(.105, -.085, -.030);
  double get _teaTrayFloor => compactWritingDesk ? .759 : .768;

  // Flatten the imported tray's shallow, uneven interior while preserving
  // its actual beveled outline and rim. Every vessel touches the same floor.
  static double _trayHeight(double y) {
    if (y <= .045) return y / .045 * .007;
    if (y <= .30) return .007;
    return .007 + .018 * (y - .30) / .70;
  }

  Color _teaWellTint(
    CafePoint center,
    CafePoint normal, {
    required double radius,
    required double height,
    Color glaze = const Color(0xffffffff),
  }) {
    final r = math.sqrt(center.x * center.x + center.z * center.z);
    final inward =
        r > .001 && (normal.x * center.x + normal.z * center.z) / r < -.13;
    final floor = normal.y > .24 && center.y < height * .72;
    if (r > radius || center.y > height * .96 || (!inward && !floor)) {
      return glaze;
    }
    final depth = (1 - center.y / height).clamp(0.0, 1.0);
    return Color.lerp(glaze, const Color(0xff8c8171), .10 + depth * .46)!;
  }

  int get _teaLeafCount => reducedDetail ? 12 : 24;

  CafePoint _teaLeafInPot(int i) {
    final a = i * 2.4;
    final radius = .007 + (i % 4) * .004;
    return CafePoint(
      radius * math.cos(a),
      .035 + (i % 3) * .003,
      radius * math.sin(a),
    );
  }

  Iterable<CafeFace> _presentTeaLid(CafeUseFrame use, CafeObject pot) sync* {
    final alreadyOpen =
        space.deskTea.leaves != null && space.deskTea.remaining == 0;
    final progress = alreadyOpen
        ? 0.0
        : CafeBody.ease((use.progress - .10) / .18);
    final rest = _useRotate(_teaLidRest, pot.yaw, 0);
    final movement =
        rest * progress + CafePoint(0, .079 * math.sin(progress * math.pi), 0);
    for (final face in facesForObject(use.id)) {
      yield face.part == 'tea-lid.closed'
          ? _useFace(face, (point) => point + movement, (normal) => normal)
          : face;
    }
  }

  ({
    CafePoint pivot,
    CafePoint toward,
    double lidProgress,
    CafePoint Function(CafePoint) rotate,
  })
  _teaLeavesMovement(CafeUseFrame use, CafePoint pot, CafeObject dish) {
    final p = use.progress;
    final toward = CafePoint(
      pot.x - dish.pivot.x,
      0,
      pot.z - dish.pivot.z,
    ).normalized;
    final yaw = math.atan2(toward.z, toward.x);
    final approach =
        CafeBody.ease((p - .20) / .19) * (1 - CafeBody.ease((p - .78) / .11));
    final tilt =
        -.96 *
        CafeBody.ease((p - .33) / .15) *
        (1 - CafeBody.ease((p - .68) / .12));
    final held = pot - toward * .047 + const CafePoint(0, .151, 0);
    final pivot =
        CafePoint.lerp(dish.pivot, held, approach) +
        CafePoint(0, .045 * math.sin(approach * math.pi), 0);
    CafePoint rotate(CafePoint d) =>
        _useRotate(_useRotate(d, -yaw, 0), yaw, 0, tilt);
    return (
      pivot: pivot,
      toward: toward,
      lidProgress: CafeBody.ease((p - .10) / .18),
      rotate: rotate,
    );
  }

  Iterable<CafeFace> _presentTeaLeaves(CafeUseFrame use, CafePoint pot) sync* {
    final dish = objects[CafeDeskTea.leafDishId];
    if (dish == null) return;
    final p = use.progress;
    final (:pivot, :toward, :rotate, lidProgress: _) = _teaLeavesMovement(
      use,
      pot,
      dish,
    );
    CafePoint at(CafePoint q) => pivot + rotate(q - dish.pivot);
    for (final face in facesForObject(dish.id)) {
      if (face.part == 'tea-dry-leaf') continue;
      yield _useFace(face, at, rotate);
    }
    final tea = use.tea ?? space.deskTea.leaves ?? CafeTea.saejak;
    for (var i = 0; i < _teaLeafCount; i++) {
      final angle = i * 2.4;
      final radius = .007 + (i % 4) * .006;
      final local =
          dish.pivot +
          CafePoint(
            radius * math.cos(angle),
            .014 + (i % 3) * .001,
            radius * math.sin(angle),
          );
      final t = (p - .39 - i * .009) / .22;
      if (t <= 0) {
        final slide = CafeBody.ease((p - .33 - i * .009) / .06);
        final nearLip =
            dish.pivot + toward * .035 + const CafePoint(0, .012, 0);
        final leafPosition = CafePoint.lerp(local, nearLip, slide);
        for (final leaf in _teaLeaf(
          leafPosition,
          angle,
          dish.id,
          tea,
          i,
          size: 1.1,
        )) {
          yield _useFace(leaf, at, rotate);
        }
        continue;
      }
      final lip = pivot + rotate(toward * .035 + const CafePoint(0, .012, 0));
      final destination = pot + _teaLeafInPot(i);
      final fall = t.clamp(0.0, 1.0);
      final center =
          CafePoint.lerp(lip, destination, fall * fall) +
          toward * (.016 * fall * (1 - fall));
      yield* _teaLeaf(center, angle + fall * 3, use.id, tea, i, size: 1.1);
    }
  }

  Iterable<CafeFace> _presentInfusion(CafeUseFrame use, CafePoint pot) sync* {
    final tea = space.deskTea.leaves;
    if (tea == null) {
      yield* facesForObject(use.id);
      return;
    }
    final p = use.progress;
    final tint = _infusionColor(tea.color, p);
    for (final face in facesForObject(use.id)) {
      yield face.part == 'infusion'
          ? _useFace(face, (q) => q, (n) => n, color: tint)
          : face;
    }
    final y = .027 + space.deskTea.remaining * .005;
    for (var i = 0; i < 7; i++) {
      final a = i * 2.4 + p * (i.isEven ? -2.5 : 2.0);
      final r = .010 + .017 * CafeBody.ease(p * 1.6) * ((i % 3 + 2) / 4);
      final leaf = pot + CafePoint(r * math.cos(a), y, r * math.sin(a));
      yield* _teaLeaf(
        leaf,
        a + p * 2,
        use.id,
        tea,
        i,
        wet: true,
        size: .65 + .7 * CafeBody.ease(p),
      );
    }
    final vessel = objects[use.id]!;
    yield* _teaSteam(
      use.id,
      pot + _useRotate(_potTip, vessel.yaw, 0) + const CafePoint(0, .004, 0),
      use.steamPhase ?? p * 2.6,
    );
  }

  Iterable<CafeFace> _teaSteam(
    String id,
    CafePoint origin,
    double phase,
  ) sync* {
    const mist = Color(0xfff6ead1);
    final transparent = mist.withValues(alpha: 0);
    // Two slowly curling plumes have faded edges and tips. Vertex alpha is
    // shared by the Canvas and GPU renderers, so no opaque cards are visible.
    for (var plume = 0; plume < 2; plume++) {
      CafePoint center(double t) =>
          origin +
          CafePoint(
            .018 * t * math.sin(t * 6.5 - phase * math.pi * 2 + plume * 1.5),
            .143 * t,
            (plume - .5) * .018 +
                .012 * t * math.sin(t * 5 + phase * math.pi * 2),
          );
      double radius(double t) => .004 + .013 * math.sin(t * math.pi / 2);
      Color shade(double t) => mist.withValues(
        alpha:
            .21 *
            math.sin(t * math.pi) *
            (.85 + .15 * math.cos(phase * math.pi * 2 + plume)),
      );
      for (var segment = 0; segment < 7; segment++) {
        final a = segment / 7, b = (segment + 1) / 7;
        final low = center(a), high = center(b);
        final c0 = shade(a), c1 = shade(b);
        for (final axis in [
          const CafePoint(1, 0, 0),
          const CafePoint(0, 0, 1),
        ]) {
          for (final side in [-1, 1]) {
            yield CafeFace(
              [
                low,
                low + axis * (side * radius(a)),
                high + axis * (side * radius(b)),
                high,
              ],
              mist.withValues(alpha: .21),
              vertexColors: [c0, transparent, transparent, c1],
              objectId: id,
              doubleSided: true,
              unlit: true,
              part: 'tea-steam',
            );
          }
        }
      }
    }
  }

  Color _infusionColor(Color leaves, double progress) => Color.lerp(
    const Color(0xffd6d6bc),
    leaves,
    .12 + .88 * CafeBody.ease(progress),
  )!;

  Iterable<CafeFace> _teaLeaf(
    CafePoint center,
    double angle,
    String? id,
    CafeTea tea,
    int index, {
    double size = 1,
    bool wet = false,
    String? part,
  }) sync* {
    const length = .019;
    for (final facet in cafeTeaLeafFacets(tea, index, wet: wet)) {
      yield CafeFace(
        facet.points
            .map(
              (point) => center + _useRotate(point * (length * size), angle, 0),
            )
            .toList(),
        facet.color,
        objectId: id,
        doubleSided: true,
        part: part,
      );
    }
  }

  static const _potTip = CafePoint(.108, .110, 0);
  static const _kettleTip = CafePoint(.106, .142, 0);
  static const _teaStreamStart = .36;
  static const _teaStreamStop = .74;

  CafeModel _teaSetModel(CafeModel ivory) {
    if (!writingDesk || space.teaSetIndex == 0) return ivory;
    return switch (ivory) {
      CafeModel.kettle =>
        space.teaSetIndex == 1
            ? CafeModel.kettleCeladon
            : CafeModel.kettleChestnut,
      CafeModel.infusionPot =>
        space.teaSetIndex == 1
            ? CafeModel.infusionPotCeladon
            : CafeModel.infusionPotChestnut,
      CafeModel.teapotLid =>
        space.teaSetIndex == 1
            ? CafeModel.teapotLidCeladon
            : CafeModel.teapotLidChestnut,
      CafeModel.teaCup =>
        space.teaSetIndex == 1
            ? CafeModel.teaCupCeladon
            : CafeModel.teaCupChestnut,
      CafeModel.saucer =>
        space.teaSetIndex == 1
            ? CafeModel.saucerCeladon
            : CafeModel.saucerChestnut,
      CafeModel.wasteBowl =>
        space.teaSetIndex == 1
            ? CafeModel.wasteBowlCeladon
            : CafeModel.wasteBowlChestnut,
      CafeModel.leafDish =>
        space.teaSetIndex == 1
            ? CafeModel.leafDishCeladon
            : CafeModel.leafDishChestnut,
      _ => ivory,
    };
  }

  void _windowTeaTray(double z) {
    final customized = [
      CafeDeskTea.cupId,
      CafeDeskTea.kettleId,
      CafeDeskTea.potId,
    ].any(space.poses.containsKey);
    if (customized) return;
    final x = compactWritingDesk
        ? -3.90
        : writingDesk
        ? -4.281
        : -4.162;
    final side = z + (compactWritingDesk ? .425 : .365);
    final width = compactWritingDesk ? .600 : (writingDesk ? .356 : .450);
    final depth = compactWritingDesk ? .450 : .400;
    _object(
      CafeWorld.teaTrayId,
      '차 받침',
      CafeObjectKind.architecture,
      CafePoint(x, compactWritingDesk ? .759 : .761, side),
      () {
        if (!_model(
          CafeModel.teaTray,
          CafePoint(x, compactWritingDesk ? .752 : .749, side),
          CafePoint(width, .028, depth),
          heightAt: compactWritingDesk ? _trayHeight : null,
          tint: const Color(0xffbba88f),
        )) {
          final start = faces.length;
          _roundedSlab(
            x,
            side,
            width,
            depth,
            top: compactWritingDesk ? .759 : .761,
            thickness: .012,
            radius: .048,
            color: const Color(0xff5c4131),
            surface: CafeSurface.walnut,
          );
          if (writingDesk) {
            for (final edge in [-1, 1]) {
              box(
                x,
                .769,
                side + edge * (depth / 2 - .005),
                width - .034,
                .016,
                .008,
                const Color(0xff70513c),
                surface: CafeSurface.walnut,
              );
              box(
                x + edge * (width / 2 - .005),
                .769,
                side,
                .008,
                .016,
                depth - .028,
                const Color(0xff70513c),
                surface: CafeSurface.walnut,
              );
            }
          }
          for (final face in faces.skip(start)) {
            face.materialTint = const Color(0xff89705a);
          }
        }
        if (compactWritingDesk) {
          for (final id in [
            CafeDeskTea.kettleId,
            CafeDeskTea.potId,
            CafeDeskTea.wasteId,
            CafeDeskTea.leafDishId,
          ]) {
            final prop = objects[id];
            if (prop == null ||
                reducedDetail &&
                    (id == CafeDeskTea.wasteId ||
                        id == CafeDeskTea.leafDishId)) {
              continue;
            }
            final radius = id == CafeDeskTea.leafDishId ? .043 : .062;
            shadow(
              prop.pivot.x,
              prop.pivot.z,
              radius,
              radius,
              y: .7593,
              strength: .12,
              layer: 2,
            );
          }
        }
      },
    );
  }

  void _windowTeaService(double z, Rect support) {
    final y = _teaTrayFloor;
    final oldTarget = _target;
    _target = null;
    _teaVessel(
      CafeDeskTea.potId,
      '다관',
      CafePoint(-4.200, y, z + .360),
      support,
      kettle: false,
    );
    _teaVessel(
      CafeDeskTea.kettleId,
      '물주전자',
      CafePoint(-4.355, y, z + .310),
      support,
      kettle: true,
    );
    final leafDish = CafePoint(
      compactWritingDesk ? -4.090 : -4.347,
      y,
      z + (compactWritingDesk ? .282 : .484),
    );
    _object(
      CafeDeskTea.leafDishId,
      '찻잎 접시',
      CafeObjectKind.prop,
      leafDish,
      () {
        if (!_model(
          _teaSetModel(CafeModel.leafDish),
          leafDish,
          const CafePoint(.083, .013, .091),
          turn: math.pi / 2,
        )) {
          _turned(
            leafDish.x,
            leafDish.z,
            [
              (y, 0),
              (y, .036),
              (y + .006, .043),
              (y + .012, .041),
              (y + .008, .035),
              (y + .005, 0),
            ],
            CafeWorld.cream,
            sides: reducedDetail ? 12 : 22,
          );
        }
        for (
          var i = 0;
          i < (space.deskTea.leaves == null ? _teaLeafCount : 0);
          i++
        ) {
          final angle = i * 2.4;
          final radius = .007 + (i % 4) * .006;
          faces.addAll(
            _teaLeaf(
              leafDish +
                  CafePoint(
                    radius * math.cos(angle),
                    .014 + (i % 3) * .001,
                    radius * math.sin(angle),
                  ),
              angle,
              CafeDeskTea.leafDishId,
              CafeTea.saejak,
              i,
              size: 1.1,
              part: 'tea-dry-leaf',
            ),
          );
        }
      },
      support: compactWritingDesk ? support : null,
      footprint: compactWritingDesk
          ? Rect.fromCenter(
              center: Offset(leafDish.x, leafDish.z),
              width: .091,
              height: .083,
            )
          : null,
      type: CafeItemType.fixture,
    );
    if (writingDesk) _wasteBowl(z, support);
    _target = oldTarget;
  }

  void _wasteBowl(double deskZ, Rect support) {
    final x = compactWritingDesk ? -3.720 : -4.199;
    final y = compactWritingDesk ? _teaTrayFloor : .767;
    const radius = .066;
    final z = deskZ + (compactWritingDesk ? .535 : .233);
    _object(
      CafeDeskTea.wasteId,
      '차 비우기',
      CafeObjectKind.prop,
      CafePoint(x, y, z),
      () {
        const glaze = Color(0xff6d6b62);
        if (!_model(
          _teaSetModel(CafeModel.wasteBowl),
          CafePoint(x, y, z),
          const CafePoint(.132, .056, .132),
          component: 'tea-waste.glaze',
          tintAt: (point, normal) =>
              _teaWellTint(point, normal, radius: .060, height: .056),
        )) {
          _turned(
            x,
            z,
            [
              (y, 0),
              (y + .003, .040),
              (y + .011, .050),
              (y + .029, .061),
              (y + .053, radius),
              (y + .056, radius - .003),
              (y + .055, radius - .007),
              (y + .030, .053),
              (y + .013, .040),
              (y + .013, 0),
            ],
            glaze,
            sides: reducedDetail ? 12 : 22,
            part: 'tea-waste.glaze',
          );
        }
        final amount = space.amount(CafeDeskTea.wasteId, fallback: 0);
        if (amount > 0) {
          final start = faces.length;
          cylinder(
            x,
            y + _wasteLevel(amount.toDouble()),
            z,
            .045 + amount * .003,
            .0015,
            const Color(0xff7f6247),
            sides: reducedDetail ? 12 : 20,
          );
          for (final face in faces.skip(start)) {
            face.part = 'tea-waste.liquid';
          }
        }
      },
      footprint: Rect.fromCenter(
        center: Offset(x, z),
        width: radius * 2,
        height: radius * 2,
      ),
      support: support,
      type: CafeItemType.fixture,
    );
  }

  static double _wasteLevel(double amount) => .017 + amount * .008;

  void _teaVessel(
    String id,
    String label,
    CafePoint pivot,
    Rect support, {
    required bool kettle,
  }) {
    const angle = -math.pi / 2;
    _object(
      id,
      label,
      CafeObjectKind.prop,
      pivot,
      () {
        if (kettle &&
            _model(
              _teaSetModel(CafeModel.kettle),
              pivot + const CafePoint(0, 0, -.010),
              const CafePoint(.198, .267, .132),
              turn: angle,
            )) {
          return;
        }
        final start = faces.length;
        final modeledPot =
            !kettle &&
            _model(
              _teaSetModel(CafeModel.infusionPot),
              const CafePoint(0, 0, 0),
              const CafePoint(.216, .113, .127),
              tintAt: (point, normal) =>
                  _teaWellTint(point, normal, radius: .052, height: .113),
            );
        final glaze = kettle
            ? const Color(0xff657b75)
            : const Color(0xffcbb19a);
        final rim = kettle ? const Color(0xffb38b57) : const Color(0xff745744);
        final h = kettle ? .134 : .091;
        if (!modeledPot) {
          _turned(0, 0, [
            (0, .034),
            (.007, .047),
            (h * .40, .062),
            (h * .72, .063),
            (h - .005, .050),
            (h, .049),
          ], glaze);
          cylinder(0, h + .001, 0, .049, .009, rim, sides: 16, topFace: kettle);
        }
        if (kettle) {
          _turned(0, 0, [
            (h + .003, .048),
            (h + .013, .034),
            (h + .019, .010),
          ], glaze);
          cylinder(0, h + .023, 0, .012, .009, rim, sides: 10);
        } else {
          if (!modeledPot) {
            _turned(0, 0, [(h + .005, .044), (.039, .041), (.023, .030)], rim);
          }
          final tea = space.deskTea;
          if (writingDesk) {
            final closed = tea.leaves == null || tea.remaining > 0;
            final lid =
                const CafePoint(0, .092, 0) +
                (closed ? const CafePoint(0, 0, 0) : _teaLidRest);
            final part = closed ? 'tea-lid.closed' : 'tea-lid.rest';
            if (!_model(
              _teaSetModel(CafeModel.teapotLid),
              lid,
              const CafePoint(.096, .028, .096),
              component: part,
            )) {
              _turned(
                lid.x,
                lid.z,
                [
                  (lid.y, .037),
                  (lid.y + .004, .047),
                  (lid.y + .010, .044),
                  (lid.y + .017, .026),
                  (lid.y + .020, .010),
                ],
                rim,
                part: part,
              );
              final knob = faces.length;
              _oval(
                lid + const CafePoint(0, .024, 0),
                const CafePoint(.012, .007, .012),
                rim,
                segments: 10,
                rings: 3,
              );
              for (final face in faces.skip(knob)) {
                face.part = part;
              }
            }
          }
          if (tea.remaining > 0) {
            final levelStart = faces.length;
            cylinder(
              0,
              .025 + tea.remaining * .005,
              0,
              .041,
              .003,
              tea.leaves!.color,
              sides: 16,
            );
            for (final face in faces.skip(levelStart)) {
              face.part = 'infusion';
            }
          } else {
            // The real hollow pot already includes its ceramic bottom.
            if (!modeledPot) {
              cylinder(
                0,
                .024,
                0,
                .034,
                .003,
                const Color(0xff9b7e65),
                sides: 14,
              );
            }
            if (tea.leaves != null) {
              for (var i = 0; i < _teaLeafCount; i++) {
                faces.addAll(
                  _teaLeaf(
                    _teaLeafInPot(i),
                    i * 2.4 + 3,
                    id,
                    tea.leaves!,
                    i,
                    size: 1.1,
                    wet: tea.readyAt != null,
                    part: 'tea-pot-leaf',
                  ),
                );
              }
            }
          }
        }
        if (!modeledPot) {
          final tip = kettle ? _kettleTip : _potTip;
          final elbow = CafePoint(tip.x - .031, tip.y - .021, 0);
          _rod(CafePoint(.046, h * .53, 0), elbow, .013, glaze, sides: 8);
          _rod(elbow, tip, .008, glaze, sides: 8);
          final mouth = tip + const CafePoint(.0013, .0010, 0);
          final normal = (tip - elbow).normalized;
          final across = const CafePoint(0, 0, 1);
          final upright = across.cross(normal);
          for (var i = 0; i < 10; i++) {
            CafePoint lip(int step, double radius) {
              final a = step * math.pi / 5;
              return mouth +
                  (across * math.cos(a) + upright * math.sin(a)) * radius;
            }

            quad(
              lip(i, .0048),
              lip(i + 1, .0048),
              lip(i + 1, .008),
              lip(i, .008),
              glaze,
              doubleSided: true,
            );
            faces.add(
              CafeFace(
                [mouth - normal * .001, lip(i, .0048), lip(i + 1, .0048)],
                const Color(0xff594d40),
                doubleSided: true,
                part: 'tea-spout.mouth',
              ),
            );
          }
          CafePoint handle(double t) => CafePoint(
            -.049 - math.sin(t * math.pi) * .033,
            h * .58 + math.cos(t * math.pi) * h * .34,
            0,
          );
          for (var i = 0; i < 7; i++) {
            _rod(handle(i / 7), handle((i + 1) / 7), .007, rim, sides: 6);
          }
        }
        _rotateItemFaces(start, const CafePoint(0, 0, 0), angle);
        for (final f in faces.skip(start)) {
          for (var i = 0; i < f.points.length; i++) {
            f.points[i] += pivot;
          }
        }
      },
      type: CafeItemType.fixture,
      support: support,
      footprint: Rect.fromCenter(
        center: Offset(pivot.x, pivot.z),
        width: .132,
        height: .206,
      ),
      yaw: angle,
    );
  }

  ({
    double lidClose,
    double yaw,
    CafePoint base,
    CafePoint tip,
    CafePoint Function(CafePoint) rotate,
    CafePoint Function(CafePoint) at,
  })
  _teaPourMovement(
    CafeCamera camera,
    CafeUseFrame use,
    CafeObject source,
    CafeObject destination,
  ) {
    final water = use.kind == CafeUseKind.fillTeapot;
    final emptyCup = use.kind == CafeUseKind.emptyDeskCup;
    final discard = emptyCup || use.kind == CafeUseKind.emptyTeapot;
    final p = use.progress.clamp(0.0, 1.0);
    final lidded = !water && !emptyCup;
    final stagedPour = compactWritingDesk && !discard;
    final approach = stagedPour
        ? CafeBody.ease((p - .24) / .12) * (1 - CafeBody.ease((p - .78) / .10))
        : CafeBody.ease(lidded ? (p - .22) / .12 : (p - .18) / .16) *
              (1 - CafeBody.ease((p - .78) / .12));
    final lidClose = lidded
        ? CafeBody.ease((p - .12) / .10) * (1 - CafeBody.ease((p - .90) / .06))
        : 0.0;
    final tilt =
        (discard ? -1.04 : -.76) *
        CafeBody.ease(stagedPour ? (p - .32) / .11 : (p - .30) / .13) *
        (1 - CafeBody.ease((p - .72) / .10));
    // Approach from the pot's side of the tray with enough lateral angle
    // to see the spout, rather than carrying the pot above the notebook.
    final bearing =
        destination.pivot -
        source.pivot +
        (water || discard ? const CafePoint(0, 0, 0) : camera.right * .10);
    final angle = math.atan2(bearing.z, bearing.x);
    final difference = (angle - source.yaw + math.pi) % (2 * math.pi) - math.pi;
    final yaw = source.yaw + difference * approach;
    final tip = emptyCup
        ? const CafePoint(.049, .102, 0)
        : water
        ? _kettleTip
        : _potTip;
    CafePoint rotate(CafePoint q) => _useRotate(q, yaw, 0, tilt);
    final high =
        destination.pivot +
        CafePoint(
          0,
          discard
              ? .135
              : water
              ? .146
              : .159,
          0,
        ) +
        (water || discard ? const CafePoint(0, 0, 0) : camera.right * .012);
    final target = high - rotate(tip);
    // Lift clear of the other ceramic rims before moving sideways. Keep the
    // source above that clearance until its spout is tilted into position.
    final lift =
        CafeBody.ease((p - .12) / .12) * (1 - CafeBody.ease((p - .88) / .10));
    final stage = source.pivot + CafePoint(0, .135 * lift, 0);
    final base = stagedPour
        ? CafePoint.lerp(
            stage,
            CafePoint(target.x, math.max(target.y, stage.y), target.z),
            approach,
          )
        : CafePoint.lerp(source.pivot, target, approach) +
              CafePoint(0, .046 * math.sin(math.pi * approach), 0);
    CafePoint at(CafePoint q) =>
        base + rotate(_useRotate(q - source.pivot, -source.yaw, 0));

    return (
      lidClose: lidClose,
      yaw: yaw,
      base: base,
      tip: tip,
      rotate: rotate,
      at: at,
    );
  }

  /// The camera follows both ends of the real operation, instead of pointing
  /// only at the stationary cup while the pot moves out to the side.
  CafePoint? teaActionFocus(CafeUseFrame use, CafeCamera actor) {
    final destinationId = switch (use.kind) {
      CafeUseKind.addTeaLeaves || CafeUseKind.fillTeapot => CafeDeskTea.potId,
      CafeUseKind.pourDeskTea => CafeDeskTea.cupId,
      CafeUseKind.emptyDeskCup ||
      CafeUseKind.emptyTeapot => CafeDeskTea.wasteId,
      _ => null,
    };
    if (destinationId == null) return null;
    final destination = objects[destinationId]!;
    if (use.kind == CafeUseKind.addTeaLeaves) {
      final dish = objects[CafeDeskTea.leafDishId]!;
      final movement = _teaLeavesMovement(use, destination.pivot, dish);
      return CafePoint.lerp(
        destination.pivot + const CafePoint(0, .080, 0),
        movement.pivot + const CafePoint(0, .032, 0),
        .38,
      );
    }
    final source = objects[use.id]!;
    final movement = _teaPourMovement(actor, use, source, destination);
    final upper = use.kind == CafeUseKind.fillTeapot ? .145 : .092;
    return CafePoint.lerp(
      destination.pivot + const CafePoint(0, .065, 0),
      movement.base + CafePoint(0, upper, 0),
      .52,
    );
  }

  Iterable<CafeFace> _presentTeaPour(
    CafeCamera camera,
    CafeUseFrame use,
    CafeObject source,
  ) sync* {
    final water = use.kind == CafeUseKind.fillTeapot;
    final emptyCup = use.kind == CafeUseKind.emptyDeskCup;
    final discard = emptyCup || use.kind == CafeUseKind.emptyTeapot;
    final destination =
        objects[discard
            ? CafeDeskTea.wasteId
            : water
            ? CafeDeskTea.potId
            : CafeDeskTea.cupId];
    final tea = space.deskTea;
    final color =
        (emptyCup ? tea.cupTea : tea.leaves)?.color ?? const Color(0xffa17c56);
    if (destination == null) {
      yield* facesForObject(source.id);
      return;
    }
    final p = use.progress.clamp(0.0, 1.0);
    final (:lidClose, :yaw, :base, :tip, :rotate, :at) = _teaPourMovement(
      camera,
      use,
      source,
      destination,
    );

    final fill = CafeBody.ease(
      (p - _teaStreamStart) / (_teaStreamStop - _teaStreamStart),
    );
    final cupAmount = space.amount(CafeDeskTea.cupId, fallback: 0);
    final opensAfter =
        !water &&
        !emptyCup &&
        (discard || tea.remaining <= CafeDeskTea.cupCapacity - cupAmount);
    for (final face in facesForObject(use.id)) {
      if (emptyCup && (face.part == null || face.part == 'vessel.saucer')) {
        // The saucer stays on the tray.
        yield face;
        continue;
      }
      if (face.part == 'tea-lid.closed' && opensAfter) {
        final lift = CafeBody.ease((p - .90) / .10);
        final rest = _useRotate(_teaLidRest, source.yaw, 0);
        final movement =
            rest * lift + CafePoint(0, .052 * math.sin(math.pi * lift), 0);
        yield _useFace(
          face,
          (point) => at(point + movement),
          (n) => rotate(_useRotate(n, -source.yaw, 0)),
        );
        continue;
      }
      if (face.part == 'tea-lid.rest') {
        // Close the actual lid before lifting, then set it beside the pot.
        final rest = _useRotate(_teaLidRest, source.yaw, 0);
        final movement =
            rest * -lidClose +
            CafePoint(0, .05 * math.sin(math.pi * lidClose), 0);
        yield _useFace(
          face,
          (point) => at(point + movement),
          (n) => rotate(_useRotate(n, -source.yaw, 0)),
        );
        continue;
      }
      final drains =
          (emptyCup && face.part == 'drink') ||
          (!water && !emptyCup && face.part == 'infusion');
      final drop = drains
          ? fill *
                (emptyCup
                    ? .004 + cupAmount * .061 / 3
                    : (discard
                              ? tea.remaining
                              : math.min(tea.remaining, 3 - cupAmount)) *
                          .005)
          : 0.0;
      yield _useFace(
        face,
        (point) => at(point - CafePoint(0, drop, 0)),
        (n) => rotate(_useRotate(n, -source.yaw, 0)),
        color: drains && discard
            ? Color.lerp(face.color, const Color(0xffc6bba6), fill)
            : null,
      );
    }
    for (final face in facesForObject(destination.id)) {
      if (water && face.part == 'tea-lid.rest') {
        final closing = CafeBody.ease((p - .83) / .17);
        final offset = _useRotate(_teaLidRest, destination.yaw, 0);
        final motion =
            offset * -closing +
            CafePoint(0, .054 * math.sin(closing * math.pi), 0);
        yield _useFace(face, (point) => point + motion, (normal) => normal);
      } else if (fill > 0 &&
          (water && (face.part == 'tea-pot-leaf' || face.part == 'infusion') ||
              !water && !discard && face.part == 'drink' ||
              discard && face.part == 'tea-waste.liquid')) {
        continue;
      } else {
        yield face;
      }
    }
    final current = cupAmount;
    final add = math.min(
      CafeDeskTea.cupCapacity - current,
      space.deskTea.remaining,
    );
    final before = discard
        ? _wasteLevel(space.amount(CafeDeskTea.wasteId, fallback: 0).toDouble())
        : water
        ? (writingDesk &&
                  models.meshes.containsKey(_teaSetModel(CafeModel.infusionPot))
              ? .014
              : .027)
        : current == 0
        ? (writingDesk && models.meshes.containsKey(CafeModel.teaCup)
              ? .024
              : .034)
        : .038 + current * .061 / 3;
    final after = discard
        ? _wasteLevel(CafeDeskTea.cupCapacity.toDouble())
        : water
        ? .055
        : .038 + (current + add) * .061 / 3;
    final level = before + (after - before) * fill;
    final landing = destination.pivot + CafePoint(0, level + .002, 0);
    final shade = water
        ? Color.lerp(const Color(0xffd6d6bc), _infusionColor(color, 0), fill)!
        : discard
        ? const Color(0xff7f6247)
        : color;
    if (fill > 0) {
      // The surface reaches the same height as the stored tea. These faces
      // never touch the static mesh, whose indices outlive the animation.
      final radius = discard
          ? .045 + .009 * fill
          : water
          ? .041
          : .049 * .87;
      CafePoint edge(int side) {
        final angle = 2 * math.pi * side / 20;
        return landing +
            CafePoint(radius * math.cos(angle), 0, radius * math.sin(angle));
      }

      Color edgeShade(int i) => Color.lerp(
        shade,
        const Color(0xff5f4d32),
        .09 + .055 * math.cos(2 * math.pi * i / 20),
      )!;
      for (var i = 0; i < 20; i++) {
        yield CafeFace(
          [landing, edge(i + 1), edge(i)],
          shade,
          vertexColors: [
            Color.lerp(shade, CafeWorld.cream, .09)!,
            edgeShade(i + 1),
            edgeShade(i),
          ],
          litVertexColors: true,
          objectId: use.id,
          part: 'tea-liquid',
        );
      }
    }
    if (water && fill > 0 && tea.leaves != null && p < .96) {
      for (var i = 0; i < 9; i++) {
        final angle = i * 2.4 + fill * .8;
        final radius = .009 + fill * .016 * ((i % 3 + 2) / 4);
        yield* _teaLeaf(
          landing +
              CafePoint(
                radius * math.cos(angle),
                .0007,
                radius * math.sin(angle),
              ),
          angle,
          destination.id,
          tea.leaves!,
          i,
          wet: true,
          size: .40 + .60 * fill,
        );
      }
    }
    if (p > _teaStreamStart + .045 && p < _teaStreamStop + .09) {
      // The remaining tea ripples only while the stream touches it.
      final center = landing + const CafePoint(0, .0004, 0);
      final ripple = ((p - _teaStreamStart) * 9) % 1;
      final radius = .006 + .019 * ripple;
      final decay = 1 - CafeBody.ease((p - _teaStreamStop) / .09);
      final color = Color.lerp(
        shade,
        CafeWorld.cream,
        .46 * (1 - ripple) * decay,
      )!;
      CafePoint wave(int i, double r) {
        final a = 2 * math.pi * i / 12;
        return center + CafePoint(math.cos(a) * r, 0, math.sin(a) * r);
      }

      for (var i = 0; i < 12; i++) {
        yield CafeFace(
          [
            wave(i, radius - .0008),
            wave(i + 1, radius - .0008),
            wave(i + 1, radius),
            wave(i, radius),
          ],
          color,
          objectId: use.id,
          part: 'tea-ripple',
        );
      }
    }
    if (p <= _teaStreamStart || p >= _teaStreamStop + .028) return;
    final flow =
        CafeBody.ease((p - _teaStreamStart) / .045) *
        (1 - CafeBody.ease((p - _teaStreamStop + .025) / .053));
    final lip = base + rotate(tip);
    final direction = CafePoint(math.cos(yaw), 0, math.sin(yaw));
    final reach = ((p - _teaStreamStart) / .045).clamp(0.0, 1.0);
    final tail = ((p - _teaStreamStop) / .028).clamp(0.0, 1.0);
    final streamColor =
        (water
                ? const Color(0xffd4e8e0)
                : Color.lerp(color, CafeWorld.cream, .14)!)
            .withValues(alpha: .88);
    final highlight = Color.lerp(
      streamColor,
      const Color(0xfffff5d8),
      .42,
    )!.withValues(alpha: .90);
    final edgeTint = streamColor.withValues(alpha: .58);
    CafePoint stream(double t) =>
        CafePoint.lerp(lip, landing, t) +
        direction * (.017 * t * (1 - t)) +
        CafePoint(0, .038 * t * (1 - t), 0);
    CafePoint rim(double t, int side) {
      final a = side * math.pi / 3;
      final radius = .0027 * flow * (1 - t * .25);
      return stream(t) +
          CafePoint(radius * math.cos(a), 0, radius * math.sin(a));
    }

    for (var i = 0; i < 8; i++) {
      final t = tail + (reach - tail) * i / 8;
      final next = tail + (reach - tail) * (i + 1) / 8;
      for (var side = 0; side < 6; side++) {
        yield CafeFace(
          [
            rim(t, side),
            rim(t, side + 1),
            rim(next, side + 1),
            rim(next, side),
          ],
          streamColor,
          doubleSided: true,
          vertexColors: [
            side.isEven ? highlight : edgeTint,
            side.isEven ? edgeTint : highlight,
            side.isEven ? edgeTint : highlight,
            side.isEven ? highlight : edgeTint,
          ],
          objectId: use.id,
          part: 'tea-stream',
        );
      }
    }
  }
}
