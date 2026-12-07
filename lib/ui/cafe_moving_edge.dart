import 'dart:math' as math;
import 'dart:ui' show ClipOp;

import 'package:flutter/rendering.dart';

import '../cafe/cafe_camera.dart';
import '../cafe/cafe_renderer.dart';
import '../cafe/cafe_world.dart';

/// One nearby interaction visible from the walking camera.
class CafeMovingEdge {
  const CafeMovingEdge(this.action, this.point, this.faces, this.surface);

  final Object action;
  final CafePoint point;
  final List<CafeFace> faces;
  final CafeFace? surface;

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

class CafeMovingEdgePainter extends CustomPainter {
  const CafeMovingEdgePainter(this.edge, this.camera, this.player);

  final CafeMovingEdge edge;
  final CafeCamera camera;
  final CafePoint player;

  @override
  void paint(Canvas canvas, Size size) {
    if (!CafeMovingEdge.withinReach(edge.point, player)) return;
    final focus = CafeRenderer.project(edge.point, camera, size);
    if (focus == null || !(Offset.zero & size).deflate(8).contains(focus)) {
      return;
    }
    final figure = CafeMovingEdge.avatarBounds(camera, player, size);
    if (figure.contains(focus)) return;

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

    var points = project(edge.faces);
    var bounds = _bounds(points);
    if (bounds.width > size.width * .60 || bounds.height > size.height * .55) {
      // For a large shelf or passage, indicate the face we actually hit.
      final surface = edge.surface;
      if (surface == null || surface.garden) return;
      points = project([surface]);
      bounds = _bounds(points);
      if (bounds.width > size.width * .68 ||
          bounds.height > size.height * .64) {
        return;
      }
    }
    if (points.length < 3 || bounds.longestSide < 5) return;

    final hull = _hull(points);
    if (hull.length < 3) return;
    canvas.save();
    if (!figure.isEmpty) canvas.clipRect(figure, clipOp: ClipOp.difference);
    canvas.drawPath(
      Path()..addPolygon(hull, true),
      Paint()
        ..color = const Color(0xa6fff1ce)
        ..strokeWidth = 1.45
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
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

  @override
  bool shouldRepaint(CafeMovingEdgePainter oldDelegate) =>
      oldDelegate.edge != edge ||
      oldDelegate.camera != camera ||
      oldDelegate.player != player;
}
