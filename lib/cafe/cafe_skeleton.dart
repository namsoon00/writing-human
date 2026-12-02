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
  static const _standingFootOffset = .073;
  static const _bareFootRadii = CafePoint(.036, .026, .073);
  late final fold = CafeBody.ease(avatar.meditation);
  late final seated = CafeBody.ease(avatar.seated);
  late final bareFeet = avatar.barefoot || avatar.meditating;
  // A resting foot lies alongside the lower leg, rather than keeping the
  // raised ankle of an upright stance above the foot.
  late final bareFootCenter = CafePoint(0, -.067 + .045 * fold, -.030);
  late final moving = avatar.stride * (1 - fold) * (1 - seated);
  late final _cycle = avatar.phase / (2 * math.pi);
  late final desk = avatar.atDesk ? seated : 0.0;
  late final _stoneReach = avatar.stoneInHand == null
      ? 0.0
      : cafeHandReach(avatar.use!);
  late final drop =
      .0245 * (seated - desk) +
      (.391 - CafeBody.chairSeatHeight) * desk +
      CafeBody.meditationDrop * fold +
      .082 * _stoneReach +
      (avatar.barefoot ? .016 * (1 - fold) * (1 - desk) : 0);
  late final hipHeight =
      .517 - drop - .020 * (fold + seated * (1 - fold)) - .068 * desk;
  late final bob = _walkingBob();
  double _walkingBob() {
    if (moving <= 0) return 0;
    // Carry the hips high over the supporting foot. Keep a small amount of
    // the recorded vertical motion and lower only as far as both legs need.
    final recordedBob = CafeRecordedMotion.bob(_cycle);
    var y = hipHeight + moving * (.005 + .28 * recordedBob);
    for (final side in [-1.0, 1.0]) {
      final (:z, :lift, :pitch) = side < 0 ? steps.left : steps.right;
      final hip = _hipOffset(side);
      final dx = side * _standingFootOffset - hip.x, dz = z - hip.z;
      const reach = thigh + shin - .002;
      final limit =
          footSupport(bareFeet, pitch, 0) +
          lift +
          math.sqrt(math.max(0, reach * reach - dx * dx - dz * dz));
      final width = .012 * moving;
      final blend = math.max(0.0, width - (y - limit).abs()) / width;
      y = math.min(y, limit) - width * blend * blend / 4;
    }
    return y - hipHeight;
  }

  // Transfer weight while both feet can support the body. The shoulders
  // follow the same shift through torsoNormal rather than a separate beat.
  double _stanceLoad(double side) {
    final cycle = _footCycle(side);
    const transfer = .125;
    return CafeBody.ease(cycle / transfer) *
        CafeBody.ease((CafeRecordedMotion.stanceEnd(side) - cycle) / transfer);
  }

  late final double sway = _walkingSway();
  double _walkingSway() {
    if (moving <= 0) return 0;
    final left = _stanceLoad(-1), right = _stanceLoad(1);
    final support = (right - left) / math.max(.001, right + left);
    return (.0105 * support +
            .70 * CafeRecordedMotion.sway(_cycle) +
            avatar.turn.sway) *
        moving;
  }

  late final _pelvicYaw = CafeRecordedMotion.pelvis(_cycle) * moving;
  // Bring the pelvis between the feet as the swing foot passes the stance foot.
  late final lean =
      -.019 * desk -
      .103 * _stoneReach +
      .02 * math.sin(math.pi * fold) +
      .20 * (steps.left.z + steps.right.z) * (1 - fold) * (1 - seated);
  late final bend =
      -.19 * desk -
      .58 * _stoneReach -
      .12 * math.sin(math.pi * fold) -
      (.030 + .008 * math.sin(2 * avatar.phase)) * moving;
  late final _bendCos = math.cos(bend), _bendSin = math.sin(bend);
  late final _pelvisCos = math.cos(_pelvicYaw),
      _pelvisSin = math.sin(_pelvicYaw);
  late final _torsoYaw = -_pelvicYaw * .60 + avatar.turn.shoulderYaw * moving;
  late final _torsoCos = math.cos(_torsoYaw);
  late final _torsoSin = math.sin(_torsoYaw);
  late final _leanRoll = -.72 * sway;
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

  double _footCycle(double side) => (_cycle + (side < 0 ? .5 : 0)) % 1;

  CafeStepPose _step(double side) {
    final cycle = _footCycle(side);
    final stance = CafeRecordedMotion.stanceEnd(side);
    final swing = ((cycle - stance) / (1 - stance)).clamp(0.0, 1.0);
    final settling = avatar.settleProgress < 1;
    final weight = settling ? avatar.settleFrom : moving;
    // The rounded sole rolls around the heel at contact and the forefoot
    // at push-off. Keep the contact edge in place as the ankle moves.
    final pitch = _walkingPitch(side, cycle, stance, swing) * weight;
    final depth = bareFeet ? .093 : .108;
    final edge = pitch >= 0
        ? (bareFeet ? .038 : .065)
        : (bareFeet ? -.093 : -.112);
    final rollTravel = depth * math.sin(pitch) + edge * (1 - math.cos(pitch));
    final z =
        CafeBody.gaitLength *
            (cycle - stance / 2 - CafeRecordedMotion.swingTravel(side, swing)) *
            weight +
        rollTravel;
    final lift = CafeRecordedMotion.footLift(side, cycle, swing) * .78 * weight;
    final transition = avatar.transitionSteps;
    final pose = (z: z, lift: lift, pitch: pitch);
    final previous = (side < 0 ? transition?.left : transition?.right) ?? pose;
    if (settling) {
      // Finish the step already in the air. With both feet down, move the
      // trailing foot first and keep the other sole planted until it lands.
      final leftLift = transition?.left.lift ?? 0;
      final rightLift = transition?.right.lift ?? 0;
      final first = (leftLift - rightLift).abs() > .0001
          ? (side < 0 ? leftLift > rightLift : rightLift > leftLift)
          : cycle >= .5;
      const landing = .54;
      final progress = avatar.settleProgress;
      final p = CafeBody.ease(
        first ? progress / landing : (progress - landing) / (1 - landing),
      );
      final clearance = math.min(.009, previous.z.abs() * .14);
      return (
        z: previous.z * (1 - p),
        lift:
            previous.lift * (1 - p) +
            clearance * math.pow(math.sin(math.pi * p), 2),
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

  double _walkingPitch(double side, double cycle, double stance, double swing) {
    final grounded = cycle <= stance;
    final heel = grounded
        ? 1 - CafeBody.ease(cycle / .14)
        : CafeBody.ease((swing - .60) / .40);
    final toe = grounded
        ? CafeBody.ease((cycle - .64 * stance) / (.36 * stance))
        : 1 - CafeBody.ease(swing / .47);
    final recorded = CafeRecordedMotion.footPitch(side, cycle);
    final contact = .25 + .75 * math.max(heel, toe);
    return .64 * recorded * contact + .16 * heel - .105 * toe;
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
    var ankle = CafePoint(side * _standingFootOffset, footHeight + lift, z);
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
        side < 0 ? .077 : -.067,
        footSupport(true, 0, roll) +
            CafeBody.meditationMatTop +
            .014 * math.sin(math.pi * t),
        side < 0 ? -.250 : -.105,
      ),
      t,
    );
    final pole = CafePoint.lerp(
      const CafePoint(0, 0, -1),
      CafePoint(side, side < 0 ? -.24 : -.06, side < 0 ? -.46 : -.55),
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
    double support(CafePoint center, CafePoint radii) =>
        bottom(center.y, center.z, radii.x, radii.y, radii.z);
    final low = barefoot
        ? bottom(
            bareFootCenter.y,
            bareFootCenter.z,
            _bareFootRadii.x,
            _bareFootRadii.y,
            _bareFootRadii.z,
          )
        : avatar.character == CafeCharacter.woman
        ? math.min(
            support(_strapSoleCenter, _strapSoleRadii),
            support(_strapToeCenter, _strapToeRadii),
          )
        : math.min(
            bottom(-.091, -.025, .068, .017, .106),
            bottom(-.066, -.027, .067, .041, .100),
          );
    return .004 - low;
  }
}
