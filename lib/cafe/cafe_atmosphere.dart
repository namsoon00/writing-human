import 'dart:math' as math;
import 'dart:ui';
import 'cafe_camera.dart';

// Retained only to read existing room preferences without discarding data.
enum CafeSound { rain, water, leaves, music }

enum CafeWeather { clear, rain, autumn, snow }

enum CafeSeason {
  spring,
  summer,
  autumn,
  winter;

  static CafeSeason at(DateTime date) => switch (date.month) {
    3 || 4 || 5 => spring,
    6 || 7 || 8 => summer,
    9 || 10 || 11 => autumn,
    _ => winter,
  };

  Color get trees => switch (this) {
    spring => const Color(0xffecffdb),
    summer => const Color(0xffffffff),
    autumn => const Color(0xffffbd87),
    winter => const Color(0xffc0cfbd),
  };

  Color get flowers => switch (this) {
    spring || summer => const Color(0xffffffff),
    autumn => const Color(0xfff2d1a8),
    winter => const Color(0xffdbe1e3),
  };

  Color get lawn => switch (this) {
    spring => const Color(0xffefffe4),
    summer => const Color(0xffffffff),
    autumn => const Color(0xfff5dfab),
    winter => const Color(0xffccd6cb),
  };
}

enum CafeMelody { none, paper, dusk }

/// Preferences only. Playing/muted state and animation progress are not saved.
class CafeAtmosphere {
  const CafeAtmosphere({
    this.flow = true,
    this.volume = .20,
    this.rain = 0,
    this.water = 0,
    this.leaves = 0,
    this.music = 0,
    this.weather,
    this.melody = CafeMelody.none,
    this.environment = 0,
    this.musicVolume = .35,
    this.actions = 1,
    this.weatherMotion = true,
  });
  final CafeWeather? weather;
  final CafeMelody melody;
  final double environment, musicVolume, actions;
  final bool weatherMotion;
  final bool flow;
  final double volume, rain, water, leaves, music;
  double get actionVolume => .20 * volume * actions;
  double level(CafeSound sound) => switch (sound) {
    CafeSound.rain => rain,
    CafeSound.water => water,
    CafeSound.leaves => leaves,
    CafeSound.music => music,
  };
  CafeAtmosphere copy({
    bool? flow,
    double? volume,
    CafeSound? sound,
    double? level,
    CafeWeather? weather,
    CafeMelody? melody,
    double? environment,
    double? musicVolume,
    double? actions,
    bool? weatherMotion,
  }) => CafeAtmosphere(
    flow: flow ?? this.flow,
    volume: volume ?? this.volume,
    rain: sound == CafeSound.rain ? level! : rain,
    water: sound == CafeSound.water ? level! : water,
    leaves: sound == CafeSound.leaves ? level! : leaves,
    music: sound == CafeSound.music ? level! : music,
    weather: weather ?? this.weather,
    melody: melody ?? this.melody,
    environment: environment ?? this.environment,
    musicVolume: musicVolume ?? this.musicVolume,
    actions: actions ?? this.actions,
    weatherMotion: weatherMotion ?? this.weatherMotion,
  );
  Map<String, dynamic> toJson() => {
    'flow': flow,
    'volume': volume,
    for (final sound in CafeSound.values) sound.name: level(sound),
    if (weather != null) 'weather': weather!.name,
    'melody': melody.name,
    'environment': environment,
    'musicVolume': musicVolume,
    'actions': actions,
    'weatherMotion': weatherMotion,
  };
  factory CafeAtmosphere.read(dynamic value, {bool legacy = false}) {
    if (value is! Map<String, dynamic> || value['flow'] is! bool) {
      throw const FormatException('Invalid cafe atmosphere');
    }
    double number(String key) {
      final n = value[key];
      if (n is! num || !n.isFinite || n < 0 || n > 1) {
        throw const FormatException('Invalid cafe sound mix');
      }
      return n.toDouble();
    }

    T? choice<T extends Enum>(String key, List<T> choices) {
      if (!value.containsKey(key)) return null;
      for (final item in choices) {
        if (item.name == value[key]) return item;
      }
      throw FormatException('Invalid cafe $key');
    }

    if (value.containsKey('weatherMotion') && value['weatherMotion'] is! bool) {
      throw const FormatException('Invalid weather motion');
    }
    return CafeAtmosphere(
      flow: value['flow'],
      volume: legacy ? .20 : number('volume'),
      rain: number('rain'),
      water: number('water'),
      leaves: number('leaves'),
      music: number('music'),
      weather: choice('weather', CafeWeather.values),
      melody: choice('melody', CafeMelody.values) ?? CafeMelody.none,
      environment: value.containsKey('environment') ? number('environment') : 0,
      musicVolume: value.containsKey('musicVolume')
          ? number('musicVolume')
          : .35,
      actions: value.containsKey('actions') ? number('actions') : 1,
      weatherMotion: value['weatherMotion'] ?? true,
    );
  }
}

