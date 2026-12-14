import 'dart:math' as math;
import 'cafe_camera.dart';
import 'cafe_world.dart';
import 'cafe_body.dart';
import 'cafe_recorded_motion.dart';

/// A small correction when a straight step just grazes a furniture edge.
CafePoint? cafeWalkAroundEdge(CafeWorld world, CafePoint from, CafePoint step) {
  final distance = step.length;
  if (distance < 1e-7) return null;
  final forward = step * (1 / distance);
  final side = CafePoint(-forward.z, 0, forward.x);
  final run = forward * math.max(distance, .20);

  // The lateral lane and a short stretch ahead must both be clear. Keeping
  // this search local means a wall still stops the player.
  for (final width in [.08, .16, .24]) {
    for (final sign in [-1, 1]) {
      final offset = side * (width * sign);
      final bypass = from + offset;
      if (!world.clearWalkingSegment(from, bypass) ||
          !world.clearWalkingSegment(bypass, bypass + run)) {
        continue;
      }
      final shift = side * (math.min(width, distance * .68) * sign);
      final sidestep = from + shift;
      final diagonal = sidestep + step * .60;
      if (world.clearWalkingSegment(from, diagonal)) return diagonal;
      if (world.clearWalkingSegment(from, sidestep)) return sidestep;
    }
  }
  return null;
}

abstract interface class _WalkTiming {
  double get seconds;
  double at(double progress);
}

/// Captured acceleration ramps join the current speed to a full stop.
class CafeWalkTiming implements _WalkTiming {
  factory CafeWalkTiming(
    double distance, {
    double speed = CafeBody.walkSpeed,
    double initialSpeed = 0,
    double rampSeconds = .46,
  }) {
    if (distance <= 0) return const CafeWalkTiming._(0, 0, 0, 0, 0, 0);
    final from = initialSpeed.clamp(0.0, speed);
    final duration = distance / speed + rampSeconds;
    final restRamp = math.min(rampSeconds, duration / 2);
    final peak = math.max(from, distance / (duration - restRamp));
    final start = restRamp * (1 - from / peak);
    final rampDistance = ((from + peak) * start + peak * restRamp) / 2;
    final scale = math.min(1.0, distance / rampDistance);
    final cruise = math.max(0.0, distance - rampDistance * scale) / peak;
    return CafeWalkTiming._(
      distance,
      from,
      peak,
      start * scale,
      cruise,
      restRamp * scale,
    );
  }

  const CafeWalkTiming._(
    this.distance,
    this._from,
    this._peak,
    this._start,
    this._cruise,
    this._stop,
  );

  final double distance, _from, _peak, _start, _cruise, _stop;
  @override
  double get seconds => _start + _cruise + _stop;

  @override
  double at(double progress) {
    if (progress <= 0) return 0;
    if (progress >= 1) return distance;
    final t = progress * seconds;
    if (t < _start) {
      return _from * t +
          (_peak - _from) *
              _start *
              CafeRecordedMotion.rampDistance(t / _start, stopping: false);
    }
    if (t >= _start + _cruise) {
      return distance -
          _peak *
              _stop *
              CafeRecordedMotion.rampDistance(
                (seconds - t) / _stop,
                stopping: true,
              );
    }
    return (_from + _peak) * _start / 2 + _peak * (t - _start);
  }
}

int _segmentAt(List<double> knots, double value) {
  var low = 0, high = knots.length - 1;
  while (high - low > 1) {
    final middle = (low + high) ~/ 2;
    if (knots[middle] <= value) {
      low = middle;
    } else {
      high = middle;
    }
  }
  return low;
}

