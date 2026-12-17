part of 'cafe_world.dart';

extension _CafeTeaGeometry on CafeWorld {
  Iterable<CafeFace> _presentTeaLeaves(CafeUseFrame use, CafePoint pot) sync* {
    for (var i = 0; i < 7; i++) {
      final t = (use.progress - .18 - i * .048) / .34;
      if (t <= 0 || t > 1) continue;
      final angle = i * 2.4 + t * 4;
      final center =
          pot +
          CafePoint(
            .012 * math.cos(angle),
            .029 + .15 * (1 - t * t),
            .018 * math.sin(angle),
          );
      yield _teaLeaf(center, angle, use.id);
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
      yield _teaLeaf(
        leaf,
        a + p * 2,
        use.id,
        size: .65 + .7 * CafeBody.ease(p),
      );
    }
    for (var i = 0; i < 2; i++) {
      final t = (p * 2.6 + i * .42) % 1;
      final center =
          pot +
          CafePoint(
            math.sin(t * 5 + i) * .026,
            y + .028 + t * .105,
            (i - .5) * .029,
          );
      final softness = math.sin(t * math.pi) * (1 - p * .45);
      final shade = const Color(0xfff6ead1).withValues(alpha: .16 * softness);
      final base = CafePoint(.014 + .012 * t, 0, .007);
      final top = center + CafePoint(.009 * math.sin(t * 6), .036, 0);
      yield CafeFace(
        [center - base, center + base, top + base, top - base],
        shade,
        objectId: use.id,
        doubleSided: true,
        unlit: true,
        part: 'tea-steam',
      );
    }
  }

  Color _infusionColor(Color leaves, double progress) => Color.lerp(
    const Color(0xffd6d6bc),
    leaves,
    .12 + .88 * CafeBody.ease(progress),
  )!;

  CafeFace _teaLeaf(
    CafePoint center,
    double angle,
    String? id, {
    double size = 1,
  }) {
    final length =
        CafePoint(math.cos(angle), .13, math.sin(angle)) * (.007 * size);
    final width =
        CafePoint(-math.sin(angle), .23, math.cos(angle)) * (.003 * size);
    return CafeFace(
      [center - length, center + width, center + length, center - width],
      const Color(0xff56553e),
      objectId: id,
      doubleSided: true,
    );
  }

  static const _potTip = CafePoint(.118, .113, 0);
  static const _kettleTip = CafePoint(.106, .142, 0);
  static const _teaStreamStart = .31;
  static const _teaStreamStop = .74;

  void _windowTeaTray(double z) {
    final customized = [
      CafeDeskTea.cupId,
      CafeDeskTea.kettleId,
      CafeDeskTea.potId,
    ].any(space.poses.containsKey);
    if (customized) return;
    const x = -4.162;
    final side = z + .365;
    _object(
      CafeWorld.teaTrayId,
      '차 받침',
      CafeObjectKind.architecture,
      CafePoint(x, .761, side),
      () {
        final start = faces.length;
        _roundedSlab(
          x,
          side,
          .450,
          .398,
          top: .761,
          thickness: .012,
          radius: .048,
          color: const Color(0xff5c4131),
          surface: CafeSurface.walnut,
        );
        for (final face in faces.skip(start)) {
          face.materialTint = const Color(0xff89705a);
        }
      },
    );
  }

