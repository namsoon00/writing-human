import 'dart:math' as math;
import 'dart:ui';
import 'cafe_camera.dart';
import 'cafe_world.dart';
import 'cafe_body.dart';

class _CameraBlock {
  const _CameraBlock(this.bounds, this.height);
  final Rect bounds;
  final double height;
}

final _cameraBlocks = Expando<List<_CameraBlock>>();
const _yardClearance = .68;
const _roomClearance = .38;

/// The observer can cross the genuinely open bay into the connected room.
/// The walking capsule is narrower than the area available to the observer.
bool cafeCameraWithinRoom(CafeWorld world, CafePoint p) {
  if (world.walkBounds.inflate(.12).contains(Offset(p.x, p.z))) return true;
  return world.courtyard
      ? p.x.abs() < 1.9 && p.z > 2.8 && p.z < 6.0
      : p.z.abs() < 1.9 && p.x < -4.15 && p.x > -6.7;
}

List<_CameraBlock> _blocks(CafeWorld world) => _cameraBlocks[world] ??= () {
  final owners = <Rect, CafeObject>{};
  for (final object in world.objects.values) {
    for (final rect in object.ownedObstacles) {
      final other = owners[rect];
      if (other == null ||
          other.ownedObstacles.length > object.ownedObstacles.length) {
        owners[rect] = object;
      }
    }
  }
  final heights = <String, double>{};
  final byCell = <(int, int), List<CafeFace>>{};
  for (final face in world.faces) {
    if (face.layer != 2 || face.center.y > 2.5) continue;
    final center = face.center;
    (byCell[(center.x.floor(), center.z.floor())] ??= []).add(face);
  }

  double height(Iterable<CafeFace> faces) {
    var top = 0.0;
    for (final face in faces) {
      for (final p in face.points) {
        top = math.max(top, p.y);
      }
    }
    return top;
  }

  return [
    for (final rect in world.obstacles)
      if (owners[rect] case final owner?)
        _CameraBlock(
          // The grass has a generous walking margin around the trunk. The
          // camera can pass a little closer to the actual wood.
          owner.id.startsWith('garden.canopy.')
              ? rect.deflate(.10)
              : rect.inflate(.09),
          heights.putIfAbsent(owner.id, () {
            final top = height(world.facesForObject(owner.id));
            return top > 0 ? top : 3.1;
          }),
        )
      else
        _CameraBlock(rect.inflate(.09), () {
          final area = rect.inflate(.08);
          final top = height([
            for (var x = area.left.floor(); x <= area.right.floor(); x++)
              for (var z = area.top.floor(); z <= area.bottom.floor(); z++)
                for (final face in byCell[(x, z)] ?? const <CafeFace>[])
                  if (area.contains(Offset(face.center.x, face.center.z))) face,
          ]);
          return top > 0 ? top : 3.1;
        }()),
  ];
}();

// Exact contact with the camera blocker avoids jumping through 5 cm intervals
// as the camera passes a desk, a tree trunk or the lip of a wall.
double _limitBoom(
  CafePoint start,
  CafePoint delta,
  _CameraBlock block,
  double end, {
  double from = 0,
}) {
  var near = from, far = end;
  bool clip(double origin, double speed, double low, double high) {
    if (speed.abs() < 1e-9) return origin >= low && origin <= high;
    final a = (low - origin) / speed, b = (high - origin) / speed;
    near = math.max(near, math.min(a, b));
    far = math.min(far, math.max(a, b));
    return near <= far;
  }

  final r = block.bounds;
  if (!clip(start.x, delta.x, r.left, r.right) ||
      !clip(start.z, delta.z, r.top, r.bottom) ||
      !clip(start.y, delta.y, double.negativeInfinity, block.height + .08)) {
    return end;
  }
  return math.max(0, near - .018);
}

