import 'dart:math' as math;

part 'cafe_recorded_samples.dart';

/// Retargeted samples from ACCAD/Open Motion Project Male 1.
/// Measured gestures never choose the room position or collision path.
abstract final class CafeRecordedMotion {
  static double _sample(List<List<double>> rows, double phase, int channel) {
    final position = phase * rows.length;
    final frame = position.floor();
    final t = position - frame;
    double at(int i) => rows[i % rows.length][channel];
    final a = at(frame - 1),
        b = at(frame),
        c = at(frame + 1),
        d = at(frame + 2);
    return b +
        .5 *
            t *
            ((c - a) +
                t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a)));
  }

  static double sway(double phase) => _sample(_walkSamples, phase, 0);
  static double bob(double phase) => _sample(_walkSamples, phase, 1);
  static double pelvis(double phase) => _sample(_walkSamples, phase, 2);
  static ({
    double twist,
    double roll,
    double pitch,
    double headRoll,
    double headPitch,
  })
  upperBody(double phase) => (
    twist: _sample(_upperBodySamples, phase, 0),
    roll: _sample(_upperBodySamples, phase, 1),
    pitch: _sample(_upperBodySamples, phase, 2),
    headRoll: _sample(_upperBodySamples, phase, 3),
    headPitch: _sample(_upperBodySamples, phase, 4),
  );
  static double wrist(double phase, double side) =>
      _sample(_walkSamples, phase, side < 0 ? 3 : 4);
  static int _footChannel(double side) => side < 0 ? 0 : 1;
  static List<List<double>> _footRows(double side) =>
      side < 0 ? _leftFootSamples : _rightFootSamples;
  static double stanceEnd(double side) =>
      _footContactSamples[0][_footChannel(side)];
  static double footPitch(double side, double cycle) =>
      _sample(_footRows(side), cycle, 1);

  static double footLift(double side, double cycle, double swing) {
    double contact(double value) {
      final t = value.clamp(0.0, 1.0);
      return t * t * (3 - 2 * t);
    }

    return math.max(0, _sample(_footRows(side), cycle, 0)) *
        contact(swing / .19) *
        contact((1 - swing) / .19);
  }

  /// The measured swing covers one stride, with zero world speed at both ends.
  static double swingTravel(double side, double phase) {
    if (phase <= 0) return 0;
    if (phase >= 1) return 1;
    final last = _footSwingSamples.length - 1;
    final position = phase * last;
    final i = math.min(position.floor(), last - 1);
    final t = position - i;
    final channel = _footChannel(side);
    double at(int index) => _footSwingSamples[index][channel];
    double tangent(double a, double b) => a * b <= 0 ? 0 : 2 * a * b / (a + b);
    final start = at(i);
    final end = at(i + 1);
    final delta = end - start;
    final m0 = i == 0 ? 0.0 : tangent(start - at(i - 1), delta);
    final m1 = i + 1 == last ? 0.0 : tangent(delta, at(i + 2) - end);
    return start +
        t * (m0 + t * (3 * delta - 2 * m0 - m1 + t * (m0 + m1 - 2 * delta)));
  }

  /// Integral of the measured speed ramp. Both ramps join at half distance
  /// and full speed, leaving the existing route length and speed budget intact.
  static double rampDistance(double progress, {required bool stopping}) {
    final channel = stopping ? 1 : 0;
    final count = _speedSamples.length - 1;
    final position = progress.clamp(0.0, 1.0) * count;
    final segment = math.min(position.floor(), count - 1);
    var distance = 0.0;
    for (var i = 0; i < segment; i++) {
      distance +=
          (_speedSamples[i][channel] + _speedSamples[i + 1][channel]) / 2;
    }
    final t = position - segment;
    final start = _speedSamples[segment][channel];
    final end = _speedSamples[segment + 1][channel];
    distance += start * t + (end - start) * t * t * t * (1 - t / 2);
    return distance / count;
  }

  static ({double shoulderYaw, double sway}) turn(int direction, double phase) {
    if (direction == 0 || phase <= 0 || phase >= 1) {
      return (shoulderYaw: 0, sway: 0);
    }
    final rows = direction < 0 ? _leftTurnSamples : _rightTurnSamples;
    final t = phase * (rows.length - 1) / rows.length;
    return (shoulderYaw: _sample(rows, t, 0), sway: _sample(rows, t, 1));
  }
}
