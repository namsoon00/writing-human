import 'dart:convert';
import '../data/writing_ink.dart';
import 'cafe_home.dart';
import 'cafe_tea.dart';
import 'cafe_atmosphere.dart';
import 'dart:math' as math;

class CafePose {
  const CafePose({this.x = 0, this.y = 0, this.z = 0, this.turn = 0});
  final double x, y, z, turn;
  CafePose copy({double? x, double? y, double? z, double? turn}) => CafePose(
    x: x ?? this.x,
    y: y ?? this.y,
    z: z ?? this.z,
    turn: turn ?? this.turn,
  );
  Map<String, Object> toJson() => {'x': x, 'y': y, 'z': z, 'turn': turn};
  factory CafePose.read(Map<String, dynamic> j) {
    double number(String key) {
      final v = j[key];
      if (v is! num || !v.isFinite) {
        throw const FormatException('Invalid room position');
      }
      return v.toDouble();
    }

    final p = CafePose(
      x: number('x'),
      y: number('y'),
      z: number('z'),
      turn: number('turn'),
    );
    if (p.x.abs() > 1.5 ||
        p.z.abs() > 1.5 ||
        p.y.abs() > .5 ||
        p.turn.abs() > math.pi * 2 + .01) {
      throw const FormatException('Room position out of bounds');
    }
    return p;
  }
}

enum CafeDeskPen {
  fountain('만년필'),
  ballpoint('육각 볼펜'),
  pencil('연필'),
  smooth('매끄러운 볼펜'),
  gel('젤펜'),
  light('옅은 볼펜');

  const CafeDeskPen(this.label);
  final String label;

  static const displayOrder = [ballpoint, smooth, gel, fountain, light, pencil];

  bool get usesAlternateTip => this != fountain;

  WritingPenPreset get writingPreset => switch (this) {
    fountain => WritingPenPreset.fountain,
    ballpoint => WritingPenPreset.hexagonal,
    smooth => WritingPenPreset.smooth,
    gel => WritingPenPreset.gel,
    light => WritingPenPreset.light,
    pencil => WritingPenPreset.pencil,
  };

  int get barrelColor => switch (this) {
    fountain => 0xff4d3328,
    ballpoint => 0xffe8dfce,
    pencil => 0xffbd976b,
    smooth => 0xff526963,
    gel => 0xff75678d,
    light => 0xffc69c80,
  };
}

enum CafeCharacter { man, woman }

class CafeSpace {
  static const stoneStackLimit = 4;
  const CafeSpace({
    this.atmosphere = const CafeAtmosphere(),
    this.soundEnabled = false,
    this.focusMusicEnabled = false,
    this.home = const CafeHome(),
    this.deskTea = const CafeDeskTea(),
    this.character = CafeCharacter.man,
    this.stackedStones = 0,
    this.poses = const {},
    this.amounts = const {},
    this.uses = const {},
    this.finishes = const {},
    this.accents = const {},
    this.selectedDeskPen,
    this.states = const {},
    this.lights = const {},
    this.frames = const {},
    this.mats = const {},
    this.art = const {},
    this.brightness = 1,
    this.warmth = .5,
    this.cushion = 0,
    this.mug = 0,
    this.pot = 0,
    this.selectedBookId,
    this.hasNotebookChoice = false,
    this.bookOpen = true,
    this.cupFull = true,
    this.gardenTea = false,
    this.doorOpen = true,
  });
  final CafeHome home;
  final CafeDeskTea deskTea;
  final CafeCharacter character;
  final int stackedStones;
  final CafeAtmosphere atmosphere;
  final bool soundEnabled, focusMusicEnabled;
  final Map<String, CafePose> poses;
  final Map<String, int> amounts;
  final Map<String, bool> uses;
  int amount(String id, {int fallback = 3}) {
    final full = id == 'shared.cup'
        ? cupFull
        : id == 'garden.cup'
        ? gardenTea
        : fallback > 0;
    return state(id, fallback: full)
        ? amounts[id] ?? (fallback > 0 ? fallback : 3)
        : 0;
  }

  CafeSpace withAmount(String id, int value) =>
      withState(id, value > 0).copy(amounts: {...amounts, id: value});
  CafeSpace withUse(String id, bool value) => copy(uses: {...uses, id: value});
  final Map<String, int> finishes, accents;
  static const _penId = 'desk.window.pen';
  static const _firstSparePen = 'desk.window.penTray.first';
  final CafeDeskPen? selectedDeskPen;
  CafeDeskPen get deskPen =>
      selectedDeskPen ??
      CafeDeskPen.values[accent(_penId).clamp(0, CafeDeskPen.pencil.index)];

