part of 'cafe_renderer.dart';

final _pickIndexes = Expando<_CafePickIndex>();

// Glass and water are physical surfaces. Grass blades and blended lighting
// leave taps on the floor or object beneath them.
bool _isPickable(CafeFace face) =>
    face.part != 'yard.grass.blade' &&
    (face.color.a >= .99 ||
        face.surface == CafeSurface.glass ||
        face.surface == CafeSurface.water);

class _CafePickIndex {
  _CafePickIndex(this.length, this.revision);
  final int revision;

  final int length;
  final _buckets = <(int, int, int), _CafePickBucket>{};
  final hintHeights = <Object, double>{};
  int _next = 0;
  bool get ready => _next == length;

  void build(List<CafeFace> faces, {bool background = false}) {
    final clock = background ? (Stopwatch()..start()) : null;
    final limit = background ? math.min(length, _next + 1200) : length;
    while (_next < limit) {
      final face = faces[_next++];
      if (_isPickable(face)) {
        final p = face.center;
        final cell = ((p.x / 2).floor(), (p.y / 2).floor(), (p.z / 2).floor());
        (_buckets[cell] ??= _CafePickBucket()).add(face);
        if (!face.garden && !face.plantImage) {
          if (face.objectId case final id?) _addHintHeight(id, p.y);
          if (face.target case final target?) _addHintHeight(target, p.y);
        }
      }
      if (clock != null &&
          _next % 32 == 0 &&
          clock.elapsedMicroseconds >= 1500) {
        return;
      }
    }
  }

  void _addHintHeight(Object action, double height) {
    final previous = hintHeights[action];
    if (previous == null || height > previous) hintHeights[action] = height;
  }

  Iterable<CafeFace> along(
    CafePoint origin,
    CafePoint direction,
    double maxDistance,
  ) sync* {
    for (final bucket in _buckets.values) {
      if (bucket.intersects(origin, direction, maxDistance)) {
        yield* bucket.faces;
      }
    }
  }
}

class _CafePickBucket {
  final faces = <CafeFace>[];
  double _x = double.infinity, _y = double.infinity, _z = double.infinity;
  double _maxX = double.negativeInfinity;
  double _maxY = double.negativeInfinity;
  double _maxZ = double.negativeInfinity;

  void add(CafeFace face) {
    faces.add(face);
    for (final p in face.points) {
      _x = math.min(_x, p.x);
      _y = math.min(_y, p.y);
      _z = math.min(_z, p.z);
      _maxX = math.max(_maxX, p.x);
      _maxY = math.max(_maxY, p.y);
      _maxZ = math.max(_maxZ, p.z);
    }
  }

  bool intersects(CafePoint origin, CafePoint ray, double maxDistance) {
    var first = CafeRenderer.near, last = maxDistance;
    bool axis(double p, double d, double lo, double hi) {
      const tolerance = 1e-8;
      if (d.abs() < tolerance) {
        return p >= lo - tolerance && p <= hi + tolerance;
      }
      final a = (lo - tolerance - p) / d;
      final b = (hi + tolerance - p) / d;
      first = math.max(first, math.min(a, b));
      last = math.min(last, math.max(a, b));
      return first <= last;
    }

    return axis(origin.x, ray.x, _x, _maxX) &&
        axis(origin.z, ray.z, _z, _maxZ) &&
        axis(origin.y, ray.y, _y, _maxY);
  }
}
