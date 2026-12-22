import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'cafe_avatar.dart';
import 'cafe_camera.dart';
import 'cafe_world.dart';
import 'cafe_visit.dart';
import 'cafe_sign_atlas.dart';
import 'cafe_atmosphere.dart';

part 'cafe_depth_order.dart';
part 'cafe_scene_mesh.dart';
part 'cafe_gpu_geometry.dart';
part 'cafe_pick_index.dart';

// Lightweight, camera-facing foliage while CPU watercolor images are loading.
// This is display LOD only; picking and GPU rendering keep the original solids.
Iterable<CafeFace> _pendingPlant(CafePlant plant, CafeCamera camera) sync* {
  final right = CafePoint(camera.right.x, 0, camera.right.z).normalized;
  final tree = plant.surface == CafeSurface.tree;
  CafeFace patch(List<CafePoint> points, Color color) => CafeFace(
    points,
    color,
    objectId: plant.objectId,
    part: 'plant.loading',
    doubleSided: true,
    unlit: true,
  );
  final base = plant.base, radius = tree ? plant.width * .018 : .007;
  yield patch([
    base - right * radius,
    base + right * radius,
    base + right * radius + CafePoint(0, plant.height * .85, 0),
    base - right * radius + CafePoint(0, plant.height * .85, 0),
  ], tree ? CafeWorld.dark : CafeWorld.sage);
  for (var i = 0; i < 3; i++) {
    final center =
        base +
        right * ((i - 1) * plant.width * (tree ? .12 : .23)) +
        CafePoint(
          0,
          plant.height * (tree ? .56 + i * .12 : .65 + (i % 2) * .23),
          0,
        );
    final width = plant.width * (tree ? .42 - i * .06 : .12);
    final height = plant.height * (tree ? .24 - i * .025 : .13);
    yield patch(
      [
        for (var j = 0; j < 16; j++)
          center +
              right *
                  (math.cos(j * math.pi / 8) *
                      width *
                      (1 + .07 * math.sin(j * 2.4))) +
              CafePoint(0, math.sin(j * math.pi / 8) * height, 0),
      ],
      tree
          ? const [Color(0xff8f9c78), Color(0xffa1ac88), Color(0xffb2bb9a)][i]
          : const [Color(0xffeee9d6), Color(0xffdac1c6), Color(0xfff3eedf)][i],
    );
  }
}

class _Vertex {
  _Vertex(this.point, this.u, this.v, this.color);
  final CafePoint point;
  final double u, v;
  final Color color;
  late final int argb = color.toARGB32();
  static _Vertex lerp(_Vertex a, _Vertex b, double t) => _Vertex(
    CafePoint.lerp(a.point, b.point, t),
    a.u + (b.u - a.u) * t,
    a.v + (b.v - a.v) * t,
    Color.lerp(a.color, b.color, t)!,
  );
}

class _ProjectedFace {
  _ProjectedFace(this.face, this.vertices, this.depth);
  List<Offset>? screen;
  Rect? screenBounds;
  final CafeFace face;
  List<_Vertex> vertices;
  final double depth;
}

/// The engine copies these buffers into its mesh at submission. Keep one
/// scratch batch per room so walking frames don't repeatedly pack Dart objects.
class _NativeVertexBatch {
  // Split batches before reaching either this vertex or the index limit.
  static const capacity = 4096;
  final _positions = Float32List(capacity * 2);
  final _uvs = Float32List(capacity * 2);
  final _colors = Int32List(capacity);
  final _indices = Uint16List(capacity * 3);
  int _vertexCount = 0, _indexCount = 0;

  bool get isEmpty => _vertexCount == 0;
  bool fits(int vertices) => _vertexCount + vertices <= capacity;

  void add(List<Offset> screen, List<_Vertex> vertices, bool textured) {
    final start = _vertexCount;
    for (var i = 0; i < screen.length; i++) {
      final index = _vertexCount++;
      final xy = index * 2;
      _positions[xy] = screen[i].dx;
      _positions[xy + 1] = screen[i].dy;
      final vertex = vertices[i];
      _colors[index] = vertex.argb;
      if (textured) {
        _uvs[xy] = vertex.u;
        _uvs[xy + 1] = vertex.v;
      }
    }
    for (var i = 1; i + 1 < screen.length; i++) {
      _indices[_indexCount++] = start;
      _indices[_indexCount++] = start + i;
      _indices[_indexCount++] = start + i + 1;
    }
  }

  ui.Vertices take(bool textured) {
    final count = _vertexCount;
    final indices = _indexCount;
    clear();
    return ui.Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_positions, 0, count * 2),
      textureCoordinates: textured
          ? Float32List.sublistView(_uvs, 0, count * 2)
          : null,
      colors: Int32List.sublistView(_colors, 0, count),
      indices: Uint16List.sublistView(_indices, 0, indices),
    );
  }

  void clear() {
    _vertexCount = 0;
    _indexCount = 0;
  }
}

class _Illumination {
  const _Illumination(
    this.ambient,
    this.lamp, {
    this.outdoorGlow = 0,
    this.bayLight = 0,
    this.bayBounce = 0,
  });
  final CafePoint ambient, lamp;
  final double outdoorGlow, bayLight, bayBounce;
}

/// Optional CPU measurements; no record or room state is changed.
class CafeRenderTiming {
  const CafeRenderTiming({
    required this.courtyard,
    required this.projectMicros,
    required this.orderMicros,
    required this.submitMicros,
    required this.linkedMicros,
    required this.visibleFaces,
    required this.orderedFaces,
    required this.cacheHit,
  });
  final bool courtyard, cacheHit;
  final int projectMicros,
      orderMicros,
      submitMicros,
      linkedMicros,
      visibleFaces,
      orderedFaces;
}

/// Perspective projection of 3D mesh surfaces into Flutter's Canvas renderer.
/// Near-plane clipping prevents faces behind the eye from folding across view.
class CafeRenderer extends CustomPainter {
  CafeRenderer({
    required this.world,
    required this.camera,
    this.wood,
    this.sign,
    this.walnut,
    this.limestone,
    this.woven,
    this.knit,
    this.plaster,
    this.artwork,
    this.gravel,
    this.earth,
    this.fieldstone,
    this.tree,
    this.flowers,
    this.blossom,
    this.lawn,
    this.framedArt = const [],
    this.use,
    this.useCamera,
    this.avatar = const [],
    this.letterAtlas,
    this.time = 0,
    this.lightTime = 0,
    this.localTime,
    this.teaFilled = false,
    this.bellAt,
    this.teaAt,
    this.allowPortal = true,
    this.onTiming,
    this.onPresented,
    this.cacheGeometry = true,
    this.detailCulling = true,
    this.reducedDetail = false,
    this.economy = false,
    this.movingView = false,
    this.waitingForAssets = false,
    this.viewportClip,
  });

