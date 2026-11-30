part of 'cafe_avatar.dart';

/// Local, metre-based joints. Pose changes never stretch the two leg bones.
class CafeLegPose {
  const CafeLegPose(
    this.hip,
    this.knee,
    this.ankle,
    this.yaw,
    this.pitch,
    this.roll,
  );
  final CafePoint hip, knee, ankle;
  final double yaw, pitch, roll;
}

class CafeSkeleton {
  CafeSkeleton(this.avatar);
  final CafeAvatar avatar;
  static const thigh = .203, shin = .203;
  static const _bareFootRadii = CafePoint(.036, .026, .073);
  late final fold = CafeBody.ease(avatar.meditation);
  late final seated = CafeBody.ease(avatar.seated);
  late final bareFeet = avatar.barefoot || avatar.meditating;
  // A resting foot lies alongside the lower leg, rather than keeping the
  // raised ankle of an upright stance above the foot.
  late final bareFootCenter = CafePoint(0, -.067 + .045 * fold, -.030);
  late final moving = avatar.stride * (1 - fold) * (1 - seated);
  late final desk = avatar.atDesk ? seated : 0.0;
  late final drop =
      .0245 * (seated - desk) +
      (.391 - CafeBody.chairSeatHeight) * desk +
      .252 * fold +
      (avatar.barefoot ? .016 * (1 - fold) * (1 - desk) : 0);
  late final hipHeight =
      .517 - drop - .020 * (fold + seated * (1 - fold)) - .068 * desk;
  late final bob = moving == 0
      ? 0.0
      : math.min(-.004 * moving, _supportHip - hipHeight);
  // Keep the hips as high as the current step allows. This avoids the
  // permanent crouch while both feet can still reach their contact points.
  late final _supportHip = [-1.0, 1.0]
      .map((side) {
        final (z, lift, pitch) = _step(side);
        final foot = footSupport(bareFeet, pitch, 0);
        final hip = _hipOffset(side);
        final dx = side * .081 - hip.x;
        final dz = z - hip.z;
        const reach = thigh + shin - .003;
        return foot +
            lift +
            math.sqrt(math.max(0, reach * reach - dx * dx - dz * dz));
      })
      .reduce(math.min);
  late final sway = .009 * moving * math.sin(avatar.phase);
  late final _pelvicYaw = -.045 * math.cos(avatar.phase) * moving;
  late final lean = -.019 * desk + .02 * math.sin(math.pi * fold);
  late final bend =
      -.19 * desk - .12 * math.sin(math.pi * fold) - .036 * moving;
  late final _bendCos = math.cos(bend), _bendSin = math.sin(bend);
  late final _pelvisCos = math.cos(_pelvicYaw),
      _pelvisSin = math.sin(_pelvicYaw);
  late final _torsoCos = math.cos(-_pelvicYaw * .82);
  late final _torsoSin = math.sin(-_pelvicYaw * .82);
  CafePoint _yaw(CafePoint p, double c, double s) =>
      CafePoint(p.x * c - p.z * s, p.y, p.x * s + p.z * c);

  CafePoint pelvisNormal(CafePoint p) => _yaw(p, _pelvisCos, _pelvisSin);
  CafePoint _hipOffset(double side) =>
      pelvisNormal(CafePoint(side * .076, 0, 0)) + CafePoint(sway, 0, lean);
  CafePoint torsoNormal(CafePoint p) => _yaw(
    CafePoint(
      p.x,
      p.y * _bendCos - p.z * _bendSin,
      p.y * _bendSin + p.z * _bendCos,
    ),
    _torsoCos,
    _torsoSin,
  );
  CafePoint torsoPoint(CafePoint p) =>
      torsoNormal(p - const CafePoint(0, .454, 0)) +
      CafePoint(sway, .454 + bob - drop, lean);
  late final legs = [
    for (final side in [-1.0, 1.0]) _leg(side),
  ];

