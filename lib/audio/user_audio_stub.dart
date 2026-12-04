import 'audio_session_policy.dart';

// Native outputs configure AVAudioSession through their own player context.
class UserAudioSession {
  UserAudioSession({UserAudioMode mode = UserAudioMode.playback});

  void activate() {}
  void release() {}
}