  /// Used by the scene to start its one-time entrance cue after the
  /// active backend has actually drawn the desk.
  final VoidCallback? onPresented;
  final ui.Image? letterAtlas;
  final CafeUseFrame? use;
  final CafeCamera? useCamera;
  final List<CafeFace> avatar;
  final CafeWorld world;
  final CafeCamera camera;
  final ui.Image? wood,
      sign,
      walnut,
      limestone,
      woven,
      knit,
      plaster,
      artwork,
      gravel,
      earth,
      fieldstone,
      tree,
      flowers;
  final List<ui.Image?> framedArt;
  final bool allowPortal;
  final bool cacheGeometry;
  final bool detailCulling;
  final bool reducedDetail, economy;
  final bool waitingForAssets;
  final ui.Image? blossom, lawn;
  final Rect? viewportClip;
  final void Function(CafeRenderTiming)? onTiming;
  static final _meshes = Expando<_SceneMesh>();
  static final _nativeBatches = Expando<_NativeVertexBatch>();
  static final _walkingEffects =
      Expando<({Object key, List<CafeFace> faces})>();
  static final _textureTransform = Float64List.fromList([
    1,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
  ]);
  final double time;
  final bool movingView;
  final double lightTime;
  final DateTime? localTime;
  late final _lightFrame = CafeLightFrame(
    seconds: lightTime,
    localTime: localTime,
    flow: world.space.atmosphere.flow,
    mood: world.space.home.mood,
  );
  final bool teaFilled;
  final double? bellAt, teaAt;
  static const near = .075;
  static final _daylightDirection = const CafePoint(-.78, .58, .22).normalized;

  // Keep useful horizontal context on a phone without changing camera position.
  static double focalLength(Size size) =>
      math.min(size.height * .75, size.width * 1.25);

  static Offset? project(CafePoint point, CafeCamera camera, Size size) {
    if (!camera.isFinite ||
        !point.isFinite ||
        size.isEmpty ||
        !size.width.isFinite ||
        !size.height.isFinite) {
      return null;
    }
    final view = camera.toView(point);
    if (view.z < near) return null;
    final f = focalLength(size) * camera.lens;
    return Offset(
      size.width / 2 + view.x * f / view.z,
      size.height / 2 - view.y * f / view.z,
    );
  }

  static CafePoint ray(Offset point, CafeCamera camera, Size size) {
    final f = focalLength(size) * camera.lens;
    return (camera.forward +
            camera.right * ((point.dx - size.width / 2) / f) +
            camera.up * ((size.height / 2 - point.dy) / f))
        .normalized;
  }

  /// Nearest physical surface wins: objects behind shelves or a table cannot
  /// be selected through them. The same geometry drives rendering and picking.
  static final _bayFloors = Expando<List<CafeFace>>();
  static final _bayFloorSources = Expando<CafeFace>();

  // In a crossing view the near edge of the frame is still over the previous
  // room. Keep its actual floor materials under the camera in the Canvas pass.
  List<CafeFace> _floorAcrossBay() => _bayFloors[world] ??= [
    for (final face in world.linkedWorld.faces)
      if (face.layer <= 0 &&
          face.objectId == null &&
          face.normal.y > .9 &&
          face.points.every((p) => p.y >= -.015 && p.y <= .025) &&
          face.points.any((p) => world.courtyard ? p.x < -1.5 : p.z > .8))
        _copyBayFloor(face),
  ];

  CafeFace _copyBayFloor(CafeFace face) {
    final copy = CafeFace(
      face.points.map(world.linkedWorld.linkedPoint).toList(),
      face.color,
      layer: face.layer,
      part: face.part,
      modelMaterial: face.modelMaterial,
      surface: face.surface,
      materialTint: face.materialTint,
      vertexColors: face.vertexColors,
      litVertexColors: face.litVertexColors,
      textureCoordinates:
          face.textureCoordinates ?? face.points.map(face.materialUv).toList(),
    );
    _bayFloorSources[copy] = face;
    return copy;
  }

  /// At the open bay the chase camera can still be in the room just left.
  /// The portal is then in front of the camera, and a view of the other room
  /// must not cover this room's floor and walls.
  static bool _crossedPortal(
    CafeFace face,
    CafeCamera observer,
    CafeCamera? actor,
  ) {
    if (actor == null) return false;
    final observerSide = (observer.position - face.center).dot(face.normal);
    final actorSide = (actor.position - face.center).dot(face.normal);
    return observerSide * actorSide < -1e-7;
  }

  static final _openings = Expando<({int revision, _SceneBounds? bounds})>();

  /// Check the view of every open window and doorway conservatively. A chase
  /// camera across the threshold still needs geometry from both rooms.
  bool linkedRoomVisible(Size size) {
    if (!allowPortal || size.isEmpty) return false;
    if (world.doorDistance(camera.position) >= 0 ||
        world.doorWithinReach(camera.position, 1.2)) {
      return true;
    }
    var opening = _openings[world];
    if (opening?.revision != world.faces.revision) {
      CafePoint? low, high;
      for (final face in world.faces) {
        if (!face.garden) continue;
        for (final p in face.points) {
          low = low == null
              ? p
              : CafePoint(
                  math.min(low.x, p.x),
                  math.min(low.y, p.y),
                  math.min(low.z, p.z),
                );
          high = high == null
              ? p
              : CafePoint(
                  math.max(high.x, p.x),
                  math.max(high.y, p.y),
                  math.max(high.z, p.z),
                );
        }
      }
      opening = (
        revision: world.faces.revision,
        bounds: low == null ? null : _SceneBounds(low, high!),
      );
      _openings[world] = opening;
    }
    final focal = focalLength(size) * camera.lens;
    final forward = camera.forward, eye = camera.position;
    _FacePlane plane(CafePoint n) => _FacePlane(n, n.dot(eye));
    return opening!.bounds?.visible([
          plane(forward),
          plane(camera.right * focal + forward * (size.width / 2 + 2)),
          plane(camera.right * -focal + forward * (size.width / 2 + 2)),
          plane(camera.up * focal + forward * (size.height / 2 + 2)),
          plane(camera.up * -focal + forward * (size.height / 2 + 2)),
        ]) ??
        false;
  }

  static _CafePickIndex _pickIndex(CafeWorld world) {
    final previous = _pickIndexes[world];
    if (previous != null && previous.revision == world.faces.revision) {
      return previous;
    }
    return _pickIndexes[world] = _CafePickIndex(
      world.faces.length,
      world.faces.revision,
    );
  }

  /// Warm a cold room without building its entire picking index on a walk.
  static bool prepareMovingPick(CafeWorld world) {
    final index = _pickIndex(world);
    index.build(world.faces, background: true);
    return index.ready;
  }

