import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui';

import '../source/cafe_recommended_books.dart';
import 'cafe_sign_atlas.dart';

import 'cafe_camera.dart';
import 'cafe_space.dart';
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
part 'cafe_entrance.dart';
part 'cafe_items.dart';
part 'cafe_use.dart';
part 'cafe_home_geometry.dart';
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
  final bool litVertexColors;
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
  final int? dailyBookIndex;
  CafeWorld({
    this.courtyard = false,
    this.space = const CafeSpace(),
    this.deskBookmark = false,
    this.deskInk = 0,
    this.reducedDetail = false,
    this.season = CafeSeason.summer,
    this.dailyBookIndex,
  }) {
    _buildRoom();
    linkedWorld = CafeWorld._room(
      !courtyard,
      space,
      deskBookmark,
      deskInk,
      reducedDetail,
      season,
      dailyBookIndex,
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
  ) {
    _buildRoom();
  }
  late CafeWorld linkedWorld;
  void _buildRoom() {
    if (courtyard) {
      _buildCourtyard();
    } else {
      _build();
    }
    _verandaPaving();
    _subdividePrints();
  }

  static const _yardOffset = 7.4;
  static const _doorX = -4.2;
  static const _yardDoorZ = _yardOffset + _doorX;
  static const verandaPaving = 'veranda.paving';
  static const _verandaOuterDepth = -1.8, _verandaInnerDepth = 1.26;
  static const _verandaOuterZ = _yardDoorZ + _verandaOuterDepth;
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
  final bool deskBookmark, reducedDetail;
  static const letterRows = 4;
  static const windowFloorPlant = 'plant.-3.9_3.75';
  final int deskInk;
  final Map<String, CafeObject> objects = {};
  String? _buildingObject, layoutError;
  int _flowerCount = 0;
  final bool courtyard;
  Iterable<CafeTarget> get targets =>
      CafeTarget.values.where((t) => t.inCourtyard == courtyard);
  final faces = CafeFaces();
  final Map<String, List<CafeFace>> _useBooks = {};
  List<CafeFace>? _deskTeapot;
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
  Iterable<CafeFace> lightFaces(CafeCamera camera) sync* {
    for (var index = 0; index < pendantLights.length; index++) {
      final center = pendantLights[index], gain = pendantGains[index];
      if (gain == 0) continue;
      for (var ring = 0; ring < 3; ring++) {
        final inner = ring / 3, outer = (ring + 1) / 3;
        Color color(double radius) => Color.fromRGBO(
          255,
          218,
          163,
          .16 * gain * (1 - radius) * (1 - radius),
        );
        CafePoint at(double r, double a) =>
            center +
            camera.right * (math.cos(a) * r * .16) +
            camera.up * (math.sin(a) * r * .16);
        for (var i = 0; i < 16; i++) {
          final a = i * math.pi / 8, b = (i + 1) * math.pi / 8;
          yield CafeFace(
            [at(inner, a), at(outer, a), at(outer, b), at(inner, b)],
            color(inner),
            unlit: true,
            doubleSided: true,
            vertexColors: [
              color(inner),
              color(outer),
              color(outer),
              color(inner),
            ],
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
  }) sync* {
    final across = CafePoint(camera.right.x, 0, camera.right.z).normalized;
    for (final plant in source ?? plants) {
      final nearPlant =
          !reducedDetail && (plant.base - camera.position).length < 4;
      final tall =
          plant.surface == CafeSurface.tree ||
          plant.surface == CafeSurface.blossom;
      // WebGL interpolates UVs in perspective on a single quad. Canvas needs
      // subdivisions to keep tall plants from warping during a turn.
      final nx = perspectiveTexture || !tall ? 1 : (nearPlant ? 4 : 2);
      final ny = perspectiveTexture ? 1 : (tall ? (nearPlant ? 6 : 3) : 2);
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
  static const halfWidth = 4.4, halfDepth = 5.0, ceiling = 2.95;
  static CafePoint desk(CafeSeat seat) => switch (seat) {
    CafeSeat.window => const CafePoint(-3.72, .77, 1.9),
    CafeSeat.shared => const CafePoint(.24, .77, .75),
    CafeSeat.quiet => const CafePoint(-1.70, .77, -4.02),
    CafeSeat.windowMiddle => const CafePoint(-3.72, .77, -.3),
    CafeSeat.windowRear => const CafePoint(-3.72, .77, -1.85),
    CafeSeat.garden => const CafePoint(3.28, .77, .58),
  };
  static CafePoint anchor(CafeTarget target) => switch (target) {
    CafeTarget.window => desk(CafeSeat.window),
    CafeTarget.shared => const CafePoint(0, .77, .3),
    CafeTarget.quiet => desk(CafeSeat.quiet),
    CafeTarget.windowMiddle => desk(CafeSeat.windowMiddle),
    CafeTarget.windowRear => desk(CafeSeat.windowRear),
    CafeTarget.bookshelf => const CafePoint(3.92, 1.48, .30),
    CafeTarget.recommendations => const CafePoint(3.92, 1.30, -2.20),
    CafeTarget.stationery => const CafePoint(3.82, .94, 2.45),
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
    CafeTarget.window => const CafePoint(-2.52, 1.62, 1.9),
    CafeTarget.shared => const CafePoint(1.55, 1.62, .75),
    CafeTarget.quiet => const CafePoint(-1.70, 1.62, -2.70),
    CafeTarget.windowMiddle => const CafePoint(-2.52, 1.62, -.3),
    CafeTarget.windowRear => const CafePoint(-2.52, 1.62, -1.85),
    CafeTarget.bookshelf => const CafePoint(2.85, 1.62, .3),
    CafeTarget.recommendations => const CafePoint(2.85, 1.62, -2.20),
    CafeTarget.stationery => const CafePoint(2.85, 1.62, 2.45),
    CafeTarget.courtyard => const CafePoint(-3.7, 1.62, 0),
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
  static Rect tableBounds(CafeSeat seat) => switch (seat) {
    CafeSeat.window => const Rect.fromLTWH(-4.12, 1.22, .72, 1.36),
    CafeSeat.shared => const Rect.fromLTWH(-.575, -1.2, 1.15, 2.4),
    CafeSeat.quiet => const Rect.fromLTWH(-2.40, -4.42, 1.4, .8),
    CafeSeat.windowMiddle => const Rect.fromLTWH(-4.12, -.98, .72, 1.36),
    CafeSeat.windowRear => const Rect.fromLTWH(-4.12, -2.53, .72, 1.36),
    CafeSeat.garden => const Rect.fromLTWH(2.68, .08, .9, 1.0),
  };
  Rect get walkBounds => courtyard
      ? CafeYard.bounds
      : const Rect.fromLTRB(-4.15, -4.75, 4.15, 4.75);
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
    final across = layer >= 2 && !unlit
        ? math.max(1, ((b - a).length / .28).ceil())
        : 1;
    final down = layer >= 2 && !unlit
        ? math.max(1, ((d - a).length / .28).ceil())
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
    final count = reducedDetail ? (rx < .12 ? 8 : 12) : (rx < .12 ? 10 : 20);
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
        for (var i = 0; i <= 6; i++) {
          final angle = corner.$3 - i * math.pi / 12;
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
    final cell = math.max(topCellSize, reducedDetail ? .13 : .05);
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

    seat(
      top: timberTop,
      width: .47,
      depth: .36,
      thickness: .055,
      surface: CafeSurface.cord,
      color: const Color(0xffd8c095),
    );
    if (padded) {
      seat(
        top: seatHeight,
        width: .425,
        depth: .33,
        thickness: .044,
        color: [
          const Color(0xff858a6b),
          const Color(0xffaa7c62),
          cream,
        ][space.accent(id, fallback: space.cushion)],
      );
    }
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
    box(x, y, z, .43, .018, .30, cover, topFace: false);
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
    // Expose only the cover border, not an opaque full face under the pages.
    // A full backing sorts in front of small page patches at low eye angles.
    for (final xx in [x - .2075, x + .2075]) {
      box(xx, y, z, .015, .018, .30, cover);
    }
    for (final zz in [z - .145, z + .145]) {
      box(x, y, zz, .40, .018, .01, cover);
    }
    for (final side in [-1, 1]) {
      final center = x + side * .104;
      final preview = blank && bookmark && side < 0;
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
      for (var column = 0; column < 8; column++) {
        for (var row = 0; row < 12; row++) {
          final u = column / 8,
              v = row / 12,
              uu = (column + 1) / 8,
              vv = (row + 1) / 12;
          CafePoint page(double u, double v) {
            final across = u * 2 - 1;
            return CafePoint(
              center - .095 + u * .19,
              y + .0275 + .003 * (1 - across * across),
              z + .138 - v * .276,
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
    box(x, y + .027, z, .007, .009, .28, const Color(0xffbfb29b));
    if (bookmark) _bookmarkRibbon(x, y, z);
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
    // The ribbon starts in the head of the spine and follows the page. Its
    // loose end bends over the foot of the book toward the desk.
    const path = [
      CafePoint(.005, .027, .137),
      CafePoint(.011, .0296, .109),
      CafePoint(.021, .0304, .055),
      CafePoint(.029, .0310, -.028),
      CafePoint(.026, .0308, -.102),
      CafePoint(.023, .0298, -.137),
      CafePoint(.024, .022, -.147),
      CafePoint(.028, .006, -.167),
      CafePoint(.038, -.010, -.186),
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
    final finish = space.finish(
      _buildingObject ?? '',
      fallback: _buildingObject == 'desk.window.table' ? 1 : 0,
    );
    final timberStart = faces.length;
    _roundedSlab(
      x,
      z,
      bounds.width,
      bounds.height,
      surface: finish == 1 ? CafeSurface.walnut : CafeSurface.oak,
      color: finish == 1 ? dark : oak,
    );
    if (finish == 1 && _buildingObject == 'desk.window.table') {
      for (final face in faces.skip(timberStart)) {
        face.materialTint = const Color(0xffbca98f);
      }
    }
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
      for (final dz in [-bounds.height / 2 + .10, bounds.height / 2 - .10]) {
        box(x + dx, .34, z + dz, .055, .68, .055, dark, wood: true);
        shadow(x + dx, z + dz, .085, .085, strength: .20);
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
              [-3.35, 3.35].any((z) => (center.z - z).abs() < 1.03)) {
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

    const w = halfWidth, d = halfDepth, h = ceiling;
    quad(
      const CafePoint(-w, -.008, -d),
      const CafePoint(-w, -.008, d),
      const CafePoint(w, -.008, d),
      const CafePoint(w, -.008, -d),
      const Color(0xff7d6b59),
      layer: -1,
    );
    for (var row = 0; row < 15; row++) {
      final left = -w + row * .6 + .001,
          right = math.min(w, -w + (row + 1) * .6 - .001);
      for (var col = 0; col < 12; col++) {
        final back = -d + col * .9 + .001,
            front = math.min(d, -d + (col + 1) * .9 - .001);
        if (front <= back || right <= left) continue;
        final u = random.nextDouble(), v = random.nextDouble();
        final tone = Color.lerp(
          mochaFloor,
          const Color(0xff8a796a),
          random.nextDouble() * .36,
        )!;
        faces.add(
          CafeFace(
            [
              CafePoint(left, 0, back),
              CafePoint(left, 0, front),
              CafePoint(right, 0, front),
              CafePoint(right, 0, back),
            ],
            tone,
            surface: CafeSurface.limestone,
            layer: 0,
            textureCoordinates: [
              Offset(u, v),
              Offset(u, v + (front - back) / 2.4),
              Offset(u + (right - left) / 2.4, v + (front - back) / 2.4),
              Offset(u + (right - left) / 2.4, v),
            ],
          ),
        );
      }
    }
    wallGrid(
      const CafePoint(-w, 0, -d),
      const CafePoint(w, 0, -d),
      const CafePoint(w, h, -d),
      const CafePoint(-w, h, -d),
      wall,
    );
    wallGrid(
      const CafePoint(w, 0, -d),
      const CafePoint(w, 0, d),
      const CafePoint(w, h, d),
      const CafePoint(w, h, -d),
      wall,
    );
    // The former street door is now a continuous interior plaster wall.
    wallGrid(
      const CafePoint(w, 0, d),
      const CafePoint(-w, 0, d),
      const CafePoint(-w, h, d),
      const CafePoint(w, h, d),
      wall,
    );
    wallGrid(
      const CafePoint(-w, 0, d),
      const CafePoint(-w, 0, -d),
      const CafePoint(-w, h, -d),
      const CafePoint(-w, h, d),
      wall,
    );
    wallGrid(
      const CafePoint(-w, h, d),
      const CafePoint(-w, h, -d),
      const CafePoint(w, h, -d),
      const CafePoint(w, h, d),
      const Color(0xffe9ddc8),
    );
    box(0, .08, -4.96, 8.8, .16, .08, dark, wood: true);
    for (final x in [-4.36, 4.36]) {
      if (x < 0) {
        for (final z in [-3.35, 3.35]) {
          box(x, .08, z, .08, .16, 2.1, dark, wood: true);
        }
      } else {
        box(x, .08, 0, .08, .16, 10, dark, wood: true);
      }
    }
    // One continuous outdoor panorama, wooden reveals and reflected daylight.
    for (final z in [-3.35, 3.35]) {
      for (final dz in [-1.08, 1.08]) {
        box(-4.31, 1.72, z + dz, .12, 2.25, .07, dark, wood: true);
      }
      box(-4.30, .61, z, .12, .07, 2.20, dark, wood: true);
      box(-4.30, 2.83, z, .12, .07, 2.20, dark, wood: true);
      // The renderer samples one distant garden plane in room coordinates.
      for (var i = 0; i < 8; i++) {
        for (var j = 0; j < 8; j++) {
          final u = i / 8, v = j / 8, du = (i + 1) / 8, dv = (j + 1) / 8;
          CafePoint at(double u, double v) =>
              CafePoint(-4.235, 2.78 - v * 2.12, z - 1.02 + u * 2.04);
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
      box(-4.20, 1.70, z, .12, 2.2, .04, dark, wood: true);
      box(-4.20, .63, z, .30, .055, 2.20, oak, wood: true);
      quad(
        CafePoint(-4.1, .007, z - .9),
        CafePoint(-2.0, .007, z - .6),
        CafePoint(-1.65, .007, z + .6),
        CafePoint(-4.1, .007, z + .9),
        const Color(0x12ffedcc),
        unlit: true,
        layer: 1,
      );
    }
    for (final seat in [
      CafeSeat.windowRear,
      CafeSeat.windowMiddle,
      CafeSeat.window,
    ]) {
      final z = desk(seat).z, group = 'desk.${seat.name}';
      _object(
        group,
        '${seat.label} 함께 옮기기',
        CafeObjectKind.group,
        CafePoint(-3.4, 0, z),
        () {
          _tableItem('$group.table', '${seat.label} 책상', seat, (support) {
            _sentenceCard(
              'ritual.${seat.name}.today',
              seat == CafeSeat.window ? -3.925 : -4.01,
              .770,
              z + (seat == CafeSeat.window ? .067 : -.05),
              support,
              wide: seat == CafeSeat.window,
            );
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
              .767,
              z - .40,
              support: support,
              radius: seat == CafeSeat.window ? .049 : .052,
              filled: seat != CafeSeat.window,
            );
            _pencilItem(
              '$group.pen',
              seat == CafeSeat.window
                  ? '${seat.label} ${const ['만년필', '볼펜', '연필'][space.deskPen.index]}'
                  : '${seat.label} 연필',
              -3.75,
              seat == CafeSeat.window ? .767 : .806,
              z + .38,
              support: support,
              fountain: seat == CafeSeat.window,
            );
            _vaseItem(
              '$group.vase',
              seat == CafeSeat.window ? '작은 화병' : '${seat.label} 화병',
              -4.0,
              .754,
              z + .42,
              support: support,
              compact: seat == CafeSeat.window,
            );
            if (seat == CafeSeat.window) {
              _deskSourceBook(z, support);
              if (dailyBookIndex case final index?) {
                _deskDailyBook(z, support, index);
              }
            }
          });
          _target = CafeTarget.forSeat(seat);
          _chairItem(
            '$group.chair',
            '${seat.label} 의자',
            -3.0,
            z,
            angle: -math.pi / 2,
            padded: seat == CafeSeat.window,
            seat: seat,
          );
          _target = null;
          _pendant(-3.68, z, radius: .19);
        },
      );
    }
    _object(
      'shared',
      '큰 책상 함께 옮기기',
      CafeObjectKind.group,
      const CafePoint(0, 0, 0),
      () {
        _tableItem('shared.table', '큰 책상', CafeSeat.shared, (support) {
          _sentenceCard('ritual.letter', -.30, .770, .96, support, row: 1);
          _noteItem(
            'shared.book',
            '큰 책상 노트',
            .24,
            .773,
            .75,
            angle: math.pi / 2,
            support: support,
          );
          _noteItem(
            'shared.book.other',
            '맞은편 노트',
            -.23,
            .773,
            -.85,
            angle: -math.pi / 2,
            support: support,
          );
          _pencilItem(
            'shared.pen',
            '큰 책상 연필',
            .29,
            .806,
            .49,
            support: support,
          );
          _cupItem(
            'shared.cup',
            '큰 책상 찻잔',
            -.2,
            .767,
            .18,
            support: support,
            filled: space.cupFull,
          );
          _vaseItem('shared.vase', '큰 책상 화병', 0, .754, -.30, support: support);
          _sharedDetails();
        });
        _target = CafeTarget.shared;
        for (var i = 0; i < 3; i++) {
          final z = -.8 + i * .8;
          _chairItem(
            'shared.chair.right.$i',
            '큰 책상 오른쪽 ${i + 1}번 의자',
            .98,
            z,
            angle: -math.pi / 2,
            seat: CafeSeat.shared,
          );
          _chairItem(
            'shared.chair.left.$i',
            '큰 책상 왼쪽 ${i + 1}번 의자',
            -.98,
            z,
            angle: math.pi / 2,
            seat: CafeSeat.shared,
          );
        }
        _target = null;
        _pendant(0, -.83);
        _pendant(0, .68);
      },
    );
    // Rear writing alcove, framed in walnut and lit like the selected concept.
    const alcove = Color(0xff8d856c);
    box(-1.70, .94, -4.81, 1.7, 1.82, .035, alcove);
    for (final x in [-2.61, -.79]) {
      box(x, .94, -4.68, .12, 1.82, .32, dark, wood: true);
    }
    for (var i = 0; i < 24; i++) {
      final a = i * math.pi / 24, b = (i + 1) * math.pi / 24;
      CafePoint arch(double angle, double radius, double z) => CafePoint(
        -1.70 + math.cos(angle) * radius,
        1.85 + math.sin(angle) * radius,
        z,
      );
      faces.add(
        CafeFace([
          const CafePoint(-1.70, 1.85, -4.79),
          arch(a, .86, -4.79),
          arch(b, .86, -4.79),
        ], alcove),
      );
      quad(
        arch(a, .97, -4.52),
        arch(b, .97, -4.52),
        arch(b, .85, -4.52),
        arch(a, .85, -4.52),
        dark,
        wood: true,
        grain: CafeGrain.x,
      );
      quad(
        arch(a, .85, -4.52),
        arch(b, .85, -4.52),
        arch(b, .85, -4.80),
        arch(a, .85, -4.80),
        dark,
        wood: true,
        grain: CafeGrain.x,
      );
    }
    _object(
      'quiet',
      '안쪽 자리 함께 옮기기',
      CafeObjectKind.group,
      const CafePoint(-1.70, 0, -4.02),
      () {
        _tableItem('quiet.table', '안쪽 책상', CafeSeat.quiet, (support) {
          _noteItem(
            'quiet.book',
            '안쪽 노트',
            -1.70,
            .773,
            -4.02,
            support: support,
          );
          _pencilItem(
            'quiet.pen',
            '안쪽 연필',
            -1.32,
            .806,
            -3.94,
            support: support,
          );
          _cupItem('quiet.cup', '안쪽 찻잔', -2.23, .767, -4.02, support: support);
          _vaseItem(
            'quiet.vase',
            '안쪽 화병',
            -2.23,
            .754,
            -4.28,
            support: support,
          );
        });
        _target = CafeTarget.quiet;
        _chairItem(
          'quiet.chair',
          '안쪽 의자',
          -1.70,
          -3.3,
          padded: true,
          seat: CafeSeat.quiet,
        );
        _target = null;
        _pendant(-1.70, -3.95, radius: .18);
      },
    );
    // Coffee counter with narrow walnut ribs and an ivory stone top.
    obstacles.add(const Rect.fromLTWH(-.65, -4.9, 3.2, .85));
    box(.95, .49, -4.48, 3.2, .98, .80, dark, wood: true);
    for (var i = 0; i < 43; i++) {
      box(-.61 + i * .074, .48, -4.06, .029, .91, .025, oak, wood: true);
    }
    _roundedSlab(
      .95,
      -4.47,
      3.32,
      .91,
      top: 1.05,
      thickness: .07,
      radius: .045,
      surface: CafeSurface.limestone,
      color: const Color(0xfff5eee2),
    );
    faces.add(
      CafeFace(
        [
          const CafePoint(-.25, 1.82, -4.94),
          const CafePoint(1.65, 1.82, -4.94),
          const CafePoint(1.65, 2.65, -4.94),
          const CafePoint(-.25, 2.65, -4.94),
        ],
        wall,
        sign: true,
        unlit: true,
      ),
    );
    // An always-open veranda bay. No sliding glass or raised threshold crosses it.
    _object(
      'sound.musicbox',
      '날씨 상자',
      CafeObjectKind.prop,
      const CafePoint(1.78, 1.05, -4.35),
      () {
        _roundedSlab(
          1.78,
          -4.35,
          .40,
          .27,
          top: 1.27,
          thickness: .20,
          radius: .04,
          surface: CafeSurface.walnut,
          color: dark,
        );
        for (var i = 0; i < 7; i++) {
          box(1.65 + i * .037, 1.17, -4.205, .012, .105, .008, oak, wood: true);
        }
        cylinder(1.94, 1.29, -4.35, .025, .018, brass, sides: 10);
      },
      type: CafeItemType.decoration,
      footprint: const Rect.fromLTWH(1.58, -4.485, .40, .27),
      support: const Rect.fromLTWH(-.71, -4.925, 3.32, .91),
    );
    _target = CafeTarget.courtyard;
    for (final z in [-2.16, 2.16]) {
      box(-4.15, 1.37, z, .12, 2.74, .07, dark, wood: true);
    }
    box(-4.15, 2.79, 0, .12, .10, 4.42, dark, wood: true);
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
    _framedPrint(3.15, 1.91, -4.91, .84, 1.12, 0);
    _framedPrint(-3.23, 1.85, -4.91, .48, .64, 0, personal: true);
    // Right wall cabinetry: face-out recommendations, private shelf, pen ledge.
    for (final section in [
      (-2.25, CafeTarget.recommendations),
      (.30, CafeTarget.bookshelf),
    ]) {
      final z = section.$1;
      _target = section.$2;
      obstacles.add(
        Rect.fromCenter(center: Offset(4.12, z), width: .52, height: 2.2),
      );
      box(4.19, 1.42, z, .36, 2.8, 2.25, dark, wood: true);
      for (final dz in [-1.1, 1.1]) {
        box(3.98, 1.42, z + dz, .45, 2.8, .07, dark, wood: true);
      }
      for (var row = 0; row < 4; row++) {
        final y = .64 + row * .55;
        box(3.97, y, z, .51, .055, 2.20, oak, wood: true);
        box(3.72, y + .06, z, .025, .025, 2.05, const Color(0xffffd69b));
        for (var i = 0; i < (row < 3 ? 4 : 5); i++) {
          final bookId = 'shelf.${section.$2.name}.$row.$i';
          final recommended = cafeRecommendedBookForObject(bookId);
          final featured = recommended != null;
          final coverZ = z - .86 + i * .41;
          _object(
            bookId,
            recommended?.title ?? '책장 ${row + 1}단 ${i + 1}번째 책',
            CafeObjectKind.prop,
            CafePoint(3.88, y + .03, coverZ),
            () {
              final faceOut = space.state(bookId, fallback: featured);
              final color =
                  [sage, const Color(0xffa78167), const Color(0xff929d89)][space
                      .finish(
                        bookId,
                        fallback: recommended?.cover ?? (row + i) % 3,
                      )];
              final x = faceOut ? 3.83 : 3.91;
              box(
                x,
                y + .23,
                coverZ,
                faceOut ? .085 : .065,
                faceOut ? .41 : .36,
                faceOut ? .34 : .25,
                color,
              );
              box(
                x - .044,
                y + .19,
                coverZ,
                .005,
                .006,
                faceOut ? .19 : .13,
                brass,
              );
              // Recessed paper edges, rounded spine and a cover label.
              box(
                x,
                y + .421,
                coverZ,
                .055,
                .008,
                faceOut ? .315 : .225,
                cream,
              );
              if (recommended != null) {
                final label = CafeSignAtlas.bookLabel(
                  cafeRecommendedBookIndex(row, i),
                ).deflate(2);
                final halfWidth = faceOut ? .137 : .101;
                final labelX = x - (faceOut ? .0435 : .033);
                faces.add(
                  CafeFace(
                    [
                      CafePoint(labelX, y + .229, coverZ - halfWidth),
                      CafePoint(labelX, y + .229, coverZ + halfWidth),
                      CafePoint(labelX, y + .350, coverZ + halfWidth),
                      CafePoint(labelX, y + .350, coverZ - halfWidth),
                    ],
                    cream,
                    sign: true,
                    target: section.$2,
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
              }
              if (faceOut) {
                box(3.777, y + .02, coverZ + .10, .008, .08, .018, sage);
              }
            },
            support: Rect.fromLTWH(3.71, z - 1.08, .43, 2.16),
            footprint: Rect.fromCenter(
              center: Offset(3.88, coverZ),
              width: .20,
              height: .35,
            ),
            type: CafeItemType.volume,
            defaultState: featured,
            defaultFinish: recommended?.cover ?? (row + i) % 3,
          );
        }
      }
      final row = section.$2 == CafeTarget.recommendations ? 1 : 2;
      faces.add(
        CafeFace(
          [
            CafePoint(3.68, 2.35, z - .88),
            CafePoint(3.68, 2.35, z + .88),
            CafePoint(3.68, 2.84, z + .88),
            CafePoint(3.68, 2.84, z - .88),
          ],
          cream,
          sign: true,
          signRow: row,
          unlit: true,
          target: section.$2,
        ),
      );
      _target = null;
    }
    // Olive bench beneath the private bookshelf, kept off the walking route.
    box(3.91, .39, .30, .67, .32, 1.85, sage);
    box(4.17, .74, .30, .12, .48, 1.85, const Color(0xff7c8368));
    obstacles.add(const Rect.fromLTWH(3.55, -.65, .74, 1.90));
    _target = CafeTarget.stationery;
    obstacles.add(const Rect.fromLTWH(3.55, 1.58, .78, 1.75));
    box(3.98, .43, 2.45, .74, .86, 1.75, dark, wood: true);
    box(3.94, .9, 2.45, .87, .06, 1.85, oak, wood: true);
    for (var i = 0; i < 3; i++) {
      box(3.58, .24 + i * .23, 2.45, .012, .015, 1.58, oak);
      cylinder(3.55, .31 + i * .23, 2.45, .018, .13, brass, sides: 6);
    }
    for (var i = 0; i < 4; i++) {
      box(3.92, .95 + i * .022, 2.89, .31, .018, .28, i.isEven ? sage : cream);
      box(3.86, .95, 1.94 + i * .10, .23, .013, .018, dark);
    }
    _book(3.87, .947, 2.4, angle: math.pi / 2);
    faces.add(
      CafeFace(
        [
          const CafePoint(4.25, 1.65, 1.67),
          const CafePoint(4.25, 1.65, 3.23),
          const CafePoint(4.25, 2.14, 3.23),
          const CafePoint(4.25, 2.14, 1.67),
        ],
        cream,
        sign: true,
        signRow: 3,
        unlit: true,
        target: CafeTarget.stationery,
      ),
    );
    _target = null;
    // A few plants at the perimeter rather than obstacles in the aisles.
    _plant(3.77, -3.90, height: .9);
    // Saved offsets are relative to the original base, so user placement
    // continues to use that base. New rooms keep the pot beside the desk.
    final savedPlant = space.poses.containsKey(windowFloorPlant);
    _plant(
      savedPlant ? -3.94 : -3.20,
      savedPlant ? 4.10 : 4.38,
      itemId: windowFloorPlant,
    );
    _interiorDetails();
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
