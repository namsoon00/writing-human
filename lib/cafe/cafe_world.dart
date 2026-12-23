import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui';

import '../source/cafe_recommended_books.dart';
import 'cafe_sign_atlas.dart';

import 'cafe_camera.dart';
import 'cafe_models.dart';
import 'cafe_space.dart';
import 'cafe_tea.dart';
import 'cafe_tea_leaf.dart';
import 'cafe_visit.dart';
import 'cafe_yard.dart';
import 'cafe_layout.dart';
import 'cafe_body.dart';
import 'cafe_atmosphere.dart';

part 'cafe_courtyard.dart';
part 'cafe_guide_path.dart';
part 'cafe_yard_geometry.dart';
part 'cafe_stone_garden.dart';
part 'cafe_natural_yard.dart';
part 'cafe_interior.dart';
part 'cafe_objects.dart';
part 'cafe_soft_geometry.dart';
part 'cafe_items.dart';
part 'cafe_use.dart';
part 'cafe_seated_contact.dart';
part 'cafe_tea_geometry.dart';
part 'cafe_home_geometry.dart';
part 'cafe_model_geometry.dart';
part 'cafe_seasons.dart';

/// Geometry edits invalidate renderer and picking caches in constant time.
final class CafeFaces extends ListBase<CafeFace> {
  final _items = <CafeFace?>[];
  int _revision = 0;
  int get revision => _revision;

  @override
  int get length => _items.length;
  @override
  set length(int value) {
    if (value == _items.length) return;
    _items.length = value;
    _revision++;
  }

  @override
  CafeFace operator [](int index) => _items[index]!;
  @override
  void operator []=(int index, CafeFace value) {
    if (identical(_items[index], value)) return;
    _items[index] = value;
    _revision++;
  }

  @override
  void add(CafeFace element) {
    _items.add(element);
    _revision++;
  }

  @override
  void addAll(Iterable<CafeFace> iterable) {
    _items.addAll(iterable);
    _revision++;
  }
}

enum CafeSurface {
  plain,
  paper,
  oak,
  walnut,
  limestone,
  cord,
  brass,
  plaster,
  artwork,
  gravel,
  tree,
  flowers,
  blossom,
  lawn,
  water,
  glass,
  earth,
  fieldstone,
}

enum CafeGrain { x, y, z }

class CafeFace {
  CafeFace(
    this.points,
    this.color, {
    this.wood = false,
    this.unlit = false,
    this.garden = false,
    this.sign = false,
    this.doubleSided = false,
    this.layer = 2,
    this.textureCoordinates,
    this.target,
    this.signRow = 0,
    this.objectId,
    this.part,
    this.artIndex,
    CafeSurface? surface,
    this.grain = CafeGrain.y,
    this.vertexNormals,
    this.vertexColors,
    this.litVertexColors = false,
    this.modelMaterial = false,
    this.materialTint = const Color(0xffffffff),
  }) : surface =
           surface ??
           (wood
               ? (color == CafeWorld.oak ? CafeSurface.oak : CafeSurface.walnut)
               : color == CafeWorld.brass
               ? CafeSurface.brass
               : CafeSurface.plain);
  final CafeSurface surface;
  Color materialTint;
  final CafeGrain grain;
  final List<CafePoint>? vertexNormals;
  final List<Color>? vertexColors;
  final bool litVertexColors, modelMaterial;
  bool get hasUnlitVertexColors => vertexColors != null && !litVertexColors;
  final int signRow;
  final String? objectId;
  String? part;
  final int? artIndex;
  final CafeTarget? target;
  final List<CafePoint> points;
  final Color color;
  final bool wood, unlit, garden, sign, doubleSided;
  Color? get nightEmission => switch (part) {
    'city.window' => const Color(0xffaf8c62),
    'city.window.cool' => const Color(0xff8299aa),
    'yard.lantern.glass' => const Color(0xffffcc80),
    'city.lamp.glass' => const Color(0xffedb678),
    _ => null,
  };

  bool get plantImage =>
      unlit &&
      (surface == CafeSurface.tree ||
          surface == CafeSurface.flowers ||
          surface == CafeSurface.blossom ||
          part == 'plant.loading');

  final int layer;
  final List<Offset>? textureCoordinates;
  late final CafePoint center =
      points.reduce((a, b) => a + b) * (1 / points.length);
  late final CafePoint normal = (points[1] - points[0])
      .cross(points[2] - points[0])
      .normalized;
  late final bool receivesVerandaLight =
      !unlit &&
      normal.y > .9 &&
      points.every((p) => p.y >= -.015 && p.y <= .065);

  Offset materialUv(CafePoint p) {
    final n = normal;
    if (surface == CafeSurface.plain ||
        surface == CafeSurface.paper ||
        surface == CafeSurface.brass ||
        surface == CafeSurface.limestone) {
      return Offset((p.x + p.z * .37) / .45, (p.y + p.z * .29) / .45);
    }
    if (surface == CafeSurface.lawn) return Offset(p.x / 3.2, p.z / 3.2);
    if (surface == CafeSurface.earth) return Offset(p.x / 1.8, p.z / 1.8);
    if (surface == CafeSurface.fieldstone) {
      if (n.y.abs() > .6) return Offset(p.x / .65, p.z / .65);
      return Offset((n.x.abs() > .6 ? p.z : p.x) / .65, -p.y / .65);
    }
    if (surface == CafeSurface.water) return Offset(p.x / 2.8, p.z / 2.8);
    if (surface == CafeSurface.gravel) return Offset(p.x / .6, p.z / .6);
    if (surface == CafeSurface.plaster) {
      if (n.y.abs() > .8) return Offset(p.x / .72, p.z / .72);
      return Offset((n.x.abs() > .8 ? p.z : p.x) / .72, -p.y / .72);
    }
    switch (grain) {
      case CafeGrain.x:
        if (n.x.abs() > .8) return Offset(p.z / .6, -p.y / .6);
        return Offset((n.y.abs() > .6 ? p.z : p.y) / .62, -p.x / 2.4);
      case CafeGrain.y:
        if (n.y.abs() > .8) return Offset(p.x / .6, -p.z / .6);
        return Offset((n.x.abs() > .6 ? p.z : p.x) / .62, -p.y / 2.4);
      case CafeGrain.z:
        if (n.z.abs() > .8) return Offset(p.x / .6, -p.y / .6);
        return Offset((n.y.abs() > .6 ? p.x : p.y) / .62, -p.z / 2.4);
    }
  }
}

class CafePlant {
  const CafePlant(
    this.base,
    this.width,
    this.height,
    this.surface, {
    this.flip = false,
    this.tint = const Color(0xffffffff),
    this.objectId,
  });
  final CafePoint base;
  final double width, height;
  final CafeSurface surface;
  final bool flip;
  final Color tint;
  final String? objectId;
}

/// All geometry is in metres. The viewer stands inside the same room they visit.
class CafeWorld {
  static const stoneLanternId = 'lamp.yard.stone';
  static const stoneStackId = 'garden.stoneStack';
  static const stonePagodaId = 'garden.pagoda';
  static const dailyBookId = 'desk.window.dailyBook';
  static const readingChairId = 'reading.chair';
  static const companionChairId = 'reading.chair.companion';

  static bool isLoungeChair(String id) =>
      id == readingChairId || id == companionChairId;
  static const readingBookId = 'reading.book.0';
  static const penTrayId = 'desk.window.penTray';
  static const activeDeskPenId = 'desk.window.activePen';
  static const teaTrayId = 'desk.window.teaTray';
  static const sourceBookId = 'desk.window.sourceBook';
  static const diaryId = 'desk.window.diary';
  static const lineBookmarkId = 'desk.window.lineBookmark';
  static const _sparePenIds = [
    'desk.window.sparePen.0',
    'desk.window.sparePen.1',
  ];
  static String sparePenId(int index) => _sparePenIds[index];

  CafeDeskPen? sparePen(String id) {
    final slot = _sparePenIds.indexOf(id);
    return slot < 0 ? null : space.spareDeskPens[slot];
  }

  CafeRecommendedBook? readingChairBook(String id) =>
      id == readingBookId ? cafeRecommendedBooks[dailyBookIndex ?? 0] : null;

  static String deskPenId(CafeDeskPen pen) => 'desk.window.tray.${pen.name}';

  CafeDeskPen? deskPenFor(String id) => writingDesk
      ? CafeDeskPen.values.where((pen) => deskPenId(pen) == id).firstOrNull
      : sparePen(id);

  final int? dailyBookIndex, recentBookIndex;
  int? get deskDailyBookIndex {
    final daily = dailyBookIndex;
    return daily != null && daily == recentBookIndex
        ? (daily + 1) % cafeRecommendedBooks.length
        : daily;
  }

  CafeWorld({
    this.courtyard = false,
    this.space = const CafeSpace(),
    this.deskBookmark = false,
    this.writingDesk = false,
    this.deskInk = 0,
    this.deskCover = 0,
    this.deskPaper = 0,
    this.reducedDetail = false,
    this.season = CafeSeason.summer,
    this.dailyBookIndex,
    this.recentBookIndex,
    this.models = const CafeModels.empty(),
  }) : _distantInterior = false {
    _buildRoom();
    linkedWorld = CafeWorld._room(
      !courtyard,
      space,
      deskBookmark,
      deskInk,
      reducedDetail,
      season,
      dailyBookIndex,
      recentBookIndex,
      models: models,
      writingDesk: writingDesk,
      deskCover: deskCover,
      deskPaper: deskPaper,
    );
    linkedWorld.linkedWorld = this;
  }
  CafeWorld._room(
    this.courtyard,
    this.space,
    this.deskBookmark,
    this.deskInk,
    this.reducedDetail,
    this.season,
    this.dailyBookIndex,
    this.recentBookIndex, {
    bool distantInterior = false,
    this.writingDesk = false,
    this.deskCover = 0,
    this.deskPaper = 0,
    required this.models,
  }) : _distantInterior = distantInterior {
    _buildRoom();
  }
  late CafeWorld linkedWorld;
  final bool _distantInterior;
  final CafeModels models;

  /// Drawing-only version of the same furnished interior. The actual rooms
  /// keep ownership of collision geometry, picking and object state.
  late final CafeWorld distantInterior = CafeWorld._room(
    false,
    space,
    deskBookmark,
    deskInk,
    reducedDetail,
    season,
    dailyBookIndex,
    recentBookIndex,
    distantInterior: true,
    writingDesk: writingDesk,
    deskCover: deskCover,
    deskPaper: deskPaper,
    models: models,
  )..linkedWorld = linkedWorld;

  void _buildRoom() {
    if (courtyard) {
      _buildCourtyard();
    } else {
      _build();
    }
    _verandaStructure();
    _verandaPaving();
    _subdividePrints();
  }