  static CafePoint movingHintAnchor(
    CafeWorld world,
    Object action,
    CafePoint hit,
  ) {
    final pivot = world.objects[action]?.pivot ?? hit;
    final top = _pickIndexes[world]?.hintHeights[action] ?? hit.y;
    return CafePoint(pivot.x, top.clamp(hit.y, hit.y + .75), pivot.z);
  }

  static CafeHit? pick(
    Offset point,
    CafeCamera camera,
    Size size,
    CafeWorld world, {
    CafeUseFrame? use,
    CafeCamera? useCamera,
    bool moving = false,
    Iterable<CafeFace> blockers = const [],
  }) {
    if (!camera.isFinite ||
        size.isEmpty ||
        !point.dx.isFinite ||
        !point.dy.isFinite) {
      return null;
    }
    final direction = ray(point, camera, size);
    final maxDistance = moving ? 5.4 : double.infinity;
    var closest = maxDistance;
    var foreground = false;
    CafeHit? result;
    final index = _pickIndex(world);
    if (!index.ready) {
      if (moving) return null;
      index.build(world.faces);
    }
    final active = use != null && world.objects.containsKey(use.id);
    final staticFaces = index.along(camera.position, direction, maxDistance);
    final pickFaces = active
        ? staticFaces
              .where((face) => !use.replaces(face.objectId))
              .followedBy(
                world.presentedObjectFaces(
                  useCamera ?? camera,
                  use,
                  thirdPerson: useCamera != null,
                ),
              )
        : staticFaces;
    for (final face in pickFaces.followedBy(blockers)) {
      if (!_isPickable(face)) continue;
      // The chase camera can be across the open bay while the person has
      // already arrived. That intervening portal is behind the person, not a
      // return action in front of them; let the ray reach their room's floor.
      if (face.garden && _crossedPortal(face, camera, useCamera)) continue;
      for (var i = 1; i + 1 < face.points.length; i++) {
        final a = face.points[0], b = face.points[i], c = face.points[i + 1];
        final edge1 = b - a, edge2 = c - a;
        final h = direction.cross(edge2), det = edge1.dot(h);
        if (det.abs() < 1e-9) continue;
        final delta = camera.position - a;
        final u = delta.dot(h) / det;
        // Adjacent triangles can both reject a tap on their shared
        // diagonal after projecting the point and reconstructing its ray.
        const epsilon = 1e-10;
        if (u < -epsilon || u > 1 + epsilon) continue;
        final q = delta.cross(edge1), v = direction.dot(q) / det;
        if (v < -epsilon || u + v > 1 + epsilon) continue;
        final distance = edge2.dot(q) / det;
        if (distance < near || distance > maxDistance) continue;
        final hand = face.layer == 5;
        if (foreground && !hand) continue;
        if (hand == foreground && distance >= closest) continue;
        foreground = hand;
        closest = distance;
        final hit = camera.position + direction * distance;
        result = CafeHit(
          hit,
          face.target,
          !moving &&
              hit.y >= -.025 &&
              hit.y < .065 &&
              face.normal.y > .9 &&
              world.canStand(CafePoint(hit.x, 1.62, hit.z)),
          face.objectId,
          face,
        );
      }
    }
    return result;
  }

  static CafeSeat? pickSeat(Offset point, CafeCamera camera, Size size) {
    if (size.isEmpty) return null;
    final direction = ray(point, camera, size);
    if (direction.y.abs() < .00001) return null;
    final distance = (.77 - camera.position.y) / direction.y;
    if (distance < near) return null;
    final hit = camera.position + direction * distance;
    for (final seat in CafeSeat.values) {
      if (CafeWorld.tableBounds(seat).contains(Offset(hit.x, hit.z))) {
        return seat;
      }
    }
    return null;
  }

  List<_Vertex> _clip(List<_Vertex> vertices) {
    final output = <_Vertex>[];
    for (var i = 0; i < vertices.length; i++) {
      final a = vertices[i], b = vertices[(i + 1) % vertices.length];
      final ai = a.point.z >= near, bi = b.point.z >= near;
      if (ai) output.add(a);
      if (ai != bi) {
        output.add(
          _Vertex.lerp(a, b, (near - a.point.z) / (b.point.z - a.point.z)),
        );
      }
    }
    return output;
  }

  ui.Image? _texture(CafeFace face) {
    if (face.modelMaterial) {
      // Appearance can change without rebuilding the static room. The face
      // carries the mesh's own material identity, independent of room state.
      if (face.part?.startsWith('avatar.meshy.') == true) {
        final name = face.part!.substring('avatar.meshy.'.length);
        for (final mesh in world.models.avatars) {
          if (mesh.name == name) return mesh.texture;
        }
      }
      return world.models.texture;
    }
    if (face.objectId == CafeAvatar.id) {
      if (face.part?.startsWith('knit') == true) return knit ?? woven;
      return face.part?.startsWith('linen') == true ||
              face.part?.startsWith('trousers') == true
          ? woven
          : null;
    }
    if (face.part == 'ritual.print') return letterAtlas;
    if (face.sign) return sign;
    return switch (face.surface) {
      CafeSurface.oak => wood,
      CafeSurface.walnut => walnut ?? wood,
      CafeSurface.limestone => limestone,
      CafeSurface.cord => woven,
      CafeSurface.plaster => plaster,
      CafeSurface.artwork =>
        face.artIndex != null && framedArt.length > face.artIndex!
            ? framedArt[face.artIndex!] ?? artwork
            : artwork,
      CafeSurface.gravel => gravel,
      CafeSurface.earth => earth,
      CafeSurface.fieldstone => fieldstone,
      CafeSurface.tree => tree,
      CafeSurface.flowers => flowers,
      CafeSurface.blossom => blossom,
      CafeSurface.lawn => lawn,
      CafeSurface.water => null,
      CafeSurface.glass => null,
      CafeSurface.plain ||
      CafeSurface.paper ||
      CafeSurface.brass => face.color.a >= .99 ? plaster : null,
    };
  }

  /// Physical repeat lengths keep long grain aligned with each timber member.
  /// End faces use two cross-grain axes instead of a collapsed UV coordinate.
  static Offset materialUv(CafeFace face, CafePoint p) => face.materialUv(p);

