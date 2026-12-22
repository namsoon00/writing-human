part of 'cafe_world.dart';

/// Temporary object gestures. These never enter the saved room payload.
enum CafeUseKind {
  hold,
  pickUp,
  putDown,
  sip,
  refill,
  addTeaLeaves,
  fillTeapot,
  watchInfusion,
  pourDeskTea,
  emptyDeskCup,
  emptyTeapot,
  sipDeskTea,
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
    this.tea,
    this.steamPhase,
  });
  final String id;
  final CafeUseKind kind;
  final double progress;
  final bool held, open;
  final CafeTea? tea;
  final double? steamPhase;

  String? get secondaryObjectId => switch (kind) {
    CafeUseKind.addTeaLeaves => CafeDeskTea.leafDishId,
    CafeUseKind.fillTeapot => CafeDeskTea.potId,
    CafeUseKind.pourDeskTea => CafeDeskTea.cupId,
    CafeUseKind.emptyDeskCup || CafeUseKind.emptyTeapot => CafeDeskTea.wasteId,
    _ => null,
  };

  bool replaces(String? objectId) =>
      objectId != null && (objectId == id || objectId == secondaryObjectId);
}

// Contact precedes lift; release follows placement. Hands and props share it.
const _placementEnd = .85;
double cafePropLift(CafeUseFrame use) => switch (use.kind) {
  CafeUseKind.pickUp => CafeBody.ease((use.progress - .30) / .70),
  CafeUseKind.putDown => 1 - CafeBody.ease(use.progress / _placementEnd),
  CafeUseKind.sipDeskTea =>
    CafeBody.ease((use.progress - .18) / .18) *
        (1 - CafeBody.ease((use.progress - .62) / .27)),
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
  if (use.kind == CafeUseKind.sipDeskTea) {
    return CafeBody.ease((use.progress - .25) / .12) *
        (1 - CafeBody.ease((use.progress - .54) / .12));
  }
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
  final pitch = _propPitch(camera, use, volume, pen, sip, thirdPerson);
  return _useRotate(offset, yaw, pitch, pen ? 1.9 : 0);
}