/// Apply a speed limit along the collision-tested route, then work backwards
/// from the slow sections to give the avatar time to brake before them.
class _DestinationTiming implements _WalkTiming {
  _DestinationTiming({
    required double distance,
    required CafePoint Function(double) pointAt,
    required CafeWorld world,
    required double baseSpeed,
    required double initialSpeed,
  }) {
    final segments = (distance / .12).ceil().clamp(2, 2048);
    _step = distance / segments;
    const acceleration = .87, braking = 1.15;
    final starting = initialSpeed.clamp(0.0, CafeBody.destinationSpeed);
    final pace = CafeBody.ease((distance - minimumDistance) / 2.5);
    final peak = baseSpeed + (CafeBody.destinationSpeed - baseSpeed) * pace;
    final limits = List.generate(segments + 1, (i) {
      final along = i * _step;
      final point = pointAt(along);
      final ahead = pointAt(math.min(distance, along + .34)) - point;
      final behind = point - pointAt(math.max(0, along - .34));
      final turn = i == 0 || i == segments
          ? 0.0
          : CafeBody.ease(
              (.992 - ahead.normalized.dot(behind.normalized)) / .14,
            );
      final door = world.doorWithinReach(point, 1.25)
          ? 1 - CafeBody.ease((world.doorDistance(point).abs() - .38) / .87)
          : 0.0;
      final approach = CafeBody.ease((distance - along - .42) / .80);
      final limit =
          baseSpeed +
          (peak - baseSpeed) * approach * (1 - math.max(turn, door));
      // Redirecting into a short straight route still has to shed momentum.
      final carry = starting * starting - 2 * braking * along;
      return math.max(limit * limit, carry);
    });
    limits.first = starting * starting;
    limits.last = 0;
    for (var i = 1; i <= segments; i++) {
      limits[i] = math.min(limits[i], limits[i - 1] + 2 * acceleration * _step);
    }
    for (var i = segments - 1; i >= 0; i--) {
      limits[i] = math.min(limits[i], limits[i + 1] + 2 * braking * _step);
    }
    _speeds = limits.map(math.sqrt).toList();
    _times = [0];
    for (var i = 1; i <= segments; i++) {
      _times.add(_times.last + 2 * _step / (_speeds[i - 1] + _speeds[i]));
    }
  }

  static const minimumDistance = 6.0;
  late final double _step;
  late final List<double> _speeds, _times;

  @override
  double get seconds => _times.last;

  @override
  double at(double progress) {
    final elapsed = progress.clamp(0.0, 1.0) * seconds;
    final i = _segmentAt(_times, elapsed);
    final time = elapsed - _times[i];
    final fraction = time / (_times[i + 1] - _times[i]);
    return i * _step +
        time * (_speeds[i] + (_speeds[i + 1] - _speeds[i]) * fraction / 2);
  }
}

bool _onFoot(CafeCamera a, CafeCamera b) =>
    (a.position.y - 1.62).abs() < .01 &&
    (b.position.y - 1.62).abs() < .01 &&
    (b.position - a.position).length > .001;

/// Time walking and body-height changes independently, so the last stride
/// decelerates before the body sits, folds, or turns in place.
class CafeWalkJourney {
  CafeWalkJourney(
    this.route, {
    required double speed,
    required CafePoint velocity,
    CafeWorld? destinationWorld,
  }) {
    assert(route.isNotEmpty);
    final initialSpeed = route.length > 1
        ? velocity.dot((route[1].position - route[0].position).normalized)
        : 0.0;
    var first = 0, distance = 0.0;
    var distances = [0.0];
    for (var i = 0; i + 1 < route.length; i++) {
      final a = route[i], b = route[i + 1];
      final delta = b.position - a.position;
      final length = delta.length > 1e-5 ? delta.length : .24;
      _lengths.add(length);
      distance += length;
      distances.add(distance);
      final walking = _onFoot(a, b);
      if (i + 2 < route.length && walking == _onFoot(b, route[i + 2])) {
        continue;
      }
      final fromSpeed = first == 0 && walking ? initialSpeed : 0.0;
      final paced =
          walking &&
          destinationWorld != null &&
          (distance >= _DestinationTiming.minimumDistance ||
              fromSpeed > speed + .02);
      final timing = paced
          ? _DestinationTiming(
              distance: distance,
              pointAt: (along) {
                final leg = _segmentAt(distances, along);
                return CafePoint.lerp(
                  route[first + leg].position,
                  route[first + leg + 1].position,
                  (along - distances[leg]) / _lengths[first + leg],
                );
              },
              world: destinationWorld,
              baseSpeed: speed,
              initialSpeed: fromSpeed,
            )
          : CafeWalkTiming(
              distance,
              speed: walking ? speed : .55,
              rampSeconds: walking ? .46 : .65,
              initialSpeed: fromSpeed,
            );
      _stages.add((
        first: first,
        last: i,
        start: seconds,
        timing: timing,
        walking: walking,
        paced: paced,
      ));
      _seconds += timing.seconds;
      first = i + 1;
      distance = 0;
      distances = [0.0];
    }
  }

  final List<CafeCamera> route;
  final _lengths = <double>[];
  final _stages =
      <
        ({
          int first,
          int last,
          double start,
          _WalkTiming timing,
          bool walking,
          bool paced,
        })
      >[];
  double _seconds = 0;
  double get seconds => _seconds;

