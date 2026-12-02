part of 'cafe_world.dart';

/// Temporary object gestures. These never enter the saved room payload.
enum CafeUseKind {
  hold,
  pickUp,
  putDown,
  sip,
  refill,
  open,
  close,
  touch,
  stackStone,
  write,
  water,
  pull,
  push,
}

class CafeUseFrame {
  const CafeUseFrame(
    this.id,
    this.kind, {
    this.progress = 0,
    this.held = false,
    this.open = false,
  });
  final String id;
  final CafeUseKind kind;
  final double progress;
  final bool held, open;
}

// Contact precedes lift; release follows placement. Hands and props share it.
const _placementEnd = .85;
double cafePropLift(CafeUseFrame use) => switch (use.kind) {
  CafeUseKind.pickUp => CafeBody.ease((use.progress - .30) / .70),
  CafeUseKind.putDown => 1 - CafeBody.ease(use.progress / _placementEnd),
  _ => use.held ? 1.0 : 0.0,
};
double cafeContactProgress(CafeUseFrame use) =>
    CafeBody.ease((use.progress - .22) / .56);

double cafeHandReach(CafeUseFrame use) => switch (use.kind) {
  CafeUseKind.stackStone =>
    CafeBody.ease(use.progress / .24) *
        (1 - CafeBody.ease((use.progress - .76) / .24)),
  CafeUseKind.push || CafeUseKind.pull || CafeUseKind.touch =>
    CafeBody.ease(use.progress / .22) *
        (1 - CafeBody.ease((use.progress - .78) / .22)),
  CafeUseKind.pickUp => CafeBody.ease(use.progress / .30),
  CafeUseKind.putDown =>
    1 - CafeBody.ease((use.progress - _placementEnd) / (1 - _placementEnd)),
  _ => use.held ? 1.0 : math.sin(use.progress.clamp(0.0, 1.0) * math.pi),
};
double cafeGrip(CafeUseFrame use) => switch (use.kind) {
  CafeUseKind.stackStone =>
    .72 *
        CafeBody.ease((use.progress - .17) / .07) *
        (1 - CafeBody.ease((use.progress - .76) / .08)),
  CafeUseKind.pull => cafeHandReach(use) * .65,
  CafeUseKind.pickUp => CafeBody.ease((use.progress - .14) / .16),
  CafeUseKind.putDown =>
    1 - CafeBody.ease((use.progress - _placementEnd) / .12),
  _ => use.held ? 1.0 : 0.0,
};

double _sipTilt(CafeUseFrame use) {
  if (use.kind != CafeUseKind.sip) return 0;
  return CafeBody.ease(use.progress / .34) *
      (1 - CafeBody.ease((use.progress - .66) / .34));
}

/// Shared prop/hand anchor, independent of the observer camera.
CafePoint cafeHeldPoint(
  CafeCamera camera,
  CafeItemType type,
  CafeUseFrame use, {
  bool thirdPerson = false,
}) {
  final sip = _sipTilt(use);
  final cup = type == CafeItemType.cup, pen = type == CafeItemType.pencil;
  if (thirdPerson) {
    final forward = CafePoint(math.sin(camera.yaw), 0, -math.cos(camera.yaw));
    final seated = CafeBody.seated(camera),
        meditation = CafeBody.meditation(camera);
    final height = cup
        ? .76 + seated * .02 - meditation * .20 + sip * (.17 - seated * .045)
        : type == CafeItemType.volume
        ? .81 - meditation * .20
        : .78 + seated * .01 - meditation * .20;
    return CafePoint(camera.position.x, height, camera.position.z) +
        forward * (cup ? .27 + sip * .025 : .27) +
        camera.right *
            (cup
                ? 0
                : pen
                ? .105
                : 0);
  }
  return camera.position +
      camera.forward *
          (cup
              ? .48 - sip * .17
              : pen
              ? .43
              : .64) +
      camera.right *
          (cup
              ? .13 - sip * .10
              : pen
              ? .13
              : 0) +
      camera.up *
          (cup
              ? -.05 + sip * .11
              : type == CafeItemType.volume
              ? -.30
              : -.07);
}

