import 'dart:math' as math;
import 'package:flutter/foundation.dart';

import 'cafe_visit.dart';

@immutable
class CafePoint {
  const CafePoint(this.x, this.y, this.z);
  final double x, y, z;
  bool get isFinite => x.isFinite && y.isFinite && z.isFinite;
  CafePoint operator +(CafePoint b) => CafePoint(x + b.x, y + b.y, z + b.z);
  CafePoint operator -(CafePoint b) => CafePoint(x - b.x, y - b.y, z - b.z);
  CafePoint operator *(double t) => CafePoint(x * t, y * t, z * t);
  double dot(CafePoint b) => x * b.x + y * b.y + z * b.z;
  CafePoint cross(CafePoint b) =>
      CafePoint(y * b.z - z * b.y, z * b.x - x * b.z, x * b.y - y * b.x);
  double get length => math.sqrt(dot(this));
  CafePoint get normalized =>
      length == 0 ? const CafePoint(0, 1, 0) : this * (1 / length);
  static CafePoint lerp(CafePoint a, CafePoint b, double t) => a + (b - a) * t;
}

@immutable
class CafeCamera {
  const CafeCamera({
    required this.position,
    this.yaw = 0,
    this.pitch = -.06,
    this.lens = 1,
    this.chairTransfer = false,
  });
  static const entrance = CafeCamera(
    position: CafePoint(-.48, 1.62, -.12),
    yaw: -math.pi / 2,
    pitch: -.08,
  );
  final CafePoint position;
  final double yaw, pitch, lens;
  final bool chairTransfer;
  bool get isFinite =>
      position.isFinite &&
      yaw.isFinite &&
      pitch.isFinite &&
      lens.isFinite &&
      lens > 0;
  // Yaw zero faces into the cafe along -Z; pitch zero is a level human gaze.
  CafePoint get forward => CafePoint(
    math.sin(yaw) * math.cos(pitch),
    math.sin(pitch),
    -math.cos(yaw) * math.cos(pitch),
  );
  CafePoint get right => CafePoint(math.cos(yaw), 0, math.sin(yaw));
  CafePoint get up => right.cross(forward);
  CafePoint toView(CafePoint point) {
    final delta = point - position;
    return CafePoint(delta.dot(right), delta.dot(up), delta.dot(forward));
  }

  CafeCamera look(double dx, double dy) => !dx.isFinite || !dy.isFinite
      ? this
      : CafeCamera(
          position: position,
          lens: lens,
          yaw: (yaw - dx + math.pi) % (math.pi * 2) - math.pi,
          pitch: (pitch + dy).clamp(-.72, .65),
        );
  CafeCamera moved(double sideways, double ahead, {double? heading}) {
    if (!sideways.isFinite || !ahead.isFinite) return this;
    final bearing = heading ?? yaw;
    final delta = CafePoint(
      math.cos(bearing) * sideways + math.sin(bearing) * ahead,
      0,
      math.sin(bearing) * sideways - math.cos(bearing) * ahead,
    );
    final p = position + delta;
    return CafeCamera(
      position: CafePoint(p.x, position.y, p.z),
      lens: lens,
      yaw: yaw,
      pitch: pitch,
    );
  }

  static const courtyardEntrance = CafeCamera(
    position: CafePoint(0, 1.62, 2.35),
    yaw: 0,
    pitch: -.17,
  );
  static const gardenRest = CafeCamera(
    position: CafePoint(3.80, 1.18, -.7),
    yaw: -math.pi / 2,
    pitch: -.30,
  );
  static const meditation = CafeCamera(
    position: CafePoint(2.8, .78, -8.5),
    yaw: -.45,
    pitch: -.08,
  );
  static const trailRest = CafeCamera(
    position: CafePoint(-11.5, 1.18, -8.42),
    yaw: math.pi,
    pitch: -.15,
  );
  static CafeCamera seated(CafeSeat seat) => switch (seat) {
    CafeSeat.window => const CafeCamera(
      position: CafePoint(-3.00, 1.18, 1.9),
      yaw: -math.pi / 2,
      pitch: -.50,
    ),
    CafeSeat.shared => const CafeCamera(
      position: CafePoint(-1.40, 1.18, 2.55),
      yaw: -1.56,
      pitch: -.19,
    ),
    CafeSeat.quiet => const CafeCamera(
      position: CafePoint(-1.70, 1.18, -3.30),
      pitch: -.48,
    ),
    CafeSeat.windowMiddle => const CafeCamera(
      position: CafePoint(-3.0, 1.18, -.3),
      yaw: -math.pi / 2,
      pitch: -.50,
    ),
    CafeSeat.garden => const CafeCamera(
      position: CafePoint(3.88, 1.18, .58),
      yaw: -math.pi / 2,
      pitch: -.40,
    ),
    CafeSeat.windowRear => const CafeCamera(
      position: CafePoint(-3.0, 1.18, -1.85),
      yaw: -math.pi / 2,
      pitch: -.50,
    ),
  };
  static CafeCamera interpolate(CafeCamera a, CafeCamera b, double t) {
    final turn = (b.yaw - a.yaw + math.pi) % (2 * math.pi) - math.pi;
    return CafeCamera(
      position: CafePoint.lerp(a.position, b.position, t),
      lens: a.lens + (b.lens - a.lens) * t,
      yaw: a.yaw + turn * t,
      pitch: a.pitch + (b.pitch - a.pitch) * t,
      chairTransfer: b.chairTransfer,
    );
  }
}