  List<CafeDeskPen> get spareDeskPens {
    const legacyPens = [
      CafeDeskPen.fountain,
      CafeDeskPen.ballpoint,
      CafeDeskPen.pencil,
    ];
    final available = legacyPens
        .where((pen) => pen != deskPen)
        .take(2)
        .toList();
    if (available.last.index == accents[_firstSparePen]) {
      return [available.last, available.first];
    }
    return available;
  }

  CafeSpace withDeskPen(CafeDeskPen pen) {
    if (pen == deskPen) return this;
    final left = spareDeskPens.first;
    return copy(
      selectedDeskPen: pen,
      accents: {
        ...accents,
        if (pen.index <= CafeDeskPen.pencil.index) _penId: pen.index,
        _firstSparePen: left == pen && deskPen.index <= CafeDeskPen.pencil.index
            ? deskPen.index
            : left.index,
      },
    );
  }

  static const teaSetAccent = 'desk.window.teaSet';
  static const penHolderAccent = 'desk.window.penHolder';
  int get teaSetIndex => accent(teaSetAccent);
  int get penHolderIndex => accent(penHolderAccent);
  CafeSpace withTeaSet(int index) => withAccent(teaSetAccent, index);
  CafeSpace withPenHolder(int index) => withAccent(penHolderAccent, index);

  final Map<String, bool> states;
  final Map<String, double> lights;
  int finish(String id, {int fallback = 0}) => finishes[id] ?? fallback;
  int accent(String id, {int fallback = 0}) => accents[id] ?? fallback;
  bool state(String id, {bool fallback = true}) => states[id] ?? fallback;
  double light(String id) => state(id) ? lights[id] ?? 1 : 0;
  CafeSpace withFinish(String id, int value) =>
      copy(finishes: {...finishes, id: value});
  CafeSpace withAccent(String id, int value) =>
      copy(accents: {...accents, id: value});
  CafeSpace withState(String id, bool value) => copy(
    states: {...states, id: value},
    amounts: amounts.containsKey(id) ? {...amounts, id: value ? 3 : 0} : null,
    bookOpen: id == "shared.book" ? value : null,
    cupFull: id == "shared.cup" ? value : null,
    gardenTea: id == "garden.cup" ? value : null,
  );
  CafeSpace withLight(String id, double value) =>
      copy(lights: {...lights, id: value});
  CafeSpace resetItem(String id) => copy(
    home: id == 'ritual.memory' ? home.copy(clearPinned: true) : null,
    poses: {...poses}..remove(id),
    amounts: {...amounts}..remove(id),
    uses: {...uses}..remove(id),
    finishes: {...finishes}..remove(id),
    accents: {...accents}..remove(id),
    states: {...states}..remove(id),
    lights: {...lights}..remove(id),
    frames: {...frames}..remove(id),
    mats: {...mats}..remove(id),
    art: {...art}..remove(id),
    bookOpen: id == 'shared.book' ? true : null,
    cupFull: id == 'shared.cup' ? true : null,
    gardenTea: id == 'garden.cup' ? false : null,
  );
  final Map<String, int> frames, mats, art;
  final String? selectedBookId;
  final bool hasNotebookChoice;
  final double brightness, warmth;
  final int cushion, mug, pot;
  final bool bookOpen, cupFull, gardenTea, doorOpen;
  // Let untouched desks use the new arrangement while honoring saved offsets
  // in the same physical coordinates, including an explicitly saved zero.
  CafePose pose(String id) =>
      poses[id] ??
      switch (id) {
        'desk.window.vase' => const CafePose(x: -.365, z: -.378),
        CafeDeskTea.cupId => const CafePose(x: -.203, z: .685),
        CafeDeskTea.kettleId => const CafePose(x: .069, z: .171),
        CafeDeskTea.potId => const CafePose(x: -.025, z: -.099),
        'ritual.window.today' => const CafePose(x: .078, z: -.067),
        'lamp.desk.window' => const CafePose(x: -.240, z: -.105),
        'desk.window.sourceBook' => const CafePose(
          x: -.614,
          z: -.102,
          turn: -.025,
        ),
        'desk.window.dailyBook' => const CafePose(
          x: -.605,
          z: -.071,
          turn: .035,
        ),
        'desk.window.penTray' => const CafePose(x: .160, z: .026),
        'desk.window.book' => const CafePose(x: .060),
        'desk.window.pen' => const CafePose(x: -.015, z: -.635, turn: -.10),
        _ => const CafePose(),
      };
  CafeSpace copy({
    CafeAtmosphere? atmosphere,
    bool? soundEnabled,
    bool? focusMusicEnabled,
    CafeHome? home,
    CafeDeskTea? deskTea,
    CafeCharacter? character,
    int? stackedStones,
    Map<String, CafePose>? poses,
    Map<String, int>? amounts,
    Map<String, bool>? uses,
    Map<String, int>? finishes,
    Map<String, int>? accents,
    CafeDeskPen? selectedDeskPen,
    Map<String, bool>? states,
    Map<String, double>? lights,
    Map<String, int>? frames,
    Map<String, int>? mats,
    Map<String, int>? art,
    double? brightness,
    double? warmth,
    int? cushion,
    int? mug,
    int? pot,
    String? selectedBookId,
    bool clearBook = false,
    bool? hasNotebookChoice,
    bool? bookOpen,
    bool? cupFull,
    bool? gardenTea,
    bool? doorOpen,
  }) => CafeSpace(
    atmosphere: atmosphere ?? this.atmosphere,
    soundEnabled: soundEnabled ?? this.soundEnabled,
    focusMusicEnabled: focusMusicEnabled ?? this.focusMusicEnabled,
    home: home ?? this.home,
    deskTea: deskTea ?? this.deskTea,
    character: character ?? this.character,
    stackedStones: stackedStones ?? this.stackedStones,
    poses: poses ?? this.poses,
    amounts: amounts ?? this.amounts,
    uses: uses ?? this.uses,
    finishes: finishes ?? this.finishes,
    accents: accents ?? this.accents,
    selectedDeskPen: selectedDeskPen ?? this.selectedDeskPen,
    states: states ?? this.states,
    lights: lights ?? this.lights,
    frames: frames ?? this.frames,
    mats: mats ?? this.mats,
    art: art ?? this.art,
    brightness: brightness ?? this.brightness,
    warmth: warmth ?? this.warmth,
    cushion: cushion ?? this.cushion,
    mug: mug ?? this.mug,
    pot: pot ?? this.pot,
    selectedBookId: clearBook ? null : selectedBookId ?? this.selectedBookId,
    hasNotebookChoice: hasNotebookChoice ?? this.hasNotebookChoice,
    bookOpen: bookOpen ?? this.bookOpen,
    cupFull: cupFull ?? this.cupFull,
    gardenTea: gardenTea ?? this.gardenTea,
    doorOpen: doorOpen ?? this.doorOpen,
  );
  CafeSpace withNotebook(String? id) =>
      copy(selectedBookId: id, clearBook: id == null, hasNotebookChoice: true);