  static final _illumination = Expando<List<_Illumination>>();
  List<_Illumination> _diffuse(CafeFace face, CafeWorld world) =>
      _illumination[face] ??= List.generate(face.points.length, (i) {
        final p = face.points[i], n = face.vertexNormals?[i] ?? face.normal;
        final bay = face.receivesVerandaLight
            ? world.verandaLight(p)
            : (weight: 0.0, bounce: 0.0);
        if (world.courtyard) {
          final fill =
              (world.space.home.mood == 0 ? .80 : .49) +
              .18 * math.max(0, n.dot(_daylightDirection)) +
              .08 * math.max(0, n.y);
          var glow = 0.0;
          for (var i = 0; i < world.pendantLights.length; i++) {
            final delta = world.pendantLights[i] - p;
            glow +=
                world.pendantGains[i] *
                .65 *
                math.max(0, n.dot(delta.normalized)) /
                (1 + delta.dot(delta) * 2.4);
          }
          var pathLight = 0.0;
          for (var i = 0; i < world.wallLights.length; i++) {
            final delta = world.wallLights[i] - p;
            final squared = delta.dot(delta);
            pathLight +=
                world.wallGains[i] *
                math.max(0, n.dot(delta.normalized)) /
                (1 + 1.15 * squared);
          }
          return _Illumination(
            CafePoint(
              fill * (world.space.home.mood == 0 ? 1 : .93),
              fill * .978,
              fill * (world.space.home.mood == 0 ? .925 : 1.08),
            ),
            CafePoint(glow, glow * .76, glow * .43),
            outdoorGlow: pathLight,
            bayLight: bay.weight,
            bayBounce: bay.bounce,
          );
        }
        final window = math.exp(-(p.x + 4.4).clamp(0, 12) / 4.5);
        final fill =
            (world.space.home.mood == 0
                ? .87
                : world.space.home.mood == 1
                ? .74
                : .69) +
            .11 * math.max(0, n.dot(_daylightDirection)) * window +
            .035 * math.max(0, n.y);
        var warm = 0.0;
        for (var i = 0; i < world.pendantLights.length; i++) {
          final gain = world.pendantGains[i];
          if (gain <= 0) continue;
          final lamp = world.pendantLights[i];
          final delta = lamp - p;
          final radius = .40 + math.max(0, delta.y) * .75;
          final radialSquared = delta.x * delta.x + delta.z * delta.z;
          if (radialSquared >= radius * radius) continue;
          final cone = 1 - math.sqrt(radialSquared) / radius;
          warm +=
              1.45 *
              gain *
              (world.space.home.mood == 0 || lamp.y < 1.8 ? 1 : .45) *
              cone *
              cone *
              math.max(0, n.dot(delta.normalized)) /
              (1 + .45 * delta.dot(delta));
        }
        for (var i = 0; i < world.wallLights.length; i++) {
          final lamp = world.wallLights[i];
          final delta = lamp - p;
          warm +=
              .70 *
              world.wallGains[i] *
              math.max(0, n.dot(delta.normalized)) /
              (1 + 3.2 * delta.dot(delta));
        }
        if (p.x > 3.6 && p.y > .6 && p.z < 1.45 && p.z > -3.45) {
          for (final y in [.70, 1.25, 1.80, 2.35]) {
            warm += .22 * math.exp(-math.pow((p.y - y) / .22, 2));
          }
        }
        var contact = 1.0;
        if (face.surface == CafeSurface.plaster && n.y.abs() < .8) {
          contact -= .12 * math.exp(-p.y * 5);
          contact -= .05 * math.exp(-(2.95 - p.y).abs() * 5);
        }
        final gain = contact * world.space.brightness;
        return _Illumination(
          CafePoint(fill * gain, fill * .96 * gain, fill * .89 * gain),
          CafePoint(
            warm * gain,
            warm * (.86 - world.space.warmth * .08) * gain,
            warm * (.69 - world.space.warmth * .16) * gain,
          ),
          bayLight: bay.weight,
          bayBounce: bay.bounce,
        );
      });

  double _specular(CafeFace face) {
    if (face.surface != CafeSurface.brass) return 0;
    final view = (camera.position - face.center).normalized;
    final halfVector = (view + _daylightDirection).normalized;
    // Broad restrained glints, without view-dependent shiny polygon patches.
    return math.pow(math.max(0, face.normal.dot(halfVector)), 8) * .035;
  }

  late final _shadowTime = !kIsWeb && reducedDetail && movingView
      ? (time * 5).floorToDouble() / 5
      : time;

  Color _light(CafeFace face, int i, bool textured, double specular) {
    if (face.hasUnlitVertexColors) return face.vertexColors![i];

    if (face.plantImage && _lightFrame.night > 0) {
      final tint = _lightFrame.outdoor;
      return face.color.withValues(
        red: face.color.r * tint.x,
        green: face.color.g * tint.y,
        blue: face.color.b * tint.z,
      );
    }
    if (face.nightEmission case final emission?) {
      return Color.lerp(face.color, emission, _lightFrame.night)!;
    }
    if (face.unlit && !face.sign) {
      if (world.courtyard && face.layer == -1) {
        return Color.lerp(
          face.color,
          const Color(0xff617a89),
          _lightFrame.dusk * .7,
        )!;
      }
      return face.color;
    }
    final source = _bayFloorSources[face];
    final litFace = source ?? face;
    final litWorld = source == null ? world : world.linkedWorld;
    final cached = _diffuse(litFace, litWorld)[i];
    final tint = litWorld.courtyard ? _lightFrame.outdoor : _lightFrame.indoor;
    final bayLight = cached.bayLight;
    final shade = litWorld.courtyard
        ? 1.0
        : _lightFrame.shadow(
            litFace.points[i],
            litFace.vertexNormals?[i] ?? litFace.normal,
            litWorld.space.atmosphere.flow ? _shadowTime : 0,
          );
    // Matte notebook stock keeps its color under the close desk lamp.
    final pathLight = cached.outdoorGlow * _lightFrame.night;
    final lampScale = litWorld.courtyard
        ? _lightFrame.gardenLamps
        : _lightFrame.lamps;
    double lit(double ambient, double hue, double lamp, double warmth) {
      final light = ambient * hue + lamp * lampScale + pathLight * warmth;
      return face.surface == CafeSurface.paper ? math.min(1, light) : light;
    }

    final roomLight = CafePoint(
      lit(cached.ambient.x, tint.x, cached.lamp.x, 1),
      lit(cached.ambient.y, tint.y, cached.lamp.y, .76),
      lit(cached.ambient.z, tint.z, cached.lamp.z, .43),
    );
    final bounce = cached.bayBounce * (1 - _lightFrame.dusk);
    final light = bayLight == 0
        ? roomLight
        : CafePoint.lerp(
            roomLight,
            _lightFrame.veranda + CafePoint(bounce, bounce, bounce),
            bayLight,
          );
    final base =
        face.vertexColors?[i] ??
        (textured &&
                face.surface != CafeSurface.limestone &&
                face.surface != CafeSurface.plaster &&
                face.surface != CafeSurface.fieldstone &&
                face.surface != CafeSurface.water &&
                face.surface != CafeSurface.plain &&
                face.surface != CafeSurface.paper &&
                face.surface != CafeSurface.brass
            ? face.materialTint
            : face.color);
    // Apply the watercolor leaf wash after limiting the light range, so a
    // bright desk lamp cannot clip the entire shadow back to uniform white.
    final leafShade = shade + (1 - shade) * bayLight;
    int channel(double value, double factor) =>
        (((value * factor + specular) * 255).clamp(0, 255) * leafShade).round();
    return Color.fromARGB(
      (base.a * 255).round(),
      channel(base.r, light.x),
      channel(base.g, light.y),
      channel(base.b, light.z),
    );
  }

