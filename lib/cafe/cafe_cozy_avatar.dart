part of 'cafe_avatar.dart';

const _skin = Color(0xffedba8e), _hair = Color(0xff554037);
const _knit = Color(0xffc9baa1), _cream = Color(0xfff1e8d7);
const _pants = Color(0xff625c52), _slipper = Color(0xff99785d);
const _roseKnit = Color(0xffb88783);
const _strapSoleCenter = CafePoint(0, -.091, -.025);
const _strapSoleRadii = CafePoint(.058, .017, .106);
const _strapToeCenter = CafePoint(0, -.069, -.079);
const _strapToeRadii = CafePoint(.055, .031, .051);
const _zero = CafePoint(0, 0, 0);
CafePoint _p(double x, double y, double z) => CafePoint(x, y, -z);
final _cozyHead = _makeCozyHead();
final _cozyCoat = _makeCozyCoat();
final _roseCoat = _makeCozyCoat(woman: true);
final _wavedHead = _makeCozyHead(woman: true);
final _walkingCozyHead = _makeCozyHead(compact: true);
final _walkingWavedHead = _makeCozyHead(woman: true, compact: true);
final _walkingCozyCoat = _makeCozyCoat(compact: true);
final _walkingRoseCoat = _makeCozyCoat(woman: true, compact: true);

extension _CozyAvatar on CafeAvatar {
  bool get _woman => character == CafeCharacter.woman;
  Color get _coatColor => _woman ? _roseKnit : _knit;
  List<CafeFace> _cozyBuild({bool compact = false}) {
    final rig = skeleton;
    final drop = rig.drop;
    final bob = rig.bob;
    final mesh = _AvatarMesh(
      (p) => origin + _rotate(p),
      _rotate,
      compact: compact,
    );
    final coat = _AvatarMesh(
      (p) => origin + _rotate(rig.clothPoint(p)),
      (n) => _rotate(rig.torsoNormal(n)),
      normalAt: (p, n) => _rotate(rig.clothNormal(p, n)),
      compact: compact,
    );
    final headCenter =
        origin + _rotate(rig.headPoint(const CafePoint(0, 1.050, 0)));
    final hx = _rotate(rig.headNormal(const CafePoint(1, 0, 0)));
    final hy = _rotate(rig.headNormal(const CafePoint(0, 1, 0)));
    final hz = _rotate(rig.headNormal(const CafePoint(0, 0, 1)));
    CafePoint orient(double x, double y, double z) => CafePoint(
      hx.x * x + hy.x * y + hz.x * z,
      hx.y * x + hy.y * y + hz.y * z,
      hx.z * x + hy.z * y + hz.z * z,
    );
    const headX = .99, headY = .936, headZ = .982;
    final head = _AvatarMesh(
      (p) => headCenter + orient(p.x * headX, p.y * headY, p.z * headZ),
      (n) => orient(n.x / headX, n.y / headY, n.z / headZ),
      compact: compact,
    );
    _copyTemplate(
      coat,
      compact
          ? (_woman ? _walkingRoseCoat : _walkingCozyCoat)
          : (_woman ? _roseCoat : _cozyCoat),
    );
    _copyTemplate(
      head,
      compact
          ? (_woman ? _walkingWavedHead : _walkingCozyHead)
          : (_woman ? _wavedHead : _cozyHead),
    );
    final trousers = _woman ? const Color(0xff705954) : _pants;
    mesh.ellipsoid(
      CafePoint(rig.sway, (_woman ? .471 : .454) + bob - drop, rig.lean),
      _woman
          ? const CafePoint(.145, .073, .115)
          : const CafePoint(.143, .068, .113),
      trousers,
      'trousers',
      slices: 14,
      rings: 5,
      axes: [
        rig.pelvisNormal(const CafePoint(1, 0, 0)),
        const CafePoint(0, 1, 0),
        rig.pelvisNormal(const CafePoint(0, 0, 1)),
      ],
    );
    for (final s in [-1.0, 1.0]) {
      final leg = rig.legs[s < 0 ? 0 : 1];
      final hip = leg.hip, knee = leg.knee, ankle = leg.ankle;
      final fold = rig.fold;
      final shin = (knee - ankle).normalized;
      // The fabric hangs away from the shin, then gathers when the legs
      // cross so the two hems and feet still have room.
      final drape = 1 - fold;
      final extra = _woman ? .004 * drape : 0.0;
      final hem = ankle + shin * (.022 * fold + (_woman ? .016 : .007) * drape);
      mesh.tube(
        _roundedLimb(hip, knee, hem),
        [
          .060 + .013 * drape + extra,
          .052 + .020 * drape + extra,
          .040 + .026 * drape + extra,
          .037 + .025 * drape + extra,
          .033 + .030 * drape + extra,
          .031 + .030 * drape + extra,
          .030 + .0255 * drape + extra,
        ],
        trousers,
        'trousers',
        sides: 12,
      );
      final naked = rig.bareFeet;
      final cr = math.cos(leg.roll), sr = math.sin(leg.roll);
      final cp = math.cos(leg.pitch), sp = math.sin(leg.pitch);
      final cy = math.cos(leg.yaw), sy = math.sin(leg.yaw);
      CafePoint turn(CafePoint q) {
        final x = q.x * cr - q.y * sr, y = q.x * sr + q.y * cr;
        final yy = y * cp - q.z * sp, z = y * sp + q.z * cp;
        return CafePoint(x * cy - z * sy, yy, x * sy + z * cy);
      }

      final foot = _AvatarMesh(
        (q) => origin + _rotate(ankle + turn(q)),
        (q) => _rotate(turn(q)),
        compact: compact,
      );
      // The skin or sock follows the shin at the hem and meets the foot
      // inside its heel, so neither ankle rotation nor a folded leg opens a seam.
      mesh.tube(
        [
          ankle + shin * .038,
          ankle - shin * .009,
          ankle +
              turn(
                CafePoint(
                  0,
                  naked
                      ? rig.bareFootCenter.y
                      : _woman
                      ? -.057
                      : -.060,
                  !naked && _woman ? .003 : -.014,
                ),
              ),
        ],
        naked
            ? [.019, .022, .024]
            : _woman
            ? [.027, .028, .029]
            : [.031, .033, .034],
        naked || _woman ? _skin : _cream,
        naked || _woman ? 'ankle' : 'sock',
        sides: 10,
        caps: false,
      );
      if (naked) {
        foot.ellipsoid(
          rig.bareFootCenter,
          CafeSkeleton._bareFootRadii,
          _skin,
          'foot',
          slices: 12,
          rings: 5,
        );
      } else if (_woman) {
        _strapShoe(foot, s);
      } else {
        foot.ellipsoid(
          const CafePoint(0, -.091, -.025),
          const CafePoint(.068, .017, .106),
          const Color(0xffa49179),
          'shoe.sole',
          slices: 14,
          rings: 5,
        );
        foot.ellipsoid(
          const CafePoint(0, -.066, -.027),
          const CafePoint(.067, .041, .100),
          _slipper,
          'shoe',
          slices: 14,
          rings: 6,
        );
        foot.tube(
          [
            const CafePoint(-.056, -.077, -.075),
            const CafePoint(0, -.077, -.125),
            const CafePoint(.056, -.077, -.075),
          ],
          [.0016, .0016, .0016],
          _cream,
          'shoe.stitch',
          sides: 5,
        );
      }
      mesh.faces.addAll(foot.faces);
      if (ankle.y < .16 && !meditating) _footShadow(mesh, ankle);
      _cozyArm(mesh, s);
    }
    return [...coat.faces, ...head.faces, ...mesh.faces];
  }

