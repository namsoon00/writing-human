import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/audio/audio_session_policy.dart';
import 'package:writing_human/audio/user_audio_context.dart';

class _Access implements AudioSessionAccess {
  String? value = 'ambient';
  bool denied = false, ignored = false;
  final writes = <String>[];
  @override
  String? get type => value;
  @override
  set type(String next) {
    if (denied) throw StateError('read only');
    if (ignored) return;
    writes.add(next);
    value = next;
  }
}

void main() {
  test(
    'Audio policy stays idle until an explicit request and restores on end',
    () {
      final access = _Access(), owner = Object();
      final sessions = AudioSessionLeases(access);
      expect(access.writes, isEmpty);
      expect(sessions.acquire(owner), isTrue);
      expect(access.type, 'playback');
      sessions.release(owner);
      expect(access.type, 'ambient');
    },
  );
  test('Paper and music requests share an ambient lease', () {
    final access = _Access()..value = 'auto';
    final writing = Object(), music = Object();
    final sessions = AudioSessionLeases(access);
    expect(sessions.acquire(writing, mode: UserAudioMode.ambient), isTrue);
    expect(sessions.acquire(writing, mode: UserAudioMode.ambient), isTrue);
    expect(sessions.acquire(music, mode: UserAudioMode.ambient), isTrue);
    sessions.release(writing);
    sessions.release(writing);
    expect(access.type, 'ambient');
    sessions.release(music);
    expect(access.writes, ['ambient', 'auto']);
  });

  test('Starting narration temporarily takes priority over mixed playback', () {
    final access = _Access()..value = 'auto';
    final paper = Object(), music = Object(), narration = Object();
    final sessions = AudioSessionLeases(access);
    sessions.acquire(music, mode: UserAudioMode.ambient);
    sessions.acquire(narration);
    sessions.acquire(paper, mode: UserAudioMode.ambient);
    expect(access.type, 'playback');
    sessions.release(narration);
    expect(access.type, 'ambient');
    sessions.release(music);
    expect(access.type, 'ambient');
    sessions.release(paper);
    expect(access.writes, ['ambient', 'playback', 'ambient', 'auto']);
  });
  test(
    'Unavailable or denied APIs fail safely without a bogus session owner',
    () {
      for (final access in [
        _Access()..value = null,
        _Access()..denied = true,
        _Access()..ignored = true,
      ]) {
        final sessions = AudioSessionLeases(access), owner = Object();
        final original = access.type;
        expect(sessions.acquire(owner), isFalse);
        sessions.release(owner);
        expect(access.type, original);
      }
    },
  );
  test(
    'Another feature taking the session is not overwritten during cleanup',
    () {
      final access = _Access(), owner = Object();
      final sessions = AudioSessionLeases(access);
      sessions.acquire(owner);
      access.value = 'play-and-record';
      expect(sessions.acquire(Object()), isFalse);
      sessions.release(owner);
      expect(access.type, 'play-and-record');
    },
  );
  test(
    'A pre-existing media session remains playback after this sound finishes',
    () {
      final access = _Access()..value = 'playback';
      final sessions = AudioSessionLeases(access), owner = Object();
      sessions.acquire(owner, mode: UserAudioMode.ambient);
      sessions.release(owner);
      expect(access.type, 'playback');
      expect(access.writes, isEmpty);
    },
  );
  test(
    'Native iPhone audio uses playback with mixing, without a recording route',
    () {
      final context = userAudioIOS();
      expect(context.category, AVAudioSessionCategory.playback);
      expect(context.options, {AVAudioSessionOptions.mixWithOthers});
    },
  );
}
