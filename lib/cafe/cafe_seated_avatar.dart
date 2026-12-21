import 'dart:math' as math;
import 'dart:ui';

import 'cafe_avatar.dart';
import 'cafe_avatar_mesh.dart';
import 'cafe_camera.dart';
import 'cafe_world.dart';

/// A skinned seated Meshy avatar. Its roots are the chair and prop contacts,
/// independent of the observer's camera and the saved room layout.
class CafeSeatedAvatar {
  CafeSeatedAvatar(
    this.mesh,
    this.actor,
    this.contact, {
    this.compact = false,
    this.portrait = false,
    this.firstPerson = false,
  });
  final bool compact, portrait, firstPerson;
  final CafeAvatarMesh mesh;
  final CafeCamera actor;
  final CafeDeskContact contact;
  double get _scale => portrait ? 1 : 1.16;
  CafePoint _bone(String name) => mesh.bone(name) * _scale;
  static const _up = CafePoint(0, 1, 0);
  static const _zero = CafePoint(0, 0, 0);

  CafePoint get origin => CafePoint(actor.position.x, 0, actor.position.z);
  CafePoint _toLocal(CafePoint p) {
    final d = p - origin;
    return CafePoint(d.dot(actor.right), d.y, -d.dot(_horizontalForward));
  }

  CafePoint get _horizontalForward =>
      CafePoint(math.sin(actor.yaw), 0, -math.cos(actor.yaw));
  CafePoint _localVector(CafePoint p) =>
      CafePoint(p.dot(actor.right), p.y, -p.dot(_horizontalForward));

  CafePoint _vector(CafePoint p) =>
      actor.right * p.x + _up * p.y - _horizontalForward * p.z;

  late final List<CafeFace> faces = _build();
  // Exposed for contact geometry regression checks.
  final wristPositions = <String, CafePoint>{};
  final palmPositions = <String, CafePoint>{};

