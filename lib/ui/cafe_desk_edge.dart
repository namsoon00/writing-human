import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';

import '../cafe/cafe_camera.dart';
import '../cafe/cafe_renderer.dart';
import '../cafe/cafe_visit.dart';
import '../cafe/cafe_world.dart';

class CafeItemEdge {
  CafeItemEdge(this.action, this.path, this.anchor, this.depth);

  /// A directly usable object ID or the destination attached to its geometry.
  final Object action;
  final Path path;
  final Offset anchor;
  final double depth;
  late final Rect bounds = path.getBounds();

  static CafeItemEdge? project(
    Object action,
    Iterable<CafeFace> faces,
    CafeCamera camera,
    Size size, {
    double? Function(Offset)? visibleDepth,
  }) {
    final path = Path();
    final viewport = Offset.zero & size;
    final samples = <(Offset, double, double)>[];
    for (final face in faces) {
      if ((face.color.a < .98 &&
              face.surface != CafeSurface.water &&
              face.surface != CafeSurface.glass) ||
          face.garden ||
          face.plantImage ||
          face.part == 'desk.bookmark' ||
          (action == 'ritual.window.today' && face.part != 'ritual.print')) {
        continue;
      }
      final points = face.points
          .map((point) => CafeRenderer.project(point, camera, size))
          .nonNulls
          .toList();
      if (points.length != face.points.length) continue;
      var area = 0.0;
      var center = Offset.zero;
      for (var i = 0; i < points.length; i++) {
        final a = points[i], b = points[(i + 1) % points.length];
        area += a.dx * b.dy - a.dy * b.dx;
        center += a;
      }
      if (area.abs() < .01) continue;
      // One winding direction keeps overlapping faces inside the silhouette.
      path.addPolygon(area > 0 ? points : points.reversed.toList(), true);
      center /= points.length.toDouble();
      if (viewport.contains(center)) {
        samples.add((center, area.abs(), camera.toView(face.center).z));
      }
    }
    final bounds = path.getBounds();
    if (bounds.intersect(viewport).isEmpty || samples.isEmpty) return null;
    samples.sort((a, b) => b.$2.compareTo(a.$2));
    final checked = <Offset>[];
    for (final (point, _, faceDepth) in samples) {
      if (checked.any((previous) => (previous - point).distanceSquared < 100)) {
        continue;
      }
      final depth = visibleDepth == null ? faceDepth : visibleDepth(point);
      if (depth != null) return CafeItemEdge(action, path, point, depth);
      checked.add(point);
      if (checked.length == 8) break;
    }
    return null;
  }
}

class CafeDeskEdgePainter extends CustomPainter {
  CafeDeskEdgePainter(
    this.edges,
    this.progress, {
    this.selected,
    this.welcome = false,
    this.pulseOnly = false,
    this.avatar,
    this.nearby = const [],
  }) : super(repaint: progress);

  final List<CafeItemEdge> edges;
  final Animation<double> progress;
  final Object? selected;
  final bool welcome, pulseOnly;
  final CafeItemEdge? avatar;
  final List<CafeItemEdge> nearby;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final entrance = welcome
        ? Curves.easeOut.transform((t / .15).clamp(0, 1))
        : 1.0;
    final hold = welcome ? .38 : .25;
    final pulse =
        entrance *
        (1 - Curves.easeInOut.transform(((t - hold) / (1 - hold)).clamp(0, 1)));

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .50);
    final haze = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.3);
    final cutOut = Paint()..blendMode = BlendMode.dstOut;
    final viewport = Offset.zero & size;
    for (final edge in edges) {
      final action = edge.action;
      final emphasis =
          action == selected ||
          (welcome &&
              (action == 'desk.window.book' ||
                  action == 'ritual.window.today'));
      final light = emphasis ? pulse : 0.0;
      if (pulseOnly && light <= .01) continue;
      final bounds = edge.bounds.inflate(7).intersect(viewport);
      if (bounds.isEmpty) continue;
      canvas.saveLayer(bounds, Paint());
      if (light > .01) {
        haze.color = const Color(0xffffd393).withValues(alpha: .29 * light);
        canvas.drawPath(edge.path, haze);
      }
      final isDestination = action is CafeTarget;
      final foliage =
          action is String &&
          (action.startsWith('plant.') ||
              action.startsWith('garden.flowers.') ||
              action.startsWith('garden.tree.'));
      final opacity = foliage ? .23 : (isDestination ? .43 : .52);
      final width = foliage ? 1.15 : (isDestination ? 1.35 : 1.85);
      line
        ..color = const Color(
          0xfffff1ce,
        ).withValues(alpha: pulseOnly ? .65 * light : opacity)
        ..strokeWidth = width + .9 * light;
      canvas.drawPath(edge.path, line);
      canvas.drawPath(edge.path, cutOut);
      void mask(CafeItemEdge blocker) {
        // In the pen picker the holder is an opaque foreground mask. Its
        // representative face depth can be behind a protruding pen cap.
        final holder =
            identical(blocker, avatar) && blocker.action == CafeWorld.penTrayId;
        if (blocker.action != action &&
            (holder || blocker.depth + .025 < edge.depth) &&
            blocker.bounds.overlaps(bounds)) {
          canvas.drawPath(blocker.path, cutOut);
        }
      }

      if (avatar case final figure?) mask(figure);
      for (final item in nearby) {
        mask(item);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(CafeDeskEdgePainter oldDelegate) =>
      !identical(oldDelegate.edges, edges) ||
      oldDelegate.progress != progress ||
      oldDelegate.selected != selected ||
      oldDelegate.welcome != welcome ||
      oldDelegate.pulseOnly != pulseOnly ||
      !identical(oldDelegate.avatar, avatar) ||
      !identical(oldDelegate.nearby, nearby);
}
