import 'cafe_camera.dart';

/// Physical proportions of small A. The navigation rig remains independent of
/// the visible head: floor picking, existing routes and room data keep metres.
abstract final class CafeBody {
  static const width = .84, torsoScale = .65;
  static const headWidth = 1.27, headScale = .96;
  static const gaitLength = .57;
  static const walkSpeed = .64, strollSpeed = .58, destinationSpeed = 1.0;
  static double destinationGaitLength(double speed) =>
      gaitLength +
      .13 * ease((speed - walkSpeed) / (destinationSpeed - walkSpeed));
  static const chairSeatHeight = .385;
  static const meditationMatTop = .052, meditationDrop = .34;
  static double ease(double t) {
    final x = t.clamp(0.0, 1.0);
    return x * x * x * (10 + x * (-15 + x * 6));
  }

  static double seated(CafeCamera rig) =>
      ((1.62 - rig.position.y) / .44).clamp(0.0, 1.0);
  static double meditation(CafeCamera rig) =>
      ((1.18 - rig.position.y) / .40).clamp(0.0, 1.0);
  static double headDrop(CafeCamera rig) =>
      .0245 * seated(rig) * (1 - meditation(rig)) +
      meditationDrop * meditation(rig);
}
