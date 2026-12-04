/// Shared page-level policy; no audio, timers or resources are created here.
abstract interface class AudioSessionAccess {
  String? get type;
  set type(String value);
}

enum UserAudioMode { ambient, playback }

class AudioSessionLeases {
  AudioSessionLeases(this.access);
  final AudioSessionAccess access;
  final _owners = <Object, UserAudioMode>{};
  String? _previous, _applied;

  bool acquire(Object owner, {UserAudioMode mode = UserAudioMode.playback}) {
    try {
      final current = access.type;
      if (current == null ||
          current == 'play-and-record' ||
          (_owners.isNotEmpty && current != _applied)) {
        return false;
      }
      final previous = _previous ?? current;
      final wantsPlayback =
          mode == UserAudioMode.playback ||
          _owners.entries.any(
            (entry) =>
                entry.key != owner && entry.value == UserAudioMode.playback,
          );
      final target = _target(previous, wantsPlayback);
      if (current != target) access.type = target;
      if (access.type != target) return false;
      _previous = previous;
      _applied = target;
      _owners[owner] = mode;
      return true;
    } catch (_) {
      // Older/embedded browsers may expose an unsupported or read-only API.
      return false;
    }
  }

  void release(Object owner) {
    if (_owners.remove(owner) == null) return;
    final previous = _previous!;
    final applied = _applied;
    final target = _owners.isEmpty
        ? previous
        : _target(previous, _owners.containsValue(UserAudioMode.playback));
    if (_owners.isEmpty) {
      _previous = null;
      _applied = null;
    }
    try {
      // Follow a change made by another feature without reclaiming its session.
      if (access.type != applied || target == applied) return;
      access.type = target;
      if (_owners.isNotEmpty && access.type == target) _applied = target;
    } catch (_) {
      // Releasing a session must not prevent audio resources being closed.
    }
  }

  // A session already used for exclusive media stays exclusive until its
  // original owner changes it.
  String _target(String previous, bool wantsPlayback) =>
      wantsPlayback || previous == 'playback' ? 'playback' : 'ambient';
}