  ({CafeCamera camera, bool walking, bool paced}) at(double elapsed) {
    if (_stages.isEmpty) {
      return (camera: route.last, walking: false, paced: false);
    }
    final stage = _stages.firstWhere(
      (s) => elapsed <= s.start + s.timing.seconds,
      orElse: () => _stages.last,
    );
    var distance = stage.timing.at(
      (elapsed - stage.start) / stage.timing.seconds,
    );
    var leg = stage.first;
    while (leg < stage.last && distance > _lengths[leg]) {
      distance -= _lengths[leg++];
    }
    final a = route[leg], b = route[leg + 1];
    final p = (distance / _lengths[leg]).clamp(0.0, 1.0);
    final posture = (a.position.y - b.position.y).abs() > .01;
    return (
      camera: CafeCamera.interpolate(a, b, posture ? CafeBody.ease(p) : p),
      walking: stage.walking,
      paced: stage.paced,
    );
  }
}

/// Fillet only corners that remain inside the collision-tested walking region.
List<CafeCamera> cafeWalkRoute(
  List<CafeCamera> input,
  CafeWorld world, {
  CafePoint velocity = const CafePoint(0, 0, 0),
}) {
  if (input.length >= 2 &&
      velocity.length > .05 &&
      _onFoot(input[0], input[1])) {
    final a = input[0], b = input[1], toward = b.position - a.position;
    final heading = velocity.normalized;
    // Leave room for the previous step before bending into the new path.
    if (heading.dot(toward.normalized) < .99 && toward.length > .28) {
      final advance = math.min(.16, velocity.length * .28);
      final lead = a.position + heading * advance;
      if (world.clearSegment(a.position, lead) &&
          world.clearSegment(lead, b.position)) {
        input = [
          a,
          CafeCamera(position: lead, yaw: a.yaw, pitch: a.pitch),
          ...input.skip(1),
        ];
      }
    }
  }
  // Reach the resting place on foot, then fold in place. On departure, stand
  // at the same point before walking away instead of sliding a folded body.
  final staged = <CafeCamera>[];
  for (final b in input) {
    if (staged.isNotEmpty) {
      final a = staged.last;
      final horizontal = CafePoint(
        b.position.x - a.position.x,
        0,
        b.position.z - a.position.z,
      ).length;
      if (!b.chairTransfer &&
          horizontal > .01 &&
          (a.position.y - b.position.y).abs() > .01) {
        final rising = a.position.y < b.position.y;
        final anchor = rising ? a : b;
        staged.add(
          CafeCamera(
            position: CafePoint(anchor.position.x, 1.62, anchor.position.z),
            yaw: anchor.yaw,
            pitch: -.10,
          ),
        );
      }
    }
    staged.add(b);
  }
  input = staged;
  if (input.length < 3) return input;
  final result = <CafeCamera>[input.first];
  for (var i = 1; i + 1 < input.length; i++) {
    final a = input[i - 1], b = input[i], c = input[i + 1];
    if ((a.position.y - 1.62).abs() > .01 ||
        (b.position.y - 1.62).abs() > .01 ||
        (c.position.y - 1.62).abs() > .01) {
      result.add(b);
      continue;
    }
    final u = a.position - b.position, v = c.position - b.position;
    if (u.length < .05 ||
        v.length < .05 ||
        u.normalized.dot(v.normalized) < -.98) {
      result.add(b);
      continue;
    }
    final radius = math.min(.28, math.min(u.length, v.length) * .24);
    final start = b.position + u.normalized * radius,
        end = b.position + v.normalized * radius;
    final curve = <CafeCamera>[];
    for (var j = 0; j <= 8; j++) {
      final t = j / 8;
      final p = CafePoint.lerp(
        CafePoint.lerp(start, b.position, t),
        CafePoint.lerp(b.position, end, t),
        t,
      );
      curve.add(
        CafeCamera(
          position: p,
          yaw: CafeCamera.interpolate(a, c, t).yaw,
          pitch: b.pitch,
          chairTransfer: c.chairTransfer && _onFoot(b, c),
        ),
      );
    }
    var from = result.last.position;
    var safe = true;
    for (final p in curve) {
      if (!world.clearSegment(from, p.position)) {
        safe = false;
        break;
      }
      from = p.position;
    }
    if (safe && world.clearSegment(from, c.position)) {
      result.addAll(curve);
    } else {
      result.add(b);
    }
  }
  result.add(input.last);
  return result;
}