double _propPitch(
  CafeCamera camera,
  CafeUseFrame use,
  bool volume,
  bool pen,
  double sip,
  bool thirdPerson,
) {
  if (volume) return 0;
  // Desk tea stays level through the lift and contacts the saucer level.
  if (use.kind == CafeUseKind.sipDeskTea) return sip * .65;
  return (thirdPerson ? 0.0 : camera.pitch) + (pen ? .9 : .32 + sip * .72);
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
  Color? color,
}) => CafeFace(
  f.points.map(at).toList(),
  color ?? f.color,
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
  modelMaterial: f.modelMaterial,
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
    yield* faces.where((face) => !use.replaces(face.objectId));
    yield* presentedObjectFaces(camera, use, thirdPerson: thirdPerson);
  }

  CafePoint _deskSipPoint(
    CafeCamera camera,
    CafeUseFrame use, {
    required bool thirdPerson,
  }) {
    final held = cafeHeldPoint(
      camera,
      CafeItemType.cup,
      use,
      thirdPerson: thirdPerson,
    );
    if (!thirdPerson || !writingDesk) return held;
    final sip = _sipTilt(use);
    final forward = CafePoint(math.sin(camera.yaw), 0, -math.cos(camera.yaw));
    // Bring the rim toward the seated eye when taking a sip.
    return held + CafePoint(0, .145 * sip, 0) - forward * (.045 * sip);
  }

  ({CafePoint position, double raised, double travel, double tilt})
  _deskSipPose(CafeCamera camera, CafeUseFrame use, CafeObject cup) {
    final p = use.progress;
    final raised =
        CafeBody.ease((p - .12) / .14) * (1 - CafeBody.ease((p - .82) / .14));
    final travel =
        CafeBody.ease((p - .26) / .15) * (1 - CafeBody.ease((p - .66) / .16));
    final tilt =
        CafeBody.ease((p - .39) / .10) * (1 - CafeBody.ease((p - .58) / .10));
    final forward = CafePoint(math.sin(camera.yaw), 0, -math.cos(camera.yaw));
    final eye =
        CafePoint(camera.position.x, 1.32, camera.position.z) + forward * .06;
    final stage = cup.pivot + CafePoint(0, .14 * raised, 0);
    final nearMouth =
        eye +
        forward * (.34 - .11 * tilt) +
        camera.right * .035 +
        CafePoint(0, -.23 + .06 * tilt, 0);
    return (
      position: CafePoint.lerp(stage, nearMouth, travel),
      raised: raised,
      travel: travel,
      tilt: tilt,
    );
  }

  CafePoint teaSipDisplayPoint(CafeCamera camera, CafeUseFrame use) {
    final cup = objects[use.id];
    if (compactWritingDesk && cup != null) {
      return _deskSipPose(camera, use, cup).position;
    }
    return _deskSipPoint(camera, use, thirdPerson: true);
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
    if (obj.parent == CafeWorld.penTrayId &&
        obj.type == CafeItemType.pencil &&
        (use.kind == CafeUseKind.pickUp ||
            use.kind == CafeUseKind.putDown ||
            use.kind == CafeUseKind.hold)) {
      yield* _presentDeskPen(camera, use, obj, thirdPerson: thirdPerson);
      return;
    }
    if (use.kind == CafeUseKind.watchInfusion) {
      if (obj.id == CafeDeskTea.cupId) {
        yield* facesForObject(use.id);
        yield* _teaSteam(
          use.id,
          obj.pivot +
              CafePoint(
                0,
                .044 + space.amount(obj.id, fallback: 0) * .061 / 3,
                0,
              ),
          use.steamPhase ?? use.progress,
        );
      } else {
        yield* _presentInfusion(use, obj.pivot);
      }
      return;
    }
    if (use.kind == CafeUseKind.addTeaLeaves) {
      yield* _presentTeaLid(use, obj);
      yield* _presentTeaLeaves(use, obj.pivot);
      return;
    }
    if (use.kind == CafeUseKind.fillTeapot ||
        use.kind == CafeUseKind.pourDeskTea ||
        use.kind == CafeUseKind.emptyDeskCup ||
        use.kind == CafeUseKind.emptyTeapot) {
      yield* _presentTeaPour(camera, use, obj);
      return;
    }
    final p = use.progress.clamp(0.0, 1.0);
    final wave = math.sin(p * math.pi);
    final deskSip =
        use.kind == CafeUseKind.sipDeskTea && compactWritingDesk && thirdPerson
        ? _deskSipPose(camera, use, obj)
        : null;
    final lift = deskSip?.raised ?? cafePropLift(use);
    final cup = obj.type == CafeItemType.cup;
    final volume = obj.type == CafeItemType.volume;
    final pen = obj.type == CafeItemType.pencil;
    final sip = deskSip?.tilt ?? _sipTilt(use);
    final held = use.kind == CafeUseKind.sipDeskTea
        ? _deskSipPoint(camera, use, thirdPerson: thirdPerson)
        : cafeHeldPoint(camera, obj.type, use, thirdPerson: thirdPerson);
    final yaw = camera.yaw - (volume ? math.pi / 2 : 0);
    final pitch = _propPitch(camera, use, volume, pen, sip, thirdPerson);
    final roll = pen ? 1.9 : 0.0;
    final rotation = (yaw - obj.yaw + math.pi) % (2 * math.pi) - math.pi;
    CafePoint n(CafePoint d) => _useRotate(
      d,
      rotation * (deskSip?.travel ?? lift),
      pitch * lift,
      roll * lift,
    );
    CafePoint at(CafePoint q) {
      final d = q - obj.pivot;
      var target = deskSip?.position ?? CafePoint.lerp(obj.pivot, held, lift);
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
    final sipping = use.kind == CafeUseKind.sipDeskTea;
    final emptying = sipping
        ? CafeBody.ease(deskSip != null ? (p - .49) / .12 : (p - .37) / .17)
        : 0.0;
    final amount = sipping ? space.amount(use.id, fallback: 0) : 0;
    final lastSip = sipping && amount == 1;
    final drop = (lastSip ? .038 + .061 / 3 - .034 : .061 / 3) * emptying;
    // A tilted cup has a horizontal liquid surface. Keep it inside the
    // lowered lip and reduce the radius as the sip removes liquid.
    final axis = sipping
        ? n(const CafePoint(0, 1, 0))
        : const CafePoint(0, 1, 0);
    final tiltRatio =
        math.sqrt(math.max(0.0, 1 - axis.y * axis.y)) / math.max(.65, axis.y);
    final beforeRadius = .70 + amount * .048;
    final afterRadius = lastSip ? .65 : beforeRadius - .048;
    final radiusScale = 1 + (afterRadius / beforeRadius - 1) * emptying;
    CafePoint lower(CafePoint point) {
      final local = point - obj.pivot;
      final radial =
          CafePoint(local.x, 0, local.z) * radiusScale * (1 - .12 * sip);
      final surface = math.min(local.y - drop, .101 - .041 * tiltRatio);
      final correction = n(radial).y / math.max(.65, axis.y);
      return at(obj.pivot + radial + CafePoint(0, surface - correction, 0));
    }

    CafePoint liquidNormal(CafePoint normal) =>
        normal.y.abs() > .9 ? CafePoint(0, normal.y.sign, 0) : n(normal);
    for (final f in facesForObject(use.id)) {
      if (cup && (f.part == null || f.part == 'vessel.saucer')) {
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
      final drinking = sipping && f.part == 'drink';
      if (drinking &&
          lastSip &&
          emptying >= .999 &&
          writingDesk &&
          models.meshes.containsKey(CafeModel.teaCup)) {
        continue;
      }
      yield _useFace(
        f,
        drinking ? lower : at,
        drinking ? liquidNormal : n,
        layer: lift > .001 ? (thirdPerson ? 2 : 5) : null,
        color: drinking && lastSip
            ? Color.lerp(f.color, const Color(0xffc6bba6), emptying)
            : null,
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
      yield* _pourFaces(
        camera,
        destination,
        p,
        objectId: use.id,
        foreground: !thirdPerson && use.kind == CafeUseKind.refill && use.held,
      );
    }
  }

  CafePoint deskPenDisplayPoint(CafeCamera camera) {
    final forward = CafePoint(math.sin(camera.yaw), 0, -math.cos(camera.yaw));
    return CafePoint(
          camera.position.x,
          writingDesk ? 1.03 : .90,
          camera.position.z,
        ) +
        forward * (writingDesk ? .25 : .29) +
        camera.right * (writingDesk ? .025 : .12);
  }

  ({CafePoint pivot, double moved, CafePoint Function(CafePoint) rotate})
  _deskPenMovement(
    CafeCamera camera,
    CafeUseFrame use,
    CafeObject pen, {
    required bool thirdPerson,
  }) {
    final progress = switch (use.kind) {
      CafeUseKind.pickUp => use.progress,
      CafeUseKind.putDown => 1 - use.progress,
      _ => 1.0,
    };
    final raised = CafeBody.ease(
      writingDesk
          ? (progress - .02) / .41
          : thirdPerson
          ? (progress - .24) / .24
          : progress / .42,
    );
    final moved = CafeBody.ease(
      writingDesk
          ? (progress - .43) / .57
          : thirdPerson
          ? (progress - .48) / .52
          : (progress - .38) / .62,
    );
    final lifted =
        pen.pivot +
        CafePoint(
          0,
          (writingDesk
                  ? .174
                  : thirdPerson
                  ? .112
                  : .155) *
              raised,
          0,
        );
    final display = thirdPerson
        ? deskPenDisplayPoint(camera)
        : camera.position +
              camera.forward * .23 -
              camera.right * .048 +
              camera.up * .088;
    final pivot = CafePoint.lerp(lifted, display, moved);
    CafePoint rotate(CafePoint vector) =>
        _useRotate(vector, camera.yaw * moved, 0, 1.30 * moved);
    return (pivot: pivot, moved: moved, rotate: rotate);
  }

  Iterable<CafeFace> _presentDeskPen(
    CafeCamera camera,
    CafeUseFrame use,
    CafeObject pen, {
    required bool thirdPerson,
  }) sync* {
    final (:pivot, :moved, :rotate) = _deskPenMovement(
      camera,
      use,
      pen,
      thirdPerson: thirdPerson,
    );
    for (final face in facesForObject(use.id)) {
      yield _useFace(
        face,
        (point) => pivot + rotate(point - pen.pivot),
        rotate,
        layer: moved > .01 ? 5 : null,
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
          modelMaterial: f.modelMaterial,
          materialTint: f.materialTint,
          doubleSided: f.doubleSided,
          layer: f.layer,
        );
      }
    }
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
    final modeled = _model(
      CafeModel.wateringCan,
      position - const CafePoint(0, .02, 0),
      const CafePoint(.27, .19, .13),
      turn: math.atan2(camera.right.z, camera.right.x),
    );
    final spout =
        position + camera.right * .133 + CafePoint(0, modeled ? .130 : .08, 0);
    if (!modeled) {
      _turned(position.x, position.z, [
        (position.y, .04),
        (position.y + .03, .07),
        (position.y + .15, .05),
        (position.y + .18, .035),
      ], CafeWorld.cream);
      _rod(position + const CafePoint(0, .09, 0), spout, .016, CafeWorld.cream);
      _rod(
        position - camera.right * .05 + const CafePoint(0, .14, 0),
        position - camera.right * .09 + const CafePoint(0, .06, 0),
        .008,
        CafeWorld.brass,
      );
    }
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
