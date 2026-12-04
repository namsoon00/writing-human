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
  final parts = {id};
  for (final child in world.objects.values) {
    var parent = child.parent;
    while (parent != null && parent != id) {
      parent = world.objects[parent]?.parent;
    }
    if (parent == id) parts.add(child.id);
  }

  var minX = double.infinity, minY = minX, minZ = minX;
  var maxX = -minX, maxY = maxX, maxZ = maxX;
  void include(CafePoint point) {
    minX = math.min(minX, point.x);
    minY = math.min(minY, point.y);
    minZ = math.min(minZ, point.z);
    maxX = math.max(maxX, point.x);
    maxY = math.max(maxY, point.y);
    maxZ = math.max(maxZ, point.z);
  }

  for (final part in parts) {
    for (final face in world.facesForObject(part)) {
      for (final point in face.points) {
        include(point);
      }
    }
  }
  for (final plant in world.plants.where((p) => parts.contains(p.objectId))) {
    final half = plant.width / 2;
    include(plant.base - CafePoint(half, 0, half));
    include(plant.base + CafePoint(half, plant.height, half));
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
      math.sqrt(math.pow(maxX - minX, 2) + math.pow(maxZ - minZ, 2)) / 2;
  final height = maxY - minY;
  final focal = CafeRenderer.focalLength(size);
  final distances = [
    radius + .30,
    radius + .66,
    radius + 1.12,
    radius + 1.80,
    radius + 2.60,
  ];

  CafeCamera? best;
  var bestScore = double.negativeInfinity;
  for (final turn in [0, 1, -1, 2, -2, 3, -3, 4]) {
    final yaw = start + turn * math.pi / 4;
    for (final distance in distances) {
      final eye = CafePoint(
        center.x + math.sin(yaw) * distance,
        world.courtyard
            ? math.max(.29, center.y + distance * .30)
            : (center.y + distance * .30).clamp(.29, 2.54),
        center.z + math.cos(yaw) * distance,
      );
      if (!world.walkBounds.contains(Offset(eye.x, eye.z))) continue;
      final pitch = math.atan2(center.y - eye.y, distance);
      final base = CafeCamera(position: eye, yaw: -yaw, pitch: pitch);
      var lens = 1.3;
      for (final corner in corners) {
        final p = base.toView(corner);
        if (p.z <= CafeRenderer.near) {
          lens = 0;
          break;
        }
        final x = p.x.abs() * focal / p.z;
        final y = p.y.abs() * focal / p.z;
        lens = math.min(
          lens,
          math.min(size.width * .42 / x, size.height * .37 / y),
        );
      }
      if (lens <= 0) continue;

      final camera = CafeCamera(
        position: eye,
        yaw: -yaw,
        pitch: pitch,
        lens: lens,
      );
      final visible = [.33, .68, .94].where((fraction) {
        final p = CafePoint(center.x, minY + height * fraction, center.z);
        final point = CafeRenderer.project(p, camera, size);
        if (point == null) return false;
        final hit = CafeRenderer.pick(point, camera, size, world)?.objectId;
        return parts.contains(hit);
      }).length;
      // A preview can look across a counter. Prefer unobstructed floor
      // viewpoints when they show the object equally well.
      final score =
          visible * 3 +
          lens -
          distance * .18 -
          turn.abs() * .17 -
          (world.canStand(eye) ? 0 : .65);
      if (score > bestScore) {
        best = camera;
        bestScore = score;
      }
      if (visible >= 2 && lens >= 1) break;
    }
  }
  return best;
}