  void _cozyArm(_AvatarMesh mesh, double s) {
    // Keep the recorded counter-swing, scaled to the shorter step.
    final moving = skeleton.moving;
    final cycle = skeleton._cycle;
    final shoulderSwing = CafeRecordedMotion.wrist(cycle, s) * .12 * moving;
    final freeArms = use == null;
    final wristSwing =
        CafeRecordedMotion.wrist(freeArms ? cycle - .042 : cycle - .032, s) *
        (freeArms ? 1.035 : .66);
    final elbowLift = freeArms
        ? .021 * CafeBody.ease((-wristSwing / .067).clamp(0.0, 1.0)) * moving
        : 0.0;
    final swing = wristSwing * moving;
    final shoulder =
        skeleton.torsoPoint(CafePoint(s * .163, .815, shoulderSwing)) -
        CafePoint(0, .02 * skeleton.fold, 0);
    var wrist = skeleton.torsoPoint(
      CafePoint(
        s * (.188 - .012 * moving),
        .484 + (-.016 + 1.6 * wristSwing * wristSwing) * moving + elbowLift,
        -.012 + swing,
      ),
    );
    final frame = use, obj = object, stone = stoneInHand;
    var reach = 0.0, grip = false;
    var gripAmount = 0.0;
    CafePoint? cupDirection, cupNormal;
    if (stone != null && s > 0) {
      reach = cafeHandReach(frame!);
      gripAmount = cafeGrip(frame);
      wrist = CafePoint.lerp(
        wrist,
        _local(stone) + const CafePoint(0, .055, .025),
        reach,
      );
    } else if (frame != null && obj != null && stone == null) {
      final progress = frame.progress.clamp(0.0, 1.0);
      final lift = cafePropLift(frame);
      final volume = obj.type == CafeItemType.volume;
      final cup = obj.type == CafeItemType.cup;
      final opening = frame.kind == CafeUseKind.open
          ? progress
          : frame.kind == CafeUseKind.close
          ? 1 - progress
          : frame.open
          ? 1.0
          : 0.0;
      if (s > 0 || volume || cup) {
        final held = cafeHeldPoint(eye, obj.type, frame, thirdPerson: true);
        CafePoint target;
        if (cup) {
          final offset = cafeHeldVector(
            eye,
            obj.type,
            frame,
            CafePoint(s * .071, .041, .031),
            thirdPerson: true,
          );
          target = held + offset;
          CafePoint axis(CafePoint p) => _local(
            origin + cafeHeldVector(eye, obj.type, frame, p, thirdPerson: true),
          ).normalized;
          cupDirection = axis(const CafePoint(0, 0, -1));
          cupNormal = axis(CafePoint(-s, 0, 0));
        } else {
          target =
              held +
              eye.right * (volume ? s * (.085 + opening * .14) : .055) +
              CafePoint(0, volume ? -.06 : .055, 0) -
              (volume ? eye.forward * .04 : _zero);
        }
        var onTable =
            obj.pivot +
            (cup ? eye.right * (s * .071) : _zero) +
            CafePoint(0, obj.type == CafeItemType.chair ? .72 : .045, 0);
        if (frame.kind == CafeUseKind.pull || frame.kind == CafeUseKind.push) {
          onTable +=
              CafePoint(-math.sin(obj.yaw), 0, math.cos(obj.yaw)) *
              (.06 *
                  cafeContactProgress(frame) *
                  (frame.kind == CafeUseKind.push ? -1 : 1));
        }
        reach = cafeHandReach(frame);
        wrist = CafePoint.lerp(
          wrist,
          _local(CafePoint.lerp(onTable, target, lift)),
          reach,
        );
        gripAmount = cafeGrip(frame);
        grip =
            gripAmount > .01 &&
            (frame.held ||
                frame.kind == CafeUseKind.pickUp ||
                frame.kind == CafeUseKind.putDown);
      }
      if (s < 0 &&
          (frame.kind == CafeUseKind.refill ||
              frame.kind == CafeUseKind.water)) {
        final target = frame.kind == CafeUseKind.refill
            ? cafeHeldPoint(eye, obj.type, frame, thirdPerson: true) +
                  const CafePoint(0, .10, 0)
            : obj.wateringPoint;
        final handle =
            cafePourPoint(eye, target, progress) -
            eye.right * .08 +
            const CafePoint(0, .10, 0);
        wrist = CafePoint.lerp(
          wrist,
          _local(handle),
          math.sin(progress * math.pi),
        );
      }
    } else if (meditating) {
      final knee = skeleton.legs[s < 0 ? 0 : 1].knee;
      wrist = CafePoint.lerp(
        wrist,
        knee + CafePoint(-s * .018, .062, .022),
        skeleton.fold,
      );
    } else if (seated > 0) {
      final lap = skeleton.legs[s < 0 ? 0 : 1];
      final rest = atDesk
          ? CafePoint(s * .134, .781, -.407)
          : CafePoint.lerp(lap.hip, lap.knee, .65) +
                const CafePoint(0, .075, 0);
      wrist = CafePoint.lerp(wrist, rest, skeleton.seated);
    }
    if ((wrist - shoulder).length > .35) {
      wrist = shoulder + (wrist - shoulder).normalized * .35;
    }
    final elbow = _joint(
      shoulder,
      wrist,
      .19,
      .165,
      CafePoint(
        s * (.12 - .075 * moving + .38 * skeleton.desk * (1 - reach)),
        -.35,
        .045 + .10 * moving,
      ),
    );
    final sleeveStart =
        shoulder + skeleton.torsoNormal(CafePoint(-s * .009, -.023, 0));
    mesh.ellipsoid(
      sleeveStart - CafePoint(s * .010, .004, 0),
      const CafePoint(.056, .030, .054),
      _coatColor,
      'knit.shoulder',
      slices: 8,
      rings: 4,
    );
    mesh.tube(
      _roundedLimb(sleeveStart, elbow, wrist),
      _woman
          ? [.055, .060, .061, .057, .056, .047, .033]
          : [.056, .062, .062, .058, .056, .049, .035],
      _coatColor,
      'knit.sleeve',
      sides: 12,
    );
    final towardElbow = (elbow - wrist).normalized;
    mesh.tube(
      [wrist, wrist + towardElbow * .035],
      _woman ? [.035, .044] : [.037, .046],
      _woman ? const Color(0xffaa7974) : const Color(0xffbcaa90),
      'knit.cuff',
      sides: 12,
    );
    var direction = (wrist - elbow).normalized;
    var normal =
        (CafePoint(-s, 0, -.10) -
                direction * CafePoint(-s, 0, -.10).dot(direction))
            .normalized;
    var across = direction.cross(normal).normalized;
    if (grip && cupDirection != null) {
      direction = CafePoint.lerp(
        direction,
        cupDirection,
        gripAmount,
      ).normalized;
      normal = CafePoint.lerp(normal, cupNormal!, gripAmount).normalized;
      across = direction.cross(normal).normalized;
      normal = across.cross(direction).normalized;
    } else if (grip && obj != null && frame != null) {
      final toward =
          _local(cafeHeldPoint(eye, obj.type, frame, thirdPerson: true)) -
          wrist;
      final projected = toward - direction * toward.dot(direction);
      if (projected.length > .005) {
        normal = CafePoint.lerp(
          normal,
          projected.normalized,
          gripAmount,
        ).normalized;
        across = direction.cross(normal).normalized;
      }
    }
    if (stone != null && s > 0) {
      const down = CafePoint(0, -1, 0);
      direction = CafePoint.lerp(
        direction,
        const CafePoint(0, -.88, -.48).normalized,
        .78 * reach,
      ).normalized;
      final palm = (down - direction * down.dot(direction)).normalized;
      normal = CafePoint.lerp(normal, palm, .78 * reach).normalized;
      across = direction.cross(normal).normalized;
      normal = across.cross(direction).normalized;
    }
    if (!grip && (skeleton.fold > .01 || (frame == null && seated > .01))) {
      final folding = skeleton.fold > .01;
      final weight = folding ? skeleton.fold : CafeBody.ease(seated);
      direction = CafePoint.lerp(
        direction,
        (folding
                ? CafePoint(s * .24, -.25, -.90)
                : CafePoint(0, atDesk ? 0 : -.22, -1))
            .normalized,
        weight,
      ).normalized;
      final down =
          (const CafePoint(0, -1, 0) -
                  direction * const CafePoint(0, -1, 0).dot(direction))
              .normalized;
      normal = CafePoint.lerp(normal, down, weight).normalized;
      across = direction.cross(normal).normalized;
      normal = across.cross(direction).normalized;
    }
    _cozyHand(mesh, wrist, across, direction, normal, s, gripAmount);
  }
}