  void _windowTeaService(double z, Rect support) {
    const y = .768;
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
    _target = oldTarget;
  }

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
        final start = faces.length;
        final glaze = kettle
            ? const Color(0xff657b75)
            : const Color(0xffcbb19a);
        final rim = kettle ? const Color(0xffb38b57) : const Color(0xff745744);
        final h = kettle ? .134 : .091;
        _turned(0, 0, [
          (0, .034),
          (.007, .047),
          (h * .40, .062),
          (h * .72, .063),
          (h - .005, .050),
          (h, .049),
        ], glaze);
        cylinder(0, h + .001, 0, .049, .009, rim, sides: 16, topFace: kettle);
        if (kettle) {
          _turned(0, 0, [
            (h + .003, .048),
            (h + .013, .034),
            (h + .019, .010),
          ], glaze);
          cylinder(0, h + .023, 0, .012, .009, rim, sides: 10);
        } else {
          _turned(0, 0, [(h + .005, .044), (.039, .041), (.023, .030)], rim);
          final tea = space.deskTea;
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
            cylinder(
              0,
              .024,
              0,
              .034,
              .003,
              const Color(0xff9b7e65),
              sides: 14,
            );
            if (tea.leaves != null) {
              for (var i = 0; i < 7; i++) {
                final angle = i * 2.4;
                final dx = .021 * math.cos(angle), dz = .021 * math.sin(angle);
                faces.add(_teaLeaf(CafePoint(dx, .028, dz), angle, id));
              }
            }
          }
        }
        final tip = kettle ? _kettleTip : _potTip;
        final elbow = CafePoint(tip.x - .031, tip.y - .021, 0);
        _rod(CafePoint(.046, h * .53, 0), elbow, .013, glaze, sides: 8);
        _rod(elbow, tip, .008, glaze, sides: 8);
        CafePoint handle(double t) => CafePoint(
          -.049 - math.sin(t * math.pi) * .033,
          h * .58 + math.cos(t * math.pi) * h * .34,
          0,
        );
        for (var i = 0; i < 7; i++) {
          _rod(handle(i / 7), handle((i + 1) / 7), .007, rim, sides: 6);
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

  Iterable<CafeFace> _presentTeaPour(
    CafeCamera camera,
    CafeUseFrame use,
    CafeObject source,
  ) sync* {
    final water = use.kind == CafeUseKind.fillTeapot;
    final destination = objects[water ? CafeDeskTea.potId : CafeDeskTea.cupId];
    final tea = space.deskTea.leaves;
    if (destination == null || tea == null) {
      yield* facesForObject(source.id);
      return;
    }
    final p = use.progress.clamp(0.0, 1.0);
    final approach =
        CafeBody.ease(p / .27) * (1 - CafeBody.ease((p - .78) / .20));
    final tilt =
        -.76 *
        CafeBody.ease((p - .20) / .13) *
        (1 - CafeBody.ease((p - .72) / .16));
    // Bring the teapot in from the open side of the saucer, where the
    // person sitting at the desk can see both the vessel and its spout.
    final bearing = water
        ? destination.pivot - source.pivot
        : camera.right * -1;
    final angle = math.atan2(bearing.z, bearing.x);
    final difference = (angle - source.yaw + math.pi) % (2 * math.pi) - math.pi;
    final yaw = source.yaw + difference * approach;
    final tip = water ? _kettleTip : _potTip;
    CafePoint rotate(CafePoint q) => _useRotate(q, yaw, 0, tilt);
    final high =
        destination.pivot +
        CafePoint(0, water ? .220 : .225, 0) +
        (water ? const CafePoint(0, 0, 0) : camera.right * .050);
    final base =
        CafePoint.lerp(source.pivot, high - rotate(tip), approach) +
        CafePoint(0, .046 * math.sin(math.pi * approach), 0);
    CafePoint at(CafePoint q) =>
        base + rotate(_useRotate(q - source.pivot, -source.yaw, 0));

    for (final face in facesForObject(use.id)) {
      yield _useFace(face, at, (n) => rotate(_useRotate(n, -source.yaw, 0)));
    }

    final fill = CafeBody.ease(
      (p - _teaStreamStart) / (_teaStreamStop - _teaStreamStart),
    );
    final current = space.amount(CafeDeskTea.cupId, fallback: 0);
    final add = math.min(
      CafeDeskTea.cupCapacity - current,
      space.deskTea.remaining,
    );
    final before = water
        ? .027
        : current == 0
        ? .034
        : .038 + current * .061 / 3;
    final after = water ? .055 : .038 + (current + add) * .061 / 3;
    final level = before + (after - before) * fill;
    final landing = destination.pivot + CafePoint(0, level + .002, 0);
    final shade = water
        ? Color.lerp(
            const Color(0xffd6d6bc),
            _infusionColor(tea.color, 0),
            fill,
          )!
        : tea.color;
    if (fill > 0) {
      // The surface reaches the same height as the stored tea. These faces
      // never touch the static mesh, whose indices outlive the animation.
      final radius = water ? .041 : .049 * .87;
      CafePoint edge(int side) {
        final angle = 2 * math.pi * side / 20;
        return landing +
            CafePoint(radius * math.cos(angle), 0, radius * math.sin(angle));
      }

      for (var i = 0; i < 20; i++) {
        yield CafeFace(
          [landing, edge(i + 1), edge(i)],
          shade,
          objectId: use.id,
          part: 'tea-liquid',
        );
      }
    }
    if (p > _teaStreamStart + .045 && p < _teaStreamStop) {
      // The remaining tea ripples only while the stream touches it.
      final center = landing + const CafePoint(0, .0004, 0);
      final ripple = ((p - _teaStreamStart) * 9) % 1;
      final radius = .006 + .019 * ripple;
      final color = Color.lerp(shade, CafeWorld.cream, .36 * (1 - ripple))!;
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
    final streamColor = water
        ? const Color(0xffbfcfca)
        : Color.lerp(tea.color, CafeWorld.cream, .25)!;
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

    for (var i = 0; i < 4; i++) {
      final t = tail + (reach - tail) * i / 4;
      final next = tail + (reach - tail) * (i + 1) / 4;
      for (var side = 0; side < 6; side++) {
        yield CafeFace(
          [
            rim(t, side),
            rim(t, side + 1),
            rim(next, side + 1),
            rim(next, side),
          ],
          streamColor,
          objectId: use.id,
          part: 'tea-stream',
        );
      }
    }
  }
}
