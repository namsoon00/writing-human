abstract interface class CafeYardVoice {
  void prepare(String asset);
  Future<bool> play(
    String asset,
    double volume, {
    required bool Function() isCurrent,
    required void Function() onComplete,
  });
  Future<void> setVolume(double volume);
  Future<void> stop();
  Future<void> dispose();
}