  static const _yardOffset = 7.4;
  static const _doorX = -4.2;
  static const _yardDoorZ = _yardOffset + _doorX;
  static const verandaPaving = 'veranda.paving';
  static const _verandaOuterDepth = -1.8;
  static const _verandaOuterZ = _yardDoorZ + _verandaOuterDepth;
  static const _verandaEaveDepth = -1.42;
  static const _verandaStone = Color(0xffc6baaa);
  // Leave shoulder clearance inside the 4.2 m opening.
  static const _doorHalfWidth = 1.88;
  double doorDistance(CafePoint p) =>
      courtyard ? p.z - _yardDoorZ : _doorX - p.x;
  double _acrossDoor(CafePoint p) => courtyard ? p.x : p.z;
  bool doorWithinReach(CafePoint p, double reach) =>
      doorDistance(p).abs() <= reach &&
      _acrossDoor(p).abs() <= _doorHalfWidth + reach;
  bool inDoorway(CafePoint p) =>
      doorDistance(p).abs() <= .6 && _acrossDoor(p).abs() <= _doorHalfWidth;

  // The two rooms share one lighting field centred on the open bay.
  CafePoint get verandaOrigin => courtyard
      ? const CafePoint(0, 0, _yardDoorZ)
      : const CafePoint(_doorX, 0, 0);
  CafePoint get verandaOutward =>
      courtyard ? const CafePoint(0, 0, -1) : const CafePoint(-1, 0, 0);
  static const verandaLightExtent = (
    inside: 3.2,
    outside: 4.5,
    core: 2.12,
    edge: 4.0,
  );
  static const verandaDaylight = (inside: -1.5, outside: 1.25, gain: .23);

  ({double weight, double bounce}) verandaLight(CafePoint point) {
    final depth = (point - verandaOrigin).dot(verandaOutward);
    const extent = verandaLightExtent;
    const daylight = verandaDaylight;
    final reach = depth < 0 ? extent.inside : extent.outside;
    final weight =
        (1 - _smoothstep(0, reach, depth.abs())) *
        (1 - _smoothstep(extent.core, extent.edge, _acrossDoor(point).abs()));
    final bounce =
        (1 - _smoothstep(daylight.inside, daylight.outside, depth)) *
        daylight.gain;
    return (weight: weight, bounce: bounce);
  }