// Two extra rings round the cloth over the joint as the bones bend.
List<CafePoint> _roundedLimb(CafePoint start, CafePoint joint, CafePoint end) {
  final before = CafePoint.lerp(start, joint, .73);
  final after = CafePoint.lerp(joint, end, .27);
  return [
    start,
    CafePoint.lerp(start, joint, .44),
    before,
    CafePoint.lerp(joint, CafePoint.lerp(before, after, .5), .28),
    after,
    CafePoint.lerp(joint, end, .65),
    end,
  ];
}

void _cozyHand(
  _AvatarMesh mesh,
  CafePoint wrist,
  CafePoint across,
  CafePoint direction,
  CafePoint normal,
  double s,
  double grip,
) {
  CafePoint p(double x, double y, double z) =>
      wrist + across * x + direction * y + normal * z;
  mesh.ellipsoid(
    p(0, .025, 0),
    const CafePoint(.029, .032, .019),
    _skin,
    'hand',
    slices: 10,
    rings: 6,
    axes: [across, direction, normal],
  );
  mesh.ellipsoid(
    p(s * .016, .018, .005),
    const CafePoint(.015, .022, .014),
    _skin,
    'hand.web',
    slices: 8,
    rings: 4,
    axes: [across, direction, normal],
  );
  for (var i = 0; i < 4; i++) {
    final length = [.031, .041, .044, .039][i];
    var tip = p(s * (i - 1.5) * .013, .047 - (i == 0 ? .005 : 0), .001);
    final points = <CafePoint>[tip];
    final relaxed = [.12 + i * .025, .34 + i * .025, .23];
    final curls = [
      for (var j = 0; j < 3; j++)
        relaxed[j] + ([.40, .66, .43][j] - relaxed[j]) * grip,
    ];
    var angle = 0.0;
    for (var j = 0; j < 3; j++) {
      angle += curls[j];
      tip +=
          (direction * math.cos(angle) + normal * math.sin(angle)) *
          (length * [.45, .32, .23][j]);
      points.add(tip);
    }
    mesh.tube(points, [.0072, .0068, .0058, .0028], _skin, 'finger', sides: 6);
  }
  final thumb = p(s * .025, .018, .005);
  final axis =
      (across * (s * (.42 + .18 * grip)) +
              direction * (.86 - .10 * grip) +
              normal * (.19 + .06 * grip))
          .normalized;
  mesh.tube(
    [
      thumb,
      thumb + axis * .020,
      thumb + axis * .034 + normal * (.007 - .003 * grip),
    ],
    [.010, .008, .0038],
    _skin,
    'thumb',
    sides: 7,
  );
}