// Begin shortening the outdoor boom before it grazes a trunk or a wall.
// The collision clip still takes precedence for points inside a blocker.
double _softBoom(
  CafePoint start,
  CafePoint delta,
  _CameraBlock block,
  double length,
  double limit, {
  double clearance = _yardClearance,
  double ramp = 0,
}) {
  const step = .10;
  // Keep the wide side clearance around trees, without shortening the view
  // over a low bench that is already safely below the ascending camera.
  const verticalClearance = .16;
  final r = block.bounds;
  if (delta.y >= 0 && start.y >= block.height + .08 + verticalClearance) {
    return limit;
  }
  final endX = start.x + delta.x * (limit + step);
  final endZ = start.z + delta.z * (limit + step);
  if (math.max(start.x, endX) <= r.left - clearance ||
      math.min(start.x, endX) >= r.right + clearance ||
      math.max(start.z, endZ) <= r.top - clearance ||
      math.min(start.z, endZ) >= r.bottom + clearance) {
    return limit;
  }
  for (var d = step; d < limit + step; d += step) {
    final height = start.y + delta.y * d - block.height - .08;
    if (height >= verticalClearance) continue;
    final x = start.x + delta.x * d, z = start.z + delta.z * d;
    final dx = math.max(0.0, math.max(r.left - x, x - r.right));
    final dz = math.max(0.0, math.max(r.top - z, z - r.bottom));
    final dy = math.max(0.0, height) * (clearance / verticalClearance);
    final separation = dx * dx + dz * dz + dy * dy;
    if (separation >= clearance * clearance) continue;
    final weight = 1 - CafeBody.ease(math.sqrt(separation) / clearance);
    // Props by the actor can be close to the start of the boom even when
    // the eye is moving away from them. Ramp that near-field influence.
    final influence = ramp == 0 ? weight : weight * CafeBody.ease(d / ramp);
    limit = math.min(limit, length - (length - d) * influence);
  }
  return limit;
}

double _roomBoundary(CafePoint focus, CafePoint delta, Rect bounds) {
  double exit(double start, double speed, double low, double high) =>
      speed.abs() < 1e-9
      ? double.infinity
      : ((speed > 0 ? high : low) - start) / speed;
  return math.min(
    exit(focus.x, delta.x, bounds.left, bounds.right),
    exit(focus.z, delta.z, bounds.top, bounds.bottom),
  );
}

