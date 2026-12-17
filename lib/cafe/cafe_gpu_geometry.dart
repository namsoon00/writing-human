part of 'cafe_renderer.dart';

/// Unprojected shared geometry for a depth-buffer renderer. Picking and movement
/// still use CafeWorld; writing and persisted room values are never changed.
class CafeGpuBatch {
  CafeGpuBatch(this.key, this.room, this.alpha, this.cutout);
  final String key;
  final int room;
  final bool alpha, cutout;
  double detailRange = 0;
  late final List<double> detailBounds = _bounds();
  static const _stride = 16;
  Float32List _buffer = Float32List(0);
  int _length = 0;
  List<double> get values => data;
  late final Float32List data = Float32List.sublistView(_buffer, 0, _length);

  List<double> _bounds() {
    var x = double.infinity, y = x, z = x;
    var xx = -x, yy = -y, zz = -z;
    for (var i = 0; i < data.length; i += _stride) {
      x = math.min(x, data[i]);
      y = math.min(y, data[i + 1]);
      z = math.min(z, data[i + 2]);
      xx = math.max(xx, data[i]);
      yy = math.max(yy, data[i + 1]);
      zz = math.max(zz, data[i + 2]);
    }
    return [
      (x + xx) / 2,
      (y + yy) / 2,
      (z + zz) / 2,
      CafePoint(xx - x, yy - y, zz - z).length / 2,
      detailRange,
    ];
  }

  void _appendFace(Float32List vertices, int length) {
    final end = _length + (length - 2) * 3 * _stride;
    if (end > _buffer.length) {
      final grown = Float32List(math.max(end, _buffer.length * 2));
      grown.setRange(0, _length, _buffer);
      _buffer = grown;
    }
    // The first triangle is already contiguous. Each further triangle in
    // the fan shares the first vertex and two consecutive source vertices.
    _buffer.setRange(_length, _length + 3 * _stride, vertices);
    _length += 3 * _stride;
    for (var i = 2; i + 1 < length; i++) {
      _buffer.setRange(_length, _length + _stride, vertices);
      _length += _stride;
      _buffer.setRange(_length, _length + 2 * _stride, vertices, i * _stride);
      _length += 2 * _stride;
    }
  }
}

class CafeGpuGeometry {
  CafeGpuGeometry(this.painter);
  final CafeRenderer painter;
  final _imageIds = Map<ui.Image, String>.identity();
  final objectIds = <String, int>{};
  List<CafeFace>? _avatarFaces;
  int? _avatarRoom;
  List<CafeGpuBatch> _avatarBatches = [];
  final _ambientKeys = List<Object?>.filled(2, null);
  final _ambientBatches = List<List<CafeGpuBatch>>.filled(2, const []);
  final _haloDirections = List<(double, double)?>.filled(2, null);
  final _haloBatches = List<List<CafeGpuBatch>>.filled(2, const []);
  final _effectKeys = List<Object?>.filled(2, null);
  final _effectBatches = List<List<CafeGpuBatch>>.filled(2, const []);
  int id(String? value) => value == null
      ? 0
      : objectIds.putIfAbsent(value, () => objectIds.length + 1);
  ui.Image? texture(CafeFace face) => painter._texture(face);
  String imageId(ui.Image? image) => image == null
      ? 'none'
      : _imageIds.putIfAbsent(image, () => 'i${identityHashCode(image)}');

  CafePoint transform(CafePoint p, int room, {bool normal = false}) {
    if (room == 0) return p;
    if (painter.world.courtyard) {
      return CafePoint(-p.z, p.y, p.x + (normal ? 0 : 7.4));
    }
    return CafePoint(p.z - (normal ? 0 : 7.4), p.y, -p.x);
  }

