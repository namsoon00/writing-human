import 'cafe_camera.dart';

/// Approved central garden opening and furniture base positions. Saved item
/// offsets still travel with their original parent and are never rewritten.
abstract final class CafeLayout {
  static const openingHalfWidth = 2.10;
  static const openingHeight = 2.74;
  static const entrance = CafePoint(0, 1.62, 0);
  static const gardenEntry = CafePoint(0, 1.62, 2.35);
  static const pond = CafePoint(-2.05, .095, 1.0);
  static const pondRadiusX = .86, pondRadiusZ = 1.12;

  static bool inPond(CafePoint point) {
    final x = (point.x - pond.x) / pondRadiusX;
    final z = (point.z - pond.z) / pondRadiusZ;
    return x * x + z * z < 1;
  }

  static const guideAisles = [
    [CafePoint(-3.85, 0, 0), CafePoint(3.25, 0, 0)],
    [CafePoint(-1.65, 0, -3.7), CafePoint(-1.65, 0, 3.65)],
    [CafePoint(2.2, 0, -3.6), CafePoint(2.2, 0, 3.6)],
    [CafePoint(-2.65, 0, 3.5), CafePoint(2.75, 0, 3.5)],
  ];

  static CafePoint offset(String id) => switch (id) {
    'shared' => const CafePoint(.8, 0, -2.6),
    'desk.window' => const CafePoint(0, 0, 1.35),
    'desk.windowMiddle' => const CafePoint(0, 0, -3.05),
    'desk.windowRear' => const CafePoint(2.6, 0, 5.45),
    _ => const CafePoint(0, 0, 0),
  };
}