/// Prop-local axes shared by the visible mug and its two hand contact poses.
CafePoint cafeHeldVector(
  CafeCamera camera,
  CafeItemType type,
  CafeUseFrame use,
  CafePoint offset, {
  bool thirdPerson = false,
}) {
  final sip = _sipTilt(use);
  final volume = type == CafeItemType.volume, pen = type == CafeItemType.pencil;
  final yaw = camera.yaw - (volume ? math.pi / 2 : 0);
  final pitch = volume
      ? 0.0
      : (thirdPerson ? 0.0 : camera.pitch) + (pen ? .9 : .32 + sip * .72);
  return _useRotate(offset, yaw, pitch, pen ? 1.9 : 0);
}

CafePoint cafePourPoint(CafeCamera camera, CafePoint target, double progress) =>
    target +
    camera.right * (-.16) +
    const CafePoint(0, .23, 0) +
    camera.up * ((1 - math.sin(progress * math.pi)) * .28);

CafePoint _useRotate(CafePoint p, double yaw, double pitch, [double roll = 0]) {
  final x = p.x * math.cos(roll) - p.y * math.sin(roll);
  final y = p.x * math.sin(roll) + p.y * math.cos(roll);
  final yy = y * math.cos(pitch) - p.z * math.sin(pitch);
  final z = y * math.sin(pitch) + p.z * math.cos(pitch);
  return CafePoint(
    x * math.cos(yaw) - z * math.sin(yaw),
    yy,
    x * math.sin(yaw) + z * math.cos(yaw),
  );
}

CafeFace _useFace(
  CafeFace f,
  CafePoint Function(CafePoint) at,
  CafePoint Function(CafePoint) normal, {
  String? id,
  int? layer,
}) => CafeFace(
  f.points.map(at).toList(),
  f.color,
  wood: f.wood,
  unlit: f.unlit,
  garden: f.garden,
  sign: f.sign,
  doubleSided: f.doubleSided,
  layer: layer ?? f.layer,
  textureCoordinates:
      f.textureCoordinates ?? f.points.map(f.materialUv).toList(),
  target: f.target,
  signRow: f.signRow,
  surface: f.surface,
  grain: f.grain,
  vertexNormals: f.vertexNormals?.map(normal).toList(),
  vertexColors: f.vertexColors,
  litVertexColors: f.litVertexColors,
  materialTint: f.materialTint,
  objectId: id ?? f.objectId,
  artIndex: f.artIndex,
  part: f.part,
);

extension CafeUseGeometry on CafeWorld {
  /// Picking consumes this exact list too, including the lifted cup and handle.
  Iterable<CafeFace> presentedFaces(
    CafeCamera camera,
    CafeUseFrame? use, {
    bool thirdPerson = false,
  }) sync* {
    if (use == null || !objects.containsKey(use.id)) {
      yield* faces;
      return;
    }
    yield* faces.where((face) => face.objectId != use.id);
    yield* presentedObjectFaces(camera, use, thirdPerson: thirdPerson);
  }