  List<CafeGpuBatch> batches(
    Iterable<CafeFace> faces,
    int room, {
    bool moving = false,
    String namespace = '',
  }) {
    final groups = <(String, bool, bool), CafeGpuBatch>{};
    const stride = CafeGpuBatch._stride;
    var vertices = Float32List(stride * 6);
    for (final f in faces) {
      if (f.garden || f.points.length < 3) continue;
      final image = texture(f);
      if ((f.surface == CafeSurface.tree ||
              f.surface == CafeSurface.flowers ||
              f.surface == CafeSurface.blossom) &&
          image == null) {
        continue;
      }
      final cutout =
          f.modelMaterial ||
          f.surface == CafeSurface.tree ||
          f.surface == CafeSurface.flowers ||
          f.surface == CafeSurface.blossom;
      final alpha = f.color.a < .99 && !cutout;
      final textureId = imageId(image);
      final b = groups.putIfAbsent(
        (textureId, alpha, cutout),
        () => CafeGpuBatch(
          '$textureId:$room:$alpha:$cutout${namespace.isEmpty ? '' : ':$namespace'}',
          room,
          alpha,
          cutout,
        ),
      );
      final textured = image != null;
      final base =
          f.vertexColors == null &&
              textured &&
              !const {
                CafeSurface.plain,
                CafeSurface.paper,
                CafeSurface.plaster,
                CafeSurface.limestone,
                CafeSurface.fieldstone,
                CafeSurface.water,
                CafeSurface.brass,
              }.contains(f.surface)
          ? f.materialTint
          : f.color;
      Offset uv(int i) {
        if (f.textureCoordinates != null) {
          final q = f.textureCoordinates![i];
          if (f.artIndex != null &&
              (painter.framedArt.length <= f.artIndex! ||
                  painter.framedArt[f.artIndex!] == null)) {
            return Offset(q.dx, (q.dy + f.artIndex!) / 3);
          }
          return q;
        }
        if (f.sign && f.points.length >= 4) {
          final a = f.points[0],
              u = f.points[1] - a,
              v = f.points[3] - a,
              d = f.points[i] - a;
          return Offset(
            d.dot(u) / u.dot(u),
            (f.signRow + 1 - d.dot(v) / v.dot(v)) / CafeSignAtlas.rows,
          );
        }
        return f.materialUv(f.points[i]);
      }

      final mode = switch (f.part) {
        'city.window' => 2.0,
        'city.window.cool' => 4.0,
        'yard.lantern.glass' => 5.0,
        'city.lamp.glass' => 6.0,
        _ when f.plantImage => 3.0,
        _ when f.unlit || f.hasUnlitVertexColors => 1.0,
        _ when f.surface == CafeSurface.paper => -1.0,
        _ when f.receivesVerandaLight => 7.0,
        _ => 0.0,
      };
      final object = moving ? 0.0 : id(f.objectId).toDouble();
      final layer = f.layer.toDouble();
      final normals = f.vertexNormals, colors = f.vertexColors;
      final flatNormal = normals == null
          ? transform(f.normal, room, normal: true)
          : null;
      final length = f.points.length;
      if (length * stride > vertices.length) {
        vertices = Float32List(length * stride);
      }
      for (var i = 0; i < length; i++) {
        final point = f.points[i];
        final p = transform(point, room);
        final n = flatNormal ?? transform(normals![i], room, normal: true);
        final t = textured ? uv(i) : Offset.zero;
        final c = colors?[i] ?? base, offset = i * stride;
        vertices[offset] = p.x;
        vertices[offset + 1] = p.y;
        vertices[offset + 2] = p.z;
        vertices[offset + 3] = n.x;
        vertices[offset + 4] = n.y;
        vertices[offset + 5] = n.z;
        vertices[offset + 6] = t.dx;
        vertices[offset + 7] = t.dy;
        vertices[offset + 8] = c.r;
        vertices[offset + 9] = c.g;
        vertices[offset + 10] = c.b;
        vertices[offset + 11] = c.a;
        vertices[offset + 12] = mode;
        vertices[offset + 13] = object;
        vertices[offset + 14] = layer;
        vertices[offset + 15] = point.x;
      }
      b._appendFace(vertices, length);
    }
    return groups.values.toList();
  }

