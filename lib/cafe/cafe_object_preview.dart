import 'dart:math' as math;
import 'dart:ui';

import 'cafe_camera.dart';
import 'cafe_renderer.dart';
import 'cafe_world.dart';

/// Frames the selected mesh in the scene area reserved above the controls.
CafeCamera? cafeObjectPreview(
  CafeWorld world,
  String id,
  CafePoint observer,
  Size size,
) {
  final object = world.objects[id];
  if (object == null || size.isEmpty) return null;
  var minX = double.infinity, minY = minX, minZ = minX;
  var maxX = -minX, maxY = maxX, maxZ = maxX;
  for (final face in world.faces) {
    if (face.objectId != id) continue;
    for (final p in face.points) {
      minX = math.min(minX, p.x);
      minY = math.min(minY, p.y);
      minZ = math.min(minZ, p.z);
      maxX = math.max(maxX, p.x);
      maxY = math.max(maxY, p.y);
      maxZ = math.max(maxZ, p.z);
    }
  }
  if (!minX.isFinite) return null;
  final center = CafePoint(
    (minX + maxX) / 2,
    (minY + maxY) / 2,
    (minZ + maxZ) / 2,
  );
  final corners = [
    for (final x in [minX, maxX])
      for (final y in [minY, maxY])
        for (final z in [minZ, maxZ]) CafePoint(x, y, z),
  ];
  final start = math.atan2(observer.x - center.x, observer.z - center.z);
  final radius =
      ((CafePoint(maxX, 0, maxZ) - CafePoint(minX, 0, minZ)).length / 2);
  final height = maxY - minY;
  final distances = [
    math.max(.34, radius + .20),
    math.max(.64, radius + .49),
    math.max(1.0, radius + .92),
    math.max(1.45, radius + 1.4),
    math.max(2.1, radius + 2.1),
  ];

  CafeCamera? best;
  var bestScore = double.negativeInfinity;
  for (final turn in [
    0,
    math.pi / 3,
    -math.pi / 3,
    math.pi * 2 / 3,
    -math.pi * 2 / 3,
    math.pi,
  ]) {
    final yaw = start + turn;
    for (final distance in distances) {
      final eye = CafePoint(
        center.x + math.sin(yaw) * distance,
        math.max(.28, center.y + (distance * .34).clamp(.12, .62)),
        center.z + math.cos(yaw) * distance,
      );
      if (!world.canStand(eye)) continue;
      final camera = CafeCamera(
        position: eye,
        yaw: -yaw,
        pitch: math.atan2(center.y - eye.y, distance),
      );
      final area = Rect.fromCenter(
        center: size.center(Offset.zero),
        width: size.width * .88,
        height: size.height * .78,
      );
      if (corners.any((p) {
        final screen = CafeRenderer.project(p, camera, size);
        return screen == null || !area.contains(screen);
      })) {
        continue;
      }
      final visible = [.5, .80, .97].where((fraction) {
        final p = CafePoint(center.x, minY + height * fraction, center.z);
        final point = CafeRenderer.project(p, camera, size);
        if (point == null) return false;
        final hit = CafeRenderer.pick(point, camera, size, world)?.objectId;
        return hit == id || world.objects[hit]?.parent == id;
      }).length;
      final score = visible * 3 - distance * .38 - turn.abs() * .15;
      if (score > bestScore) {
        best = camera;
        bestScore = score;
      }
      if (visible >= 2) break;
    }
  }
  return best;
}
