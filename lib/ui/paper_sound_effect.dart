import '../data/model.dart';

const _pencilVolume = WritingStyle.defaultWritingSoundVolume / 100;

enum PaperSoundEffect {
  pencilShort(
    'pencil-contact-short.wav',
    _pencilVolume,
    Duration(milliseconds: 97),
  ),
  pencilStraight(
    'pencil-contact-straight.wav',
    _pencilVolume,
    Duration(milliseconds: 189),
    gain: .78,
  ),
  pencilSweep(
    'pencil-contact-sweep.wav',
    _pencilVolume,
    Duration(milliseconds: 205),
    gain: .90,
  ),
  pencilBend(
    'pencil-contact-bend.wav',
    _pencilVolume,
    Duration(milliseconds: 272),
    gain: .55,
  ),
  pageTurn('page-turn.mp3', .42, Duration(milliseconds: 627));

  const PaperSoundEffect(
    this.file,
    this.volume,
    this.interval, {
    this.gain = 1,
  });

  static const pencilContacts = [
    pencilShort,
    pencilStraight,
    pencilSweep,
    pencilBend,
  ];

  final String file;
  final double volume, gain;

  // Clip length. Pencil contacts use it to leave space between strokes.
  final Duration interval;

  String get asset => 'audio/$file';
}

class PaperSoundRequest {
  PaperSoundRequest(this.effect, this.isCurrent, {double? volume})
    : volume = (volume ?? effect.volume) * effect.gain,
      _age = Stopwatch()..start();

  static const lifetime = Duration(milliseconds: 240);

  final PaperSoundEffect effect;
  final double volume;
  final bool Function() isCurrent;
  final Stopwatch _age;

  bool get canPlay => _age.elapsed < lifetime && isCurrent();
}

abstract interface class PaperSoundPlayback {
  void play(PaperSoundRequest request);
  void pause();
  Future<void> dispose();
}