  List<_Vertex> _attributes(CafeFace face, ui.Image? image, double specular) {
    final vertices = <_Vertex>[];
    for (var i = 0; i < face.points.length; i++) {
      final p = face.points[i];
      var uv = materialUv(face, p);
      var u = uv.dx * (image?.width ?? 1), v = uv.dy * (image?.height ?? 1);
      if (image != null && face.textureCoordinates != null) {
        u = face.textureCoordinates![i].dx * (image.width - 1);
        v = face.textureCoordinates![i].dy * (image.height - 1);
        if (face.artIndex != null &&
            (framedArt.length <= face.artIndex! ||
                framedArt[face.artIndex!] == null)) {
          v =
              (face.textureCoordinates![i].dy + face.artIndex!) /
              3 *
              (image.height - 1);
        }
      } else if ((face.garden || face.sign) && image != null) {
        final a = face.points[0],
            edgeU = face.points[1] - a,
            edgeV = face.points[3] - a,
            delta = p - a;
        u = delta.dot(edgeU) / edgeU.dot(edgeU) * (image.width - 1);
        v = (1 - delta.dot(edgeV) / edgeV.dot(edgeV)) * (image.height - 1);
        if (face.sign) {
          v =
              (face.signRow + v / (image.height - 1)) *
              image.height /
              CafeSignAtlas.rows;
        }
      }
      vertices.add(_Vertex(p, u, v, _light(face, i, image != null, specular)));
    }
    return vertices;
  }