  List<CafeGpuBatch> staticBatches() {
    final result = <CafeGpuBatch>[];
    for (final (room, world) in [
      (0, painter.world),
      (1, painter.world.linkedWorld),
    ]) {
      final base = <CafeFace>[];
      final detail = <(int, int, bool), List<CafeFace>>{};
      void include(
        CafeFace face, {
        bool decoration = false,
        bool grass = false,
      }) {
        if (!decoration) {
          base.add(face);
          return;
        }
        final center = face.center;
        (detail[((center.x / 5).floor(), (center.z / 5).floor(), grass)] ??= [])
            .add(face);
      }

      for (final face in world.faces) {
        final grass = world.courtyard && face.part == 'yard.grass.blade';
        include(face, decoration: grass, grass: grass);
      }
      result.addAll(batches(base, room));
      base.clear();
      for (final face in world.plantFaces(
        painter.camera,
        perspectiveTexture: true,
        fixedPlanes: true,
      )) {
        include(
          face,
          decoration: world.courtyard && face.surface == CafeSurface.flowers,
        );
      }
      // Foliage remains visible when the underlying object is held or watered.
      result.addAll(batches(base, room, moving: true, namespace: 'plants'));
      for (final entry in detail.entries) {
        final (x, z, grass) = entry.key;
        final zone = batches(
          entry.value,
          room,
          moving: !grass,
          namespace: '${grass ? 'grass' : 'flowers'}:$x:$z',
        );
        for (final batch in zone) {
          batch.detailRange = grass ? 6.5 : 12;
        }
        result.addAll(zone);
      }
    }
    return result;
  }

  int visibleRooms(CafeRenderer p, Size size) => p.linkedRoomVisible(size)
      ? 3
      : identical(p.world, painter.world)
      ? 1
      : 2;

  CafeCamera cameraFor(CafeRenderer p) => identical(p.world, painter.world)
      ? p.camera
      : p.world.linkedCamera(p.camera);
  List<CafeGpuBatch> moving(CafeRenderer p, {int visibleRooms = 3}) {
    final result = <CafeGpuBatch>[];
    final activeRoom = identical(p.world, painter.world) ? 0 : 1;
    if (!identical(_avatarFaces, p.avatar) || _avatarRoom != activeRoom) {
      _avatarFaces = p.avatar;
      _avatarRoom = activeRoom;
      _avatarBatches = batches(
        p.avatar,
        activeRoom,
        moving: true,
        namespace: 'avatar',
      );
    }
    result.addAll(_avatarBatches);
    // Keep camera and avatar on every frame. Decorative water, weather and
    // light meshes can reuse the same buffers during short walking intervals.
    final effectRate = p.economy
        ? 5
        : p.reducedDetail
        ? 8
        : 12;
    final effectTick = p.movingView || p.economy
        ? (p.time * effectRate).floor()
        : null;
    final effectTime = effectTick == null ? p.time : effectTick / effectRate;
    for (final room in [0, 1]) {
      if (visibleRooms & (1 << room) == 0) continue;
      final world = room == 0 ? painter.world : painter.world.linkedWorld;
      final camera = identical(p.world, world)
          ? p.camera
          : p.world.linkedCamera(p.camera);
      if (world.courtyard) {
        final tea = p.teaFilled && p.use?.id != 'garden.cup';
        final fish = world.showsPondMotion(camera);
        final key = (effectTime, tea, fish, p.bellAt, p.teaAt);
        if (_ambientKeys[room] != key) {
          _ambientKeys[room] = key;
          _ambientBatches[room] = batches(
            world.animatedFaces(
              effectTime,
              teaFilled: tea,
              pondMotion: fish,
              bellAt: p.bellAt,
              teaAt: p.teaAt,
            ),
            room,
            moving: true,
            namespace: 'ambient',
          );
        }
        result.addAll(_ambientBatches[room]);
      }
      // The halo's geometry follows the view axes only. Walking and weather
      // do not change its light position, size or opacity.
      final direction = effectTick == null
          ? (camera.yaw, camera.pitch)
          : ((camera.yaw * 10).round() / 10, (camera.pitch * 10).round() / 10);
      if (_haloDirections[room] != direction) {
        _haloDirections[room] = direction;
        final lightView = CafeCamera(
          position: camera.position,
          yaw: direction.$1,
          pitch: direction.$2,
        );
        _haloBatches[room] = batches(
          world.lightFaces(lightView),
          room,
          moving: true,
          namespace: 'halos',
        );
      }
      result.addAll(_haloBatches[room]);
      final effectsKey = effectTick == null
          ? (null, p.time, camera, p._lightFrame.night)
          : (
              effectTick,
              effectRate,
              activeRoom,
              p._lightFrame.night,
              (camera.position.x * 3).floor(),
              (camera.position.z * 3).floor(),
              (camera.yaw * 4).floor(),
            );
      if (_effectKeys[room] != effectsKey) {
        _effectKeys[room] = effectsKey;
        _effectBatches[room] = batches(
          [
            ...world.pondLightFaces(camera, p._lightFrame.night, effectTime),
            ...world.weatherFaces(camera, effectTime, sparse: p.economy),
          ],
          room,
          moving: true,
          namespace: 'effects',
        );
      }
      result.addAll(_effectBatches[room]);
      if (room == activeRoom && p.use != null) {
        result.addAll(
          batches(
            world.presentedObjectFaces(
              p.useCamera ?? p.camera,
              p.use!,
              thirdPerson: p.useCamera != null,
            ),
            room,
            moving: true,
            namespace: 'use',
          ),
        );
      }
    }
    return result;
  }

