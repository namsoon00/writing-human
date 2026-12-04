import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import 'cafe_yard_voice.dart';

CafeYardVoice createCafeYardVoice() => _WebYardVoice();

class _WebYardVoice implements CafeYardVoice {
  web.AudioContext? _context;
  Future<void>? _resuming;
  web.AudioBufferSourceNode? _source;
  web.GainNode? _gain;
  final _buffers = <String, Future<web.AudioBuffer?>>{};

  @override
  void prepare(String asset) {
    final context = _context ??= web.AudioContext();
    // Resume during the tap, before the destination or cup animation starts.
    if (context.state != 'running' && _resuming == null) {
      _resuming = _resume(context);
    }
    _buffers.putIfAbsent(asset, () => _decode(context, asset));
  }

  Future<void> _resume(web.AudioContext context) async {
    try {
      await context.resume().toDart.timeout(const Duration(seconds: 1));
    } on Object {
      // Another tap can retry if browser policy blocked activation.
    } finally {
      _resuming = null;
    }
  }

  Future<web.AudioBuffer?> _decode(
    web.AudioContext context,
    String asset,
  ) async {
    try {
      final bytes = await rootBundle.load('assets/$asset');
      final payload = bytes.buffer.asUint8List(
        bytes.offsetInBytes,
        bytes.lengthInBytes,
      );
      return await context
          .decodeAudioData(Uint8List.fromList(payload).buffer.toJS)
          .toDart;
    } on Object {
      _buffers.remove(asset);
      return null;
    }
  }

  @override
  Future<bool> play(
    String asset,
    double volume, {
    required bool Function() isCurrent,
    required void Function() onComplete,
  }) async {
    final context = _context;
    final ready = _buffers[asset];
    if (context == null || ready == null) return false;
    final budget =
        asset.endsWith('yard-step.wav') || asset.endsWith('place.wav')
        ? const Duration(milliseconds: 140)
        : const Duration(milliseconds: 900);
    final buffer = await (() async {
      await _resuming;
      return ready;
    })().timeout(budget, onTimeout: () => null);
    if (!isCurrent() || context.state != 'running' || buffer == null) {
      return false;
    }

    final gain = _gain = context.createGain()..gain.value = volume;
    final source = _source = context.createBufferSource()..buffer = buffer;
    source.connect(gain);
    gain.connect(context.destination);
    source.onended = ((web.Event _) {
      _disconnect();
      onComplete();
    }).toJS;
    source.start();
    return true;
  }

  void _disconnect({bool stop = false}) {
    final source = _source;
    _source = null;
    if (source != null) {
      source.onended = null;
      if (stop) source.stop();
      source.disconnect();
    }
    _gain?.disconnect();
    _gain = null;
  }

  @override
  Future<void> setVolume(double volume) async {
    _gain?.gain.value = volume;
  }

  @override
  Future<void> stop() async => _disconnect(stop: true);

  @override
  Future<void> dispose() async {
    _disconnect(stop: true);
    _buffers.clear();
    await _context?.close().toDart;
  }
}
