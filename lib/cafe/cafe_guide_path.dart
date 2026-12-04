part of 'cafe_world.dart';

// The route map is tied to the floor. Furniture still uses each room's live
// collision checks, including a visitor's saved placement.
final _walkwayWeights = <bool, List<double>>{};

List<double> _mapWalkways(
  Rect grid,
  double step,
  int columns,
  int rows,
  bool courtyard,
) {
  const offPath = 5.0, edge = 1.04, center = .50;
  final weights = List.filled(columns * rows, offPath);
  final paths = courtyard
      ? [CafeYard.stone, CafeYard.trail]
      : CafeLayout.guideAisles;
  for (final route in paths) {
    for (var i = 1; i < route.length; i++) {
      final a = route[i - 1], b = route[i];
      final dx = b.x - a.x, dz = b.z - a.z;
      final length = dx * dx + dz * dz;
      if (length == 0) continue;
      final left = ((math.min(a.x, b.x) - edge - grid.left) / step)
          .ceil()
          .clamp(0, columns - 1);
      final right = ((math.max(a.x, b.x) + edge - grid.left) / step)
          .floor()
          .clamp(0, columns - 1);
      final top = ((math.min(a.z, b.z) - edge - grid.top) / step).ceil().clamp(
        0,
        rows - 1,
      );
      final bottom = ((math.max(a.z, b.z) + edge - grid.top) / step)
          .floor()
          .clamp(0, rows - 1);
      for (var z = top; z <= bottom; z++) {
        for (var x = left; x <= right; x++) {
          final u = grid.left + x * step - a.x;
          final v = grid.top + z * step - a.z;
          final t = ((u * dx + v * dz) / length).clamp(0.0, 1.0);
          final across = u - dx * t, along = v - dz * t;
          final distance = math.sqrt(across * across + along * along);
          final weight =
              1 +
              (offPath - 1) *
                  ((distance - center) / (edge - center)).clamp(0.0, 1.0);
          final index = z * columns + x;
          weights[index] = math.min(weights[index], weight);
        }
      }
    }
  }
  return weights;
}
