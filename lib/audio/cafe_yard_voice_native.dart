import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import 'cafe_yard_voice.dart';
import 'user_audio_context.dart';

CafeYardVoice createCafeYardVoice() => _NativeYardVoice();

class _NativeYardVoice implements CafeYardVoice {
  final _player = AudioPlayer();
  StreamSubscription<void>? _completion;

  @override
  void prepare(String asset) {}

  @override
  Future<bool> play(
    String asset,
    double volume, {
    required bool Function() isCurrent,
    required void Function() onComplete,
  }) async {
    await _completion?.cancel();
    _completion = _player.onPlayerComplete.listen((_) => onComplete());
    await _player.setReleaseMode(ReleaseMode.stop);
    if (!isCurrent()) return false;
    await _player.play(
      AssetSource(asset),
      volume: volume,
      ctx: AudioContext(
        android: const AudioContextAndroid(
          audioFocus: AndroidAudioFocus.none,
          usageType: AndroidUsageType.game,
        ),
        iOS: userAudioIOS(),
      ),
    );
    return true;
  }

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() async {
    await _completion?.cancel();
    await _player.dispose();
  }
}
