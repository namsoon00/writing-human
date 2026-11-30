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

typedef CafeStepPose = ({double z, double lift, double pitch});
typedef CafeStepPair = ({CafeStepPose left, CafeStepPose right});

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
  late final bob = _walkingBob();
  double _walkingBob() {
    if (moving <= 0) return 0;
    final phase = avatar.phase;
    // Weight lowers the body around each contact and rises through mid-stance.
    // Blend into the limb reach instead of snapping to the shorter leg's limit.
    var y =
        hipHeight -
        moving * (.005 + .009 * (.5 + .5 * math.cos(2 * phase - .32)));
    for (final side in [-1.0, 1.0]) {
      final (:z, :lift, :pitch) = side < 0 ? steps.left : steps.right;
      final hip = _hipOffset(side);
      final dx = side * .081 - hip.x, dz = z - hip.z;
      const reach = thigh + shin - .002;
      final limit =
          footSupport(bareFeet, pitch, 0) +
          lift +
          math.sqrt(math.max(0, reach * reach - dx * dx - dz * dz));
      final width = .018 * moving;
      final blend = math.max(0.0, width - (y - limit).abs()) / width;
      y = math.min(y, limit) - width * blend * blend / 4;
    }
    return y - hipHeight;
  }

  late final sway = .011 * moving * math.sin(avatar.phase - .23);
  late final _pelvicYaw = -.052 * math.cos(avatar.phase - .17) * moving;
  late final lean = -.019 * desk + .02 * math.sin(math.pi * fold);
  late final bend =
      -.19 * desk -
      .12 * math.sin(math.pi * fold) -
      (.030 + .008 * math.sin(2 * avatar.phase)) * moving;
  late final _bendCos = math.cos(bend), _bendSin = math.sin(bend);
  late final _pelvisCos = math.cos(_pelvicYaw),
      _pelvisSin = math.sin(_pelvicYaw);
  late final _torsoCos = math.cos(-_pelvicYaw * .74);
  late final _torsoSin = math.sin(-_pelvicYaw * .74);
  late final _leanRoll = .025 * moving * math.sin(avatar.phase - .42);
  late final _rollCos = math.cos(_leanRoll), _rollSin = math.sin(_leanRoll);
  CafePoint _yaw(CafePoint p, double c, double s) =>
      CafePoint(p.x * c - p.z * s, p.y, p.x * s + p.z * c);

  CafePoint pelvisNormal(CafePoint p) => _yaw(p, _pelvisCos, _pelvisSin);
  CafePoint _hipOffset(double side) =>
      pelvisNormal(CafePoint(side * .076, 0, 0)) + CafePoint(sway, 0, lean);
  CafePoint torsoNormal(CafePoint p) {
    final x = p.x * _rollCos - p.y * _rollSin;
    final y = p.x * _rollSin + p.y * _rollCos;
    return _yaw(
      CafePoint(
        x,
        y * _bendCos - p.z * _bendSin,
        y * _bendSin + p.z * _bendCos,
      ),
      _torsoCos,
      _torsoSin,
    );
  }

  CafePoint torsoPoint(CafePoint p) =>
      torsoNormal(p - const CafePoint(0, .454, 0)) +
      CafePoint(sway, .454 + bob - drop, lean);
  late final legs = [
    for (final side in [-1.0, 1.0]) _leg(side),
  ];

  late final CafeStepPair steps = (left: _step(-1), right: _step(1));

  CafeStepPose _step(double side) {
    final rightCycle = (avatar.phase / (math.pi * 2)) % 1;
    final cycle = (rightCycle + (side < 0 ? .5 : 0)) % 1;
    final swing = ((cycle - CafeBody.stance) / (1 - CafeBody.stance)).clamp(
      0.0,
      1.0,
    );
    final stance = cycle / CafeBody.stance;
    final settling = avatar.settleProgress < 1;
    final weight = settling ? avatar.settleFrom : moving;
    final liftArc = math.sin(math.pi * swing);
    const heel = .070, toe = -.118;
    // World-space contact is stationary at both ends of swing. Adding the
    // same travel term on both sides of a footfall keeps its velocity continuous.
    final z =
        CafeBody.gaitLength *
        (cycle - CafeBody.stance / 2 - _swingTravel(swing)) *
        weight;
    final lift = .023 * liftArc * liftArc * weight;
    final pitch =
        (stance < 1
            ? heel * (1 - CafeBody.ease(stance / .26)) +
                  toe * CafeBody.ease((stance - .59) / .41)
            : toe * (1 - CafeBody.ease(swing / .52)) +
                  heel * CafeBody.ease((swing - .55) / .45)) *
        weight;
    final transition = avatar.transitionSteps;
    final pose = (z: z, lift: lift, pitch: pitch);
    final previous = (side < 0 ? transition?.left : transition?.right) ?? pose;
    if (settling) {
      // Even when both soles touch, recover the trailing foot first.
      final start = cycle >= .5 ? 0.0 : .30;
      final p = CafeBody.ease((avatar.settleProgress - start) / .70);
      return (
        z: previous.z * (1 - p),
        lift:
            previous.lift * (1 - p) + .010 * math.pow(math.sin(math.pi * p), 2),
        pitch: previous.pitch * (1 - p),
      );
    }
    if (transition == null) return pose;
    final blend = avatar.stepBlend;
    return (
      z: previous.z + (z - previous.z) * blend,
      lift: previous.lift + (lift - previous.lift) * blend,
      pitch: previous.pitch + (pitch - previous.pitch) * blend,
    );
  }

  // Integrate a smooth speed ramp, cruise, then mirror it for landing.
  // This bounds swing-foot speed while preserving the planted endpoints.
  static double _swingTravel(double t) {
    const ramp = .25;
    const speed = 1 / (1 - ramp);
    if (t > 1 - ramp) return 1 - _swingTravel(1 - t);
    if (t >= ramp) return speed * (t - ramp / 2);
    final u = t / ramp;
    return ramp * speed * u * u * u * (1 - u / 2);
  }

  CafeLegPose _leg(double side) {
    final (:z, :lift, :pitch) = side < 0 ? steps.left : steps.right;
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