  Map<String, dynamic> toJson() => {
    'version': 7,
    'atmosphere': atmosphere.toJson(),
    'soundEnabled': soundEnabled,
    if (focusMusicEnabled) 'focusMusicEnabled': true,
    'home': home.toJson(),
    if (deskTea.leaves != null || deskTea.cupTea != null)
      'deskTea': deskTea.toJson(),
    if (character != CafeCharacter.man) 'character': character.name,
    if (stackedStones > 0) 'stackedStones': stackedStones,
    'amounts': amounts,
    'uses': uses,
    'finishes': finishes,
    'accents': accents,
    if (selectedDeskPen case final pen?) 'deskPen': pen.name,
    'states': states,
    'lights': lights,
    'poses': poses.map((k, v) => MapEntry(k, v.toJson())),
    'frames': frames,
    'mats': mats,
    'art': art,
    'brightness': brightness,
    'warmth': warmth,
    'cushion': cushion,
    'mug': mug,
    'pot': pot,
    'selectedBookId': selectedBookId,
    if (hasNotebookChoice) 'hasNotebookChoice': true,
    'bookOpen': bookOpen,
    'cupFull': cupFull,
    'gardenTea': gardenTea,
    'doorOpen': doorOpen,
  };
  String encode() => jsonEncode(toJson());
  factory CafeSpace.decode(String raw) {
    final j = jsonDecode(raw);
    if (j is! Map<String, dynamic> ||
        ![1, 2, 3, 4, 5, 6, 7].contains(j['version'])) {
      throw const FormatException('Invalid room data');
    }
    final stackedStones = j['stackedStones'] ?? 0;
    if (stackedStones is! int ||
        stackedStones < 0 ||
        stackedStones > stoneStackLimit) {
      throw const FormatException('Invalid stone stack');
    }
    final selected = j['selectedBookId'];
    if (selected != null && (selected is! String || selected.length > 256)) {
      throw const FormatException('Invalid book reference');
    }
    Map<String, T> map<T>(String key, T Function(dynamic) read) {
      final v =
          j[key] ??
          ((j['version'] < 3 && const {'amounts', 'uses'}.contains(key)) ||
                  j['version'] == 1 &&
                      const {
                        'finishes',
                        'accents',
                        'states',
                        'lights',
                      }.contains(key)
              ? <String, dynamic>{}
              : null);
      if (v is! Map<String, dynamic> || v.length > 256) {
        throw const FormatException('Invalid room objects');
      }
      return Map.unmodifiable(
        v.map((k, v) {
          if (k.length > 100 || !RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(k)) {
            throw const FormatException('Invalid room object ID');
          }
          return MapEntry(k, read(v));
        }),
      );
    }

    int index(dynamic v) {
      if (v is! int || v < 0 || v > 2) {
        throw const FormatException('Invalid decoration');
      }
      return v;
    }

    double number(String key, double min, double max) {
      final v = j[key];
      if (v is! num || !v.isFinite || v < min || v > max) {
        throw const FormatException('Invalid lighting');
      }
      return v.toDouble();
    }

    bool flag(String k) {
      if (j[k] is! bool) throw const FormatException('Invalid object state');
      return j[k] as bool;
    }

    return CafeSpace(
      stackedStones: stackedStones,
      soundEnabled: j.containsKey('soundEnabled') && flag('soundEnabled'),
      focusMusicEnabled:
          j.containsKey('focusMusicEnabled') && flag('focusMusicEnabled'),
      atmosphere: j['version'] < 5
          ? const CafeAtmosphere()
          : CafeAtmosphere.read(j['atmosphere'], legacy: j['version'] == 5),
      home: j['version'] < 4 ? const CafeHome() : CafeHome.read(j['home']),
      deskTea: CafeDeskTea.read(j['deskTea']),
      character: j['character'] == 'woman'
          ? CafeCharacter.woman
          : CafeCharacter.man,
      amounts: map('amounts', (v) {
        if (v is! int || v < 0 || v > 3) {
          throw const FormatException('Invalid drink amount');
        }
        return v;
      }),
      uses: map('uses', (v) {
        if (v is! bool) throw const FormatException('Invalid use state');
        return v;
      }),
      finishes: map('finishes', index),
      accents: map('accents', index),
      selectedDeskPen: CafeDeskPen.values
          .where((pen) => pen.name == j['deskPen'])
          .firstOrNull,
      states: map('states', (v) {
        if (v is! bool) throw const FormatException('Invalid item state');
        return v;
      }),
      lights: map('lights', (v) {
        if (v is! num || !v.isFinite || v < .2 || v > 1.25) {
          throw const FormatException('Invalid item light');
        }
        return v.toDouble();
      }),
      poses: map(
        'poses',
        (v) => CafePose.read(Map<String, dynamic>.from(v as Map)),
      ),
      frames: map('frames', index),
      mats: map('mats', index),
      art: map('art', index),
      brightness: number('brightness', .8, 1.25),
      warmth: number('warmth', 0, 1),
      cushion: index(j['cushion']),
      mug: index(j['mug']),
      pot: index(j['pot']),
      selectedBookId: j['selectedBookId'] is String
          ? j['selectedBookId'] as String
          : null,
      hasNotebookChoice: j['hasNotebookChoice'] == true,
      bookOpen: flag('bookOpen'),
      cupFull: flag('cupFull'),
      gardenTea: flag('gardenTea'),
      doorOpen: flag('doorOpen'),
    );
  }
}

abstract interface class CafeSpaceStore {
  Future<CafeSpace> load();
  Future<void> save(CafeSpace value);
}

class MemoryCafeSpaceStore implements CafeSpaceStore {
  CafeSpace value = const CafeSpace();
  @override
  Future<CafeSpace> load() async => value;
  @override
  Future<void> save(CafeSpace v) async {
    value = CafeSpace.decode(v.encode());
  }
}

abstract interface class CafeSpaceStoreProvider {
  Future<CafeSpaceStore> openSpaceStore(String scope);
}
