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
  _CafePickIndex(List<CafeFace> faces) : length = faces.length {
    final groups = <(int, int, int), List<CafeFace>>{};
    for (final face in faces) {
      if (!_isPickable(face)) continue;
      final p = face.center;
      (groups[((p.x / 2).floor(), (p.y / 2).floor(), (p.z / 2).floor())] ??= [])
          .add(face);
    }
    buckets = groups.values.map(_CafePickBucket.new).toList();
  }

  final int length;
  late final List<_CafePickBucket> buckets;

  Iterable<CafeFace> along(CafePoint origin, CafePoint direction) sync* {
    for (final bucket in buckets) {
      if (bucket.intersects(origin, direction)) yield* bucket.faces;
    }
  }
}

class _CafePickBucket {
  _CafePickBucket(this.faces) {
    var x = double.infinity, y = x, z = x;
    var xx = double.negativeInfinity, yy = xx, zz = xx;
    for (final face in faces) {
      for (final p in face.points) {
        x = math.min(x, p.x);
        y = math.min(y, p.y);
        z = math.min(z, p.z);
        xx = math.max(xx, p.x);
        yy = math.max(yy, p.y);
        zz = math.max(zz, p.z);
      }
    }
    low = CafePoint(x, y, z);
    high = CafePoint(xx, yy, zz);
  }
  final List<CafeFace> faces;
  late final CafePoint low, high;

  bool intersects(CafePoint origin, CafePoint ray) {
    var first = CafeRenderer.near, last = double.infinity;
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

    return axis(origin.x, ray.x, low.x, high.x) &&
        axis(origin.z, ray.z, low.z, high.z) &&
        axis(origin.y, ray.y, low.y, high.y);
  }
}