  Iterable<CafeFace> presentedObjectFaces(
    CafeCamera camera,
    CafeUseFrame use, {
    bool thirdPerson = false,
  }) sync* {
    final obj = objects[use.id];
    if (obj == null) return;
    if (obj.type == CafeItemType.stoneStack) {
      yield* _presentStoneStack(use, obj);
      return;
    }
    final p = use.progress.clamp(0.0, 1.0);
    final wave = math.sin(p * math.pi);
    final lift = cafePropLift(use);
    final cup = obj.type == CafeItemType.cup;
    final volume = obj.type == CafeItemType.volume;
    final pen = obj.type == CafeItemType.pencil;
    final sip = _sipTilt(use);
    final held = cafeHeldPoint(camera, obj.type, use, thirdPerson: thirdPerson);
    final yaw = camera.yaw - (volume ? math.pi / 2 : 0);
    final pitch = volume
        ? 0.0
        : (thirdPerson ? 0.0 : camera.pitch) + (pen ? .9 : .32 + sip * .72);
    final roll = pen ? 1.9 : 0.0;
    final rotation = (yaw - obj.yaw + math.pi) % (2 * math.pi) - math.pi;
    CafePoint n(CafePoint d) =>
        _useRotate(d, rotation * lift, pitch * lift, roll * lift);
    CafePoint at(CafePoint q) {
      final d = q - obj.pivot;
      var target = CafePoint.lerp(obj.pivot, held, lift);
      if (use.kind == CafeUseKind.pull || use.kind == CafeUseKind.push) {
        target +=
            _useRotate(const CafePoint(0, 0, .06), obj.yaw, 0) *
            (cafeContactProgress(use) *
                (use.kind == CafeUseKind.push ? -1 : 1));
      }
      if (use.kind == CafeUseKind.write) {
        target += camera.right * (math.sin(p * math.pi * 10) * .012 * wave);
      }
      return target + n(d);
    }

    final foldingNote =
        obj.type == CafeItemType.notebook &&
        (use.kind == CafeUseKind.open || use.kind == CafeUseKind.close);
    final openedVolume =
        volume &&
        use.held &&
        (use.open ||
            use.kind == CafeUseKind.open ||
            use.kind == CafeUseKind.close);
    final deskPour =
        use.id == 'desk.window.cup' &&
        use.kind == CafeUseKind.refill &&
        !thirdPerson &&
        !use.held;
    final fill = deskPour
        ? ((p - _teaStreamStart) / (_teaStreamStop - _teaStreamStart)).clamp(
            0.0,
            1.0,
          )
        : 0.0;
    final amount = deskPour ? space.amount(use.id, fallback: 0) : 0;
    final rise =
        fill * (.038 + .061 - (amount == 0 ? .034 : .038 + amount * .061 / 3));
    for (final f in facesForObject(use.id)) {
      if (cup && f.part == null) {
        yield f;
        continue;
      }
      if (foldingNote && f.color.a < .99) {
        yield f;
        continue;
      }
      if (openedVolume || foldingNote) continue;
      // Contact shadows belong on their support, never in mid-air.
      if (f.color.a < .99 && lift > 0) continue;
      if (deskPour) {
        if (fill > 0 && f.part == 'drink') {
          yield CafeFace(
            f.points.map((q) => q + CafePoint(0, rise, 0)).toList(),
            amount > 0
                ? f.color
                : Color.lerp(
                    f.color,
                    _teaColor(use.id),
                    (fill * 5).clamp(0.0, 1.0),
                  )!,
            layer: f.layer,
            objectId: use.id,
            target: f.target,
            part: f.part,
          );
        } else {
          yield f;
        }
        continue;
      }
      yield _useFace(
        f,
        at,
        n,
        layer: lift > .001 ? (thirdPerson ? 2 : 5) : null,
      );
    }
    if (foldingNote) {
      final openness = use.kind == CafeUseKind.open ? p : 1 - p;
      for (final f in _foldBook(_useBook(use.id), openness)) {
        yield _useFace(
          f,
          (q) => obj.pivot + _useRotate(q, obj.yaw, 0),
          (n) => _useRotate(n, obj.yaw, 0),
          id: use.id,
        );
      }
    }
    if (openedVolume) {
      final open = use.kind == CafeUseKind.open
          ? p
          : use.kind == CafeUseKind.close
          ? 1 - p
          : 1.0;
      final book = _useBook(use.id);
      final anchor = thirdPerson
          ? held
          : camera.position + camera.forward * .66 + camera.up * -.14;
      CafePoint rotate(CafePoint q) =>
          _useRotate(q, camera.yaw, (thirdPerson ? 0 : camera.pitch) + 1.12);
      for (final f in _foldBook(book, open)) {
        yield _useFace(
          f,
          (q) => anchor + rotate(q),
          rotate,
          id: use.id,
          layer: thirdPerson ? 2 : 5,
        );
      }
    }
    if (use.kind == CafeUseKind.refill || use.kind == CafeUseKind.water) {
      final destination = use.kind == CafeUseKind.refill
          ? (use.held ? held : obj.pivot) + const CafePoint(0, .10, 0)
          : obj.wateringPoint;
      if (deskPour) {
        final volumeHeight =
            .099 - (1 - fill) * (amount == 0 ? .065 : .061 * (1 - amount / 3));
        yield* _deskPourFaces(
          camera,
          destination,
          obj.pivot + CafePoint(0, volumeHeight, 0),
          p,
          use.id,
        );
        return;
      }
      yield* _pourFaces(
        camera,
        destination,
        p,
        objectId: use.id,
        foreground: !thirdPerson && use.kind == CafeUseKind.refill && use.held,
      );
    }
  }