  List<CafeFace> _build() {
    final targets = {'Right': contact.right, 'Left': contact.left};
    final hip = _bone('Hips');
    final upLegY = (_bone('LeftUpLeg').y + _bone('RightUpLeg').y) / 2;
    final offset = CafePoint(0, .452 - upLegY, -.018);
    // Lean through the hips and spine toward the item. The seat never moves.
    final active = targets.values.nonNulls.where((hand) => hand.reach > .001);
    final totalReach = active.fold(0.0, (sum, hand) => sum + hand.reach);
    final target = totalReach == 0
        ? const CafePoint(0, .78, -.32)
        : active.fold(
                _zero,
                (sum, hand) => sum + _toLocal(hand.point) * hand.reach,
              ) *
              (1 / totalReach);
    final tilt = CafePoint(
      (target.x * .72).clamp(-.28, .28) * contact.reach,
      .56,
      -(math.max(.04, -target.z - .15).clamp(.04, .58)) * contact.reach - .035,
    );
    final body = _Motion.aim(hip, hip + offset, _up, tilt.normalized);
    final hips = _Motion.shift(offset);
    final motions = <String, _Motion>{};
    final sleeves = <CafeFace>[];
    if (firstPerson) {
      // Cover the bind-mesh waist seam beneath the camera while preserving
      // the original seated legs and their fabric.
      sleeves.addAll(
        CafeAvatar.deskHem(
          center: origin + _vector(CafePoint(0, .64, .16)),
          woman: mesh.name == 'woman',
          compact: compact,
        ),
      );
    }

    for (final name in mesh.names) {
      motions[name] = body;
    }
    motions['Hips'] = hips;
    // The spine inclines while reaching; the neck compensates so the person
    // looks at the vessel instead of burying the face into the arm.
    final neck = _bone('Neck');
    final neckAim = CafePoint(tilt.x * .35, .56, tilt.z * .40 - .045);
    final headMotion = _Motion.aim(neck, body.point(neck), _up, neckAim);
    for (final name in ['Neck', 'Head', 'HeadTop_End', 'headfront']) {
      if (mesh.boneIndices.containsKey(name)) motions[name] = headMotion;
    }

    for (final side in ['Left', 'Right']) {
      final sign = side == 'Left' ? -1.0 : 1.0;
      final top = _bone('${side}UpLeg'), knee = _bone('${side}Leg');
      final foot = _bone('${side}Foot');
      final thighLength = (knee - top).length,
          shinLength = (foot - knee).length;
      final thigh = top + offset + CafePoint(sign * .042, 0, 0);
      final kneeY = foot.y + shinLength * .94;
      final kneeZ = -math.sqrt(
        math.max(
          .025,
          thighLength * thighLength - math.pow(kneeY - thigh.y, 2),
        ),
      );
      final nextKnee = thigh + CafePoint(sign * .014, kneeY - thigh.y, kneeZ);
      final ankle = CafePoint(
        nextKnee.x,
        foot.y,
        nextKnee.z + shinLength * .34,
      );
      motions['${side}UpLeg'] = _Motion.aim(
        top,
        thigh,
        knee - top,
        nextKnee - thigh,
      );
      motions['${side}Leg'] = _Motion.aim(
        knee,
        nextKnee,
        foot - knee,
        ankle - nextKnee,
      );
      final sole = _Motion.shift(ankle - foot);
      for (final name in mesh.names.where(
        (name) =>
            name.startsWith('${side}Foot') || name.startsWith('${side}Toe'),
      )) {
        motions[name] = sole;
      }

      final shoulder = _bone('${side}Arm');
      final elbow = _bone('${side}ForeArm');
      final wrist = _bone('${side}Hand');
      final finger = _bone('${side}HandMiddle1');
      final grip = targets[side];
      final shoulderRest = body.point(shoulder);
      final start = grip == null
          ? shoulderRest
          : shoulderRest +
                (_toLocal(grip.point) - shoulderRest).normalized *
                    (.038 * grip.reach);
      final relaxed = portrait
          ? CafePoint(sign * .155, .53, -.10)
          : firstPerson
          ? CafePoint(sign * .198, .787, -.255)
          : CafePoint(sign * .158, .785, -.315);
      final reach = grip?.reach ?? 0;
      final close = grip?.grip ?? 0;
      final idleDirection = portrait
          ? const CafePoint(0, -.9, -.10)
          : const CafePoint(0, -.06, -1);
      final idleNormal = portrait
          ? CafePoint(-sign, 0, 0)
          : const CafePoint(0, -1, 0);
      final palmLength = (finger - wrist).length;
      final targetPoint = grip == null ? relaxed : _toLocal(grip.point);
      final propNormal = grip == null ? idleNormal : _localVector(grip.normal);
      final normal = _turnTowards(
        idleNormal,
        propNormal,
        reach,
        CafePoint(sign, 0, 0),
      );
      final approach = (targetPoint - start).normalized;
      // Orient the fingers within the palm plane, following the approach of
      // the forearm. The prop supplies the roll, especially as it tilts.
      final requested = grip == null
          ? idleDirection
          : _localVector(grip.direction);
      final guideWeight =
          .42 * (requested.normalized.dot(approach) / .55).clamp(0.0, 1.0);
      final activeDirection = _inPlane(
        CafePoint.lerp(approach, requested.normalized, guideWeight),
        propNormal,
        idleDirection,
      );
      final direction = _inPlane(
        _turnTowards(idleDirection, activeDirection, reach, _up),
        normal,
        idleDirection,
      );
      final palmNormal = _inPlane(normal, direction, idleNormal);
      // The contact is where the fingers close, slightly in front of the
      // palm. Keep the palm outside the vessel rather than inside its mesh.
      final standoff = switch (grip?.style) {
        CafeDeskGrip.handle => .025,
        CafeDeskGrip.cup => .025,
        CafeDeskGrip.pinch => .014,
        CafeDeskGrip.support => .012,
        _ => .004,
      };
      final handleOffset = grip?.style == CafeDeskGrip.pinch ? .99 : .84;
      final desiredWrist = CafePoint.lerp(
        relaxed - idleDirection.normalized * (palmLength * .68),
        targetPoint -
            palmNormal * standoff -
            direction * (palmLength * handleOffset),
        reach,
      );
      final upper = (elbow - shoulder).length, lower = (wrist - elbow).length;
      final axis = (desiredWrist - start).normalized;
      final length = (desiredWrist - start).length.clamp(
        .045,
        upper + lower - .003,
      );
      final nextWrist = start + axis * length;
      final bend = CafePoint(sign * .35, -1, .22);
      final perpendicular = (bend - axis * bend.dot(axis)).normalized;
      final along =
          (upper * upper - lower * lower + length * length) / (2 * length);
      final nextElbow =
          start +
          axis * along +
          perpendicular * math.sqrt(math.max(0, upper * upper - along * along));
      motions['${side}Arm'] = _Motion.aim(
        shoulder,
        start,
        elbow - shoulder,
        nextElbow - start,
      );
      final forearm = (nextWrist - nextElbow).normalized;
      final wristAngle = math.acos(forearm.dot(direction).clamp(-1.0, 1.0));
      // Limit extreme resting wrist bends and blend the limit away while
      // taking hold of the actual vessel.
      final limit = .92 + reach * .42;
      final palmDirection = wristAngle > limit
          ? _turnTowards(forearm, direction, limit / wristAngle, palmNormal)
          : direction;
      final palm = _Motion.orient(
        wrist,
        nextWrist,
        finger - wrist,
        const CafePoint(0, -1, 0),
        palmDirection,
        _inPlane(palmNormal, palmDirection, idleNormal),
      );
      // Align the sleeve/forearm with the hand's roll, so a tilted mug
      // doesn't appear to twist the wrist through a stationary cuff.
      motions['${side}ForeArm'] = _Motion.orient(
        elbow,
        nextElbow,
        wrist - elbow,
        const CafePoint(0, -1, 0),
        forearm,
        _inPlane(palmNormal, forearm, const CafePoint(0, -1, 0)),
      );
      motions['${side}Hand'] = palm;
      wristPositions[side] = origin + _vector(nextWrist);
      if (firstPerson) {
        // The part of the sleeve nearest the shoulder begins below and
        // behind the observer. The real elbow and wrist remain attached.
        final sleeveStart = CafePoint(sign * .20, .66, .17);
        sleeves.addAll(
          CafeAvatar.deskSleeve(
            start: origin + _vector(sleeveStart),
            elbow: origin + _vector(nextElbow),
            wrist: origin + _vector(nextWrist),
            handDirection: _vector(palmDirection),
            woman: mesh.name == 'woman',
            compact: compact,
          ),
        );
      }
      palmPositions[side] =
          origin + _vector(nextWrist + palmDirection * palmLength * .68);
      for (final digit in ['Thumb', 'Index', 'Middle', 'Ring', 'Pinky']) {
        final prefix = '${side}Hand$digit';
        var previous = palm;
        for (var j = 1; j <= 4; j++) {
          final name = '$prefix$j', nextName = '$prefix${j + 1}';
          if (!mesh.boneIndices.containsKey(name)) continue;
          if (!mesh.boneIndices.containsKey(nextName)) {
            motions[name] = previous;
            continue;
          }
          final from = _bone(name), to = _bone(nextName);
          final axis = previous.normal(to - from).normalized;
          // Each joint curls toward its own palm. For a pinch, thumb
          // opposition and the index do the holding; the other fingers rest.
          final thumb = digit == 'Thumb';
          final holding = thumb || digit == 'Index' || digit == 'Middle';
          final strength = switch (grip?.style) {
            CafeDeskGrip.handle => switch (digit) {
              'Index' => .88,
              'Middle' => 1.0,
              'Ring' => 1.15,
              'Pinky' => 1.24,
              _ => .95,
            },
            CafeDeskGrip.cup => thumb ? .42 : .85,
            CafeDeskGrip.pinch =>
              thumb
                  ? 1.04
                  : holding
                  ? .88
                  : .52,
            CafeDeskGrip.support => thumb ? .5 : .35,
            _ => .15,
          };
          final restingCurl = switch (digit) {
            'Index' => .09,
            'Middle' => .13,
            'Ring' => .17,
            'Pinky' => .21,
            _ => .07,
          };
          final curl =
              [.38, .76, .48][j - 1] * close * strength +
              restingCurl * (1 - .70 * close);
          final inward = thumb
              ? (palmNormal * (grip?.style == CafeDeskGrip.cup ? .12 : .65) +
                        direction * .18 +
                        (palm.point(_bone('${side}HandIndex1')) -
                                    palm.point(from))
                                .normalized *
                            .7)
                    .normalized
              : palmNormal;
          final rotationAxis = axis.cross(inward);
          var closed = rotationAxis.length < .01
              ? axis
              : _Motion.rotateVector(
                  axis,
                  rotationAxis.normalized,
                  curl * (thumb ? .72 : 1),
                );
          if (grip?.style == CafeDeskGrip.pinch &&
              (thumb || digit == 'Index') &&
              close > 0) {
            // The two fingertips approach opposite sides of the pen/knob.
            // Apply a bounded correction as contact closes, while preserving
            // the original finger bone lengths and the resting pose.
            final pad = targetPoint + palmNormal * (thumb ? -.005 : .005);
            final toward = pad - previous.point(from);
            if (toward.length > .005) {
              final angle = math.acos(
                closed.dot(toward.normalized).clamp(-1.0, 1.0),
              );
              closed = _turnTowards(
                closed,
                toward,
                close * (.26 + .10 * j) * (angle > .85 ? .85 / angle : 1),
                palmNormal,
              );
            }
          }
          final next = _Motion.aim(
            from,
            previous.point(from),
            to - from,
            closed,
          );
          motions[name] = next;
          previous = next;
        }
      }
    }
    final ordered = [for (final name in mesh.names) motions[name] ?? body];
    final points = List<CafePoint>.filled(mesh.positions.length, _zero);
    final normals = List<CafePoint>.filled(mesh.positions.length, _zero);
    final vertices = firstPerson
        ? (compact ? mesh.compactFirstPersonVertices : mesh.firstPersonVertices)
        : compact
        ? mesh.compactVertices
        : Iterable<int>.generate(mesh.positions.length);
    for (final i in vertices) {
      var position = _zero, normal = _zero;
      final p = mesh.positions[i] * _scale, n = mesh.normals[i];
      for (var k = i * 4; k < i * 4 + 4; k++) {
        final weight = mesh.weights[k];
        if (weight <= 0) continue;
        final transform = ordered[mesh.joints[k]];
        position += transform.point(p) * weight;
        normal += transform.normal(n) * weight;
      }
      points[i] = origin + _vector(position);
      normals[i] = _vector(normal).normalized;
    }
    final indices = firstPerson
        ? (compact ? mesh.compactFirstPersonIndices : mesh.firstPersonIndices)
        : compact
        ? mesh.compactIndices
        : mesh.indices;
    return [
      for (var i = 0; i < indices.length; i += 3)
        CafeFace(
          [for (var k = i; k < i + 3; k++) points[indices[k]]],
          const Color(0xffffffff),
          objectId: CafeAvatar.id,
          part: 'avatar.meshy.${mesh.name}',
          modelMaterial: true,
          textureCoordinates: [
            for (var k = i; k < i + 3; k++) mesh.uv[indices[k]],
          ],
          vertexNormals: [for (var k = i; k < i + 3; k++) normals[indices[k]]],
        ),
      ...sleeves,
    ];
  }
}