void _strapShoe(_AvatarMesh foot, double side) {
  const upper = Color(0xff743f44), edge = Color(0xff9b6267);
  foot.ellipsoid(
    _strapSoleCenter,
    _strapSoleRadii,
    const Color(0xff422d2b),
    'shoe.sole',
  );
  foot.ellipsoid(
    const CafePoint(0, -.068, .022),
    const CafePoint(.042, .017, .049),
    _skin,
    'shoe.instep',
    slices: 10,
    rings: 4,
  );
  foot.ellipsoid(_strapToeCenter, _strapToeRadii, upper, 'shoe');
  const sides = 16;
  CafePoint rim(int i, double scale, double lift) {
    final angle = i * math.pi * 2 / sides;
    final t = math.cos(angle);
    return CafePoint(
      math.sin(angle) * .053 * scale,
      -.081 + lift + .023 * math.pow(math.max(0, t), 3),
      -.021 + .094 * scale * t,
    );
  }

  for (var i = 0; i < sides; i++) {
    final angle = (i + .5) * math.pi * 2 / sides;
    final normal = CafePoint(math.sin(angle), .25, math.cos(angle));
    foot.patch(
      [
        rim(i, 1, -.007),
        rim(i + 1, 1, -.007),
        rim(i + 1, 1, .006),
        rim(i, 1, .006),
      ],
      upper,
      'shoe.quarter',
      normals: List.filled(4, normal),
    );
    foot.patch(
      [
        rim(i, 1, .006),
        rim(i + 1, 1, .006),
        rim(i + 1, .92, .008),
        rim(i, .92, .008),
      ],
      edge,
      'shoe.binding',
      normals: List.filled(4, const CafePoint(0, 1, 0)),
    );
  }

  const across = [
    CafePoint(-.052, -.079, -.024),
    CafePoint(-.040, -.039, -.024),
    CafePoint(-.022, -.022, -.024),
    CafePoint(0, -.017, -.024),
    CafePoint(.022, -.022, -.024),
    CafePoint(.040, -.039, -.024),
    CafePoint(.052, -.079, -.024),
  ];
  const lip = CafePoint(0, 0, -.015);
  for (var i = 0; i + 1 < across.length; i++) {
    final normal = CafePoint((i - 2.5) * .21, 1, 0);
    foot.patch(
      [across[i], across[i + 1], across[i + 1] + lip, across[i] + lip],
      upper,
      'shoe.strap',
      normals: List.filled(4, normal),
    );
  }
  foot.ellipsoid(
    CafePoint(side * .042, -.044, -.032),
    const CafePoint(.007, .005, .007),
    const Color(0xffc29b65),
    'shoe.buckle',
    slices: 6,
    rings: 3,
  );
}