  late final _lamps = [
    for (final (room, world) in [
      (0, painter.world),
      (1, painter.world.linkedWorld),
    ])
      (
        pendants: _packedLights(
          room,
          world.pendantLights,
          world.pendantGains,
          32,
        ),
        walls: _packedLights(room, world.wallLights, world.wallGains, 12),
      ),
  ];

  List<double> _packedLights(
    int room,
    List<CafePoint> points,
    List<double> gains,
    int limit,
  ) {
    final result = <double>[];
    for (var i = 0; i < math.min(points.length, limit); i++) {
      final point = transform(points[i], room);
      result.addAll([point.x, point.y, point.z, gains[i]]);
    }
    return result;
  }

  List<Map<String, Object>> rooms(CafeRenderer p) => [
    for (var room = 0; room < 2; room++) _room(p, room),
  ];
  Map<String, Object> _room(CafeRenderer p, int room) {
    final world = room == 0 ? painter.world : painter.world.linkedWorld;
    final t = world.courtyard ? p._lightFrame.outdoor : p._lightFrame.indoor;
    final veranda = p._lightFrame.veranda;
    // Static GPU batches keep their first coordinate space during crossings.
    final bay = painter.world.verandaOrigin;
    final outward = painter.world.verandaOutward;
    const extent = CafeWorld.verandaLightExtent;
    const bounce = CafeWorld.verandaDaylight;
    final daylight = transform(
      CafeRenderer._daylightDirection,
      room,
      normal: true,
    );
    List<double> rgb(Color color) => [color.r, color.g, color.b];
    final skyWorld = p.world.courtyard ? p.world : p.world.linkedWorld;
    final skyCamera = p.world.courtyard
        ? p.camera
        : p.world.linkedCamera(p.camera);
    return {
      'outside': world.courtyard,
      'mood': world.space.home.mood,
      'night': p._lightFrame.night,
      'lamps': _lamps[room].pendants,
      'walls': _lamps[room].walls,
      'tint': [t.x, t.y, t.z],
      'veranda': [veranda.x, veranda.y, veranda.z],
      'daylight': [daylight.x, daylight.y, daylight.z],
      'windowZ': room == 0 ? [0.0, 1.0] : [-1.0, 0.0],
      'windowBreeze': world.space.atmosphere.flow ? p.time : 0.0,
      'dusk': p._lightFrame.dusk,
      'lampScale': world.courtyard
          ? p._lightFrame.gardenLamps
          : p._lightFrame.lamps,
      if (room == 0) ...{
        'verandaBay': [bay.x, bay.z, outward.x, outward.z],
        'verandaExtent': [
          extent.inside,
          extent.outside,
          extent.core,
          extent.edge,
        ],
        'verandaBounce': [bounce.inside, bounce.outside, bounce.gain],
        'skyTop': rgb(
          p._lightFrame.weatherSky(p._lightFrame.skyTop, skyWorld.weather),
        ),
        'skyHorizon': rgb(
          p._lightFrame.weatherSky(
            p._lightFrame.skyHorizon,
            skyWorld.weather,
            horizon: true,
          ),
        ),
        'skyCloud':
            skyWorld.weather == CafeWeather.rain ||
                skyWorld.weather == CafeWeather.snow
            ? 0.0
            : p._lightFrame.cloudLight,
        'skyStars': p._lightFrame.stars(skyCamera, skyWorld.weather),
      },
      'brightness': world.space.brightness,
      'warmth': world.space.warmth,
    };
  }
}