  List<CafeFace> _effects() {
    final tea = teaFilled && use?.id != 'garden.cup';
    final limited = (reducedDetail && movingView) || economy;
    final rate = economy ? 5 : 8;
    final tick = (time * rate).floor();
    final key = (
      tick,
      rate,
      _lightFrame.night,
      tea,
      bellAt,
      teaAt,
      (camera.position.x * 3).floor(),
      (camera.position.y * 3).floor(),
      (camera.position.z * 3).floor(),
      (camera.yaw * 4).floor(),
      (camera.pitch * 4).floor(),
    );
    final previous = limited ? _walkingEffects[world] : null;
    if (previous?.key == key) return previous!.faces;
    final moment = limited ? tick / rate : time;
    final faces = [
      ...world.weatherFaces(camera, moment, sparse: economy),
      ...world.lightFaces(camera),
      ...world.pondLightFaces(camera, _lightFrame.night, moment),
      ...world.animatedFaces(
        moment,
        teaFilled: tea,
        pondMotion: world.showsPondMotion(camera),
        bellAt: bellAt,
        teaAt: teaAt,
      ),
    ];
    if (limited) _walkingEffects[world] = (key: key, faces: faces);
    return faces;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || !camera.isFinite) return;
    if (waitingForAssets) {
      // The scene's paper cover is opaque. Avoid building and rasterizing
      // provisional geometry while all the actual desk assets are loading.
      onPresented?.call();
      return;
    }
    final watch = onTiming == null ? null : (Stopwatch()..start());
    var linkedMicros = 0;
    final clip = (viewportClip ?? (Offset.zero & size)).intersect(
      Offset.zero & size,
    );
    if (clip.isEmpty) return;
    canvas.save();
    canvas.clipRect(clip);
    final focal = focalLength(size) * camera.lens;
    if (world.courtyard) {
      canvas.drawRect(
        clip,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, -size.height * .2),
            Offset(0, size.height * .70),
            [
              _lightFrame.weatherSky(_lightFrame.skyTop, world.weather),
              _lightFrame.weatherSky(
                _lightFrame.skyHorizon,
                world.weather,
                horizon: true,
              ),
            ],
          ),
      );
      final stars = _lightFrame.stars(camera, world.weather);
      final starPaint = Paint();
      for (var i = 0; i < stars.length; i += 4) {
        final point = Offset(
          size.width / 2 + stars[i] * focal,
          size.height / 2 - stars[i + 1] * focal,
        );
        if (!clip.contains(point)) continue;
        starPaint.color = const Color(
          0xffd2e0ef,
        ).withValues(alpha: stars[i + 3]);
        canvas.drawCircle(point, stars[i + 2] * .72, starPaint);
      }
    } else {
      canvas.drawColor(const Color(0xfff3eadb), BlendMode.srcOver);
    }
    final faces = <_ProjectedFace>[];
    final portal = Path();
    var hasPortal = false;
    final forward = camera.forward,
        right = camera.right,
        up = camera.up,
        eye = camera.position;
    CafePoint toView(CafePoint point) {
      final x = point.x - eye.x, y = point.y - eye.y, z = point.z - eye.z;
      return CafePoint(
        x * right.x + y * right.y + z * right.z,
        x * up.x + y * up.y + z * up.z,
        x * forward.x + y * forward.y + z * forward.z,
      );
    }

    final centerX = size.width / 2, centerY = size.height / 2;
    Offset? projectCorner(CafePoint point) {
      final x = point.x - eye.x, y = point.y - eye.y, z = point.z - eye.z;
      final depth = x * forward.x + y * forward.y + z * forward.z;
      if (depth < near || !depth.isFinite) return null;
      return Offset(
        centerX + (x * right.x + y * right.y + z * right.z) * focal / depth,
        centerY - (x * up.x + y * up.y + z * up.z) * focal / depth,
      );
    }

    final viewKey = (
      camera.position.x,
      camera.position.y,
      camera.position.z,
      camera.yaw,
      camera.pitch,
      camera.lens,
      size,
      clip,
    );
    final leftSlope = (size.width / 2 - clip.left + 2) / focal;
    final rightSlope = (clip.right - size.width / 2 + 2) / focal;
    final topSlope = (size.height / 2 - clip.top + 2) / focal;
    final bottomSlope = (clip.bottom - size.height / 2 + 2) / focal;
    bool plantInView(CafePlant plant) {
      if (economy && plant.surface == CafeSurface.flowers) {
        final dx = plant.base.x - camera.position.x;
        final dz = plant.base.z - camera.position.z;
        if (dx * dx + dz * dz > 12 * 12) return false;
      }
      final middle = toView(plant.base + CafePoint(0, plant.height / 2, 0));
      // The cards face the camera. Their height affects projected depth only
      // when looking up or down. Leave room for the loading silhouettes.
      final width = plant.width * .65;
      final height = plant.height / 2 * up.y.abs();
      final depth = plant.height / 2 * forward.y.abs();
      return middle.z + depth >= near &&
          middle.x + leftSlope * middle.z + width + leftSlope.abs() * depth >=
              0 &&
          -middle.x +
                  rightSlope * middle.z +
                  width +
                  rightSlope.abs() * depth >=
              0 &&
          -middle.y + topSlope * middle.z + height + topSlope.abs() * depth >=
              0 &&
          middle.y +
                  bottomSlope * middle.z +
                  height +
                  bottomSlope.abs() * depth >=
              0;
    }

    final distant = <String>{};
    final substitutes = <CafePlant>[];
    final pendingPlants = <CafeFace>[];
    final omitGrass = reducedDetail && world.courtyard;
    if ((detailCulling || reducedDetail) && world.courtyard) {
      for (final obj in world.objects.values) {
        final isTree = obj.id.startsWith('garden.tree.');
        final isFlower = obj.id.startsWith('garden.flowers.');
        if (!isTree && !isFlower) continue;
        final delta = obj.pivot - camera.position;
        final distance2 = delta.x * delta.x + delta.z * delta.z;
        final closeDistance = world.models.texture == null && reducedDetail
            ? 0.0
            : isTree
            ? (reducedDetail ? 3.0 : 4.5)
            : (reducedDetail ? 1.6 : 2.4);
        if (distance2 < closeDistance * closeDistance) {
          continue;
        }
        distant.add(obj.id);
        final h = isTree ? (obj.id.endsWith('.18') ? 2.55 : 2.30) : .36;
        final substitute = CafePlant(
          obj.pivot,
          isTree ? h * .85 : .43,
          h,
          isTree ? CafeSurface.tree : CafeSurface.flowers,
          objectId: obj.id,
        );
        if (!plantInView(substitute)) continue;
        if (isTree ? tree == null : flowers == null) {
          pendingPlants.addAll(_pendingPlant(substitute, camera));
        } else {
          substitutes.add(substitute);
        }
      }
    }
    final orderKey = (
      viewKey,
      distant.join(','),
      avatar,
      use?.id,
      use?.kind,
      use?.progress,
      use?.held,
      use?.open,
      useCamera?.position.x,
      useCamera?.position.y,
      useCamera?.position.z,
      useCamera?.yaw,
      useCamera?.pitch,
      world.courtyard || world.space.home.mood == 2 ? time : 0.0,
      world.courtyard ? _lightFrame.night : 0.0,
      economy,
      teaFilled,
      bellAt,
      teaAt,
      tree != null,
      flowers != null,
      blossom != null,
    );
    final omitted = reducedDetail ? distant : const <String>{};
    var mesh = _meshes[world];
    final cacheHit =
        cacheGeometry &&
        mesh != null &&
        mesh.omitGrass == omitGrass &&
        mesh.matches(world.faces, omitted);
    if (cacheGeometry && !cacheHit) {
      mesh = _SceneMesh(
        world.faces,
        omit: omitted,
        omitGrass: omitGrass,
        shareCorners: reducedDetail && world.courtyard && !kIsWeb,
      );
      _meshes[world] = mesh;
    }
    final viewRevision = cacheGeometry ? mesh!.viewRevision(viewKey) : -1;
    final orderedHit = cacheGeometry && mesh!.orderKey == orderKey;
    final changing = orderedHit
        ? const <CafeFace>[]
        : <CafeFace>[
            ...pendingPlants,
            ...avatar,
            ...world
                .plantFaces(
                  camera,
                  source: [...world.plants.where(plantInView), ...substitutes],
                  reducedDetail: reducedDetail,
                  canvasFocalLength: reducedDetail && !kIsWeb ? focal : null,
                )
                .where(
                  (face) =>
                      (face.surface != CafeSurface.tree || tree != null) &&
                      (face.surface != CafeSurface.flowers ||
                          flowers != null) &&
                      (face.surface != CafeSurface.blossom || blossom != null),
                ),
            ..._effects(),
          ];
    Iterable<CafeFace> geometry;
    if (cacheGeometry) {
      if (use != null && !orderedHit) {
        changing.addAll(
          world.presentedObjectFaces(
            useCamera ?? camera,
            use!,
            thirdPerson: useCamera != null,
          ),
        );
      }
      if (!orderedHit) {
        mesh!.order = mesh.ordered(
          camera,
          clip,
          size,
          changing,
          use?.id,
          use?.secondaryObjectId,
          distant,
        );
        mesh.orderKey = orderKey;
      }
      geometry = mesh.order!;
    } else {
      geometry = [
        ...world
            .presentedFaces(
              useCamera ?? camera,
              use,
              thirdPerson: useCamera != null,
            )
            .where(
              (face) =>
                  !reducedDetail ||
                  (!distant.contains(face.objectId) &&
                      (!omitGrass || face.part != 'yard.grass.blade')),
            ),
        ...changing,
      ];
    }
    final bay = world.courtyard ? CafeTarget.cafeReturn : CafeTarget.courtyard;
    if (allowPortal &&
        useCamera != null &&
        world
            .facesForTarget(bay)
            .any(
              (face) => face.garden && _crossedPortal(face, camera, useCamera),
            )) {
      geometry = _floorAcrossBay().followedBy(geometry);
    }
    final attributes = <CafeFace, List<_Vertex>>{};
    for (final polygon in geometry) {
      final face = polygon is _SceneFace ? polygon.triangle.face : polygon;
      if ((face.surface == CafeSurface.tree && tree == null) ||
          (face.surface == CafeSurface.flowers && flowers == null) ||
          (face.surface == CafeSurface.blossom && blossom == null)) {
        continue;
      }
      // Closed solid meshes face outward. Thin leaves and translucent light
      // surfaces remain double-sided, so they work from every standing angle.
      if (polygon is! _SceneFace &&
          face.color.a > .99 &&
          !face.unlit &&
          !face.doubleSided &&
          face.normal.dot(camera.position - face.center) < -.015) {
        continue;
      }
      if (face.garden) {
        if (allowPortal && !_crossedPortal(face, camera, useCamera)) {
          var vertices = face.points
              .map((p) => _Vertex(toView(p), 0, 0, Colors.white))
              .toList();
          if (vertices.every((v) => v.point.z < near)) continue;
          if (vertices.any((v) => v.point.z < near)) vertices = _clip(vertices);
          if (vertices.length >= 3) {
            portal.addPolygon(
              vertices
                  .map(
                    (v) => Offset(
                      size.width / 2 + v.point.x * focal / v.point.z,
                      size.height / 2 - v.point.y * focal / v.point.z,
                    ),
                  )
                  .toList(),
              true,
            );
            hasPortal = true;
          }
        }
        continue;
      }
      final image = _texture(face);
      final specular = _specular(face);
      final key = (
        identityHashCode(world),
        localTime == null ? _lightFrame.seconds : _lightFrame.night,
        polygon is _SceneFace &&
                polygon.movingShadow &&
                !world.courtyard &&
                _lightFrame.night <= .98 &&
                world.space.home.mood != 2 &&
                world.space.atmosphere.flow
            ? _shadowTime
            : 0.0,
        image?.width,
        image?.height,
        face.materialTint,
        face.artIndex != null &&
            (framedArt.length <= face.artIndex! ||
                framedArt[face.artIndex!] == null),
        specular,
      );
      final cachedAttributes =
          polygon is _SceneFace && polygon.attributeKey == key;
      if (cachedAttributes && polygon.projectionRevision == viewRevision) {
        final projected = polygon.projection;
        if (projected != null) faces.add(projected);
        continue;
      }
      if (polygon is _SceneFace) {
        polygon.projectionRevision = viewRevision;
        polygon.projection = null;
      }
      List<_Vertex> prepared;
      if (cachedAttributes) {
        prepared = polygon.prepared!;
      } else {
        final source = attributes.putIfAbsent(
          face,
          () => _attributes(face, image, specular),
        );
        if (polygon is _SceneFace) {
          if (identical(polygon.points, face.points)) {
            prepared = source;
          } else {
            prepared = <_Vertex>[];
            for (var i = 0; i < polygon.points.length; i++) {
              final (bi, ci, wb, wc) = polygon.blends[i];
              final a = source[0], b = source[bi], c = source[ci];
              final wa = 1 - wb - wc;
              double component(double x, double y, double z) =>
                  (x * wa + y * wb + z * wc).clamp(0.0, 1.0);
              prepared.add(
                _Vertex(
                  polygon.points[i],
                  a.u * wa + b.u * wb + c.u * wc,
                  a.v * wa + b.v * wb + c.v * wc,
                  Color.from(
                    alpha: component(a.color.a, b.color.a, c.color.a),
                    red: component(a.color.r, b.color.r, c.color.r),
                    green: component(a.color.g, b.color.g, c.color.g),
                    blue: component(a.color.b, b.color.b, c.color.b),
                  ),
                ),
              );
            }
          }
          polygon.attributeKey = key;
          polygon.prepared = prepared;
        } else {
          prepared = source;
        }
      }
      if (cacheGeometry) {
        // The BSP has already ordered these world polygons. Project directly
        // into screen coordinates; retain UV/colour samples without allocating
        // a second set of view-space points and vertices on every drag frame.
        final buffer = !kIsWeb && reducedDetail && polygon is _SceneFace
            ? polygon.drawBuffer
            : null;
        final screen = buffer?.screen ?? <Offset>[];
        var left = double.infinity, top = double.infinity;
        var rightEdge = double.negativeInfinity, bottom = rightEdge;
        var crossesNear = false;
        final shared = polygon is _SceneFace ? polygon.sharedCorners : null;
        for (var i = 0; i < prepared.length; i++) {
          final corner = shared?[i];
          final Offset? position;
          if (corner == null) {
            position = projectCorner(prepared[i].point);
          } else {
            if (corner.revision != viewRevision) {
              corner.screen = projectCorner(prepared[i].point);
              corner.revision = viewRevision;
            }
            position = corner.screen;
          }
          if (position == null) {
            crossesNear = true;
            break;
          }
          if (buffer == null) {
            screen.add(position);
          } else {
            screen[i] = position;
          }
          left = math.min(left, position.dx);
          rightEdge = math.max(rightEdge, position.dx);
          top = math.min(top, position.dy);
          bottom = math.max(bottom, position.dy);
        }
        if (!crossesNear) {
          final bounds = Rect.fromLTRB(left, top, rightEdge, bottom);
          if (bounds.overlaps(clip)) {
            final projected = (buffer ?? _ProjectedFace(face, prepared, 0))
              ..vertices = prepared
              ..screen = screen
              ..screenBounds = bounds;
            if (polygon is _SceneFace) polygon.projection = projected;
            faces.add(projected);
          }
          continue;
        }
      }
      var vertices = prepared
          .map((v) => _Vertex(toView(v.point), v.u, v.v, v.color))
          .toList();
      if (vertices.every((p) => p.point.z < near)) continue;
      if (vertices.any((p) => p.point.z < near)) vertices = _clip(vertices);
      if (vertices.length < 3 ||
          vertices.any(
            (v) => !v.point.isFinite || !v.u.isFinite || !v.v.isFinite,
          )) {
        continue;
      }
      // Do not partition the thousands of surfaces outside the current view.
      var left = double.infinity, top = double.infinity;
      var rightEdge = double.negativeInfinity, bottom = double.negativeInfinity;
      for (final v in vertices) {
        final x = size.width / 2 + v.point.x * focal / v.point.z;
        final y = size.height / 2 - v.point.y * focal / v.point.z;
        left = math.min(left, x);
        rightEdge = math.max(rightEdge, x);
        top = math.min(top, y);
        bottom = math.max(bottom, y);
      }
      if (rightEdge <= 0 ||
          left >= size.width ||
          bottom <= 0 ||
          top >= size.height) {
        continue;
      }
      final depth =
          vertices.fold<double>(0, (sum, v) => sum + v.point.z) /
          vertices.length;
      final projected = _ProjectedFace(face, vertices, depth);
      if (polygon is _SceneFace) polygon.projection = projected;
      faces.add(projected);
    }
    hasPortal = hasPortal && portal.getBounds().overlaps(Offset.zero & size);
    final projectMicros = watch?.elapsedMicroseconds ?? 0;
    final orderedFaces = cacheGeometry ? faces : _depthOrder(faces);
    final orderMicros = (watch?.elapsedMicroseconds ?? 0) - projectMicros;
    final paint = Paint()
      ..isAntiAlias = true
      ..filterQuality = reducedDetail
          ? FilterQuality.low
          : FilterQuality.medium;
    final shaders = <ui.Image, ui.ImageShader>{};
    ui.ImageShader? shaderFor(ui.Image? image) {
      if (image == null) return null;
      return shaders.putIfAbsent(image, () {
        final clamp =
            image == letterAtlas ||
            image == sign ||
            image == artwork ||
            image == tree ||
            image == flowers ||
            image == blossom ||
            framedArt.contains(image);
        final mode = clamp ? TileMode.clamp : TileMode.repeated;
        // CanvasKit disposes the handle passed to a shader. Native dart:ui
        // keeps its own reference to the scene image.
        return ui.ImageShader(
          kIsWeb ? image.clone() : image,
          mode,
          mode,
          _textureTransform,
        );
      });
    }

    // Preserve painter order across overlapping surfaces and the portal.
    final nativeBatch = kIsWeb
        ? null
        : (_nativeBatches[world] ??= _NativeVertexBatch());
    nativeBatch?.clear();
    final positions = <Offset>[], uv = <Offset>[];
    final colors = <Color>[];
    ui.ImageShader? batchShader;
    bool batchAA = false;
    // Foliage uses a soft alpha mask: retain painted stems/petals, but prevent
    // the very faint wash around a cutout from becoming a floating rectangle.
    final plantMask = ColorFilter.matrix([
      1,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
      0,
      0,
      0,
      0,
      2.8,
      -240,
    ]);
    void flush() {
      final useNativeBatch = nativeBatch != null && !nativeBatch.isEmpty;
      if (!useNativeBatch && positions.isEmpty) return;
      paint
        ..shader = batchShader
        ..colorFilter =
            batchShader != null &&
                (batchShader == shaders[tree] ||
                    batchShader == shaders[flowers] ||
                    batchShader == shaders[blossom])
            ? plantMask
            : null
        ..color = Colors.white
        ..isAntiAlias = batchAA;
      final mesh = useNativeBatch
          ? nativeBatch.take(batchShader != null)
          : ui.Vertices(
              VertexMode.triangles,
              positions,
              textureCoordinates: batchShader == null ? null : uv,
              colors: colors,
            );
      canvas.drawVertices(mesh, BlendMode.modulate, paint);
      mesh.dispose();
      positions.clear();
      uv.clear();
      colors.clear();
    }

    var linkedPainted = false;
    void paintLinked() {
      if (linkedPainted || !hasPortal || !allowPortal) return;
      linkedPainted = true;
      flush();
      canvas.save();
      canvas.clipPath(portal, doAntiAlias: false);
      final linkedStart = watch?.elapsedMicroseconds ?? 0;
      final compactInterior =
          cacheGeometry &&
          reducedDetail &&
          world.reducedDetail &&
          world.courtyard &&
          world.doorDistance(camera.position) < -1.6;
      final linked = world.linkedWorld;
      CafeRenderer(
        world: compactInterior ? linked.distantInterior : linked,
        onTiming: onTiming,
        cacheGeometry: cacheGeometry,
        detailCulling: detailCulling,
        reducedDetail: reducedDetail,
        economy: economy,
        movingView: movingView,
        viewportClip: cacheGeometry ? portal.getBounds().intersect(clip) : null,
        letterAtlas: letterAtlas,
        camera: world.linkedCamera(camera),
        wood: wood,
        walnut: walnut,
        limestone: limestone,
        woven: woven,
        knit: knit,
        plaster: plaster,
        artwork: artwork,
        gravel: gravel,
        earth: earth,
        fieldstone: fieldstone,
        tree: tree,
        flowers: flowers,
        blossom: blossom,
        lawn: lawn,
        framedArt: framedArt,
        sign: sign,
        time: time,
        lightTime: lightTime,
        localTime: localTime,
        teaFilled: teaFilled,
        bellAt: bellAt,
        teaAt: teaAt,
        allowPortal: false,
      ).paint(canvas, size);
      linkedMicros += (watch?.elapsedMicroseconds ?? 0) - linkedStart;
      canvas.restore();
    }

    for (final face in orderedFaces) {
      if (face.face.layer >= 1) paintLinked();
      final projected = face.screen ??= [
        for (final v in face.vertices)
          Offset(
            size.width / 2 + v.point.x * focal / v.point.z,
            size.height / 2 - v.point.y * focal / v.point.z,
          ),
      ];
      var bounds = face.screenBounds;
      if (bounds == null) {
        bounds = Rect.fromPoints(projected.first, projected.first);
        for (final p in projected.skip(1)) {
          bounds = bounds!.expandToInclude(Rect.fromPoints(p, p));
        }
        face.screenBounds = bounds;
      }
      if (!bounds!.overlaps(clip)) continue;
      final shader = shaderFor(_texture(face.face));
      final aa = face.face.layer >= 2;
      final fitsNative = nativeBatch?.fits(projected.length) ?? false;
      if (shader != batchShader ||
          aa != batchAA ||
          (nativeBatch == null ? positions.length > 12000 : !fitsNative)) {
        flush();
        batchShader = shader;
        batchAA = aa;
      }
      if (nativeBatch != null && nativeBatch.fits(projected.length)) {
        nativeBatch.add(projected, face.vertices, shader != null);
        continue;
      }
      final textured = shader != null;
      for (var i = 1; i + 1 < projected.length; i++) {
        for (final index in [0, i, i + 1]) {
          positions.add(projected[index]);
          final v = face.vertices[index];
          if (textured) uv.add(Offset(v.u, v.v));
          colors.add(v.color);
        }
      }
      // The regular mesh path also handles a single unusually large polygon.
      if (nativeBatch != null) flush();
    }
    flush();
    paintLinked();
    paint
      ..shader = null
      ..colorFilter = null;
    for (final shader in shaders.values) {
      shader.dispose();
    }
    canvas.restore();
    if (watch != null) {
      onTiming!(
        CafeRenderTiming(
          courtyard: world.courtyard,
          projectMicros: projectMicros,
          orderMicros: orderMicros,
          submitMicros:
              watch.elapsedMicroseconds -
              projectMicros -
              orderMicros -
              linkedMicros,
          linkedMicros: linkedMicros,
          visibleFaces: faces.length,
          orderedFaces: orderedFaces.length,
          cacheHit: cacheHit,
        ),
      );
    }
    onPresented?.call();
  }

  @override
  bool shouldRepaint(CafeRenderer oldDelegate) =>
      (onPresented != null && oldDelegate.onPresented != onPresented) ||
      oldDelegate.waitingForAssets != waitingForAssets ||
      oldDelegate.letterAtlas != letterAtlas ||
      oldDelegate.use != use ||
      oldDelegate.useCamera != useCamera ||
      oldDelegate.avatar != avatar ||
      oldDelegate.allowPortal != allowPortal ||
      oldDelegate.cacheGeometry != cacheGeometry ||
      oldDelegate.detailCulling != detailCulling ||
      oldDelegate.reducedDetail != reducedDetail ||
      oldDelegate.economy != economy ||
      oldDelegate.movingView != movingView ||
      oldDelegate.viewportClip != viewportClip ||
      oldDelegate.time != time ||
      oldDelegate.lightTime != lightTime ||
      oldDelegate.localTime != localTime ||
      oldDelegate.teaFilled != teaFilled ||
      oldDelegate.bellAt != bellAt ||
      oldDelegate.teaAt != teaAt ||
      oldDelegate.camera != camera ||
      oldDelegate.wood != wood ||
      oldDelegate.sign != sign ||
      oldDelegate.walnut != walnut ||
      oldDelegate.limestone != limestone ||
      oldDelegate.woven != woven ||
      oldDelegate.knit != knit ||
      oldDelegate.plaster != plaster ||
      oldDelegate.artwork != artwork ||
      oldDelegate.gravel != gravel ||
      oldDelegate.earth != earth ||
      oldDelegate.fieldstone != fieldstone ||
      oldDelegate.blossom != blossom ||
      oldDelegate.lawn != lawn ||
      oldDelegate.tree != tree ||
      oldDelegate.flowers != flowers ||
      oldDelegate.world != world;
}

class CafeHit {
  const CafeHit(
    this.position,
    this.target,
    this.floor, [
    this.objectId,
    this.face,
  ]);
  final CafePoint position;
  final CafeTarget? target;
  final bool floor;
  final String? objectId;
  final CafeFace? face;
}
