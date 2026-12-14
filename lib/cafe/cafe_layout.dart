import 'cafe_camera.dart';

/// Approved central garden opening and furniture base positions. Saved item
/// offsets still travel with their original parent and are never rewritten.
abstract final class CafeLayout {
  static const gardenWall = -4.4;
  static const shelfWall = 1.2;
  static const halfSpan = 3.9;
  static const cabinetShift = -3.25;
  static const sideWindow = 3.06;
  static const openingHalfWidth = 2.10;
  static const openingHeight = 2.74;
  static const gardenAisle = -1.50;
  static const gardenAisleHalfWidth = .60;
  static const writingTableRadius = .38;
  static const writingDeskOffset = CafePoint(2.08, 0, -1.41);
  static const gardenEntry = CafePoint(0, 1.62, 2.35);
  static const pond = CafePoint(-2.05, .095, 1.0);
  static const pondRadiusX = .86, pondRadiusZ = 1.12;

  static bool inPond(CafePoint point) {
    final x = (point.x - pond.x) / pondRadiusX;
    final z = (point.z - pond.z) / pondRadiusZ;
    return x * x + z * z < 1;
  }

  static const guideAisles = [
    [CafePoint(-3.85, 0, gardenAisle), CafePoint(.66, 0, gardenAisle)],
    [CafePoint(-.70, 0, gardenAisle), CafePoint(-.70, 0, 2.95)],
    [CafePoint(-1.95, 0, -1.95), CafePoint(.03, 0, -1.95)],
  ];

  static CafePoint offset(String id) => switch (id) {
    'cafe.cabinet' => const CafePoint(cabinetShift, 0, 0),
    'desk.window' => writingDeskOffset,
    'reading.chair' => const CafePoint(.62, 0, .38),
    'reading.chair.companion' => const CafePoint(-.29, 0, .28),
    'desk.windowMiddle' => const CafePoint(0, 0, -3.05),
    'desk.windowRear' => const CafePoint(0, 0, -sideWindow + 1.85),
    _ => const CafePoint(0, 0, 0),
  };
}