// Project onto the desired plane using a stable alternate axis at the
// singularities. Unlike a shortest-arc aim, these frames control palm roll.
CafePoint _inPlane(CafePoint value, CafePoint normal, CafePoint fallback) {
  final n = normal.normalized;
  final projected = value - n * value.dot(n);
  if (projected.length > .0001) return projected.normalized;
  final other = fallback - n * fallback.dot(n);
  if (other.length > .0001) return other.normalized;
  return n
      .cross(
        n.x.abs() < .8 ? const CafePoint(1, 0, 0) : const CafePoint(0, 0, 1),
      )
      .normalized;
}

CafePoint _turnTowards(CafePoint a, CafePoint b, double t, CafePoint fallback) {
  final from = a.normalized, to = b.normalized;
  final dot = from.dot(to).clamp(-1.0, 1.0);
  if (dot > .9999) return from;
  final cross = from.cross(to);
  final axis = cross.length < .001
      ? from
            .cross(_inPlane(fallback, from, const CafePoint(0, 0, 1)))
            .normalized
      : cross.normalized;
  return _Motion.rotateVector(from, axis, math.acos(dot) * t);
}

/// A rigid rotation and translation for a skin joint, with no bone stretching.
class _Motion {
  const _Motion(this.from, this.to, this.x, this.y, this.z);
  final CafePoint from, to, x, y, z;
  static const _x = CafePoint(1, 0, 0),
      _y = CafePoint(0, 1, 0),
      _z = CafePoint(0, 0, 1);
  factory _Motion.shift(CafePoint offset) =>
      _Motion(const CafePoint(0, 0, 0), offset, _x, _y, _z);
  factory _Motion.aim(
    CafePoint from,
    CafePoint to,
    CafePoint source,
    CafePoint target,
  ) {
    final a = source.normalized, b = target.normalized;
    var cross = a.cross(b);
    final dot = a.dot(b).clamp(-1.0, 1.0);
    if (cross.length < 1e-7) {
      if (dot > 0) return _Motion(from, to, _x, _y, _z);
      cross = a.cross(a.y.abs() > .8 ? _x : _y);
    }
    final axis = cross.normalized, angle = math.acos(dot);
    return _Motion(
      from,
      to,
      rotateVector(_x, axis, angle),
      rotateVector(_y, axis, angle),
      rotateVector(_z, axis, angle),
    );
  }
  factory _Motion.orient(
    CafePoint from,
    CafePoint to,
    CafePoint bindDirection,
    CafePoint bindNormal,
    CafePoint direction,
    CafePoint normal,
  ) {
    final a = bindDirection.normalized;
    final b = _inPlane(bindNormal, a, _y);
    final c = a.cross(b).normalized;
    final u = direction.normalized;
    final v = _inPlane(normal, u, _y);
    final w = u.cross(v).normalized;
    CafePoint rotate(CafePoint p) => u * p.dot(a) + v * p.dot(b) + w * p.dot(c);
    return _Motion(from, to, rotate(_x), rotate(_y), rotate(_z));
  }
  static CafePoint rotateVector(CafePoint p, CafePoint axis, double angle) =>
      p * math.cos(angle) +
      axis.cross(p) * math.sin(angle) +
      axis * (axis.dot(p) * (1 - math.cos(angle)));
  CafePoint normal(CafePoint p) => x * p.x + y * p.y + z * p.z;
  CafePoint point(CafePoint p) => to + normal(p - from);
}