  List<CafeFace> _useBook(String id) {
    return _useBooks.putIfAbsent(id, () {
      final start = faces.length, oldId = _buildingObject;
      final target = _target;
      _buildingObject = id;
      _target = null;
      final windowNotebook = id == 'desk.window.book';
      _book(
        0,
        0,
        0,
        blank: windowNotebook,
        bookmark: windowNotebook && deskBookmark,
      );
      final result = faces
          .sublist(start)
          .where((f) => f.color.a >= .99)
          .toList();
      faces.removeRange(start, faces.length);
      _buildingObject = oldId;
      _target = target;
      return result;
    });
  }

  /// The left leaf rotates about the spine; cut crossing polygons at the hinge.
  static Iterable<CafeFace> _foldBook(
    List<CafeFace> source,
    double open,
  ) sync* {
    final angle = -math.pi * (1 - open);
    for (final f in source) {
      if (f.color.a < .99) {
        yield f;
        continue;
      }
      for (final left in [false, true]) {
        final points = <CafePoint>[], uv = <Offset>[];
        final originalUv =
            f.textureCoordinates ?? f.points.map(f.materialUv).toList();
        for (var i = 0; i < f.points.length; i++) {
          final a = f.points[i], b = f.points[(i + 1) % f.points.length];
          final au = originalUv[i], bu = originalUv[(i + 1) % f.points.length];
          final inside = left ? a.x < 0 : a.x >= 0;
          final next = left ? b.x < 0 : b.x >= 0;
          if (inside) {
            points.add(a);
            uv.add(au);
          }
          if (inside != next) {
            final t = -a.x / (b.x - a.x);
            points.add(CafePoint.lerp(a, b, t));
            uv.add(Offset.lerp(au, bu, t)!);
          }
        }
        for (var i = points.length - 1; i >= 0 && points.length > 1; i--) {
          if ((points[i] - points[(i + 1) % points.length]).length < 1e-10) {
            points.removeAt(i);
            uv.removeAt(i);
          }
        }
        if (points.length < 3) continue;
        if ((points[1] - points[0]).cross(points[2] - points[0]).length <
            1e-12) {
          continue;
        }
        CafePoint rotate(CafePoint q) {
          if (!left) return q;
          final y = q.y - .024;
          return CafePoint(
            q.x * math.cos(angle) - y * math.sin(angle),
            .024 + q.x * math.sin(angle) + y * math.cos(angle),
            q.z,
          );
        }

        yield CafeFace(
          points.map(rotate).toList(),
          f.color,
          surface: f.surface,
          textureCoordinates: uv,
          objectId: f.objectId,
          target: f.target,
          sign: f.sign,
          signRow: f.signRow,
          artIndex: f.artIndex,
          unlit: f.unlit,
          wood: f.wood,
          garden: f.garden,
          grain: f.grain,
          part: f.part,
          materialTint: f.materialTint,
          doubleSided: f.doubleSided,
          layer: f.layer,
        );
      }
    }
  }

  static const _deskSpoutTip = CafePoint(.153, .123, 0);

  static const _teaStreamStart = .29;
  static const _teaStreamStop = .76;

