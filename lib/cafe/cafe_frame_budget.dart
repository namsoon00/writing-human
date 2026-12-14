/// Tracks sustained active-frame delays. Input and camera updates always use
/// their own elapsed time. Only scenery uses the selected rendering budget.
final class CafeFrameBudget {
  bool economy = false;
  double _pressure = 0;
  double _recovery = 0;

  void sample(double seconds) {
    if (!seconds.isFinite || seconds <= 0) return;
    if (seconds > .030) {
      // A single hitch must not force a lower budget. Sustained very slow
      // frames still count even when they exceed the motion step limit.
      _pressure = (_pressure + seconds.clamp(0, .10)).clamp(0, .48);
      _recovery = 0;
      if (_pressure >= .48) economy = true;
    } else {
      _pressure = (_pressure - seconds * 1.5).clamp(0, .48);
      if (!economy) return;
      _recovery += seconds;
      if (_recovery >= 8) {
        economy = false;
        _recovery = 0;
      }
    }
  }
}
