import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../cafe/cafe_camera.dart';
import '../cafe/cafe_renderer.dart';

/// A single world anchor for the action shown while walking.
class CafeMovingHint {
  const CafeMovingHint(this.action, this.label, this.point, this.anchor);

  final Object action;
  final String label;
  final CafePoint point, anchor;
  double get width => (label.length * 16.0 + 12).clamp(56.0, 168.0);

  Offset? placement(CafeCamera camera, CafePoint player, Size size) {
    if (size.width < width + 20 || !withinReach(point, player)) return null;
    final visible = CafeRenderer.project(point, camera, size);
    final top = CafeRenderer.project(anchor, camera, size);
    if (visible == null ||
        top == null ||
        !(Offset.zero & size).deflate(10).contains(visible)) {
      return null;
    }
    final figure = avatarBounds(camera, player, size);
    if (figure.contains(visible)) return null;
    final x = (top.dx - width / 2).clamp(10.0, size.width - width - 10);
    var y = top.dy - 27;
    if (figure.overlaps(Rect.fromLTWH(x, y, width, 22))) {
      y = figure.top - 24;
    }
    if (y < math.min(105, size.height * .19) || y > size.height - 70) {
      return null;
    }
    return Offset(x, y);
  }

  static const interval = Duration(milliseconds: 150);

  static bool withinReach(CafePoint point, CafePoint player) {
    final delta = point - player;
    return delta.dot(delta) <= 3.2 * 3.2;
  }

  static Rect avatarBounds(CafeCamera camera, CafePoint player, Size size) {
    final head = CafeRenderer.project(
      CafePoint(player.x, 1.42, player.z),
      camera,
      size,
    );
    final feet = CafeRenderer.project(
      CafePoint(player.x, .10, player.z),
      camera,
      size,
    );
    if (head == null || feet == null) return Rect.zero;
    final extent = (feet.dy - head.dy).abs() * .20 + 6;
    return Rect.fromPoints(head, feet).inflate(extent);
  }

  static Offset probePoint(
    Size size,
    int step,
    CafeCamera view,
    CafePoint player,
    CafeMovingHint? previous,
  ) {
    final figure = avatarBounds(view, player, size);
    if (previous != null && withinReach(previous.point, player)) {
      final point = CafeRenderer.project(previous.point, view, size);
      if (point != null &&
          (Offset.zero & size).deflate(10).contains(point) &&
          !figure.contains(point)) {
        return point;
      }
    }
    const samples = [
      Offset(.66, .52),
      Offset(.34, .52),
      Offset(.66, .66),
      Offset(.34, .66),
      Offset(.72, .39),
      Offset(.28, .39),
      Offset(.53, .33),
      Offset(.61, .58),
      Offset(.39, .58),
    ];
    for (var i = 0; i < samples.length; i++) {
      final sample = samples[(step + i) % samples.length];
      final point = Offset(sample.dx * size.width, sample.dy * size.height);
      if (!figure.contains(point)) return point;
    }
    return Offset(size.width * .5, size.height * .26);
  }
}