  (double, double, double) _step(double side) {
    final cycle = (avatar.phase / (math.pi * 2) + (side < 0 ? .5 : 0)) % 1;
    final swing = ((cycle - CafeBody.stance) / (1 - CafeBody.stance)).clamp(
      0.0,
      1.0,
    );
    final span = CafeBody.gaitLength * CafeBody.stance;
    double travel(double weight) =>
        (cycle < CafeBody.stance
            ? -span / 2 + span * cycle / CafeBody.stance
            : span / 2 - span * CafeBody.ease(swing)) *
        weight;
    var z = travel(CafeBody.ease(moving / .83));
    var lift = .026 * math.pow(math.sin(math.pi * swing), 2) * moving;
    final stance = cycle / CafeBody.stance;
    const heel = .110, toe = -.150;
    var pitch =
        (stance < 1
            ? heel * (1 - CafeBody.ease(stance / .24)) +
                  toe * CafeBody.ease((stance - .72) / .28)
            : toe + (heel - toe) * CafeBody.ease(swing)) *
        moving;
    if (avatar.settleFrom > 0 && avatar.settleProgress < 1) {
      final support = (avatar.phase / (math.pi * 2)) % 1 < CafeBody.stance;
      final goesFirst = (side > 0) != support;
      final p = CafeBody.ease(
        (avatar.settleProgress - (goesFirst ? 0 : .5)) * 2,
      );
      z = travel(CafeBody.ease(avatar.settleFrom / .83)) * (1 - p);
      lift =
          .014 * math.sin(math.pi * p) +
          .015 *
              math.pow(math.sin(math.pi * swing), 2) *
              avatar.settleFrom *
              (1 - p);
      pitch *= (1 - p);
    }
    return (z, lift, pitch);
  }

  CafeLegPose _leg(double side) {
    final (z, lift, pitch) = _step(side);
    // The nearer shin moves first when folding, leaving the far foot room
    // to pass behind it. Both soles turn inward onto their outside edges.
    final t = CafeBody.ease((avatar.meditation - (side < 0 ? 0 : .10)) / .90);
    final footYaw = -side * 1.39 * t;
    final roll = -side * .86 * t;
    final footHeight = footSupport(bareFeet, pitch, roll);
    final hip = _hipOffset(side) + CafePoint(0, hipHeight + bob, 0);
    var ankle = CafePoint(side * .081, footHeight + lift, z);
    ankle = CafePoint.lerp(
      ankle,
      CafePoint(
        side * (.087 + .009 * desk),
        footHeight,
        -.125 - (side < 0 ? .078 : .059) * desk,
      ),
      seated,
    );
    ankle = CafePoint.lerp(
      ankle,
      CafePoint(
        // Each ankle crosses the centre; the shins clear one another in depth.
        side < 0 ? .077 : -.082,
        footSupport(true, 0, roll) + .046 + .014 * math.sin(math.pi * t),
        side < 0 ? -.240 : -.105,
      ),
      t,
    );
    final pole = CafePoint.lerp(
      const CafePoint(0, 0, -1),
      CafePoint(side, -.29, -.46),
      fold,
    );
    final reach = ankle - hip;
    if (reach.length > thigh + shin - .0001) {
      ankle = hip + reach.normalized * (thigh + shin - .0001);
    }
    final knee = _joint(hip, ankle, thigh, shin, pole);
    return CafeLegPose(hip, knee, ankle, footYaw, pitch, roll);
  }

  /// The lowest point of the rotated sole remains on its support plane.
  double footSupport(bool barefoot, double pitch, double roll) {
    final c = math.cos(pitch), s = math.sin(pitch);
    final cr = math.cos(roll), sr = math.sin(roll);
    double bottom(
      double y,
      double z,
      double xRadius,
      double yRadius,
      double zRadius,
    ) =>
        y * cr * c -
        z * s -
        math.sqrt(
          math.pow(xRadius * sr * c, 2) +
              math.pow(yRadius * cr * c, 2) +
              math.pow(zRadius * s, 2),
        );
    final low = barefoot
        ? bottom(
            bareFootCenter.y,
            bareFootCenter.z,
            _bareFootRadii.x,
            _bareFootRadii.y,
            _bareFootRadii.z,
          )
        : math.min(
            bottom(-.091, -.025, .068, .017, .106),
            bottom(-.066, -.027, .067, .041, .100),
          );
    return .004 - low;
  }
}