  static double _smoothstep(double start, double end, double value) {
    final t = ((value - start) / (end - start)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  double get linkedYawOffset => courtyard ? -math.pi / 2 : math.pi / 2;
  static CafePoint _fromYard(CafePoint point) =>
      CafePoint(point.z - _yardOffset, point.y, -point.x);
  CafePoint linkedPoint(CafePoint point) => courtyard
      ? _fromYard(point)
      : CafePoint(-point.z, point.y, point.x + _yardOffset);

  CafeCamera linkedCamera(CafeCamera camera) => CafeCamera(
    lens: camera.lens,
    position: linkedPoint(camera.position),
    yaw: camera.yaw + linkedYawOffset,
    pitch: camera.pitch,
  );
  final CafeSpace space;
  final CafeSeason season;
  final bool deskBookmark, reducedDetail, writingDesk;
  static const letterRows = 4;
  static const windowFloorPlant = 'plant.-3.9_3.75';
  final int deskInk, deskCover, deskPaper;
  // Saved customised placements retain their original surface.
  bool get compactWritingDesk =>
      writingDesk &&
      !space.poses.keys.any(
        (id) =>
            (id.startsWith('desk.window') && id != diaryId) ||
            id == 'lamp.desk.window' ||
            id == 'ritual.window.today',
      );
  double get windowNotebookWidth => compactWritingDesk ? .387 : .302;
  double get windowNotebookDepth => compactWritingDesk ? .270 : .210;
  final Map<String, CafeObject> objects = {};
  String? _buildingObject, layoutError;
  bool _stackedDeskBooks = false;
  final Map<String, CafePose> _deskBookPlacementPoses = {};
  int _flowerCount = 0;
  final bool courtyard;
  Iterable<CafeTarget> get targets => CafeTarget.values.where(
    (t) => t.inCourtyard == courtyard && t.seat?.availableSeat == t.seat,
  );
  final faces = CafeFaces();
  final Map<String, List<CafeFace>> _useBooks = {};
  late final Map<String, List<CafeFace>> _facesByObject = () {
    final groups = <String, List<CafeFace>>{};
    for (final face in faces) {
      final id = face.objectId;
      if (id != null) (groups[id] ??= []).add(face);
    }
    return groups;
  }();
  late final Map<CafeTarget, List<CafeFace>> _facesByTarget = () {
    final groups = <CafeTarget, List<CafeFace>>{};
    for (final face in faces) {
      final target = face.target;
      if (target != null) (groups[target] ??= []).add(face);
    }
    return groups;
  }();

  List<CafeFace> facesForObject(String id) => _facesByObject[id] ?? const [];
  List<CafeFace> facesForTarget(CafeTarget target) =>
      _facesByTarget[target] ?? const [];

  final List<Rect> obstacles = [];
  final List<CafePlant> plants = [];
  final List<CafePoint> pendantLights = [];
  final List<double> pendantGains = [];
  final List<CafePoint> wallLights = [];
  final List<double> wallGains = [];
  static final _haloDirections = [
    for (var i = 0; i <= 16; i++)
      Offset(math.cos(i * math.pi / 8), math.sin(i * math.pi / 8)),
  ];

  Iterable<CafeFace> lightFaces(CafeCamera camera) sync* {
    final right = camera.right * .16, up = camera.up * .16;
    final step = _distantInterior ? 2 : 1;
    final spokes = [
      for (var i = 0; i < _haloDirections.length; i += step)
        right * _haloDirections[i].dx + up * _haloDirections[i].dy,
    ];
    for (var index = 0; index < pendantLights.length; index++) {
      final center = pendantLights[index], gain = pendantGains[index];
      if (gain == 0) continue;
      final layers = [
        for (var ring = 0; ring <= 3; ring++)
          [for (final spoke in spokes) center + spoke * (ring / 3)],
      ];
      final colors = [
        for (var ring = 0; ring <= 3; ring++)
          Color.fromRGBO(
            255,
            218,
            163,
            .16 * gain * (1 - ring / 3) * (1 - ring / 3),
          ),
      ];
      for (var ring = 0; ring < 3; ring++) {
        final inner = layers[ring], outer = layers[ring + 1];
        final a = colors[ring], b = colors[ring + 1];
        for (var i = 0; i + 1 < spokes.length; i++) {
          yield CafeFace(
            [inner[i], outer[i], outer[i + 1], inner[i + 1]],
            a,
            unlit: true,
            doubleSided: true,
            vertexColors: [a, b, b, a],
          );
        }
      }
    }
  }

  Iterable<CafeFace> pondLightFaces(
    CafeCamera camera,
    double night,
    double time,
  ) sync* {
    const pond = CafeLayout.pond;
    final eye = camera.position;
    if (!courtyard ||
        eye.y <= pond.y ||
        (pond - eye).dot(camera.forward) < -1.25) {
      return;
    }
    final across = camera.right;
    final towardEye = CafePoint(eye.x - pond.x, 0, eye.z - pond.z);
    if (night < 1 && towardEye.length > .01) {
      final toward = towardEye.normalized;
      final grazing = 1 - (eye.y - pond.y) / (eye - pond).length;
      final weatherGain = weather == CafeWeather.clear ? 1.0 : .50;
      // Small broken sky highlights run across the water at a grazing angle.
      for (var strip = 0; strip < 9; strip++) {
        final ripple = math.sin(strip * 2.4 + time * .65);
        final at =
            pond +
            toward * ((strip - 4) * .15) +
            across * (.29 * ripple) +
            const CafePoint(0, .005, 0);
        final width = .13 + .14 * ripple.abs();
        final points = [
          at - across * width - toward * .008,
          at + across * width - toward * .004,
          at + across * width + toward * .006,
          at - across * width + toward * .008,
        ];
        if (!points.every(CafeLayout.inPond)) continue;
        final color = Color.fromRGBO(
          204,
          226,
          220,
          (.06 + .22 * grazing * grazing) * (1 - night) * weatherGain,
        );
        final fade = color.withValues(alpha: 0);
        yield CafeFace(
          points,
          color,
          unlit: true,
          doubleSided: true,
          part: 'pond.sky',
          vertexColors: [fade, color, color, fade],
        );
      }
    }
    if (night <= 0) return;
    for (var i = 0; i < wallLights.length; i++) {
      final lamp = wallLights[i], gain = wallGains[i].clamp(0.0, 1.0);
      if (gain == 0) continue;
      final distance = lamp - pond;
      if (distance.x * distance.x + distance.z * distance.z > 3.5) continue;
      final ghost = CafePoint(lamp.x, 2 * pond.y - lamp.y, lamp.z);
      final t = (eye.y - pond.y) / (eye.y - ghost.y);
      final mirror = CafePoint.lerp(eye, ghost, t);
      final toward = CafePoint(
        eye.x - mirror.x,
        0,
        eye.z - mirror.z,
      ).normalized;
      for (var strip = -5; strip <= 5; strip++) {
        final ripple = math.sin(time * 2.5 + strip * 1.65);
        final at =
            mirror +
            toward * (strip * .065) +
            across * (ripple * .013) +
            const CafePoint(0, .008, 0);
        final width = (.048 + .03 * ripple.abs()) * (1 - strip.abs() / 12);
        final points = [
          at - across * width - toward * .009,
          at + across * width - toward * .009,
          at + across * width + toward * .009,
          at - across * width + toward * .009,
        ];
        if (!points.every(CafeLayout.inPond)) continue;
        yield CafeFace(
          points,
          Color.fromRGBO(
            255,
            184,
            101,
            gain * night * (.16 + ripple * .06) * (1 - strip.abs() / 6),
          ),
          unlit: true,
          doubleSided: true,
          part: 'pond.light',
        );
      }
    }
  }

  Iterable<CafeFace> plantFaces(
    CafeCamera camera, {
    Iterable<CafePlant>? source,
    bool reducedDetail = false,
    bool perspectiveTexture = false,
    bool fixedPlanes = false,
    double? canvasFocalLength,
  }) sync* {
    final across = CafePoint(camera.right.x, 0, camera.right.z).normalized;
    final forward = canvasFocalLength == null ? null : camera.forward;
    for (final plant in source ?? plants) {
      final nearPlant =
          !reducedDetail && (plant.base - camera.position).length < 4;
      final tall =
          plant.surface == CafeSurface.tree ||
          plant.surface == CafeSurface.blossom;
      // WebGL interpolates UVs in perspective on a single quad. Canvas needs
      // subdivisions to keep tall plants from warping during a turn.
      var extent = double.infinity;
      if (forward != null) {
        final depth =
            (plant.base - camera.position).dot(forward) +
            math.min(0, plant.height * forward.y);
        if (depth > 0) {
          extent =
              math.max(plant.width, plant.height) * canvasFocalLength! / depth;
        }
      }
      // The painted artwork is unchanged. Fewer patches suffice once the
      // card occupies a small part of the view.
      final nx = perspectiveTexture || !tall || extent < 105
          ? 1
          : (nearPlant ? 4 : 2);
      final ny = perspectiveTexture || extent < (tall ? 65 : 28)
          ? 1
          : (tall && extent >= 105 ? (nearPlant ? 6 : 3) : 2);
      final tint = plant.surface == CafeSurface.flowers
          ? season.flowers
          : season.trees;
      final color = Color.from(
        alpha: plant.tint.a,
        red: plant.tint.r * tint.r,
        green: plant.tint.g * tint.g,
        blue: plant.tint.b * tint.b,
      );
      for (final plane
          in fixedPlanes
              ? const [CafePoint(.866, 0, .5), CafePoint(-.5, 0, .866)]
              : [across]) {
        CafePoint point(double u, double v) =>
            plant.base +
            plane * ((u - .5) * plant.width) +
            CafePoint(0, (1 - v) * plant.height, 0);
        Offset uv(double u, double v) => Offset(plant.flip ? 1 - u : u, v);
        for (var x = 0; x < nx; x++) {
          for (var y = 0; y < ny; y++) {
            final u = x / nx, v = y / ny, uu = (x + 1) / nx, vv = (y + 1) / ny;
            yield CafeFace(
              [point(u, vv), point(uu, vv), point(uu, v), point(u, v)],
              color,
              objectId: plant.objectId,
              surface: plant.surface,
              unlit: true,
              doubleSided: true,
              textureCoordinates: [uv(u, vv), uv(uu, vv), uv(uu, v), uv(u, v)],
            );
          }
        }
      }
    }
  }

  static const wall = Color(0xffddd2bd),
      oak = Color(0xffac835b),
      dark = Color(0xff4e392b);
  static const brass = Color(0xffb59964),
      sage = Color(0xff58634f),
      cream = Color(0xffeee4cf);
  CafeTarget? _target;
  static const mochaFloor = Color(0xff827163);
  static const ceiling = 2.95;
  static CafePoint desk(CafeSeat seat) => switch (seat) {
    CafeSeat.window => const CafePoint(-3.72, .77, 1.9),
    CafeSeat.shared => anchor(CafeTarget.shared),
    CafeSeat.quiet => const CafePoint(-1.70, .77, -4.02),
    CafeSeat.windowMiddle => const CafePoint(-3.72, .77, -.3),
    CafeSeat.windowRear => const CafePoint(-3.72, .77, -1.85),
    CafeSeat.garden => const CafePoint(3.28, .77, .58),
  };
  static CafePoint anchor(CafeTarget target) => switch (target) {
    CafeTarget.window => desk(CafeSeat.window),
    CafeTarget.shared =>
      CafeCamera.seated(CafeSeat.shared).position + const CafePoint(0, -.54, 0),
    CafeTarget.quiet => desk(CafeSeat.quiet),
    CafeTarget.windowMiddle => desk(CafeSeat.windowMiddle),
    CafeTarget.windowRear => desk(CafeSeat.windowRear),
    CafeTarget.bookshelf => const CafePoint(-1.13, .90, 3.42),
    CafeTarget.recommendations => const CafePoint(.56, 1.16, -2.20),
    CafeTarget.stationery =>
      const CafePoint(-3.914, .77, 1.9) + CafeLayout.writingDeskOffset,
    CafeTarget.brew => const CafePoint(-.25, .95, -3.58),
    CafeTarget.courtyard => const CafePoint(-4.18, 1.45, 0),
    CafeTarget.pond => const CafePoint(-2.05, .08, 1.0),
    CafeTarget.bench => const CafePoint(4.0, .65, -.7),
    CafeTarget.bell => const CafePoint(2.48, 1.62, 3.03),
    CafeTarget.tea => const CafePoint(3.22, .84, .93),
    CafeTarget.gardenDesk => desk(CafeSeat.garden),
    CafeTarget.cafeReturn => const CafePoint(0, 1.3, 3.16),
    CafeTarget.meditation => CafePoint(
      CafeYard.meditation.x,
      CafeBody.meditationMatTop,
      CafeYard.meditation.z,
    ),
    CafeTarget.barefoot => const CafePoint(-3, .5, -13.6),
    CafeTarget.trail => const CafePoint(-5.65, .57, -14.5),
    CafeTarget.trailRest => const CafePoint(-11.5, .6, -8.55),
  };
  static CafePoint approach(CafeTarget target) => switch (target) {
    CafeTarget.window => const CafePoint(-2.45, 1.62, 1.30),
    CafeTarget.shared => const CafePoint(-2.45, 1.62, 2.58),
    CafeTarget.quiet => const CafePoint(-1.70, 1.62, -2.70),
    CafeTarget.windowMiddle => const CafePoint(-2.52, 1.62, -.3),
    CafeTarget.windowRear => const CafePoint(-2.52, 1.62, -1.85),
    CafeTarget.bookshelf => const CafePoint(-.43, 1.62, 3.05),
    CafeTarget.recommendations => const CafePoint(-.53, 1.62, -2.20),
    CafeTarget.stationery => approach(CafeTarget.window),
    CafeTarget.brew => const CafePoint(.12, 1.62, -2.82),
    CafeTarget.courtyard => const CafePoint(-3.7, 1.62, CafeLayout.gardenAisle),
    CafeTarget.pond => const CafePoint(-.5, 1.62, 1.0),
    CafeTarget.bench => const CafePoint(2.95, 1.62, -.7),
    CafeTarget.bell => const CafePoint(2.75, 1.62, 2.40),
    CafeTarget.tea || CafeTarget.gardenDesk => const CafePoint(2.1, 1.62, 1.6),
    CafeTarget.cafeReturn => CafeLayout.gardenEntry,
    CafeTarget.meditation => CafeYard.meditationApproach,
    CafeTarget.barefoot => CafeYard.shoeApproach,
    CafeTarget.trail => CafePoint(
      CafeYard.trail.first.x,
      1.62,
      CafeYard.trail.first.z,
    ),
    CafeTarget.trailRest => CafeYard.readingApproach,
  };
  static Rect tableBounds(CafeSeat seat, {bool compact = false}) =>
      switch (seat) {
        CafeSeat.window when compact => const Rect.fromLTWH(
          -4.315,
          1.15,
          .75,
          1.50,
        ),
        CafeSeat.window => const Rect.fromLTWH(-4.48, .84, 1.08, 2.12),
        CafeSeat.shared => Rect.zero,
        CafeSeat.quiet => const Rect.fromLTWH(-2.40, -4.42, 1.4, .8),
        CafeSeat.windowMiddle => const Rect.fromLTWH(-4.12, -.98, .72, 1.36),
        CafeSeat.windowRear => const Rect.fromLTWH(-4.15, -2.36, .72, 1.02),
        CafeSeat.garden => const Rect.fromLTWH(2.68, .08, .9, 1.0),
      };
  Rect get walkBounds => courtyard
      ? CafeYard.bounds
      : const Rect.fromLTRB(
          CafeLayout.gardenWall + .25,
          -CafeLayout.halfSpan + .21,
          CafeLayout.shelfWall - .21,
          CafeLayout.halfSpan - .21,
        );
  bool canStand(CafePoint p) =>
      p.isFinite &&
      ((p.x > walkBounds.left &&
              p.x < walkBounds.right &&
              p.z > walkBounds.top &&
              p.z < walkBounds.bottom) ||
          (inDoorway(p) && doorDistance(p) <= 1e-9)) &&
      !obstacles.any(
        (r) =>
            p.x >= r.left - .22 &&
            p.x < r.right + .22 &&
            p.z >= r.top - .22 &&
            p.z < r.bottom + .22,
      );

  bool clearSegment(CafePoint from, CafePoint to) {
    final steps = ((to - from).length / .09).ceil().clamp(1, 2000);
    for (var i = 1; i <= steps; i++) {
      if (!canStand(CafePoint.lerp(from, to, i / steps))) return false;
    }
    return true;
  }

  /// A manual step may end in the linked room. Check each half against the
  /// furniture on its own side, including the exact point in the opening.
  bool clearWalkingSegment(CafePoint from, CafePoint to) {
    final end = doorDistance(to);
    if (end <= 0) return clearSegment(from, to);
    final start = doorDistance(from);
    if (start > 1e-9 || end <= start) return false;
    final seam = CafePoint.lerp(
      from,
      to,
      (-start / (end - start)).clamp(0.0, 1.0),
    );
    return inDoorway(seam) &&
        clearSegment(from, seam) &&
        linkedWorld.canStand(linkedPoint(seam)) &&
        linkedWorld.clearSegment(linkedPoint(seam), linkedPoint(to));
  }

  /// Grid A* around the same furniture used by the renderer; no teleporting
  /// across the communal table when a floor or distant desk is selected.
  List<CafePoint> path(
    CafePoint from,
    CafePoint to, {
    bool viaWalkways = false,
  }) {
    if (!canStand(from) || !canStand(to)) return [];
    final direct = clearSegment(from, to);
    if (direct && !viaWalkways) return [to];
    final step = courtyard ? .28 : .22;
    final grid = walkBounds.deflate(.015);
    final columns = (grid.width / step).ceil() + 1,
        rows = (grid.height / step).ceil() + 1;
    CafePoint point(int id) => CafePoint(
      grid.left + (id % columns) * step,
      1.62,
      grid.top + (id ~/ columns) * step,
    );
    int id(CafePoint p) =>
        ((p.z - grid.top) / step).round().clamp(0, rows - 1) * columns +
        ((p.x - grid.left) / step).round().clamp(0, columns - 1);
    final weights = viaWalkways
        ? _walkwayWeights.putIfAbsent(
            courtyard,
            () => _mapWalkways(grid, step, columns, rows, courtyard),
          )
        : null;
    double segmentCost(CafePoint a, CafePoint b) {
      final distance = (b - a).length;
      if (weights == null) return distance;
      final steps = (distance / (.55 * step)).ceil().clamp(1, 250);
      var cost = 0.0;
      for (var i = 0; i < steps; i++) {
        cost += weights[id(CafePoint.lerp(a, b, (i + .5) / steps))];
      }
      return cost * distance / steps;
    }

    final start = id(from), end = id(to);
    if (direct && segmentCost(from, to) <= 1.02 * (to - from).length) {
      return [to];
    }
    if (start == end) return direct ? [to] : [];
    final open = _CafePathHeap()..add(start, (from - to).length),
        came = <int, int>{},
        costs = <int, double>{start: 0};
    final closed = <int>{};
    while (open.isNotEmpty && closed.length < columns * rows) {
      final current = open.remove();
      if (!closed.add(current)) continue;
      if (current == end) {
        final route = <CafePoint>[to];
        var cursor = current;
        while (cursor != start) {
          route.insert(0, point(cursor));
          cursor = came[cursor]!;
        }
        final result = <CafePoint>[];
        var origin = from, next = 0;
        while (next < route.length) {
          var far = next;
          var cost = viaWalkways ? segmentCost(origin, route[far]) : 0.0;
          while (far + 1 < route.length &&
              clearSegment(origin, route[far + 1])) {
            if (viaWalkways) {
              final candidate = route[far + 1];
              cost += segmentCost(route[far], candidate);
              if (segmentCost(origin, candidate) > cost + .04) break;
            }
            far++;
          }
          result.add(route[far]);
          origin = route[far];
          next = far + 1;
        }
        return result;
      }
      for (final dx in [-1, 0, 1]) {
        for (final dz in [-1, 0, 1]) {
          if (dx == 0 && dz == 0) continue;
          final x = current % columns + dx, z = current ~/ columns + dz;
          if (x < 0 || x >= columns || z < 0 || z >= rows) continue;
          final neighbor = z * columns + x;
          final a = current == start ? from : point(current);
          final b = neighbor == end ? to : point(neighbor);
          if (!canStand(b) || !clearSegment(a, b)) continue;
          final cost = costs[current]! + segmentCost(a, b);
          if (cost >= (costs[neighbor] ?? double.infinity)) continue;
          came[neighbor] = current;
          costs[neighbor] = cost;
          open.add(neighbor, cost + (b - to).length);
        }
      }
    }
    return [];
  }

  void quad(
    CafePoint a,
    CafePoint b,
    CafePoint c,
    CafePoint d,
    Color color, {
    bool wood = false,
    bool unlit = false,
    bool doubleSided = false,
    int layer = 2,
    CafeSurface? surface,
    CafeGrain grain = CafeGrain.y,
    List<CafePoint>? normals,
    List<Color>? colors,
  }) {
    // Small solids need local painter depths: a single long apron face would
    // otherwise paint across the tabletop or objects resting on it.
    final cell = _distantInterior ? .65 : .28;
    final across = layer >= 2 && !unlit
        ? math.max(1, ((b - a).length / cell).ceil())
        : 1;
    final down = layer >= 2 && !unlit
        ? math.max(1, ((d - a).length / cell).ceil())
        : 1;
    CafePoint at(double u, double v) =>
        CafePoint.lerp(CafePoint.lerp(a, b, u), CafePoint.lerp(d, c, u), v);
    CafePoint normalAt(double u, double v) => CafePoint.lerp(
      CafePoint.lerp(normals![0], normals[1], u),
      CafePoint.lerp(normals[3], normals[2], u),
      v,
    ).normalized;
    for (var i = 0; i < across; i++) {
      for (var j = 0; j < down; j++) {
        final u = i / across,
            v = j / down,
            uu = (i + 1) / across,
            vv = (j + 1) / down;
        faces.add(
          CafeFace(
            [at(u, v), at(uu, v), at(uu, vv), at(u, vv)],
            color,
            wood: wood,
            unlit: unlit,
            doubleSided: doubleSided,
            layer: layer,
            target: _target,
            surface: surface,
            grain: grain,
            vertexNormals: normals == null
                ? null
                : [
                    normalAt(u, v),
                    normalAt(uu, v),
                    normalAt(uu, vv),
                    normalAt(u, vv),
                  ],
            vertexColors: colors,
          ),
        );
      }
    }
  }

  void box(
    double x,
    double y,
    double z,
    double w,
    double h,
    double d,
    Color color, {
    bool wood = false,
    CafeSurface? surface,
    CafeGrain? grain,
    bool topFace = true,
    int layer = 2,
  }) {
    final axis =
        grain ??
        (h > w && h > d
            ? CafeGrain.y
            : w >= d
            ? CafeGrain.x
            : CafeGrain.z);
    final l = x - w / 2,
        r = x + w / 2,
        b = y - h / 2,
        t = y + h / 2,
        n = z - d / 2,
        f = z + d / 2;
    if (topFace) {
      quad(
        CafePoint(l, t, f),
        CafePoint(r, t, f),
        CafePoint(r, t, n),
        CafePoint(l, t, n),
        color,
        wood: wood,
        surface: surface,
        grain: axis,
        layer: layer,
      );
    }
    quad(
      CafePoint(l, b, n),
      CafePoint(r, b, n),
      CafePoint(r, b, f),
      CafePoint(l, b, f),
      color,
      wood: wood,
      surface: surface,
      grain: axis,
      layer: layer,
    );
    quad(
      CafePoint(l, b, f),
      CafePoint(r, b, f),
      CafePoint(r, t, f),
      CafePoint(l, t, f),
      color,
      wood: wood,
      surface: surface,
      grain: axis,
      layer: layer,
    );
    quad(
      CafePoint(r, b, n),
      CafePoint(l, b, n),
      CafePoint(l, t, n),
      CafePoint(r, t, n),
      color,
      wood: wood,
      surface: surface,
      grain: axis,
      layer: layer,
    );
    quad(
      CafePoint(r, b, f),
      CafePoint(r, b, n),
      CafePoint(r, t, n),
      CafePoint(r, t, f),
      color,
      wood: wood,
      surface: surface,
      grain: axis,
      layer: layer,
    );
    quad(
      CafePoint(l, b, n),
      CafePoint(l, b, f),
      CafePoint(l, t, f),
      CafePoint(l, t, n),
      color,
      wood: wood,
      surface: surface,
      grain: axis,
      layer: layer,
    );
  }

  void cylinder(
    double x,
    double y,
    double z,
    double radius,
    double height,
    Color color, {
    int sides = 20,
    double? topRadius,
    bool unlit = false,
    bool topFace = true,
  }) {
    final rt = topRadius ?? radius;
    for (var i = 0; i < sides; i++) {
      final a = i * math.pi * 2 / sides, b = (i + 1) * math.pi * 2 / sides;
      final p = CafePoint(
        x + math.cos(a) * radius,
        y - height / 2,
        z + math.sin(a) * radius,
      );
      final q = CafePoint(
        x + math.cos(b) * radius,
        y - height / 2,
        z + math.sin(b) * radius,
      );
      final r = CafePoint(
        x + math.cos(b) * rt,
        y + height / 2,
        z + math.sin(b) * rt,
      );
      final s = CafePoint(
        x + math.cos(a) * rt,
        y + height / 2,
        z + math.sin(a) * rt,
      );
      final na = CafePoint(
        math.cos(a),
        (radius - rt) / height,
        math.sin(a),
      ).normalized;
      final nb = CafePoint(
        math.cos(b),
        (radius - rt) / height,
        math.sin(b),
      ).normalized;
      quad(p, s, r, q, color, unlit: unlit, normals: [na, na, nb, nb]);
      if (topFace) {
        faces.add(
          CafeFace(
            [CafePoint(x, y + height / 2, z), r, s],
            color,
            unlit: unlit,
            target: _target,
          ),
        );
      }
    }
  }

  void shadow(
    double x,
    double z,
    double rx,
    double rz, {
    double strength = .12,
    double y = .012,
    int layer = 1,
  }) {
    final count = _distantInterior
        ? 8
        : reducedDetail
        ? (rx < .12 ? 8 : 12)
        : (rx < .12 ? 10 : 20);
    final bands = reducedDetail ? 2 : (rx < .12 ? 3 : 4);
    for (var ring = 0; ring < bands; ring++) {
      final inner = ring / bands, outer = (ring + 1) / bands;
      Color shade(double radius) =>
          Color.fromRGBO(43, 32, 22, strength * math.pow(1 - radius, 1.6));
      for (var i = 0; i < count; i++) {
        final a = i * 2 * math.pi / count, b = (i + 1) * 2 * math.pi / count;
        CafePoint at(double radius, double angle) => CafePoint(
          x + math.cos(angle) * rx * radius,
          y,
          z + math.sin(angle) * rz * radius,
        );
        quad(
          at(inner, a),
          at(outer, a),
          at(outer, b),
          at(inner, b),
          shade(inner),
          unlit: true,
          layer: layer,
          colors: [shade(inner), shade(outer), shade(outer), shade(inner)],
        );
      }
    }
  }

  /// Rounded solid timber with a real bevel, subdivided for local light pools.
  void _roundedSlab(
    double x,
    double z,
    double width,
    double depth, {
    double top = .7525,
    double thickness = .035,
    double radius = .10,
    double topCellSize = .05,
    int cornerSteps = 6,
    CafeSurface? surface = CafeSurface.oak,
    Color color = oak,
  }) {
    final axis = depth >= width ? CafeGrain.z : CafeGrain.x;
    List<CafePoint> ring(double inset, double y) {
      final w = width / 2 - inset, d = depth / 2 - inset, r = radius - inset;
      final points = <CafePoint>[];
      for (final corner in [
        (-w + r, d - r, math.pi),
        (w - r, d - r, math.pi / 2),
        (w - r, -d + r, 0.0),
        (-w + r, -d + r, -math.pi / 2),
      ]) {
        for (var i = 0; i <= cornerSteps; i++) {
          final angle = corner.$3 - i * math.pi / (2 * cornerSteps);
          points.add(
            CafePoint(
              x + corner.$1 + math.cos(angle) * r,
              y,
              z + corner.$2 + math.sin(angle) * r,
            ),
          );
        }
      }
      return points;
    }

    final upper = ring(.005, top),
        side = ring(0, top - .005),
        bottom = ring(0, top - thickness);
    // Clip a fine regular grid to the rounded outline. Radial fans have long
    // triangles whose average depth can incorrectly cover a notebook or cup.
    final cell = math.max(
      topCellSize,
      _distantInterior ? .28 : (reducedDetail ? .13 : .05),
    );
    final nx = (width / cell).ceil(), nz = (depth / cell).ceil();
    for (var ix = 0; ix < nx; ix++) {
      for (var iz = 0; iz < nz; iz++) {
        final l = x - width / 2 + ix * width / nx,
            r = x - width / 2 + (ix + 1) * width / nx,
            n = z - depth / 2 + iz * depth / nz,
            f = z - depth / 2 + (iz + 1) * depth / nz;
        var polygon = [
          CafePoint(l, top, f),
          CafePoint(r, top, f),
          CafePoint(r, top, n),
          CafePoint(l, top, n),
        ];
        for (var edge = 0; edge < upper.length && polygon.isNotEmpty; edge++) {
          final a = upper[edge], b = upper[(edge + 1) % upper.length];
          double side(CafePoint p) =>
              (b.x - a.x) * (p.z - a.z) - (b.z - a.z) * (p.x - a.x);
          final clipped = <CafePoint>[];
          for (var i = 0; i < polygon.length; i++) {
            final start = polygon[i],
                end = polygon[(i + 1) % polygon.length],
                ds = side(start),
                de = side(end);
            if (ds <= 1e-9) clipped.add(start);
            if ((ds <= 1e-9) != (de <= 1e-9)) {
              clipped.add(CafePoint.lerp(start, end, ds / (ds - de)));
            }
          }
          polygon = clipped;
        }
        if (polygon.length >= 3) {
          faces.add(
            CafeFace(
              polygon,
              color,
              surface: surface,
              grain: axis,
              target: _target,
            ),
          );
        }
      }
    }
    for (var i = 0; i < upper.length; i++) {
      final next = (i + 1) % upper.length;
      quad(
        upper[i],
        side[i],
        side[next],
        upper[next],
        color,
        surface: surface,
        grain: axis,
      );
      quad(
        side[i],
        bottom[i],
        bottom[next],
        side[next],
        color,
        surface: surface,
        grain: axis,
      );
    }
  }

  void _chair(double x, double z, {double angle = 0, bool padded = false}) {
    final id = _buildingObject ?? '';
    final faceStart = faces.length;
    final seatHeight = CafeBody.chairSeatHeight;
    final timberTop = seatHeight - (padded ? .040 : 0);
    final timber = [dark, oak, const Color(0xff514b41)][space.finish(id)];
    final timberSurface = space.finish(id) == 1
        ? CafeSurface.oak
        : CafeSurface.walnut;
    CafePoint rot(double dx, double y, double dz) => CafePoint(
      x + dx * math.cos(angle) - dz * math.sin(angle),
      y,
      z + dx * math.sin(angle) + dz * math.cos(angle),
    );
    void seat({
      required double top,
      required double width,
      required double depth,
      required double thickness,
      CafeSurface? surface,
      required Color color,
    }) {
      final start = faces.length;
      _roundedSlab(
        x,
        z,
        width,
        depth,
        top: top,
        thickness: thickness,
        radius: .095,
        surface: surface,
        color: color,
      );
      for (final face in faces.skip(start)) {
        for (var i = 0; i < face.points.length; i++) {
          final p = face.points[i];
          face.points[i] = rot(p.x - x, p.y, p.z - z + .029);
        }
      }
    }

    final imported = _model(
      CafeModel.chair,
      CafePoint(x, 0, z),
      const CafePoint(.53, .80, .47),
      turn: angle,
      tint: const [
        Color(0xffe8dccc),
        Color(0xffffffff),
        Color(0xffbebbbb),
      ][space.finish(id)],
      heightAt: (height) => height < .575
          ? height / .575 * timberTop
          : timberTop + (height - .575) / .425 * (.80 - timberTop),
    );
    if (!imported) {
      seat(
        top: timberTop,
        width: .47,
        depth: .36,
        thickness: .055,
        surface: CafeSurface.cord,
        color: const Color(0xffd8c095),
      );
    }
    if (padded) {
      final cushion = [
        const Color(0xff858a6b),
        const Color(0xffaa7c62),
        cream,
      ][space.accent(id, fallback: space.cushion)];
      if (!_model(
        CafeModel.seatPad,
        rot(0, seatHeight - .040, .029),
        const CafePoint(.425, .040, .33),
        turn: angle,
        tint: _clothModelTint(cushion),
      )) {
        seat(
          top: seatHeight,
          width: .425,
          depth: .33,
          thickness: .044,
          color: cushion,
        );
      }
    }
    if (!imported) {
      for (final dx in [-.18, .18]) {
        for (final dz in [-.13, .16]) {
          _rod(
            rot(dx, .015, dz),
            rot(dx * .92, timberTop - .025, dz * .92),
            .019,
            timber,
            surface: timberSurface,
          );
          final foot = rot(dx, 0, dz);
          shadow(foot.x, foot.z, .065, .065, strength: .14);
        }
        _rod(
          rot(dx, timberTop - .025, .16),
          rot(dx, .77, .16),
          .019,
          timber,
          surface: timberSurface,
        );
      }
      // A sculpted round rail, not flat rectangular arc segments.
      CafePoint rotateNormal(CafePoint n) => CafePoint(
        n.x * math.cos(angle) - n.z * math.sin(angle),
        n.y,
        n.x * math.sin(angle) + n.z * math.cos(angle),
      );
      for (var i = 0; i < 18; i++) {
        final a = i * math.pi / 18, b = (i + 1) * math.pi / 18;
        for (var j = 0; j < 8; j++) {
          final u = j * math.pi / 4, v = (j + 1) * math.pi / 4;
          CafePoint normal(double t, double q) =>
              (CafePoint(math.cos(t), 0, math.sin(t)) * math.cos(q) +
                      const CafePoint(0, 1, 0) * math.sin(q))
                  .normalized;
          CafePoint at(double t, double q) {
            final n = normal(t, q);
            return rot(
              math.cos(t) * .245 + n.x * .026,
              .77 + n.y * .026,
              math.sin(t) * .21 - .02 + n.z * .026,
            );
          }

          var points = [at(a, u), at(b, u), at(b, v), at(a, v)];
          var normals = [
            rotateNormal(normal(a, u)),
            rotateNormal(normal(b, u)),
            rotateNormal(normal(b, v)),
            rotateNormal(normal(a, v)),
          ];
          if ((points[1] - points[0])
                  .cross(points[2] - points[0])
                  .dot(normals[0]) <
              0) {
            points = points.reversed.toList();
            normals = normals.reversed.toList();
          }
          faces.add(
            CafeFace(
              points,
              timber,
              surface: timberSurface,
              grain: math.cos(angle).abs() > .5 ? CafeGrain.x : CafeGrain.z,
              vertexNormals: normals,
              target: _target,
            ),
          );
        }
      }
    }
    obstacles.add(
      Rect.fromCenter(
        center: Offset(x, z),
        width: .48 * math.cos(angle).abs() + .45 * math.sin(angle).abs(),
        height: .45 * math.cos(angle).abs() + .48 * math.sin(angle).abs(),
      ),
    );
    shadow(x, z, .32, .3, strength: .045);
    if (space.finish(id) == 2) {
      for (final face
          in faces
              .skip(faceStart)
              .where((f) => f.surface == CafeSurface.walnut)) {
        face.materialTint = const Color(0xffaaa89c);
      }
    }
  }

  void _book(
    double x,
    double y,
    double z, {
    double angle = 0,
    bool blank = false,
    bool bookmark = false,
  }) {
    final paper = blank ? const Color(0xfff1e6d1) : const Color(0xfff5efdf);
    final cover =
        [sage, const Color(0xffaa806b), const Color(0xff8d9683)][space.finish(
          _buildingObject ?? "",
          fallback: objects[_buildingObject]?.defaultFinish ?? 0,
        )];
    final firstFace = faces.length;
    shadow(x + .012, z + .015, .29, .20, y: y - .014, layer: 2, strength: .13);
    final smallNote = writingDesk && blank;
    final noteBase = CafePoint(x, y - .008, z);
    final focusedNote =
        compactWritingDesk && _buildingObject == 'desk.window.book';
    final noteScale = focusedNote ? .90 : .70;
    final noteSize = CafePoint(
      focusedNote ? windowNotebookWidth : .302,
      .024,
      focusedNote ? windowNotebookDepth : .210,
    );
    final imported = smallNote
        ? _model(
                const [
                  CafeModel.notebookCoverBrown,
                  CafeModel.notebookCoverIvory,
                  CafeModel.notebookCoverBlue,
                ][deskCover],
                noteBase,
                noteSize,
              ) &&
              _model(
                const [
                  CafeModel.notebookPaperCotton,
                  CafeModel.notebookPaperWarm,
                  CafeModel.notebookPaperGray,
                  CafeModel.notebookPaperCream,
                ][deskPaper],
                noteBase,
                noteSize,
              )
        : _model(
            CafeModel.openNotebook,
            noteBase,
            const CafePoint(.43, .044, .30),
          );
    if (!imported) {
      if (blank) {
        final coverStart = faces.length;
        _roundedSlab(
          x,
          z,
          .43,
          .30,
          top: y + .005,
          thickness: .013,
          radius: .018,
          topCellSize: .15,
          cornerSteps: reducedDetail ? 3 : 5,
          surface: CafeSurface.cord,
          color: cover,
        );
        for (final face in faces.skip(coverStart)) {
          face.materialTint = cover;
        }
      } else {
        box(x, y, z, .43, .018, .30, cover, topFace: false);
      }
      box(
        x,
        y + .013,
        z,
        .40,
        .016,
        .28,
        blank ? const Color(0xffd0c2aa) : cream,
        surface: blank ? CafeSurface.paper : null,
        topFace: false,
      );
      if (blank) {
        // Thin strokes on the cut edges suggest a stack of paper in the close-up.
        for (final side in [-1, 1]) {
          final edge = z + side * .1404;
          for (final line in [.0085, .0135, .0185, .0235]) {
            final inset = .006 + line * .25;
            quad(
              CafePoint(x - .20 + inset, y + line, edge),
              CafePoint(x + .20 - inset, y + line, edge),
              CafePoint(x + .20 - inset, y + line + .0008, edge),
              CafePoint(x - .20 + inset, y + line + .0008, edge),
              const Color(0xffe4d8bf),
              doubleSided: true,
            );
          }
        }
      } else {
        // Expose only the cover border instead of sorting a full backing across
        // smaller page patches at low eye angles.
        for (final xx in [x - .2075, x + .2075]) {
          box(xx, y, z, .015, .018, .30, cover);
        }
        for (final zz in [z - .145, z + .145]) {
          box(x, y, zz, .40, .018, .01, cover);
        }
      }
    }
    final columns = _distantInterior ? 4 : 8;
    final rows = _distantInterior ? 3 : 12;
    for (final side in [-1, 1]) {
      final center = x + side * .104;
      final preview = blank && bookmark && side < 0;
      if (imported && !preview) continue;
      if (!imported) {
        box(
          center,
          y + .023,
          z,
          .19,
          .009,
          .276,
          paper,
          surface: blank ? CafeSurface.paper : null,
          topFace: false,
        );
      }
      for (var column = 0; column < columns; column++) {
        for (var row = 0; row < rows; row++) {
          final u = column / columns,
              v = row / rows,
              uu = (column + 1) / columns,
              vv = (row + 1) / rows;
          CafePoint page(double u, double v) {
            final across = u * 2 - 1;
            final fromBinding = side < 0 ? 1 - u : u;
            final rise = blank
                ? .008 * (1 - math.exp(-5 * fromBinding)) +
                      .004 * math.sin(math.pi * fromBinding)
                : .003 * (1 - across * across);
            final scale = smallNote && imported ? noteScale : 1.0;
            return CafePoint(
              x + (center - x - .095 + u * .19) * scale,
              smallNote && imported
                  ? y + .0088
                  : y + .0275 + (imported ? .012 : 0) + rise,
              z + (.138 - v * .276) * scale,
            );
          }

          Offset ink(double u, double v) => preview
              ? Offset(1 - u, (letterRows - 1 + v) / letterRows)
              : Offset(u, 1 - v / 3);
          faces.add(
            CafeFace(
              [page(u, v), page(uu, v), page(uu, vv), page(u, vv)],
              paper,
              surface: blank ? CafeSurface.paper : CafeSurface.artwork,
              target: _target,
              part: preview ? 'ritual.print' : null,
              textureCoordinates: blank && !preview
                  ? null
                  : [ink(u, v), ink(uu, v), ink(uu, vv), ink(u, vv)],
            ),
          );
        }
      }
    }
    if (!imported) {
      if (blank) {
        box(x, y + .023, z, .016, .007, .274, const Color(0xffa28f71));
      } else {
        box(x, y + .027, z, .007, .009, .28, const Color(0xffbfb29b));
      }
    }
    if (bookmark) {
      if (smallNote && imported) {
        _model(
          const [
            CafeModel.notebookRibbonBrown,
            CafeModel.notebookRibbonIvory,
            CafeModel.notebookRibbonBlue,
          ][deskCover],
          noteBase,
          noteSize,
          doubleSided: true,
          component: 'desk.bookmark',
        );
      } else {
        _bookmarkRibbon(x, y, z);
      }
    }
    if (smallNote && !imported) {
      for (final face in faces.skip(firstFace)) {
        for (var i = 0; i < face.points.length; i++) {
          final p = face.points[i];
          face.points[i] = CafePoint(
            x + (p.x - x) * noteScale,
            y + (p.y - y) * .60,
            z + (p.z - z) * noteScale,
          );
        }
      }
    }
    if (angle != 0) {
      final c = math.cos(angle), s = math.sin(angle);
      for (final face in faces.skip(firstFace)) {
        for (var i = 0; i < face.points.length; i++) {
          final p = face.points[i], dx = p.x - x, dz = p.z - z;
          face.points[i] = CafePoint(
            x + dx * c - dz * s,
            p.y,
            z + dx * s + dz * c,
          );
        }
      }
    }
  }

  void _bookmarkRibbon(double x, double y, double z) {
    // Only the end emerges from the binding onto the table.
    const path = [
      CafePoint(.0075, .025, -.112),
      CafePoint(.0085, .023, -.139),
      CafePoint(.009, .017, -.151),
      CafePoint(.013, .003, -.166),
      CafePoint(.021, -.011, -.186),
    ];
    CafePoint edge(int i, double side) {
      final p = path[i];
      final tip = i == path.length - 1;
      return CafePoint(
        x + p.x + side * .0045,
        y + p.y,
        z + p.z + (tip ? side * .003 : 0),
      );
    }

    for (var i = 0; i + 1 < path.length; i++) {
      faces.add(
        CafeFace(
          [edge(i, -1), edge(i, 1), edge(i + 1, 1), edge(i + 1, -1)],
          const Color(0xff925b44),
          part: 'desk.bookmark',
          doubleSided: true,
        ),
      );
    }
  }

  void _plant(double x, double z, {double height = .9, String? itemId}) {
    final id = itemId ?? 'plant.${x}_$z';
    _object(
      id,
      id == windowFloorPlant ? '창가 큰 화분' : '화분',
      CafeObjectKind.floor,
      CafePoint(x, 0, z),
      () {
        if (_model(
          CafeModel.pottedPlant,
          CafePoint(x, 0, z),
          CafePoint(.36, height, .36),
          turn: space.accent(id) * 1.8,
          tint: const [
            Color(0xffffffff),
            Color(0xffe4c7ad),
            Color(0xffcfddd0),
          ][space.finish(id, fallback: space.pot)],
          doubleSided: true,
        )) {
          final size = id == windowFloorPlant ? .32 : .35;
          obstacles.add(
            Rect.fromCenter(center: Offset(x, z), width: size, height: size),
          );
          shadow(x, z, .25, .24, strength: .07);
          return;
        }
        if (id == windowFloorPlant) {
          _windowPlant(x, z, id);
        } else {
          _plantMesh(x, z, height: height);
        }
      },
    );
  }

  void _windowPlant(double x, double z, String id) {
    final kind = space.accent(id);
    final color = const [
      Color(0xffa37055),
      sage,
      cream,
    ][space.finish(id, fallback: space.pot)];
    obstacles.add(
      Rect.fromCenter(center: Offset(x, z), width: .32, height: .32),
    );
    _turned(
      x,
      z,
      [
        (.004, .112),
        (.024, .117),
        (.190, .147),
        (.213, .153),
        (.235, .153),
        (.235, .138),
        (.218, .136),
      ],
      color,
      sides: reducedDetail ? 12 : 18,
    );
    cylinder(
      x,
      .220,
      z,
      .135,
      .009,
      space.uses[id] == true ? const Color(0xff302820) : dark,
      sides: reducedDetail ? 12 : 18,
    );
    final center = CafePoint(x, .225, z);
    final random = math.Random(73);
    final (stems, height, outward, leafWidth, colors) = switch (kind) {
      1 => (5, .69, .16, .026, const [Color(0xff7f9068), Color(0xff9ca889)]),
      2 => (8, .59, .18, .023, const [Color(0xff668055), Color(0xff94aa72)]),
      _ => (4, .64, .16, .054, const [Color(0xff536e4c), Color(0xff6f865d)]),
    };
    for (var i = 0; i < stems; i++) {
      final angle = -math.pi / 2 + i * 2.4 + random.nextDouble() * .38;
      final direction = CafePoint(math.cos(angle), 0, math.sin(angle));
      final bend = CafePoint(x, .54, z) + direction * .034;
      final top =
          center +
          direction * (outward * .70) +
          CafePoint(0, height * (.93 + .07 * random.nextDouble()), 0);
      final radius = kind == 2 ? .0026 : .0043;
      const stem = Color(0xff736446);
      _rod(center, bend, radius, stem, sides: 5);
      _rod(bend, top, radius * .75, stem, sides: 5);
      final leaves = kind == 2 ? 6 : (kind == 1 ? 5 : 3);
      for (var j = 0; j < leaves; j++) {
        final root = CafePoint.lerp(bend, top, .14 + .84 * j / (leaves - 1));
        final turn = angle + (j.isEven ? -.68 : .72);
        final length = outward * (1.07 - .55 * j / leaves);
        _leaf(
          root,
          root +
              CafePoint(
                math.cos(turn) * length,
                kind == 2 ? .026 : .062,
                math.sin(turn) * length,
              ),
          leafWidth,
          colors[(i + j) % colors.length],
        );
      }
    }
    shadow(x, z, .25, .24, strength: .07);
  }

  void _plantMesh(double x, double z, {double height = .9}) {
    obstacles.add(
      Rect.fromCenter(center: Offset(x, z), width: .35, height: .35),
    );
    cylinder(
      x,
      .16,
      z,
      .16,
      .30,
      [const Color(0xff9e7353), sage, cream][space.finish(
        _buildingObject ?? '',
        fallback: space.pot,
      )],
      topRadius: .21,
    );
    cylinder(
      x,
      .315,
      z,
      .18,
      .01,
      space.uses[_buildingObject] == true ? const Color(0xff29251f) : dark,
    );
    _rod(
      CafePoint(x, .40, z),
      CafePoint(x, .40 + height, z),
      .009,
      const Color(0xff777052),
      sides: 8,
    );
    final random = math.Random((x * 100 + z * 50).round());
    for (var i = 0; i < 22; i++) {
      final a = random.nextDouble() * math.pi * 2;
      final yy = .42 + random.nextDouble() * height;
      final rr = .12 + random.nextDouble() * .15;
      final p = CafePoint(x, yy - .07, z);
      final tip = CafePoint(
        x + math.cos(a) * rr,
        yy + .20,
        z + math.sin(a) * rr,
      );
      final edge = CafePoint(-math.sin(a) * .09, .04, math.cos(a) * .09);
      // Two gently cupped halves with a rounded contour, not diamond leaves.
      final middle = CafePoint.lerp(p, tip, .5);
      for (var half = -1; half <= 1; half += 2) {
        for (var step = 0; step < 6; step++) {
          final u = step / 6, v = (step + 1) / 6;
          CafePoint margin(double s) =>
              CafePoint.lerp(p, tip, s) +
              edge * (half * math.sin(s * math.pi)) +
              CafePoint(0, math.sin(s * math.pi) * .018, 0);
          faces.add(
            CafeFace(
              [
                CafePoint.lerp(p, tip, u),
                margin(u),
                margin(v),
                CafePoint.lerp(p, tip, v),
              ],
              i.isEven ? sage : const Color(0xff83906b),
              doubleSided: true,
            ),
          );
        }
      }
      _rod(p, middle, .002, const Color(0xff99a17a), sides: 5);
    }
    shadow(x, z, .3, .3, strength: .04);
  }

  void _pendant(double x, double z, {double radius = .25}) {
    _object(
      'lamp.${x}_$z',
      '\uC870\uBA85',
      CafeObjectKind.light,
      CafePoint(x, 2.3, z),
      () {
        _pendantMesh(x, z, radius: radius);
      },
    );
  }

  void _pendantMesh(double x, double z, {double radius = .25}) {
    final gain = space.light(_buildingObject ?? '');
    pendantLights.add(CafePoint(x, 2.175, z));
    pendantGains.add(gain);
    if (!_model(
      CafeModel.pendantShade,
      CafePoint(x, 2.17, z),
      CafePoint(radius * 2, .76, radius * 2),
      tint: gain == 0 ? const Color(0xffa79c81) : const Color(0xffffffff),
    )) {
      cylinder(x, 2.65, z, .012, .56, dark, sides: 5);
      _turned(x, z, [
        (2.185, radius),
        (2.20, radius * .97),
        (2.235, radius * .87),
        (2.29, radius * .68),
        (2.34, radius * .45),
        (2.375, radius * .23),
        (2.395, .04),
      ], brass);
      cylinder(x, 2.407, z, .042, .055, brass, sides: 16);
      cylinder(x, 2.181, z, radius * 1.015, .018, brass, sides: 24);
    }
    cylinder(
      x,
      2.175,
      z,
      radius * .88,
      .008,
      gain == 0 ? const Color(0xffa79c81) : const Color(0xffffdfad),
      sides: 16,
      unlit: gain != 0,
    );
    shadow(x, z, .65, .70, strength: .025);
  }

  void _writingSurface(Rect bounds, {required CafeTarget target}) {
    _target = target;
    obstacles.add(bounds);
    final x = bounds.center.dx, z = bounds.center.dy;
    final finish = space.finish(_buildingObject ?? '', fallback: 0);
    final timberStart = faces.length;
    final centralDesk = target == CafeTarget.window;
    final imported = _model(
      writingDesk && centralDesk ? CafeModel.deskTable : CafeModel.table,
      CafePoint(x, 0, z),
      CafePoint(bounds.height, .75, bounds.width),
      turn: math.pi / 2,
      component: 'model.table',
      tint: finish == 1
          ? const Color(0xffbdb0a1)
          : writingDesk && centralDesk
          ? const Color(0xffdce0e3)
          : const Color(0xffffffff),
    );
    if (!imported) {
      _roundedSlab(
        x,
        z,
        bounds.width,
        bounds.height,
        radius: centralDesk
            ? (writingDesk ? .06 : CafeLayout.writingTableRadius)
            : .10,
        topCellSize: centralDesk ? (reducedDetail ? .18 : .085) : .05,
        surface: finish == 1 ? CafeSurface.walnut : CafeSurface.oak,
        color: finish == 1 ? dark : oak,
      );
      if (centralDesk) {
        final tint = finish == 1
            ? const Color(0xffb5a688)
            : const Color(0xffb2b7ae);
        for (final face in faces.skip(timberStart)) {
          face.materialTint = tint;
        }
      }
      if (centralDesk) {
        for (final dx in [-.26, .26]) {
          for (final dz in [-.70, .70]) {
            _rod(
              CafePoint(x + dx * 1.18, .012, z + dz * 1.055),
              CafePoint(x + dx, .725, z + dz),
              .037,
              oak,
              surface: CafeSurface.oak,
              sides: 8,
            );
            shadow(x + dx * 1.18, z + dz * 1.055, .092, .092, strength: .18);
          }
        }
      } else {
        box(
          x,
          .682,
          z,
          bounds.width - .16,
          .055,
          bounds.height - .16,
          dark,
          wood: true,
          topFace: false,
        );
        for (final dx in [-bounds.width / 2 + .10, bounds.width / 2 - .10]) {
          for (final dz in [
            -bounds.height / 2 + .10,
            bounds.height / 2 - .10,
          ]) {
            box(x + dx, .34, z + dz, .055, .68, .055, dark, wood: true);
            shadow(x + dx, z + dz, .085, .085, strength: .20);
          }
        }
      }
    }
    shadow(x, z, bounds.width * .65, bounds.height * .65);
    _target = null;
  }

  void _build() {
    final random = math.Random(74);
    // Subdivide the enclosing room to clip safely even when looking at a wall.
    void wallGrid(
      CafePoint a,
      CafePoint b,
      CafePoint c,
      CafePoint d,
      Color color,
    ) {
      final step = color == wall ? .24 : .65;
      final nx = ((b - a).length / step).ceil(),
          ny = ((d - a).length / step).ceil();
      for (var i = 0; i < nx; i++) {
        for (var j = 0; j < ny; j++) {
          CafePoint at(double u, double v) => CafePoint.lerp(
            CafePoint.lerp(a, b, u),
            CafePoint.lerp(d, c, u),
            v,
          );
          final center = at((i + .5) / nx, (j + .5) / ny);
          if (center.x < -4.35 &&
              center.z.abs() < 2.14 &&
              center.y < CafeLayout.openingHeight) {
            continue;
          }
          if (center.x < -4.35 &&
              center.y > .66 &&
              center.y < 2.78 &&
              [
                -CafeLayout.sideWindow,
                CafeLayout.sideWindow,
              ].any((z) => (center.z - z).abs() < .65)) {
            continue;
          }
          quad(
            at(i / nx, j / ny),
            at((i + 1) / nx, j / ny),
            at((i + 1) / nx, (j + 1) / ny),
            at(i / nx, (j + 1) / ny),
            color,
            surface: color == wall ? CafeSurface.plaster : null,
            layer: 0,
          );
        }
      }
    }

    const left = CafeLayout.gardenWall,
        right = CafeLayout.shelfWall,
        d = CafeLayout.halfSpan,
        h = ceiling;
    quad(
      const CafePoint(left, -.008, -d),
      const CafePoint(left, -.008, d),
      const CafePoint(right, -.008, d),
      const CafePoint(right, -.008, -d),
      const Color(0xff7d6b59),
      layer: -1,
    );
    for (var row = 0; row < 15; row++) {
      final tileLeft = left + row * .6 + .001,
          tileRight = math.min(right, left + (row + 1) * .6 - .001);
      for (var col = 0; col < 12; col++) {
        final back = -d + col * .9 + .001,
            front = math.min(d, -d + (col + 1) * .9 - .001);
        if (front <= back || tileRight <= tileLeft) continue;
        final u = random.nextDouble(), v = random.nextDouble();
        final tone = Color.lerp(
          const Color(0xffa29480),
          const Color(0xff948574),
          random.nextDouble() * .36,
        )!;
        faces.add(
          CafeFace(
            [
              CafePoint(tileLeft, 0, back),
              CafePoint(tileLeft, 0, front),
              CafePoint(tileRight, 0, front),
              CafePoint(tileRight, 0, back),
            ],
            tone,
            surface: CafeSurface.limestone,
            layer: 0,
            textureCoordinates: [
              Offset(u, v),
              Offset(u, v + (front - back) / 2.4),
              Offset(
                u + (tileRight - tileLeft) / 2.4,
                v + (front - back) / 2.4,
              ),
              Offset(u + (tileRight - tileLeft) / 2.4, v),
            ],
          ),
        );
      }
    }
    wallGrid(
      const CafePoint(left, 0, -d),
      const CafePoint(right, 0, -d),
      const CafePoint(right, h, -d),
      const CafePoint(left, h, -d),
      wall,
    );
    wallGrid(
      const CafePoint(right, 0, -d),
      const CafePoint(right, 0, d),
      const CafePoint(right, h, d),
      const CafePoint(right, h, -d),
      wall,
    );
    // The former street door is now a continuous interior plaster wall.
    wallGrid(
      const CafePoint(right, 0, d),
      const CafePoint(left, 0, d),
      const CafePoint(left, h, d),
      const CafePoint(right, h, d),
      wall,
    );
    wallGrid(
      const CafePoint(left, 0, d),
      const CafePoint(left, 0, -d),
      const CafePoint(left, h, -d),
      const CafePoint(left, h, d),
      wall,
    );
    wallGrid(
      const CafePoint(left, h, d),
      const CafePoint(left, h, -d),
      const CafePoint(right, h, -d),
      const CafePoint(right, h, d),
      const Color(0xffe9ddc8),
    );
    for (final z in [-d + .04, d - .04]) {
      box((left + right) / 2, .08, z, right - left, .16, .08, dark, wood: true);
    }
    box(right - .04, .08, 0, .08, .16, d * 2, dark, wood: true);
    // One continuous outdoor panorama, wooden reveals and reflected daylight.
    for (final z in [-CafeLayout.sideWindow, CafeLayout.sideWindow]) {
      final frame = _model(
        CafeModel.windowFrame,
        CafePoint(-4.20, .575, z),
        const CafePoint(1.46, 2.29, .13),
        turn: math.pi / 2,
      );
      if (!frame) {
        for (final dz in [-.70, .70]) {
          box(-4.31, 1.72, z + dz, .12, 2.25, .07, dark, wood: true);
        }
        box(-4.30, .61, z, .12, .07, 1.46, dark, wood: true);
        box(-4.30, 2.83, z, .12, .07, 1.46, dark, wood: true);
        box(-4.20, 1.70, z, .12, 2.2, .04, dark, wood: true);
      }
      // The renderer samples one distant garden plane in room coordinates.
      for (var i = 0; i < 8; i++) {
        for (var j = 0; j < 8; j++) {
          final u = i / 8, v = j / 8, du = (i + 1) / 8, dv = (j + 1) / 8;
          CafePoint at(double u, double v) =>
              CafePoint(-4.235, 2.78 - v * 2.12, z - .67 + u * 1.34);
          final points = [at(u, dv), at(du, dv), at(du, v), at(u, v)];
          faces.add(
            CafeFace(
              points,
              const Color(0xffdce5cf),
              garden: true,
              unlit: true,
              layer: 1,
            ),
          );
        }
      }
      box(-4.20, .63, z, .30, .055, 1.46, oak, wood: true);
      quad(
        CafePoint(-4.1, .007, z - .65),
        CafePoint(-2.0, .007, z - .6),
        CafePoint(-1.65, .007, z + .6),
        CafePoint(-4.1, .007, z + .65),
        const Color(0x12ffedcc),
        unlit: true,
        layer: 1,
      );
    }
    {
      const seat = CafeSeat.window;
      final z = desk(seat).z, group = 'desk.${seat.name}';
      _object(
        group,
        '${seat.label} 함께 옮기기',
        CafeObjectKind.group,
        CafePoint(-3.4, 0, z),
        () {
          _tableItem('$group.table', '${seat.label} 책상', seat, (support) {
            if (!writingDesk) {
              _sentenceCard(
                'ritual.${seat.name}.today',
                seat == CafeSeat.window
                    ? space.poses.containsKey('ritual.window.today')
                          ? -3.925
                          : -3.985
                    : -4.01,
                .770,
                z + (seat == CafeSeat.window ? .067 : -.05),
                support,
                wide: seat == CafeSeat.window,
                lineBookmark: space.home.lineBookmark != null,
                flat:
                    seat == CafeSeat.window &&
                    !space.poses.containsKey('ritual.window.today'),
              );
            }
            _deskLamp(
              'lamp.desk.${seat.name}',
              -4.035,
              z + (seat == CafeSeat.window ? -.26 : .24),
              support,
            );
            _noteItem(
              '$group.book',
              '${seat.label} 노트',
              -3.72,
              .773,
              z,
              angle: math.pi / 2,
              support: support,
              bookmark: seat == CafeSeat.window && deskBookmark,
              blank: seat == CafeSeat.window,
            );
            _cupItem(
              '$group.cup',
              '${seat.label} 찻잔',
              -3.80,
              seat == CafeSeat.window && compactWritingDesk ? .759 : .767,
              z - .40,
              support: support,
              radius: seat == CafeSeat.window ? .049 : .052,
              filled: seat != CafeSeat.window,
            );
            if (!writingDesk) {
              _pencilItem(
                '$group.pen',
                seat == CafeSeat.window
                    ? '${seat.label} ${space.deskPen.label}'
                    : '${seat.label} 연필',
                -3.75,
                seat == CafeSeat.window ? .767 : .806,
                z + .38,
                support: support,
                fountain: seat == CafeSeat.window,
              );
            }
            _vaseItem(
              '$group.vase',
              seat == CafeSeat.window ? '작은 화병' : '${seat.label} 화병',
              -4.0,
              compactWritingDesk ? .759 : .754,
              z + .42,
              support: support,
              compact: seat == CafeSeat.window,
            );
            if (seat == CafeSeat.window) {
              _deskPenHolder(z, support);
              if (writingDesk) {
                final penX = compactWritingDesk ? -3.695 : -3.972;
                final penZ = z - (compactWritingDesk ? .245 : 0);
                final angle = compactWritingDesk ? -.08 : math.pi / 2;
                final length = _deskPenLength(space.deskPen);
                final width = _deskPenDiameter(space.deskPen) * 1.12;
                _object(
                  activeDeskPenId,
                  space.deskPen.label,
                  CafeObjectKind.prop,
                  CafePoint(penX, .767, penZ),
                  () {
                    final start = faces.length;
                    _deskPenShape(space.deskPen, penX, .770, penZ);
                    _rotateItemFaces(start, CafePoint(penX, .770, penZ), angle);
                  },
                  support: support,
                  footprint: Rect.fromCenter(
                    center: Offset(penX, penZ),
                    width:
                        math.cos(angle).abs() * length +
                        math.sin(angle).abs() * width,
                    height:
                        math.sin(angle).abs() * length +
                        math.cos(angle).abs() * width,
                  ),
                  type: CafeItemType.pencil,
                );
              }
              _windowTeaService(z, support);
              _windowTeaTray(z);
              _deskBooks(z, support);
              if (writingDesk) _deskDiary(z, support);
            }
          });
          _target = CafeTarget.forSeat(seat);
          _chairItem(
            '$group.chair',
            '${seat.label} 의자',
            compactWritingDesk ? -3.37 : -3.0,
            z,
            angle: -math.pi / 2,
            padded: seat == CafeSeat.window,
            seat: seat,
          );
          for (final (name, x, side, angle) in [
            ('left', -3.0, .78, -math.pi / 2),
            ('garden', -4.88, -.37, math.pi / 2),
            ('garden.left', -4.88, .58, math.pi / 2),
          ]) {
            _chairItem(
              '$group.chair.$name',
              '테이블 옆 의자',
              x,
              z + side,
              angle: angle,
              padded: true,
              seat: CafeSeat.shared,
            );
          }
          _target = null;
          _writingPendant('lamp.-3.68_1.9', -3.92, z - .47, radius: .245);
          _writingPendant(
            'lamp.writing.companion',
            -3.92,
            z + .47,
            radius: .21,
          );
        },
      );
    }
    _singleWindowDesk();
    _readingCorner();
    _centralRoomLights();
    _compactWallFinishes();
    _compactTeaCounter();
    _target = CafeTarget.courtyard;
    faces.add(
      CafeFace(
        const [
          CafePoint(-4.19, 0, -2.10),
          CafePoint(-4.19, 0, 2.10),
          CafePoint(-4.19, 2.74, 2.10),
          CafePoint(-4.19, 2.74, -2.10),
        ],
        cream,
        garden: true,
        unlit: true,
        layer: 1,
        target: _target,
      ),
    );
    _target = null;
    _framedPrint(
      -2.63,
      1.83,
      3.85,
      .54,
      .71,
      0,
      front: false,
      itemId: 'frame.entry.botanical',
      label: '풀잎 액자',
    );
    _framedPrint(-.84, 1.68, 3.85, .53, .65, 0, front: false, personal: true);
    _framedPrint(-3.12, 1.81, -3.85, .47, .58, 1, itemId: 'frame.3.15_-4.91');
    _centralBookshelf();
    _target = null;
    _object(
      'cafe.cabinet',
      '추천 서가',
      CafeObjectKind.architecture,
      const CafePoint(0, 0, 0),
      _compactCabinet,
    );
    _plant(.75, -3.67, height: .67);
    _plant(-2.78, 3.59, itemId: windowFloorPlant, height: .59);
  }

  void _singleWindowDesk() {
    const seat = CafeSeat.windowRear;
    const group = 'desk.windowRear';
    final z = desk(seat).z;
    _object(
      group,
      '${seat.label} 함께 옮기기',
      CafeObjectKind.group,
      CafePoint(-3.4, 0, z),
      () {
        _tableItem('$group.table', '${seat.label} 책상', seat, (support) {
          _noteItem(
            '$group.book',
            '${seat.label} 노트',
            -3.72,
            .773,
            z,
            angle: math.pi / 2,
            support: support,
            blank: true,
          );
          _deskLamp('lamp.desk.windowRear', -4.02, z + .32, support);
          _cupItem(
            '$group.cup',
            '${seat.label} 찻잔',
            -3.88,
            .767,
            z - .32,
            support: support,
            radius: .049,
          );
          _pencilItem(
            '$group.pen',
            '${seat.label} 연필',
            -3.71,
            .767,
            z + .29,
            support: support,
          );
        });
        _target = CafeTarget.windowRear;
        _chairItem(
          '$group.chair',
          '${seat.label} 의자',
          -3.0,
          z,
          angle: -math.pi / 2,
          padded: true,
          seat: seat,
        );
        _target = null;
      },
    );
  }

  void _compactCabinet() {
    const z = -2.20;
    _target = CafeTarget.recommendations;
    obstacles.add(const Rect.fromLTWH(3.67, -3.3, .66, 2.20));
    final modeledShelf = _model(
      CafeModel.bookshelf,
      const CafePoint(3.97, 0, z),
      const CafePoint(2.22, 1.32, .57),
      turn: -math.pi / 2,
      heightAt: _recommendationShelfHeight,
    );
    if (!modeledShelf) {
      box(4.18, .66, z, .19, 1.32, 2.20, dark, wood: true);
      for (final edge in [-1.09, 1.09]) {
        box(3.97, .66, z + edge, .57, 1.32, .05, dark, wood: true);
      }
      box(3.97, 1.30, z, .58, .056, 2.22, oak, wood: true);
    }
    for (var row = 0; row < 4; row++) {
      final y = .15 + row * .282;
      if (!modeledShelf) box(3.97, y, z, .56, .035, 2.18, oak, wood: true);
      for (var i = 0; i < (row < 3 ? 4 : 5); i++) {
        final id = 'shelf.recommendations.$row.$i';
        final recommended = cafeRecommendedBookForObject(id)!;
        final bookZ = z - .86 + i * .41;
        _object(
          id,
          recommended.title,
          CafeObjectKind.prop,
          CafePoint(3.88, y + .03, bookZ),
          () {
            final faceOut = space.state(id, fallback: row == 3 && i < 2);
            final color = [
              sage,
              const Color(0xffa78167),
              const Color(0xff929d89),
            ][space.finish(id, fallback: recommended.cover)];
            final x = faceOut ? 3.83 : 3.91;
            final width = faceOut ? .34 : .25;
            if ((writingDesk && reducedDetail) ||
                !_model(
                  CafeModel.closedBook,
                  CafePoint(x + (faceOut ? .0425 : .0325), y + .144, bookZ),
                  CafePoint(width, faceOut ? .085 : .065, .246),
                  axis: const CafePoint(-1, 0, 0),
                  tint: _clothModelTint(color),
                  include: reducedDetail
                      ? (_, n) => n.x < .42 && n.y > -.65
                      : null,
                )) {
              final coverStart = faces.length;
              box(
                x,
                y + .142,
                bookZ,
                faceOut ? .085 : .065,
                .246,
                width,
                color,
                surface: CafeSurface.cord,
              );
              for (final face in faces.skip(coverStart)) {
                face.materialTint = color;
              }
              box(x, y + .267, bookZ, .055, .006, width - .021, cream);
            }
            final label = CafeSignAtlas.bookLabel(
              cafeRecommendedBookIndex(row, i),
            ).deflate(2);
            final halfWidth = faceOut ? .115 : .085;
            final labelX = x - (faceOut ? .0435 : .033);
            faces.add(
              CafeFace(
                [
                  CafePoint(labelX, y + .137, bookZ - halfWidth),
                  CafePoint(labelX, y + .137, bookZ + halfWidth),
                  CafePoint(labelX, y + .213, bookZ + halfWidth),
                  CafePoint(labelX, y + .213, bookZ - halfWidth),
                ],
                cream,
                sign: true,
                target: CafeTarget.recommendations,
                part: 'recommended-book-title',
                textureCoordinates: [
                  for (final p in [
                    label.bottomLeft,
                    label.bottomRight,
                    label.topRight,
                    label.topLeft,
                  ])
                    Offset(
                      p.dx / CafeSignAtlas.width,
                      p.dy / CafeSignAtlas.height,
                    ),
                ],
              ),
            );
          },
          support: const Rect.fromLTWH(3.69, -3.28, .47, 2.16),
          footprint: Rect.fromCenter(
            center: Offset(3.88, bookZ),
            width: .20,
            height: .35,
          ),
          type: CafeItemType.volume,
          defaultState: row == 3 && i < 2,
          defaultFinish: recommended.cover,
        );
      }
    }
    final recommended = readingChairBook(readingBookId)!;
    _object(
      readingBookId,
      recommended.title,
      CafeObjectKind.prop,
      const CafePoint(3.86, 1.35, -1.76),
      () {
        final cover = [
          sage,
          const Color(0xff815b4d),
          const Color(0xff586674),
        ][recommended.cover];
        if (!_model(
          CafeModel.closedBook,
          const CafePoint(3.86, 1.346, -1.76),
          const CafePoint(.24, .044, .29),
          tint: _clothModelTint(cover),
        )) {
          box(3.86, 1.37, -1.76, .22, .028, .27, cream);
          final coverStart = faces.length;
          for (final y in [1.35, 1.388]) {
            box(
              3.86,
              y,
              -1.76,
              .24,
              .008,
              .29,
              cover,
              surface: CafeSurface.cord,
            );
          }
          for (final face in faces.skip(coverStart)) {
            face.materialTint = cover;
          }
        }
        box(3.86, 1.391, -1.76, .10, .002, .13, const Color(0xffc7aa6d));
      },
      support: const Rect.fromLTWH(3.69, -3.28, .47, 2.16),
      footprint: const Rect.fromLTWH(3.74, -1.905, .24, .29),
      type: CafeItemType.volume,
    );
    _target = null;
  }

  double _recommendationShelfHeight(double height) {
    const levels = [0.0, .35, .50, .65, 1.0];
    const positions = [0.0, .168, .450, .732, 1.32];
    for (var i = 1; i < levels.length; i++) {
      if (height <= levels[i]) {
        return positions[i - 1] +
            (height - levels[i - 1]) *
                (positions[i] - positions[i - 1]) /
                (levels[i] - levels[i - 1]);
      }
    }
    return positions.last;
  }

  void _compactTeaCounter() {
    _target = CafeTarget.brew;
    obstacles.add(const Rect.fromLTWH(-1.58, -3.86, 2.06, .64));
    if (!_model(
      CafeModel.sideboard,
      const CafePoint(-.55, 0, -3.55),
      const CafePoint(2.08, .97, .64),
      turn: math.pi,
    )) {
      box(-.55, .47, -3.55, 2.04, .93, .59, dark, wood: true);
      _roundedSlab(
        -.55,
        -3.55,
        2.12,
        .65,
        top: .97,
        thickness: .065,
        radius: .037,
        surface: CafeSurface.limestone,
        color: const Color(0xffefe4d4),
      );
      for (var i = 0; i < 27; i++) {
        box(-1.53 + i * .075, .47, -3.248, .021, .83, .018, oak, wood: true);
      }
    }
    for (var i = 0; i < 3; i++) {
      final x = -1.34 + .18 * i;
      final color = [sage, const Color(0xff8a594c), const Color(0xff465d67)][i];
      if (!_model(
        CafeModel.teaTin,
        CafePoint(x, .971, -3.59),
        const CafePoint(.128, .162, .128),
        tint: _clothModelTint(color),
      )) {
        cylinder(x, 1.035, -3.59, .060, .15, color, sides: 12);
        cylinder(x, 1.12, -3.59, .064, .025, brass, sides: 12);
        box(x, 1.04, -3.530, .065, .048, .004, cream);
      }
    }
    const surface = Rect.fromLTWH(-1.57, -3.85, 2.04, .60);
    _cupItem('shared.cup', '차 선반 찻잔', .19, .976, -3.50, support: surface);
    _cup(-.11, .976, -3.52);
    _vaseItem(
      'shared.vase',
      '차 선반 화병',
      -1.42,
      .974,
      -3.37,
      support: surface,
      compact: true,
    );
    if (!_model(
      CafeModel.teapot,
      const CafePoint(-.47, .970, -3.54),
      const CafePoint(.27, .17, .18),
      turn: -.28,
    )) {
      cylinder(-.50, 1.038, -3.58, .095, .105, sage, sides: 18);
      cylinder(-.50, 1.10, -3.58, .077, .024, sage, sides: 18);
      cylinder(-.50, 1.124, -3.58, .026, .024, brass, sides: 10);
    }
    _model(
      CafeModel.musicBox,
      const CafePoint(.33, .972, -3.73),
      const CafePoint(.21, .084, .12),
      turn: .14,
    );
    _target = null;
  }
}

/// Binary min heap keeps longer yard detours responsive without scanning the
/// entire open set for every visited grid square.
class _CafePathHeap {
  final _entries = <(int, double)>[];
  bool get isNotEmpty => _entries.isNotEmpty;
  void add(int id, double score) {
    _entries.add((id, score));
    var i = _entries.length - 1;
    while (i > 0) {
      final parent = (i - 1) ~/ 2;
      if (_entries[parent].$2 <= score) break;
      _entries[i] = _entries[parent];
      i = parent;
    }
    _entries[i] = (id, score);
  }

  int remove() {
    final first = _entries.first, last = _entries.removeLast();
    if (_entries.isNotEmpty) {
      var i = 0;
      while (i * 2 + 1 < _entries.length) {
        var child = i * 2 + 1;
        if (child + 1 < _entries.length &&
            _entries[child + 1].$2 < _entries[child].$2) {
          child++;
        }
        if (_entries[child].$2 >= last.$2) break;
        _entries[i] = _entries[child];
        i = child;
      }
      _entries[i] = last;
    }
    return first.$1;
  }
}