void _footShadow(_AvatarMesh mesh, CafePoint ankle) {
  for (var j = 0; j < 16; j++) {
    CafePoint edge(int k) => CafePoint(
      ankle.x + .082 * math.cos(k * math.pi / 8),
      .003,
      ankle.z - .025 + .13 * math.sin(k * math.pi / 8),
    );
    mesh.patch(
      [CafePoint(ankle.x, .003, ankle.z - .025), edge(j), edge(j + 1)],
      const Color(0x16000000),
      'contact.shadow',
      normals: List.filled(3, const CafePoint(0, 1, 0)),
    );
  }
}

void _copyTemplate(_AvatarMesh into, List<CafeFace> source) {
  for (final f in source) {
    into.patch(
      f.points,
      f.color,
      f.part!,
      normals: f.vertexNormals,
      shades: f.vertexColors,
    );
  }
}

List<CafeFace> _makeCozyCoat({bool woman = false, bool compact = false}) {
  final mesh = _AvatarMesh((p) => p, (n) => n, compact: compact);
  final knit = woman ? _roseKnit : _knit;
  const rows = 8;
  final columns = compact ? 14 : 24;
  final low = woman ? .480 : .448;
  final height = woman ? .400 : .432;
  final widths = woman
      ? const [.166, .181, .180, .174, .177, .182, .178, .137, .064]
      : const [.167, .186, .184, .179, .182, .190, .185, .139, .064];
  const depths = [.116, .126, .126, .128, .130, .132, .122, .100, .057];
  CafePoint at(int row, int column) {
    final t = row / rows;
    final opening = woman
        ? .018 + math.max(0, t - .59) * 2.12
        : .029 + math.max(0, t - .54) * 1.85;
    final angle = opening + (2 * math.pi - 2 * opening) * column / columns;
    final c = math.cos(angle), s = math.sin(angle);
    final facing = math.max(0.0, c);
    final y = switch (row) {
      6 => .778 - facing * .008,
      7 => .826 - facing * .015 - s.abs() * .008,
      8 => .857 - facing * .027 + math.max(0.0, -c) * .003,
      _ => low + t * height,
    };
    final back = math.max(0.0, -c);
    final drape = math.sin(math.pi * t) * back;
    final fold =
        drape *
        (.005 * math.cos(5 * angle + t) + .003 * math.cos(8 * angle - t));
    return _p(s * (widths[row] + fold), y, c * (depths[row] + fold));
  }

  for (var row = 0; row < rows; row++) {
    for (var col = 0; col < columns; col++) {
      final points = [
        at(row, col),
        at(row + 1, col),
        at(row + 1, col + 1),
        at(row, col + 1),
      ];
      mesh.patch(
        points,
        knit,
        'knit.body',
        normals: points
            .map(
              (p) => CafePoint(
                p.x,
                .19 * ((p.y - .752) / .11).clamp(0.0, 1.0),
                p.z * 1.42,
              ).normalized,
            )
            .toList(),
      );
    }
  }

  // A ribbed band gathers the cardigan at the hips. Follow the existing
  // garment rings so its edge stays attached as the back twists.
  final rib = Color.lerp(knit, const Color(0xff675743), .16)!;
  for (var col = 0; col < columns; col++) {
    CafePoint band(int i, double t) {
      final p = CafePoint.lerp(at(0, i), at(1, i), t);
      return CafePoint(p.x * 1.012, p.y, p.z * 1.012);
    }

    final rim = [
      band(col, 0),
      band(col, .52),
      band(col + 1, .52),
      band(col + 1, 0),
    ];
    mesh.patch(
      rim,
      rib,
      'knit.waistband',
      normals: [for (final p in rim) CafePoint(p.x, 0, p.z * 1.4).normalized],
    );
  }

  final backCollar = [
    for (var col = 0; col <= columns; col += 2) at(rows, col),
  ];
  mesh.tube(
    backCollar,
    List.filled(backCollar.length, .007),
    rib,
    'knit.back.collar',
    sides: 4,
    caps: false,
  );

  // The shoulder seams slope from the back of the collar to the armhole.
  for (final side in [-1.0, 1.0]) {
    final line = [
      for (var row = 8; row >= 5; row--)
        at(row, side < 0 ? 9 - (8 - row) : 15 + (8 - row)),
    ];
    mesh.tube(
      line,
      [.0022, .003, .003, .0016],
      rib,
      'knit.shoulder.seam',
      sides: 4,
      caps: false,
    );
  }

  mesh.ellipsoid(
    _p(0, .739, .012),
    const CafePoint(.116, .097, .109),
    _cream,
    'shirt',
    slices: 14,
    rings: 6,
  );
  final neckline = [
    for (var i = 0; i <= 20; i++) _shirtCollarPoint(i * math.pi / 10),
  ];
  mesh.tube(
    neckline,
    List.filled(neckline.length, .006),
    const Color(0xfff0e6d2),
    'shirt.neckline',
    sides: 5,
    caps: false,
  );
  const neck = [
    (.813, .057, .043),
    (.837, .052, .040),
    (.865, .046, .042),
    (.895, .048, .047),
    (.925, .054, .050),
  ];
  CafePoint neckPoint(int row, int col) {
    final (y, w, d) = neck[row];
    final a = col * math.pi / 7;
    return _p(w * math.sin(a), y - .008 * math.cos(a), d * math.cos(a) - .005);
  }

  for (var row = 0; row + 1 < neck.length; row++) {
    for (var col = 0; col < 14; col++) {
      final points = [
        neckPoint(row, col),
        neckPoint(row + 1, col),
        neckPoint(row + 1, col + 1),
        neckPoint(row, col + 1),
      ];
      mesh.patch(
        points,
        _skin,
        'neck',
        normals: points
            .map((p) => CafePoint(p.x, .006, p.z - .005).normalized)
            .toList(),
      );
    }
  }
  mesh.ellipsoid(
    _p(0, low + .002, 0),
    CafePoint(widths.first + .001, .016, depths.first + .002),
    rib,
    'knit.hem',
    slices: 20,
    rings: 4,
  );

  // Pockets, stitching and buttons sit on the shaped front of the knit.
  CafePoint surface(double x, double y, double offset) {
    final row = ((y - low) * rows / height).clamp(0.0, rows.toDouble());
    final i = math.min(row.floor(), rows - 1);
    final t = row - i;
    final width = widths[i] + t * (widths[i + 1] - widths[i]);
    final depth = depths[i] + t * (depths[i + 1] - depths[i]);
    return _p(
      x,
      y,
      depth * math.sqrt(math.max(0, 1 - x * x / (width * width))) + offset,
    );
  }

  for (final side in [-1.0, 1.0]) {
    mesh.tube(
      [
        for (var j = 0; j <= rows; j++)
          at(j, side > 0 ? 0 : columns) + const CafePoint(0, 0, -.001),
      ],
      [.0065, .007, .007, .007, .0075, .009, .010, .0105, .010],
      knit,
      'knit.collar',
      sides: 7,
    );
    if (!woman) {
      final pocket = [
        for (var y = 0; y < 4; y++)
          [
            for (var x = 0; x < 4; x++)
              surface(
                side * (.041 + x * .027 + (y == 0 ? (1.5 - x) * .004 : 0)),
                .502 + y * .023 + (x == 0 || x == 3 ? .002 : 0),
                .0026,
              ),
          ],
      ];
      final pocketNormal = CafePoint(side * .26, 0, -1).normalized;
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          mesh.patch(
            [
              pocket[y][x],
              pocket[y + 1][x],
              pocket[y + 1][x + 1],
              pocket[y][x + 1],
            ],
            const Color(0xffc3b399),
            'knit.pocket',
            normals: List.filled(4, pocketNormal),
          );
        }
      }
      mesh.tube(
        pocket.last,
        List.filled(4, .0025),
        const Color(0xffd6c6aa),
        'knit.pocket.edge',
        sides: 5,
      );
    }
    for (var i = 0; i < 6; i++) {
      final x = side * (.024 + i * .016);
      mesh.tube(
        [surface(x, low - .001, .0021), surface(x, low + .017, .002)],
        [.0011, .0011],
        woman ? const Color(0xffdba8a1) : const Color(0xffe1d0b2),
        'knit.rib',
        sides: 4,
      );
    }
  }
  for (final y in woman ? [.661, .605, .549] : [.665, .583, .501]) {
    mesh.ellipsoid(
      surface(.014, y, .010),
      const CafePoint(.0095, .0095, .0041),
      woman ? const Color(0xffecd2b9) : const Color(0xff755038),
      'knit.button',
      slices: 10,
      rings: 4,
    );
    if (woman) continue;
    for (final x in [.011, .017]) {
      mesh.ellipsoid(
        surface(x, y, .014),
        const CafePoint(.0011, .0015, .001),
        const Color(0xff493222),
        'button.hole',
        slices: 5,
        rings: 3,
      );
    }
  }
  return mesh.faces;
}

