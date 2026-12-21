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
  });
  final bool compact, portrait;
  final CafeAvatarMesh mesh;
  final CafeCamera actor;
  final CafeDeskContact contact;
  static const _up = CafePoint(0, 1, 0);
  static const _zero = CafePoint(0, 0, 0);

  CafePoint get origin => CafePoint(actor.position.x, 0, actor.position.z);
  CafePoint _toLocal(CafePoint p) {
    final d = p - origin;
    return CafePoint(d.dot(actor.right), d.y, -d.dot(_horizontalForward));
  }

  CafePoint get _horizontalForward =>
      CafePoint(math.sin(actor.yaw), 0, -math.cos(actor.yaw));
  CafePoint _vector(CafePoint p) =>
      actor.right * p.x + _up * p.y - _horizontalForward * p.z;

  late final List<CafeFace> faces = _build();
  // Exposed for contact geometry regression checks.
  final wristPositions = <String, CafePoint>{};

  List<CafeFace> _build() {
    final rightContact = contact.right == null
        ? null
        : _toLocal(contact.right!);
    final leftContact = contact.left == null ? null : _toLocal(contact.left!);
    final singleLeft =
        leftContact == null && rightContact != null && rightContact.x < -.13;
    final targets = <String, CafePoint?>{
      'Right': singleLeft ? null : rightContact,
      'Left': singleLeft ? rightContact : leftContact,
    };
    final hip = mesh.bone('Hips');
    final upLegY = (mesh.bone('LeftUpLeg').y + mesh.bone('RightUpLeg').y) / 2;
    final offset = CafePoint(0, .437 - upLegY, -.018);
    // Lean through the hips and spine toward the item. The seat never moves.
    final active = targets.values.nonNulls.toList();
    final target = active.isEmpty
        ? const CafePoint(0, .78, -.32)
        : active.reduce((a, b) => a + b) * (1 / active.length);
    final tilt = CafePoint(
      (target.x * .45).clamp(-.19, .19) * contact.reach,
      .56,
      -(math.max(.06, -target.z - .27).clamp(.06, .30)) * contact.reach - .035,
    );
    final body = _Motion.aim(hip, hip + offset, _up, tilt.normalized);
    final hips = _Motion.shift(offset);
    final motions = <String, _Motion>{};
    for (final name in mesh.names) {
      motions[name] = body;
    }
    motions['Hips'] = hips;

    for (final side in ['Left', 'Right']) {
      final sign = side == 'Left' ? -1.0 : 1.0;
      final top = mesh.bone('${side}UpLeg'), knee = mesh.bone('${side}Leg');
      final foot = mesh.bone('${side}Foot');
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

      final shoulder = mesh.bone('${side}Arm');
      final elbow = mesh.bone('${side}ForeArm');
      final wrist = mesh.bone('${side}Hand');
      final finger = mesh.bone('${side}HandMiddle1');
      final start = body.point(shoulder);
      final relaxed = portrait
          ? CafePoint(sign * .155, .53, -.10)
          : CafePoint(sign * .158, .785, -.315);
      final grip = targets[side];
      final handTarget = CafePoint.lerp(
        relaxed,
        grip ?? relaxed,
        grip == null ? 0 : contact.reach,
      );
      // Aim the palm along the approach, then solve the two arm bones to the wrist.
      final direction = grip == null
          ? (portrait
                    ? const CafePoint(0, -.9, -.10)
                    : const CafePoint(0, -.06, -1))
                .normalized
          : (handTarget - start + const CafePoint(0, .08, 0)).normalized;
      final desiredWrist = handTarget - direction * .067;
      final upper = (elbow - shoulder).length, lower = (wrist - elbow).length;
      final axis = (desiredWrist - start).normalized;
      final length = (desiredWrist - start).length.clamp(
        .045,
        upper + lower - .003,
      );
      final nextWrist = start + axis * length;
      final bend = CafePoint(sign * .65, -1, .25);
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
      motions['${side}ForeArm'] = _Motion.aim(
        elbow,
        nextElbow,
        wrist - elbow,
        nextWrist - nextElbow,
      );
      final palm = _Motion.aim(wrist, nextWrist, finger - wrist, direction);
      motions['${side}Hand'] = palm;
      wristPositions[side] = origin + _vector(nextWrist);
      final curl = grip == null ? .10 : .10 + contact.grip * .80;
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
          final from = mesh.bone(name), to = mesh.bone(nextName);
          final axis = previous.normal(to - from).normalized;
          final inward = palm.normal(const CafePoint(0, -1, 0));
          final rotationAxis = axis.cross(inward);
          final closed = rotationAxis.length < .01
              ? axis
              : _Motion.rotateVector(
                  axis,
                  rotationAxis.normalized,
                  curl * (digit == 'Thumb' ? .28 : .60),
                );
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
    final vertices = compact
        ? mesh.compactVertices
        : Iterable<int>.generate(mesh.positions.length);
    for (final i in vertices) {
      var position = _zero, normal = _zero;
      final p = mesh.positions[i], n = mesh.normals[i];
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
    final indices = compact ? mesh.compactIndices : mesh.indices;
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
    ];
  }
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
  static CafePoint rotateVector(CafePoint p, CafePoint axis, double angle) =>
      p * math.cos(angle) +
      axis.cross(p) * math.sin(angle) +
      axis * (axis.dot(p) * (1 - math.cos(angle)));
  CafePoint normal(CafePoint p) => x * p.x + y * p.y + z * p.z;
  CafePoint point(CafePoint p) => to + normal(p - from);
}
