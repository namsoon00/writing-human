import 'dart:async';

import 'package:flutter/foundation.dart';

import 'user_audio.dart';
import 'cafe_yard_voice.dart';
import 'cafe_yard_voice_native.dart'
    if (dart.library.js_interop) 'cafe_yard_voice_web.dart';

enum CafeYardCue {
  step('yard-step', .045),
  pond('yard-pond', .11),
  cup('place', .85),
  bell('bell', .10);

  const CafeYardCue(this._file, this.gain);
  final String _file;
  String get asset => 'audio/cafe-$_file.wav';
  final double gain;
}

/// One voice for the yard. Footsteps get dropped while a deliberate cue is
/// playing, and another tap never queues a second copy of a ringing bell.
class CafeCalmAudio {
  CafeCalmAudio({CafeYardVoice Function()? createVoice})
    : _createVoice = createVoice ?? createCafeYardVoice;

  final CafeYardVoice Function() _createVoice;
  final _session = UserAudioSession(mode: UserAudioMode.ambient);
  final _listening = ValueNotifier(false);
  ValueListenable<bool> get listening => _listening;

  CafeYardVoice? _voice;
  Future<void> _operations = Future<void>.value();
  CafeYardCue? _requested, _playing;
  int _request = 0;
  bool _disposed = false;

  void prepare(CafeYardCue cue) {
    if (_disposed) return;
    try {
      (_voice ??= _createVoice()).prepare(cue.asset);
    } on Object {
      // Audio availability must not interrupt the physical interaction.
    }
  }

  void play(CafeYardCue cue, {bool barefoot = false}) {
    if (_disposed ||
        _requested == cue ||
        (cue == CafeYardCue.step && _requested != null)) {
      return;
    }
    _requested = cue;
    final request = ++_request;
    _listening.value = cue == CafeYardCue.pond;
    _schedule(() async {
      if (request != _request) return;
      await _stopPlayer(fadePond: true);
      if (request != _request) return;
      try {
        final voice = _voice ??= _createVoice();
        _session.activate();
        _playing = cue;
        final started = await voice.play(
          cue.asset,
          cue.gain * (barefoot ? .72 : 1),
          isCurrent: () => request == _request,
          onComplete: () {
            if (request != _request) return;
            _playing = null;
            _clearCue();
          },
        );
        if (!started && request == _request) {
          _playing = null;
          _clearCue();
        }
      } on Object {
        if (request == _request) _clearCue();
        await _stopPlayer(fadePond: false);
      }
    });
  }

  void stop({CafeYardCue? only, bool fadePond = false}) {
    if (_disposed ||
        (_requested == null && _playing == null) ||
        (only != null && _requested != only)) {
      return;
    }
    final request = ++_request;
    _requested = null;
    _listening.value = false;
    _schedule(() async {
      if (request == _request) {
        await _stopPlayer(fadePond: fadePond);
        if (request == _request) _session.release();
      }
    });
  }

  void _clearCue() {
    _requested = null;
    _session.release();
    _listening.value = false;
  }

  void _schedule(Future<void> Function() operation) {
    _operations = _operations.then((_) => operation());
  }

  Future<void> _stopPlayer({required bool fadePond}) async {
    final voice = _voice;
    final previous = _playing;
    if (voice == null || previous == null) return;
    final request = _request;
    if (fadePond && previous == CafeYardCue.pond) {
      try {
        for (final level in [.72, .46, .22, .05]) {
          if (request != _request || _disposed) break;
          await voice.setVolume(previous.gain * level);
          await Future<void>.delayed(const Duration(milliseconds: 42));
        }
      } on Object {
        // A media device can disappear while fading. Still stop the voice.
      }
    }
    _playing = null;
    try {
      await voice.stop();
    } on Object {
      // A disconnected output has already stopped.
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _request++;
    _session.release();
    _listening.dispose();
    _schedule(() async {
      await _stopPlayer(fadePond: false);
      try {
        await _voice?.dispose();
      } on Object {
        // The route can close while a browser is releasing its media elements.
      }
    });
  }
}