CafePoint _shirtCollarPoint(double angle) {
  final c = math.cos(angle);
  return _p(.054 * math.sin(angle), .818 + .014 * (1 - c), .003 + .046 * c);
}

List<CafeFace> _makeCozyHead({bool woman = false, bool compact = false}) {
  final mesh = _AvatarMesh((p) => p, (n) => n, compact: compact);
  final rx = woman ? .190 : .194;
  const ry = .207, rz = .178;
  final cheek = woman ? const Color(0xffdc8c75) : const Color(0xffe59878);
  double jaw(double y) {
    final t = y / ry;
    final cheekVolume = .065 * math.exp(-math.pow((t + .25) / .36, 2));
    final chinTaper =
        (woman ? .16 : .12) * math.pow(((-t - .43) / .57).clamp(0.0, 1.0), 1.1);
    return 1 + cheekVolume - chinTaper;
  }

  CafePoint surface(double x, double y, double offset) {
    final z =
        rz *
        math.sqrt(
          math.max(
            0.0,
            1 - math.pow(x / (rx * jaw(y)), 2) - math.pow(y / ry, 2),
          ),
        );
    return _p(x, y, z + offset);
  }

  CafePoint normal(CafePoint p) =>
      CafePoint(p.x / (rx * rx), p.y / (ry * ry), p.z / (rz * rz)).normalized;

  final rings = compact ? 12 : 18, slices = compact ? 18 : 28;
  CafePoint shape(int ring, int slice) {
    final v = math.pi * (ring + .001) / (rings + .002);
    final a = 2 * math.pi * slice / slices;
    final y = ry * math.cos(v);
    return _p(
      rx * math.sin(v) * math.sin(a) * jaw(y),
      y,
      rz * math.sin(v) * math.cos(a),
    );
  }

  // Both closed hair caps cover the crown above this latitude.
  for (var j = compact ? 3 : 5; j < rings; j++) {
    for (var i = 0; i < slices; i++) {
      final points = [
        shape(j, i),
        shape(j + 1, i),
        shape(j + 1, i + 1),
        shape(j, i + 1),
      ];
      mesh.patch(
        points,
        _skin,
        'face',
        normals: points.map(normal).toList(),
        shades: points.map((p) {
          final frontal = ((-p.z - .085) / .03).clamp(0.0, 1.0);
          final warmth =
              frontal *
              .42 *
              math.exp(
                -math.pow((p.x.abs() - .118) / .035, 2) -
                    math.pow((p.y + .047) / .035, 2),
              );
          return Color.lerp(_skin, cheek, warmth)!;
        }).toList(),
      );
    }
  }

  for (final side in [-1.0, 1.0]) {
    mesh.ellipsoid(
      _p(side * .185, -.020, .004),
      const CafePoint(.034, .044, .027),
      _skin,
      'ear',
      slices: 8,
      rings: 5,
    );
    mesh.ellipsoid(
      _p(side * .203, -.021, .024),
      const CafePoint(.013, .021, .007),
      const Color(0xffdfa57e),
      'ear.fold',
      slices: 6,
      rings: 4,
    );
    final x = side * (woman ? .069 : .071);
    mesh.ellipsoid(
      surface(x, .013, .0028),
      woman
          ? const CafePoint(.0154, .0166, .0053)
          : const CafePoint(.0148, .0161, .0053),
      const Color(0xff39271f),
      'iris',
      slices: 10,
      rings: 5,
    );
    mesh.ellipsoid(
      surface(x - .004, .020, .0090),
      const CafePoint(.0031, .0034, .0014),
      const Color(0xfff4e7ce),
      'eye.glint',
      slices: 6,
      rings: 3,
    );
    mesh.tube(
      [
        surface(side * .048, .061, .002),
        surface(side * .073, .070, .0021),
        surface(side * .099, .060, .0017),
      ],
      [.0024, .0036, .0016],
      const Color(0xff624330),
      'brow',
      sides: 6,
    );
  }
  mesh.ellipsoid(
    surface(0, -.015, .0025),
    const CafePoint(.016, .011, .012),
    _skin,
    'nose',
    slices: 10,
    rings: 6,
  );

  // Keep the smile on the curved face when viewed in profile.
  CafePoint smile(int i, double side) {
    final t = i / 20 * 2 - 1;
    return surface(
      .036 * t,
      -.069 + .010 * t * t + .0015 * t + side * (.00075 + .00130 * (1 - t * t)),
      .0009,
    );
  }

  for (var i = 0; i < 20; i++) {
    final points = [
      smile(i, -1),
      smile(i + 1, -1),
      smile(i + 1, 1),
      smile(i, 1),
    ];
    mesh.patch(
      points,
      woman ? const Color(0xffa36252) : const Color(0xff89513c),
      'mouth',
      normals: points.map(normal).toList(),
    );
  }
  _cozyHair(mesh, waved: woman, skullWidth: (y) => rx * jaw(y));
  return mesh.faces;
}