/// Wall-clock daylight and the slower moving foliage shadows.
class CafeLightFrame {
  CafeLightFrame({
    required double seconds,
    required bool flow,
    required this.mood,
    this.localTime,
  }) : seconds = flow && seconds.isFinite ? math.max(0, seconds) : 0,
       assert(mood >= 0 && mood <= 2);
  final double seconds;
  final int mood;
  final DateTime? localTime;
  late final night = _nightFactor();
  double _nightFactor() {
    final now = localTime?.toLocal();
    if (now == null) return 0;
    final localHour = now.hour + now.minute / 60;
    double fade(double t) {
      final x = t.clamp(0.0, 1.0);
      return x * x * (3 - 2 * x);
    }

    return 1 - fade((localHour - 6) / 1.5) * fade((19.5 - localHour) / 2);
  }

  late final double dusk = localTime == null
      ? (1 - math.cos(seconds * math.pi * 2 / 720)) / 2
      : night;
  late final CafePoint indoor = localTime == null
      ? CafePoint(1 - dusk * .18, 1 - dusk * .24, 1 - dusk * .29)
      : CafePoint(1 - night * .12, 1 - night * .15, 1 - night * .19);
  late final CafePoint outdoor = localTime == null
      ? CafePoint(1 - dusk * .32, 1 - dusk * .30, 1 - dusk * .18)
      : CafePoint(1 - night * .72, 1 - night * .68, 1 - night * .49);
  // Diffuse shade in daylight and warm reflected light at night.
  late final CafePoint veranda = CafePoint(
    .84 - dusk * .17,
    .83 - dusk * .21,
    .81 - dusk * .24,
  );
  late final double lamps =
      1 + dusk * (localTime == null ? (mood == 0 ? .18 : .08) : .36);

  Color get skyTop => Color.lerp(
    Color.lerp(
      const [Color(0xffbdd0d7), Color(0xff71849b), Color(0xff617680)][mood],
      const Color(0xff536b7b),
      dusk * .7,
    ),
    const Color(0xff080d1b),
    night,
  )!;
  Color get skyHorizon => Color.lerp(
    Color.lerp(
      const [Color(0xfff4e4c9), Color(0xffdbc0aa), Color(0xffb7b2a4)][mood],
      const Color(0xffb59b87),
      dusk * .6,
    ),
    const Color(0xff1c2840),
    night,
  )!;
  Color weatherSky(Color clear, CafeWeather weather, {bool horizon = false}) {
    final overcast = switch (weather) {
      CafeWeather.rain =>
        horizon ? const Color(0xffd6dad5) : const Color(0xff9faeb1),
      CafeWeather.snow =>
        horizon ? const Color(0xffdce2e1) : const Color(0xffacbac1),
      _ => null,
    };
    if (overcast == null) return clear;
    final nightCloud = horizon
        ? const Color(0xff263447)
        : const Color(0xff141e30);
    return Color.lerp(overcast, nightCloud, night)!;
  }

  double get cloudLight => (1 - night) * (1 - night);
  late final double gardenLamps = lamps + night * 2.5;

  static final _stars = () {
    final random = math.Random(1709);
    return List.generate(144, (_) {
      final y = .17 + random.nextDouble() * .81;
      final angle = random.nextDouble() * math.pi * 2;
      final radius = math.sqrt(1 - y * y);
      final size = random.nextDouble();
      return (
        CafePoint(math.cos(angle) * radius, y, math.sin(angle) * radius),
        .55 + size * .68,
        .28 + size * .38,
      );
    });
  }();

  /// View ratios for the same fixed stars through the glazing and in the yard.
  List<double> stars(CafeCamera camera, CafeWeather weather) {
    if (weather == CafeWeather.rain || weather == CafeWeather.snow) return [];
    final visibility = ((night - .55) / .45).clamp(0.0, 1.0);
    if (visibility == 0) return [];
    final visible = <double>[];
    final forward = camera.forward, right = camera.right, up = camera.up;
    for (final (direction, size, intensity) in _stars) {
      final depth = direction.dot(forward);
      if (depth <= .08) continue;
      visible.addAll([
        direction.dot(right) / depth,
        direction.dot(up) / depth,
        size,
        intensity * visibility,
      ]);
    }
    return visible;
  }