  Iterable<CafeFace> _deskPourFaces(
    CafeCamera camera,
    CafePoint target,
    CafePoint liquid,
    double progress,
    String id,
  ) {
    // Keep the pot at tabletop depth as it comes in from the side. The
    // spout turns down over the cup before the stream starts.
    final approach =
        CafeBody.ease(progress / .25) *
        (1 - CafeBody.ease((progress - .80) / .20));
    final tilt =
        -.80 *
        CafeBody.ease((progress - .19) / .14) *
        (1 - CafeBody.ease((progress - .72) / .13));
    final yaw = camera.yaw + math.pi;
    CafePoint rotate(CafePoint q) => _useRotate(q, yaw, 0, tilt);
    const up = CafePoint(0, 1, 0);
    final horizontal = CafePoint(camera.right.x, 0, camera.right.z);
    final ready = target + up * .13 - rotate(_deskSpoutTip);
    final offDesk = ready + horizontal * .58 + up * .09;
    final base = CafePoint.lerp(offDesk, ready, approach);
    CafePoint at(CafePoint q) => base + rotate(q);

    final body = _deskTeapot ??= _buildDeskTeapot();
    final start = faces.length;
    if (progress > _teaStreamStart && progress < _teaStreamStop) {
      final stream =
          .0024 *
          CafeBody.ease((progress - _teaStreamStart) / .07) *
          CafeBody.ease((_teaStreamStop - progress) / .08);
      _rod(
        at(_deskSpoutTip),
        liquid,
        stream,
        const Color(0xffac7646),
        sides: 6,
      );
    }
    final tea = faces.sublist(start);
    faces.removeRange(start, faces.length);
    return [
      ...body.map((f) => _useFace(f, at, rotate, id: id)),
      ...tea.map((f) => _useFace(f, (q) => q, (q) => q, id: id)),
    ];
  }

  List<CafeFace> _buildDeskTeapot() {
    final start = faces.length;
    const glaze = Color(0xffd8c1a5);
    const rim = Color(0xff90745b);
    _turned(0, 0, [
      (0, .038),
      (.013, .058),
      (.044, .072),
      (.086, .069),
      (.112, .052),
      (.123, .044),
    ], glaze);
    _turned(0, 0, [
      (.122, .049),
      (.130, .046),
      (.143, .021),
      (.147, .010),
    ], glaze);
    cylinder(0, .148, 0, .010, .010, rim, sides: 10);
    _rod(
      const CafePoint(.055, .057, 0),
      const CafePoint(.105, .075, 0),
      .015,
      glaze,
    );
    _rod(const CafePoint(.105, .075, 0), _deskSpoutTip, .010, glaze);
    CafePoint handle(double t) => CafePoint(
      -.058 - math.sin(t * math.pi) * .040,
      .063 + math.cos(t * math.pi) * .033,
      0,
    );
    for (var i = 0; i < 6; i++) {
      _rod(handle(i / 6), handle((i + 1) / 6), .008, glaze, sides: 6);
    }
    final body = faces.sublist(start);
    faces.removeRange(start, faces.length);
    return body;
  }

  Iterable<CafeFace> _pourFaces(
    CafeCamera camera,
    CafePoint target,
    double p, {
    required String objectId,
    bool foreground = false,
  }) {
    final start = faces.length;
    final position = cafePourPoint(camera, target, p);
    _turned(position.x, position.z, [
      (position.y, .04),
      (position.y + .03, .07),
      (position.y + .15, .05),
      (position.y + .18, .035),
    ], CafeWorld.cream);
    final spout = position + camera.right * .13 + const CafePoint(0, .08, 0);
    _rod(position + const CafePoint(0, .09, 0), spout, .016, CafeWorld.cream);
    _rod(
      position - camera.right * .05 + const CafePoint(0, .14, 0),
      position - camera.right * .09 + const CafePoint(0, .06, 0),
      .008,
      CafeWorld.brass,
    );
    if (p > .18 && p < .82) {
      _rod(spout, target, .0035, const Color(0xffb8c8c4), sides: 6);
    }
    final result = faces.sublist(start);
    faces.removeRange(start, faces.length);
    return result.map(
      (f) => _useFace(
        f,
        (q) => q,
        (n) => n,
        id: objectId,
        layer: foreground ? 5 : null,
      ),
    );
  }
}