void _cozyHair(
  _AvatarMesh mesh, {
  required bool waved,
  required double Function(double) skullWidth,
}) {
  final rx = waved ? .214 : .203;
  final ry = waved ? .215 : .211;
  final rz = waved ? .196 : .185;
  final hair = waved ? const Color(0xff58392b) : _hair;
  final slices = mesh.compact ? 24 : 36, rings = mesh.compact ? 6 : 9;
  CafePoint cap(double row, double column) {
    final radians = column / slices * math.pi * 2;
    final angle = math.atan2(math.sin(radians), math.cos(radians));
    final fall = waved
        ? CafeBody.ease(((angle.abs() - .65) / .84).clamp(0.0, 1.0))
        : 0.0;
    final tuck = waved ? math.exp(-math.pow((angle - 1.25) / .52, 2)) : 0.0;
    final fringe = waved
        ? 1.04 +
              .26 * (1 - math.cos(angle)) +
              .64 * fall -
              .21 * tuck +
              .11 * math.exp(-math.pow((angle - .48) / .52, 2))
        : 1.10 +
              .385 * (1 - math.cos(angle)) +
              .10 * CafeBody.ease((-math.cos(angle) - .05) / .72) -
              .105 * math.exp(-math.pow((angle.abs() - 1.59) / .29, 2)) +
              .19 * math.exp(-math.pow((angle + .54) / .70, 2)) -
              .13 * math.exp(-math.pow((angle - .56) / .32, 2));
    final back = math.max(0.0, -math.cos(angle));
    final nape =
        back * (.043 * math.cos(3 * angle + .3) + .026 * math.sin(5 * angle));
    final t = (row + .001) / (rings + .001) * (fringe + nape);
    final end = CafeBody.ease(((row / rings - .50) / .50).clamp(0.0, 1.0));
    if (!waved) {
      // Taper around the same skull used for the skin mesh. In particular,
      // the fuller cheek must not poke through the narrow rear hairline.
      final sweep = .5 + .5 * math.cos(3 * angle - 1.2 * t);
      final thickness = .0055 + (.007 + .013 * sweep * math.sin(t)) * (1 - end);
      final y = .207 * math.cos(t);
      final radial = math.sin(t);
      return _p(
        (skullWidth(y) + thickness) * radial * math.sin(angle),
        y + thickness * math.cos(t),
        (.178 + thickness) * radial * math.cos(angle),
      );
    }
    final drop = fall * end * (1 - .56 * tuck);
    final wave =
        drop *
        (.007 * math.sin(5 * angle + row * .51) +
            .006 * math.sin(3 * angle - row * .40));
    final turnUnder = drop * .012 * end;
    final y =
        .005 +
        ry * math.cos(t) -
        drop * (.102 + .010 * math.cos(angle * 5 + .4));
    final x = (rx * math.sin(t) + wave - turnUnder) * math.sin(angle);
    final z = (rz * math.sin(t) + wave - turnUnder) * math.cos(angle);

    // Keep the tapered ends outside the cheeks as they curve toward the neck.
    const cheekWidth = .204, skullHeight = .207, skullDepth = .178;
    final radial = math.sqrt(
      math.pow(x / cheekWidth, 2) + math.pow(z / skullDepth, 2),
    );
    final headAtHeight = math.sqrt(
      math.max(0.0, 1 - math.pow(y / skullHeight, 2)),
    );
    final clearance = radial < .001
        ? 1.0
        : math.max(1.0, (headAtHeight + .020) / radial);
    return _p(x * clearance, y, z * clearance);
  }

  CafePoint normal(CafePoint point) => CafePoint(
    point.x / (rx * rx),
    (point.y - .005) / (ry * ry),
    point.z / (rz * rz),
  ).normalized;

  CafePoint surfaceNormal(double row, double col) {
    final outward = normal(cap(row, col));
    if (row == 0) return outward;
    final along = cap(row, col + .12) - cap(row, col - .12);
    final down =
        cap(math.min(rings.toDouble(), row + .12), col) - cap(row - .12, col);
    final cross = down.cross(along).normalized;
    return cross.dot(outward) >= 0 ? cross : cross * -1;
  }

  // Tone follows the side part across the cap without separate pieces
  // crossing the silhouette or floating over the forehead.
  Color shade(CafePoint point) {
    final x = point.x / rx, y = (point.y - .005) / ry, z = -point.z / rz;
    final bend = x + .27 * z + .29 * (1 - y) + .12 * x * y;
    final strands = waved
        ? 13 * bend + 1.3 * math.sin(y * 3 + z * 1.3)
        : 12 * bend + 1.4 * y;
    final sweep = math.pow(.5 + .5 * math.cos(strands), 3);
    final strength =
        (waved ? .064 + .26 * sweep : .05 + .22 * sweep) * (.65 + .35 * y);
    return Color.lerp(hair, const Color(0xff987252), strength)!;
  }

  // Return the open fringe to the forehead. A shell with no underside
  // shows a strip of sky between the hair and face at three-quarter angles.
  CafePoint hairlineRoot(CafePoint tip) {
    final y = tip.y + .004;
    final radius = math.sqrt(math.max(0, 1 - math.pow(y / .207, 2)));
    final outer = math.sqrt(
      math.pow(tip.x / skullWidth(y), 2) + math.pow(tip.z / .178, 2),
    );
    final scale = (radius / math.max(.001, outer) * .994).clamp(.70, .982);
    return CafePoint(tip.x * scale, y, tip.z * scale);
  }

  for (var col = 0; col < slices; col++) {
    final a = cap(rings.toDouble(), col.toDouble());
    final b = cap(rings.toDouble(), col + 1.0);

    final points = [a, b, hairlineRoot(b), hairlineRoot(a)];
    mesh.patch(
      points,
      hair,
      'hair.edge',
      normals: [
        for (final p in points)
          (normal(p) + const CafePoint(0, -1, 0)).normalized,
      ],
      shades: points.map(shade).toList(),
    );
  }

  for (var row = 0; row < rings; row++) {
    for (var col = 0; col < slices; col++) {
      final points = [
        cap(row.toDouble(), col.toDouble()),
        cap(row + 1.0, col.toDouble()),
        cap(row + 1.0, col + 1.0),
        cap(row.toDouble(), col + 1.0),
      ];
      mesh.patch(
        points,
        hair,
        col < slices ~/ 4 || col >= 3 * slices ~/ 4 ? 'hair.sweep' : 'hair',
        normals: [
          surfaceNormal(row.toDouble(), col.toDouble()),
          surfaceNormal(row + 1.0, col.toDouble()),
          surfaceNormal(row + 1.0, col + 1.0),
          surfaceNormal(row.toDouble(), col + 1.0),
        ],
        shades: points.map(shade).toList(),
      );
    }
  }
}