  // Small world-anchored leaf silhouettes on horizontal window surfaces.
  // The same pattern covers paper and timber; it is not a screen overlay.
  double shadow(CafePoint p, CafePoint normal, double breeze) {
    if (night > .98 ||
        mood == 2 ||
        normal.y < .8 ||
        p.x > -1.8 ||
        p.x < -4.4 ||
        !(p.y < .025 || (p.y > .70 && p.y < .85))) {
      return 1;
    }
    final x = p.x + 3.65 - dusk * .35 - .055 * math.sin(breeze * .45);
    final z = (p.z + .04 * math.sin(breeze * .3)) % 1.15;
    var shade = 0.0;
    for (final leaf in const [
      (-.10, .16),
      (-.25, .55),
      (.12, .85),
      (.35, .38),
      (.58, .68),
      (.92, .91),
    ]) {
      final dx = x - leaf.$1, dz = z - leaf.$2;
      final a = (dx * .86 + dz * .5) / .24;
      final b = (-dx * .5 + dz * .86) / .11;
      shade = math.max(shade, (1 - (a * a + b * b)).clamp(0, 1));
    }
    return 1 - shade * (mood == 0 ? .30 : .09) * (1 - dusk * .6);
  }
}

class CafeSoundLevel {
  const CafeSoundLevel(this.volume, this.pan, this.cutoff);
  final double volume, pan, cutoff;
}

class CafeSoundFrame {
  const CafeSoundFrame(
    this.levels, {
    this.melody = CafeMelody.none,
    this.weather = CafeWeather.clear,
    this.environment = 0,
    this.musicVolume = 0,
    this.step,
  });
  final Map<CafeSound, CafeSoundLevel> levels;
  final CafeMelody melody;
  final CafeWeather weather;
  final double environment, musicVolume;
  final int? step;
  factory CafeSoundFrame.at({
    required CafeAtmosphere mix,
    required CafeCamera camera,
    required bool courtyard,
    required bool doorOpen,
    CafeWeather? weather,
    int? step,
  }) {
    // Convert both rooms into the cafe's continuous world coordinates.
    final p = courtyard
        ? CafePoint(
            camera.position.z - 7.4,
            camera.position.y,
            -camera.position.x,
          )
        : camera.position;
    final right = courtyard
        ? CafePoint(camera.right.z, 0, -camera.right.x)
        : camera.right;
    final door = (p - const CafePoint(-4.2, 1.3, -2.65)).length;
    final transmission = courtyard
        ? 1.0
        : doorOpen
        ? .20 + .60 / (1 + door * .65)
        : .08;
    final source = {
      CafeSound.rain: const CafePoint(-4.45, 1.3, .2),
      CafeSound.water: const CafePoint(-7.4, .2, 0),
      CafeSound.leaves: const CafePoint(-6.7, 2.2, -1.5),
      CafeSound.music: const CafePoint(2.8, 1.5, -3.7),
    };
    final values = <CafeSound, CafeSoundLevel>{};
    for (final sound in CafeSound.values) {
      final delta = source[sound]! - p;
      final outside = sound != CafeSound.music;
      final distance = math.sqrt(delta.x * delta.x + delta.z * delta.z);
      final spatial = sound == CafeSound.rain
          ? (courtyard ? .85 : .24 + .65 / (1 + (p.x + 4.4).abs() * .7))
          : outside
          ? transmission
          : courtyard
          ? (doorOpen ? .18 : .035)
          : 1.0;
      // Water and rustle recordings have higher signal levels than the rain.
      final trim = switch (sound) {
        CafeSound.rain => 1.0,
        CafeSound.water => .40,
        CafeSound.leaves || CafeSound.music => .50,
      };
      final gain =
          .48 *
          mix.volume *
          trim *
          mix.level(sound) *
          spatial /
          (1 + distance * .12);
      values[sound] = CafeSoundLevel(
        gain.clamp(0, .48),
        (delta.normalized.dot(right) * .72).clamp(-.72, .72),
        outside != courtyard ? (doorOpen ? 3600 : 1000) : 14000,
      );
    }
    final selectedWeather = weather ?? mix.weather ?? CafeWeather.clear;
    final musicDistance = (p - const CafePoint(1.78, 1.2, -4.35)).length;
    final windowDistance = (p.x + 4.2).abs();
    return CafeSoundFrame(
      Map.unmodifiable(values),
      melody: mix.melody,
      weather: selectedWeather,
      environment:
          mix.volume *
          mix.environment *
          (courtyard ? .30 : .12 * (.35 + .65 / (1 + windowDistance * .4))),
      musicVolume:
          mix.volume *
          mix.musicVolume *
          (courtyard ? .26 : .65) /
          (1 + musicDistance * .08),
      step: step,
    );
  }
}
