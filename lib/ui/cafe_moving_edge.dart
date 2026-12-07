import 'dart:math' as math;
import 'dart:ui' show ClipOp;

import 'package:flutter/rendering.dart';

import '../cafe/cafe_camera.dart';
import '../cafe/cafe_renderer.dart';
import '../cafe/cafe_world.dart';

/// One nearby interaction visible from the walking camera.
class CafeMovingEdge {
  const CafeMovingEdge._(this.action, this.point, this.faces, this._shape);

  final Object action;
  final CafePoint point;
  final List<CafeFace> faces;
  final _MovingEdgeShape _shape;

  static CafeMovingEdge? capture(
    Object action,
    CafePoint point,
    List<CafeFace> faces,
    CafeFace? surface,
    CafeCamera camera,
    CafePoint player,
    Size size,
  ) {
    final shape = _MovingEdgeShape.capture(
      point,
      faces,
      surface,
      camera,
      player,
      size,
    );
    return shape == null ? null : CafeMovingEdge._(action, point, faces, shape);
  }

  ({Rect box, double scale})? placement(
    CafeCamera camera,
    CafePoint player,
    Size size,
  ) {
    if (!withinReach(point, player) ||
        camera.forward.dot(_shape.camera.forward) < .95) {
      return null;
    }
    final focus = CafeRenderer.project(point, camera, size);
    if (focus == null ||
        !(Offset.zero & size).deflate(8).contains(focus) ||
        avatarBounds(camera, player, size).contains(focus)) {
      return null;
    }
    final scale = _shape.scaleFor(point, camera, size);
    if (!scale.isFinite || scale < .6 || scale > 1.6) return null;
    final topLeft = focus + (_shape.bounds.topLeft - _shape.focus) * scale;
    return (box: topLeft & _shape.bounds.size, scale: scale);
  }

  bool canReuse(CafeCamera camera, CafePoint player, Size size) {
    if (camera.forward.dot(_shape.camera.forward) < .985) return false;
    final placementNow = placement(camera, player, size);
    if (placementNow == null || (placementNow.scale - 1).abs() > .16) {
      return false;
    }
    final figure = avatarBounds(camera, player, size);
    final relative = _shape.figure.center - _shape.bounds.topLeft;
    final predicted = placementNow.box.topLeft + relative * placementNow.scale;
    return (figure.center - predicted).distanceSquared < 20 * 20;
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
    CafeMovingEdge? previous,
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

class _MovingEdgeShape {
  const _MovingEdgeShape(
    this.camera,
    this.bounds,
    this.figure,
    this.focus,
    this.density,
    this.path,
  );

  final CafeCamera camera;
  final Rect bounds, figure;
  final Offset focus;
  final double density;
  final Path path;

  double scaleFor(CafePoint point, CafeCamera view, Size size) =>
      CafeRenderer.focalLength(size) *
      view.lens /
      ((point - view.position).dot(view.forward) * density);

  static _MovingEdgeShape? capture(
    CafePoint point,
    List<CafeFace> faces,
    CafeFace? surface,
    CafeCamera camera,
    CafePoint player,
    Size size,
  ) {
    final focus = CafeRenderer.project(point, camera, size);
    if (focus == null || !(Offset.zero & size).deflate(8).contains(focus)) {
      return null;
    }
    final figure = CafeMovingEdge.avatarBounds(camera, player, size);
    if (figure.contains(focus)) return null;

    final right = camera.right, forward = camera.forward;
    final up = right.cross(forward);
    final focal = CafeRenderer.focalLength(size) * camera.lens;
    final center = size.center(Offset.zero);
    List<Offset> project(Iterable<CafeFace> faces) {
      final points = <Offset>[];
      for (final face in faces) {
        for (final worldPoint in face.points) {
          final delta = worldPoint - camera.position;
          final depth = delta.dot(forward);
          if (depth < CafeRenderer.near) continue;
          points.add(
            center + Offset(delta.dot(right), -delta.dot(up)) * (focal / depth),
          );
          if (points.length == 64) return points;
        }
      }
      return points;
    }

    var points = project(faces);
    var bounds = _bounds(points);
    if (bounds.width > size.width * .60 || bounds.height > size.height * .55) {
      // For a large shelf or passage, indicate the face we actually hit.
      if (surface == null || surface.garden) return null;
      points = project([surface]);
      bounds = _bounds(points);
      if (bounds.width > size.width * .68 ||
          bounds.height > size.height * .64) {
        return null;
      }
    }
    if (points.length < 3 || bounds.longestSide < 5) return null;

    final hull = _hull(points);
    if (hull.length < 3) return null;
    bounds = bounds.inflate(3);
    final local = -bounds.topLeft;
    return _MovingEdgeShape(
      camera,
      bounds,
      figure,
      focus,
      focal / (point - camera.position).dot(forward),
      Path()..addPolygon(hull.map((point) => point + local).toList(), true),
    );
  }

  static Rect _bounds(List<Offset> points) {
    if (points.isEmpty) return Rect.zero;
    var left = points.first.dx, right = left;
    var top = points.first.dy, bottom = top;
    for (var i = 1; i < points.length; i++) {
      final p = points[i];
      left = math.min(left, p.dx);
      right = math.max(right, p.dx);
      top = math.min(top, p.dy);
      bottom = math.max(bottom, p.dy);
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  static List<Offset> _hull(List<Offset> points) {
    points.sort((a, b) {
      final x = a.dx.compareTo(b.dx);
      return x != 0 ? x : a.dy.compareTo(b.dy);
    });
    List<Offset> half(Iterable<Offset> ordered) {
      final result = <Offset>[];
      for (final p in ordered) {
        while (result.length >= 2) {
          final a = result[result.length - 2];
          final b = result.last;
          if ((b.dx - a.dx) * (p.dy - a.dy) - (b.dy - a.dy) * (p.dx - a.dx) >
              0) {
            break;
          }
          result.removeLast();
        }
        result.add(p);
      }
      return result;
    }

    return [
      ...half(points)..removeLast(),
      ...half(points.reversed)..removeLast(),
    ];
  }
}

class CafeMovingEdgePainter extends CustomPainter {
  const CafeMovingEdgePainter(this.edge);

  final CafeMovingEdge edge;
  static final _line = Paint()
    ..color = const Color(0xa6fff1ce)
    ..strokeWidth = 1.45
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = edge._shape;
    canvas.save();
    if (!shape.figure.isEmpty) {
      canvas.clipRect(
        shape.figure.shift(-shape.bounds.topLeft),
        clipOp: ClipOp.difference,
      );
    }
    canvas.drawPath(shape.path, _line);
    canvas.restore();
  }

  @override
  bool shouldRepaint(CafeMovingEdgePainter oldDelegate) =>
      oldDelegate.edge != edge;
}
