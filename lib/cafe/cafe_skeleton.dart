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

typedef CafeFootContact = ({CafePoint point, double yaw});
typedef CafeStepPose = ({
  double x,
  double z,
  double lift,
  double pitch,
  double yaw,
});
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
  late final _supported = avatar.onBench ? seated : desk;
  late final _stoneReach = avatar.stoneInHand == null
      ? 0.0
      : cafeHandReach(avatar.use!);
  late final drop =
      .0245 * (seated - _supported) +
      (.391 - CafeBody.chairSeatHeight) * _supported +
      CafeBody.meditationDrop * fold +
      .082 * _stoneReach +
      (avatar.barefoot ? .016 * (1 - fold) * (1 - _supported) : 0);
  late final hipHeight =
      .517 - drop - .020 * (fold + seated * (1 - fold)) - .068 * _supported;
  late final bob = _walkingBob();
  double _walkingBob() {
    if (moving <= 0 &&
        (avatar.restSteps == null && avatar.settleFrom == 0 ||
            seated > 0 ||
            fold > 0)) {
      return 0;
    }
    // Carry the hips high over the supporting foot. Keep a small amount of
    // the recorded vertical motion and lower only as far as both legs need.
    final recordedBob = CafeRecordedMotion.bob(_cycle);
    var y = hipHeight + moving * (.011 + .28 * recordedBob);
    for (final side in [-1.0, 1.0]) {
      final (:x, :z, :lift, :pitch, yaw: _) = side < 0
          ? steps.left
          : steps.right;
      final hip = _hipOffset(side);
      final dx = x - hip.x, dz = z - hip.z;
      const reach = thigh + shin - .002;
      final limit =
          footSupport(bareFeet, pitch, 0) +
          lift +
          math.sqrt(math.max(0, reach * reach - dx * dx - dz * dz));
      final width = math.max(.00001, .012 * moving);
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
  late final _upper = CafeRecordedMotion.upperBody(_cycle);
  late final _walkBend = (-.026 + .85 * _upper.pitch) * moving;
  late final bend =
      -.19 * desk -
      .58 * _stoneReach -
      .12 * math.sin(math.pi * fold) +
      _walkBend;
  late final _bendCos = math.cos(bend), _bendSin = math.sin(bend);
  late final _pelvisCos = math.cos(_pelvicYaw),
      _pelvisSin = math.sin(_pelvicYaw);
  late final _torsoYaw =
      _pelvicYaw + (.95 * _upper.twist + avatar.turn.shoulderYaw) * moving;
  late final _torsoCos = math.cos(_torsoYaw);
  late final _torsoSin = math.sin(_torsoYaw);
  late final _leanRoll = .78 * _upper.roll * moving - .4 * sway;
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
  // The cardigan hem rests on the pelvis, while its shoulders follow the ribs.
  // Only the walking twist is skinned. Reaching and seated poses share their
  // original torso pivot and keep their hand targets.
  double _hemWeight(double height) =>
      moving * (1 - CafeBody.ease((height - .49) / .30));
  CafePoint clothPoint(CafePoint p) {
    final top = torsoPoint(p), weight = _hemWeight(p.y);
    if (weight == 0) return top;
    final waist =
        pelvisNormal(p - const CafePoint(0, .454, 0)) +
        CafePoint(sway, .454 + bob - drop, lean);
    return CafePoint.lerp(top, waist, weight);
  }

  CafePoint clothNormal(CafePoint p, CafePoint n) {
    final top = torsoNormal(n), weight = _hemWeight(p.y);
    return weight == 0 ? top : CafePoint.lerp(top, pelvisNormal(n), weight);
  }

  // Pivot at the base of the skull. The head takes only part of the ribs'
  // rotation and keeps the small measured nod and tilt of the walking clip.
  static const _nape = CafePoint(0, .903, .004);
  late final _neckYaw =
      -.76 * _torsoYaw + avatar.turn.shoulderYaw * .30 * moving;
  late final _neckRoll = .52 * _upper.headRoll * moving - .84 * _leanRoll;
  late final _neckPitch = .58 * _upper.headPitch * moving - .78 * _walkBend;
  late final _neckYawCos = math.cos(_neckYaw), _neckYawSin = math.sin(_neckYaw);
  late final _neckRollCos = math.cos(_neckRoll),
      _neckRollSin = math.sin(_neckRoll);
  late final _neckPitchCos = math.cos(_neckPitch),
      _neckPitchSin = math.sin(_neckPitch);
  late final _neckOrigin = torsoPoint(_nape);
  CafePoint headNormal(CafePoint p) {
    if (moving == 0) return torsoNormal(p);
    final x = p.x * _neckRollCos - p.y * _neckRollSin;
    final y = p.x * _neckRollSin + p.y * _neckRollCos;
    return torsoNormal(
      _yaw(
        CafePoint(
          x,
          y * _neckPitchCos - p.z * _neckPitchSin,
          y * _neckPitchSin + p.z * _neckPitchCos,
        ),
        _neckYawCos,
        _neckYawSin,
      ),
    );
  }

  CafePoint headPoint(CafePoint p) => _neckOrigin + headNormal(p - _nape);

  late final legs = [
    for (final side in [-1.0, 1.0]) _leg(side),
  ];

  late final CafeStepPair steps = (left: _step(-1), right: _step(1));

  double _footCycle(double side) => (_cycle + (side < 0 ? .5 : 0)) % 1;

  CafeStepPose _step(double side) {
    final cycle = _footCycle(side);
    final stance = CafeRecordedMotion.stanceEnd(side);
    final swing = ((cycle - stance) / (1 - stance)).clamp(0.0, 1.0);
    final settling = avatar.settleFrom > 0 && avatar.transitionSteps != null;
    final weight = settling ? avatar.settleFrom : moving;
    // The rounded sole rolls around the heel at contact and the forefoot
    // at push-off. Keep the contact edge in place as the ankle moves.
    final pitch = _walkingPitch(side, cycle, stance, swing) * weight;
    final rollTravel = _rollTravel(pitch);
    final z =
        avatar.gaitLength *
            (cycle - stance / 2 - CafeRecordedMotion.swingTravel(side, swing)) *
            weight +
        rollTravel;
    // A small early pickup with zero slope at toe-off and heel contact.
    final pulse = 4 * swing * (1 - swing);
    final pickup = .009 * pulse * pulse * pulse * (1.4 - .8 * swing);
    final lift =
        (CafeRecordedMotion.footLift(side, cycle, swing) * .77 + pickup) *
        weight;
    final transition = avatar.transitionSteps;
    final rest = side < 0 ? avatar.restSteps?.left : avatar.restSteps?.right;
    if (!settling && moving == 0 && rest != null) return rest;
    final x = side * _standingFootOffset;
    final contact = side < 0 ? avatar.contacts.left : avatar.contacts.right;
    final grip = 1 - CafeBody.ease(swing / .42);
    final local = contact == null || grip == 0
        ? null
        : avatar._local(contact.point);
    final twist = contact == null
        ? 0.0
        : ((contact.yaw - avatar.yaw + math.pi) % (2 * math.pi) - math.pi)
                  .clamp(-.38, .38) *
              grip;
    final rollX = -rollTravel * math.sin(twist);
    final rollZ = rollTravel * math.cos(twist);
    // Cap corrections on sharp reversals so feet cannot cross or overreach.
    final pose = (
      x:
          x +
          (local == null
              ? 0.0
              : (local.x + rollX - x).clamp(-.043, .043) * grip),
      z:
          z +
          (local == null
              ? 0.0
              : (local.z + rollZ - z).clamp(-.070, .070) * grip),
      lift: lift,
      pitch: pitch,
      yaw: twist,
    );
    final previous = (side < 0 ? transition?.left : transition?.right) ?? pose;
    if (settling) {
      final other = (side < 0 ? transition?.right : transition?.left)!;
      final landing = previous.lift > .0001;
      final p = CafeBody.ease(avatar.settleProgress / (landing ? .54 : .66));
      final priorRoll = _rollTravel(previous.pitch);
      final angle = previous.pitch * (1 - p);
      final rollDelta = _rollTravel(angle) - priorRoll;
      // Lower the swinging foot near the planted one. If braking left a
      // pronounced split, take one short catch-up step with the trailing foot.
      double flatZ(CafeStepPose foot, CafeStepPose partner) => foot.lift > .0001
          ? (partner.z - .055).clamp(-.11, .09)
          : foot.z +
                (_rollTravel(0) - _rollTravel(foot.pitch)) * math.cos(foot.yaw);
      final frontZ = flatZ(other, previous);
      final endZ = flatZ(previous, other);
      final wideStance = endZ - frontZ > .165;
      final recovery = !wideStance
          ? 0.0
          : avatar.settleProgress == 1
          ? 1.0
          : CafeBody.ease((avatar.settleProgress - .66) / .34);
      final liftArc =
          .014 * math.pow(4 * recovery * (1 - recovery), 2).toDouble();
      return (
        yaw: previous.yaw * (1 - (landing ? p : recovery)),
        x: landing
            ? previous.x + (x - previous.x) * p
            : previous.x - rollDelta * math.sin(previous.yaw),
        z:
            (landing
                ? previous.z + (endZ - previous.z) * p
                : previous.z + rollDelta * math.cos(previous.yaw)) -
            (wideStance ? (endZ - frontZ - .085) * recovery : 0),
        lift: previous.lift * (1 - p) + liftArc,
        pitch: angle,
      );
    }
    if (transition == null) return pose;
    final blend = avatar.stepBlend;
    return (
      yaw: previous.yaw + (pose.yaw - previous.yaw) * blend,
      x: previous.x + (pose.x - previous.x) * blend,
      z: previous.z + (pose.z - previous.z) * blend,
      lift: previous.lift + (lift - previous.lift) * blend,
      pitch: previous.pitch + (pitch - previous.pitch) * blend,
    );
  }

  CafePoint groundContact(double side) {
    final step = side < 0 ? steps.left : steps.right;
    final roll = _rollTravel(step.pitch);
    return avatar.origin +
        avatar._rotate(
          CafePoint(
            step.x + roll * math.sin(step.yaw),
            0,
            step.z - roll * math.cos(step.yaw),
          ),
        );
  }

  double _rollTravel(double pitch) {
    final depth = bareFeet ? .093 : .108;
    final edge = pitch >= 0
        ? (bareFeet ? .038 : .065)
        : (bareFeet ? -.093 : -.112);
    return depth * math.sin(pitch) + edge * (1 - math.cos(pitch));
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
    final (:x, :z, :lift, :pitch, :yaw) = side < 0 ? steps.left : steps.right;
    // The nearer shin moves first when folding, leaving the far foot room
    // to pass behind it. Both soles turn inward onto their outside edges.
    final t = CafeBody.ease((avatar.meditation - (side < 0 ? 0 : .10)) / .90);
    final footYaw = yaw * (1 - t) * (1 - seated) - side * 1.39 * t;
    final roll = -side * .86 * t;
    final footHeight = footSupport(bareFeet, pitch, roll);
    final hip = _hipOffset(side) + CafePoint(0, hipHeight + bob, 0);
    var ankle = CafePoint(x, footHeight + lift, z);
    ankle = CafePoint.lerp(
      ankle,
      CafePoint(
        side * (.087 + .009 * _supported),
        footHeight,
        -.125 - (side < 0 ? .078 : .059) * _supported,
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