/// Observer only: path finding and reach continue to use the actor's eye.
CafeCamera cafeChaseCamera(
  CafeCamera actor,
  CafeWorld world, {
  double hands = 0,
  CafeCamera? bench,
  bool deskTransfer = false,
  double? bodyYaw,
  bool manualOrbit = false,
}) {
  final seated = CafeBody.seated(actor);
  final floor = CafeBody.meditation(actor);
  final standingInYard = world.courtyard && seated == 0 && hands == 0;
  // Preserve the window-side shoulder as the camera comes through the door.
  final shoulderWeight = standingInYard
      ? 1 -
            CafeBody.ease(
              (world.doorDistance(actor.position).abs() - 2.4) / 1.1,
            )
      : 1.0;
  final shoulder =
      actor.right *
      ((.13 + seated * .13 - floor * .21 + hands * .20) * shoulderWeight);
  final offset = bench == null ? shoulder : const CafePoint(0, 0, 0);
  final rawFocus = CafePoint(
    actor.position.x + offset.x,
    (.70 + seated * .035) * (1 - floor) + .45 * floor,
    actor.position.z + offset.z,
  );
  // As the avatar settles on the mat, orbit far enough around to frame
  // the crossed legs without taking control of the user's drag.
  var yaw =
      actor.yaw -
      hands * .85 +
      (deskTransfer ? 0 : seated * (1 - floor) * .42) +
      (math.pi - .63) * CafeBody.ease(floor);
  // Keep a little room for a drag, while the walking figure and the path
  // ahead stay in view even when its body turns away from the input heading.
  final rear = bodyYaw != null && seated == 0 && hands == 0 && bench == null;
  if (rear && !manualOrbit) {
    yaw = bodyYaw + math.sin(yaw - bodyYaw) * .32;
  }
  // Standing and walking share a higher view so stopping doesn't move
  // the camera. Settle into the closer framing when sitting or holding an item.
  final raiseGaze = CafeBody.ease(actor.pitch / .60);
  final lowerGaze = (-actor.pitch / .72).clamp(0.0, 1.0);
  final walkingTilt =
      .23 * (1 - seated) * (1 - hands) * (1 - raiseGaze) * (1 - lowerGaze);
  var pitch =
      (actor.pitch * .42 - .27 - seated * .055 - floor * .055 - walkingTilt)
          .clamp(-.66, .07);
  if (bench != null) {
    // The backrest is between a normal chase camera and the avatar. Keep
    // the seated orbit on the open side so the feet and seat remain visible.
    final turn = (actor.yaw - bench.yaw + math.pi) % (2 * math.pi) - math.pi;
    yaw = bench.yaw + math.pi + .26 + turn.clamp(-.55, .55);
    pitch = (actor.pitch * .32 - .31).clamp(-.56, -.29);
  }
  if (rear) {
    // Preserve the default rear framing at eye level and give a deliberate
    // drag room to look towards the horizon or down at the path.
    pitch = manualOrbit
        ? pitch + (actor.pitch + .10) * .32
        : math.min(-.43, pitch);
    pitch = pitch.clamp(-.78, .13);
  }
  final bounds = world.walkBounds.inflate(.11);
  final focus = world.inDoorway(rawFocus)
      ? rawFocus
      : CafePoint(
          rawFocus.x.clamp(bounds.left + .02, bounds.right - .02),
          rawFocus.y,
          rawFocus.z.clamp(bounds.top + .02, bounds.bottom - .02),
        );
  var direction = CafeCamera(position: focus, yaw: yaw, pitch: pitch).forward;
  const reach = 2.25;
  final nearDoor = world.doorWithinReach(focus, reach + .12);
  final linkedFocus = world.linkedPoint(focus);
  // Either room can contain the observer while the actor passes the door.
  // Use the same nearby geometry on both sides of that change of coordinates.
  List<_CameraBlock> nearby(CafeWorld room, CafePoint origin) {
    final margin = reach + (standingInYard ? _yardClearance : _roomClearance);
    final start = Offset(origin.x, origin.z);
    return [
      for (final block in _blocks(room))
        if (origin.x >= block.bounds.left - margin &&
            origin.x < block.bounds.right + margin &&
            origin.z >= block.bounds.top - margin &&
            origin.z < block.bounds.bottom + margin &&
            !block.bounds.contains(start))
          block,
    ];
  }

  final obstacles = nearby(world, focus);
  final linkedObstacles = nearDoor
      ? nearby(world.linkedWorld, linkedFocus)
      : const <_CameraBlock>[];
  final localBounds = world.walkBounds.inflate(.12);
  final linkedBounds = world.linkedWorld.walkBounds.inflate(.12);
  // The actor can change rooms before the observer crosses the doorway.
  // Keep the same lift on both sides until the camera is out in the yard.
  final openYardWeight = world.courtyard
      ? CafeBody.ease((world.doorDistance(focus).abs() - .55) / 1.0)
      : 0.0;

  final orbitAtBay = rear && manualOrbit && nearDoor;
  CafeCamera frame(double distance) {
    final eye = focus - direction * distance;
    // A short boom can put the near plane inside the avatar's head. Rise
    // above it without moving the eye sideways into the blocking furniture.
    final liftStart = orbitAtBay ? .70 : 1.10 - .50 * openYardWeight;
    final liftRange = .52 + .42 * openYardWeight;
    final liftWeight = 1 - CafeBody.ease((distance - liftStart) / liftRange);
    final headClearance =
        math.max(0.0, 1.89 - .35 * openYardWeight - eye.y) * liftWeight;
    final overhead = world.courtyard ? 0.0 : 1 - CafeBody.ease(distance / .74);
    final lift = math.max(headClearance, (2.59 - eye.y) * overhead);
    final position = CafePoint(eye.x, eye.y + lift, eye.z);
    return CafeCamera(
      position: position,
      yaw: yaw,
      pitch: lift == 0
          ? pitch
          : math.atan2(
              focus.y - position.y,
              math.max(.06, math.cos(pitch) * distance),
            ),
      // Leave a little more of the path visible without changing seats or
      // exaggerating the perspective when a wall shortens the boom.
      lens: ((position - focus).length / (rear ? 2.76 : 2.6 - floor * .30))
          .clamp(.10, 1.0),
    );
  }

  double boom(CafePoint axis) {
    final delta = axis * -1;
    var limit = reach;
    if (!nearDoor) {
      limit = math.min(
        limit,
        _roomBoundary(focus, delta, localBounds.deflate(.012)),
      );
    }
    for (final block in obstacles) {
      limit = _limitBoom(focus, delta, block, limit);
      if (!nearDoor) {
        limit = _softBoom(
          focus,
          delta,
          block,
          reach,
          limit,
          clearance: _roomClearance,
          ramp: .65,
        );
      }
    }
    if (!nearDoor) return math.max(0, limit);
    final linkedDelta = world.linkedPoint(focus + delta) - linkedFocus;
    for (final block in linkedObstacles) {
      limit = _limitBoom(linkedFocus, linkedDelta, block, limit);
    }
    final start = world.doorDistance(focus),
        end = world.doorDistance(focus + delta * limit);
    if ((start > 0) != (end > 0)) {
      final contact = limit * start / (start - end);
      if (!world.inDoorway(focus + delta * contact)) limit = contact;
    }
    for (var d = .05; d <= limit; d += .05) {
      final p = focus + delta * d;
      if (world.inDoorway(p)) continue;
      final across = world.doorDistance(p) > 0;
      final point = across ? world.linkedPoint(p) : p;
      if (!(across ? linkedBounds : localBounds).contains(
        Offset(point.x, point.z),
      )) {
        return d - .05;
      }
    }
    return limit;
  }

  // Keep the requested heading on either side of a tree. Ease into a
  // higher view when the camera needs to shorten its approach.
  final openYard = standingInYard && !nearDoor;
  if (openYard) {
    final yardBounds = localBounds.deflate(.015);
    double yardBoom(CafePoint forward) {
      final delta = forward * -1;
      var distance = math.min(reach, _roomBoundary(focus, delta, yardBounds));
      for (final block in obstacles) {
        distance = _softBoom(focus, delta, block, reach, distance);
        distance = _limitBoom(focus, delta, block, distance);
      }
      return distance;
    }

    final room = yardBoom(direction);
    final rise = .32 * (1 - CafeBody.ease((room - .18) / 1.22));
    var distance = room;
    if (rise > 0) {
      pitch -= rise;
      direction = CafeCamera(position: focus, yaw: yaw, pitch: pitch).forward;
      distance = yardBoom(direction);
    }
    return frame(distance);
  }

  var distance = boom(direction);
  // Keep the user's azimuth when an obstacle takes up the space behind the
  // actor. A shorter, higher view can keep the subject in frame without a turn.
  final maxRise = rear && !orbitAtBay ? .48 : .32;
  // A broad orbit can see a jamb from very different angles. Spread the
  // automatic lift over more of the boom so a short step cannot tip the view.
  final falloff = orbitAtBay ? 1.32 : .76;
  final rise = maxRise * (1 - CafeBody.ease((distance - .32) / falloff));
  if (rise > 0) {
    pitch -= rise;
    direction = CafeCamera(position: focus, yaw: yaw, pitch: pitch).forward;
    distance = boom(direction);
  }
  return frame(distance);
}
