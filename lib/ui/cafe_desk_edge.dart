import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';

import '../cafe/cafe_camera.dart';
import '../cafe/cafe_renderer.dart';
import '../cafe/cafe_world.dart';

Path cafeDeskEdge(CafeWorld world, CafeCamera camera, Size size, String id) {
  final silhouette = Path();
  for (final face in world.faces) {
    if (face.objectId != id ||
        face.color.a < .98 ||
        face.part == 'desk.bookmark' ||
        (id == 'ritual.window.today' && face.part != 'ritual.print')) {
      continue;
    }
    final points = face.points
        .map((point) => CafeRenderer.project(point, camera, size))
        .nonNulls
        .toList();
    if (points.length != face.points.length) continue;
    var area = 0.0;
    for (var i = 0; i < points.length; i++) {
      final a = points[i], b = points[(i + 1) % points.length];
      area += a.dx * b.dy - a.dy * b.dx;
    }
    if (area.abs() < .01) continue;
    // One winding direction makes intersecting projected faces a single fill.
    silhouette.addPolygon(area > 0 ? points : points.reversed.toList(), true);
  }
  return silhouette;
}

class CafeDeskEdgePainter extends CustomPainter {
  CafeDeskEdgePainter(this.silhouettes, this.progress, {required this.welcome})
    : super(repaint: progress);

  final List<Path> silhouettes;
  final Animation<double> progress;
  final bool welcome;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final entrance = welcome
        ? Curves.easeOut.transform((t / .15).clamp(0, 1))
        : 1.0;
    final hold = welcome ? .40 : .25;
    final fade =
        1 - Curves.easeInOut.transform(((t - hold) / (1 - hold)).clamp(0, 1));
    final light = entrance * fade;
    if (light <= .001) return;

    final haze = Paint()
      ..color = const Color(0xffffd393).withValues(alpha: .39 * light)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.6);
    final edge = Paint()
      ..color = const Color(0xfffff1ce).withValues(alpha: .82 * light)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .55);
    final cutOut = Paint()..blendMode = BlendMode.dstOut;
    final viewport = Offset.zero & size;
    for (final path in silhouettes) {
      final bounds = path.getBounds().inflate(8).intersect(viewport);
      if (bounds.isEmpty) continue;
      canvas.saveLayer(bounds, Paint());
      canvas.drawPath(path, haze);
      canvas.drawPath(path, edge);
      // Keep every ray of the cue outside the opaque prop, including its ink.
      canvas.drawPath(path, cutOut);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(CafeDeskEdgePainter oldDelegate) =>
      oldDelegate.silhouettes != silhouettes ||
      oldDelegate.progress != progress ||
      oldDelegate.welcome != welcome;
}
