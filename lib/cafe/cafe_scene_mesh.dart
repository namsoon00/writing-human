part of 'cafe_renderer.dart';

class _SceneCorner {
  int revision = -1;
  Offset? screen;
}

/// An original triangle and its interpolation basis. Cached cuts retain the
/// original UV/lighting samples instead of changing the appearance of a face.
class _SceneTriangle {
  _SceneTriangle(this.face, this.b, this.c, [this.corners])
    : a = face.points[0],
      u = face.points[b] - face.points[0],
      v = face.points[c] - face.points[0] {
    uu = u.dot(u);
    uv = u.dot(v);
    vv = v.dot(v);
    denominator = uu * vv - uv * uv;
  }
  final CafeFace face;
  final int b, c;
  final Map<(double, double, double), _SceneCorner>? corners;
  final CafePoint a, u, v;
  late final double uu, uv, vv, denominator;
  late final bool twoSided =
      face.doubleSided || face.unlit || face.color.a <= .99;
  late final double backPlane = face.normal.dot(face.center) - .015;
  late final fan = [
    for (var i = 1; i + 1 < face.points.length; i++)
      if (b == i && c == i + 1) this else _SceneTriangle(face, i, i + 1),
  ];

  bool facesEye(CafePoint eye) => twoSided || face.normal.dot(eye) >= backPlane;

  (double, double) blend(CafePoint p) {
    final d = p - a, du = d.dot(u), dv = d.dot(v);
    return (
      (vv * du - uv * dv) / denominator,
      (uu * dv - uv * du) / denominator,
    );
  }
}

class _SceneFace extends CafeFace {
  _SceneFace(this.triangle, List<CafePoint> points)
    : super(
        points,
        triangle.face.color,
        layer: triangle.face.layer,
        objectId: triangle.face.objectId,
      );
  final _SceneTriangle triangle;
  // Fixed neighbours can share screen coordinates while keeping independent
  // material samples on either side of the edge.
  late final List<_SceneCorner>? sharedCorners = triangle.corners == null
      ? null
      : [
          for (final point in points)
            triangle.corners!.putIfAbsent((
              point.x,
              point.y,
              point.z,
            ), _SceneCorner.new),
        ];
  late final List<(int, int, double, double)> blends = points.map((point) {
    for (final basis in triangle.fan) {
      if (basis.denominator.abs() < 1e-18) continue;
      final (b, c) = basis.blend(point);
      if (b >= -1e-6 && c >= -1e-6 && b + c <= 1.000001) {
        return (basis.b, basis.c, b, c);
      }
    }
    final (b, c) = triangle.blend(point);
    return (triangle.b, triangle.c, b, c);
  }).toList();
  Object? attributeKey;
  List<_Vertex>? prepared;
  int projectionRevision = -1;
  _ProjectedFace? projection;
  // This buffer belongs to the static face and stays valid until the next
  // paint of this room. The canvas has copied its coordinates by then.
  late final screenBuffer = List<Offset>.filled(points.length, Offset.zero);
  late final drawBuffer = _ProjectedFace(triangle.face, const [], 0)
    ..screen = screenBuffer;
  late final bool movingShadow = List.generate(triangle.face.points.length, (
    i,
  ) {
    final face = triangle.face, p = face.points[i];
    final n = face.vertexNormals?[i] ?? face.normal;
    return !face.unlit &&
        face.vertexColors == null &&
        n.y >= .8 &&
        p.x >= -4.4 &&
        p.x <= -1.8 &&
        (p.y < .025 || (p.y > .70 && p.y < .85));
  }).any((v) => v);
  late final _SceneBounds bounds = _SceneBounds.ofFace(this);
}

class _SceneBounds {
  const _SceneBounds(this.minimum, this.maximum, [this.detailId]);
  final CafePoint minimum, maximum;
  final String? detailId;

  factory _SceneBounds.ofFace(_SceneFace face) {
    final points = face.points, first = points.first;
    var x = first.x, y = first.y, z = first.z, xx = x, yy = y, zz = z;
    for (var i = 1; i < points.length; i++) {
      final point = points[i];
      if (point.x < x) x = point.x;
      if (point.y < y) y = point.y;
      if (point.z < z) z = point.z;
      if (point.x > xx) xx = point.x;
      if (point.y > yy) yy = point.y;
      if (point.z > zz) zz = point.z;
    }
    return _SceneBounds(
      CafePoint(x, y, z),
      CafePoint(xx, yy, zz),
      face.objectId,
    );
  }

  factory _SceneBounds.of(List<_SceneFace> faces) {
    var x = double.infinity,
        y = x,
        z = x,
        xx = double.negativeInfinity,
        yy = xx,
        zz = xx;
    final firstId = faces.first.objectId;
    final detailId =
        firstId != null &&
            (firstId.startsWith('garden.tree.') ||
                firstId.startsWith('garden.flowers.')) &&
            faces.every((f) => f.objectId == firstId)
        ? firstId
        : null;
    for (var i = 0; i < faces.length; i++) {
      final face = faces[i].bounds;
      final min = face.minimum, max = face.maximum;
      if (min.x < x) x = min.x;
      if (min.y < y) y = min.y;
      if (min.z < z) z = min.z;
      if (max.x > xx) xx = max.x;
      if (max.y > yy) yy = max.y;
      if (max.z > zz) zz = max.z;
    }
    return _SceneBounds(CafePoint(x, y, z), CafePoint(xx, yy, zz), detailId);
  }
  static const allPlanes = 0x1f;

  double _furthest(CafePoint n) =>
      n.x * (n.x >= 0 ? maximum.x : minimum.x) +
      n.y * (n.y >= 0 ? maximum.y : minimum.y) +
      n.z * (n.z >= 0 ? maximum.z : minimum.z);

  bool visible(List<_FacePlane> frustum, [int? pending]) {
    final mask = pending ?? (1 << frustum.length) - 1;
    for (var i = 0; (mask >> i) != 0; i++) {
      if ((mask & (1 << i)) == 0) continue;
      final plane = frustum[i];
      if (_furthest(plane.normal) < plane.offset - .00001) return false;
    }
    return true;
  }

  // Once a node is wholly inside a plane, its static children only need to
  // check the planes that still cross the node. A negative mask is outside.
  int intersectingPlanes(List<_FacePlane> frustum, int mask) {
    for (var i = 0; (mask >> i) != 0; i++) {
      final bit = 1 << i;
      if ((mask & bit) == 0) continue;
      final p = frustum[i];
      final n = p.normal;
      if (_furthest(n) < p.offset - .00001) return -1;
      final inside =
          n.x * (n.x >= 0 ? minimum.x : maximum.x) +
          n.y * (n.y >= 0 ? minimum.y : maximum.y) +
          n.z * (n.z >= 0 ? minimum.z : maximum.z);
      if (inside >= p.offset + .00001) mask &= ~bit;
    }
    return mask;
  }
}

class _SceneNode {
  _SceneNode(this.plane, this.faces, this.front, this.back, this.bounds);
  _SceneNode.pending(this.pending, this.bounds) : faces = [];
  _FacePlane? plane;
  List<_SceneFace> faces;
  _SceneNode? front, back;
  List<_SceneFace>? pending;
  final _SceneBounds bounds;

  void expand() {
    final source = pending;
    if (source == null) return;
    pending = null;
    final built = _sceneTree(source, expandLeaf: true);
    if (built == null) return;
    plane = built.plane;
    faces = built.faces;
    front = built.front;
    back = built.back;
  }
}

int _sceneSide(_SceneFace face, _FacePlane plane) {
  var front = false, back = false;
  final points = face.points, normal = plane.normal, offset = plane.offset;
  for (var i = 0; i < points.length; i++) {
    final d = normal.dot(points[i]) - offset;
    front |= d > _planeEpsilon;
    back |= d < -_planeEpsilon;
    if (front && back) return 2;
  }
  return front
      ? 1
      : back
      ? -1
      : 0;
}

void _sceneSplit(
  _SceneFace face,
  _FacePlane plane,
  List<_SceneFace> front,
  List<_SceneFace> back,
) {
  final f = <CafePoint>[], b = <CafePoint>[];
  for (var i = 0; i < face.points.length; i++) {
    final a = face.points[i], next = face.points[(i + 1) % face.points.length];
    final da = plane.normal.dot(a) - plane.offset,
        db = plane.normal.dot(next) - plane.offset;
    if (da >= -_planeEpsilon) f.add(a);
    if (da <= _planeEpsilon) b.add(a);
    if ((da > _planeEpsilon && db < -_planeEpsilon) ||
        (da < -_planeEpsilon && db > _planeEpsilon)) {
      final cut = CafePoint.lerp(a, next, da / (da - db));
      f.add(cut);
      b.add(cut);
    }
  }
  if (f.length >= 3) front.add(_SceneFace(face.triangle, f));
  if (b.length >= 3) back.add(_SceneFace(face.triangle, b));
}

_FacePlane? _scenePlane(_SceneFace face) {
  final p = face.points;
  for (var i = 1; i + 1 < p.length; i++) {
    final n = (p[i] - p[0]).cross(p[i + 1] - p[0]);
    if (n.dot(n) < 1e-18) continue;
    final unit = n.normalized;
    return _FacePlane(unit, unit.dot(p[0]));
  }
  return null;
}

_SceneNode? _sceneTree(List<_SceneFace> faces, {bool expandLeaf = false}) {
  if (faces.isEmpty) return null;
  final bounds = _SceneBounds.of(faces);
  // Defer fine partitions outside the view. A turn only expands nearby leaves,
  // rather than compiling every hidden chair spindle on the first paint.
  if (!expandLeaf && faces.length <= 48) {
    return _SceneNode.pending(faces, bounds);
  }
  final chosen = _partitionPlane(faces);
  if (chosen == null) return _SceneNode(null, faces, null, null, bounds);
  final (front, back, on) = _partition(faces, chosen);
  return _SceneNode(chosen, on, _sceneTree(front), _sceneTree(back), bounds);
}

_FacePlane? _partitionPlane(List<_SceneFace> faces) {
  _FacePlane? chosen;
  var best = double.infinity;
  // Planes need not belong to a surface. Balanced world-axis cuts avoid a
  // deep tree through a row of chair spindles while retaining exact geometry.
  if (faces.length >= 96) {
    final centers = <CafePoint>[];
    for (var i = 0; i < 41; i++) {
      centers.add(faces[i * (faces.length - 1) ~/ 40].center);
    }
    final axes = const [
      CafePoint(1, 0, 0),
      CafePoint(0, 1, 0),
      CafePoint(0, 0, 1),
    ];
    final candidates = <_FacePlane>[], spreads = <double>[];
    for (final axis in axes) {
      final values = centers.map(axis.dot).toList()..sort();
      spreads.add(values.last - values.first);
      candidates.add(_FacePlane(axis, values[20]));
    }
    final order = [0, 1, 2]..sort((a, b) => spreads[b].compareTo(spreads[a]));
    for (final index in order) {
      if (spreads[index] < .0001) continue;
      final p = candidates[index];
      var f = 0, b = 0, cuts = 0;
      for (final face in faces) {
        final s = _sceneSide(face, p);
        if (s == 1 || s == 2) f++;
        if (s == -1 || s == 2) b++;
        if (s == 2) cuts++;
      }
      if (f < faces.length * .78 &&
          b < faces.length * .78 &&
          cuts < faces.length * .12) {
        chosen = p;
        break;
      }
    }
  }
  final samples = chosen != null ? 0 : math.min(9, faces.length);
  candidate:
  for (var i = 0; i < samples; i++) {
    final p = _scenePlane(
      faces[samples == 1 ? 0 : i * (faces.length - 1) ~/ (samples - 1)],
    );
    if (p == null) continue;
    var f = 0, b = 0, cuts = 0;
    for (final face in faces) {
      final s = _sceneSide(face, p);
      if (s == 1 || s == 2) f++;
      if (s == -1 || s == 2) b++;
      // More split faces can only increase the minimum possible cost.
      if (s == 2 && ++cuts * 3 >= best) continue candidate;
    }
    // Near-degenerate fragments can classify against their own sampled
    // plane as straddling. A child must contain fewer faces than its parent.
    if (f == faces.length || b == faces.length) continue;
    final cost = (f - b).abs() + cuts * 3;
    if (cost < best) {
      best = cost.toDouble();
      chosen = p;
    }
    if (cost == 0) break;
  }
  return chosen;
}

(List<_SceneFace>, List<_SceneFace>, List<_SceneFace>) _partition(
  List<_SceneFace> faces,
  _FacePlane chosen,
) {
  final front = <_SceneFace>[], back = <_SceneFace>[], on = <_SceneFace>[];
  for (final face in faces) {
    switch (_sceneSide(face, chosen)) {
      case 0:
        on.add(face);
      case 1:
        front.add(face);
      case -1:
        back.add(face);
      case 2:
        _sceneSplit(face, chosen, front, back);
    }
  }
  return (front, back, on);
}

List<_SceneFace> _sceneTriangles(
  Iterable<CafeFace> source, [
  Map<(double, double, double), _SceneCorner>? corners,
]) {
  final triangles = <_SceneFace>[];
  for (final face in source) {
    if (!face.points.every((p) => p.isFinite)) continue;
    final basis = _SceneTriangle(face, 1, 2, corners);
    final normal = basis.u.cross(basis.v).normalized;
    if (basis.denominator.abs() >= 1e-18 &&
        face.points.every(
          (p) => normal.dot(p - basis.a).abs() <= _planeEpsilon,
        )) {
      triangles.add(_SceneFace(basis, face.points));
      continue;
    }
    for (var i = 1; i + 1 < face.points.length; i++) {
      final triangle = _SceneTriangle(face, i, i + 1, corners);
      if (!triangle.denominator.isFinite ||
          triangle.denominator.abs() < 1e-18) {
        continue;
      }
      triangles.add(
        _SceneFace(triangle, [
          face.points[0],
          face.points[i],
          face.points[i + 1],
        ]),
      );
    }
  }
  return triangles;
}

class _SceneMesh {
  _SceneMesh(
    this.originals, {
    Set<String> omit = const {},
    this.omitGrass = false,
    bool shareCorners = false,
  }) : revision = originals.revision,
       omitted = Set.unmodifiable(omit) {
    final layers = <int, List<CafeFace>>{};
    for (final face in originals) {
      // Reduced detail always uses the painted plants. At full detail the
      // same tree retains both near and distant solids as the camera moves.
      if (omitted.contains(face.objectId) ||
          (omitGrass && face.part == 'yard.grass.blade')) {
        continue;
      }
      if (face.garden) {
        portals.add(face);
        continue;
      }
      layers.putIfAbsent(face.layer, () => []).add(face);
    }
    final corners = shareCorners
        ? <(double, double, double), _SceneCorner>{}
        : null;
    for (final entry in layers.entries) {
      roots[entry.key] = _sceneTree(_sceneTriangles(entry.value, corners));
    }
  }
  final CafeFaces originals;
  final int revision;
  final List<CafeFace> portals = [];
  final bool omitGrass;
  final Set<String> omitted;
  final roots = <int, _SceneNode?>{};
  Object? orderKey;
  List<CafeFace>? order;
  Object? _viewKey;
  int _viewRevision = 0;

  int viewRevision(Object key) {
    if (_viewKey != key) {
      _viewKey = key;
      _viewRevision++;
    }
    return _viewRevision;
  }

  bool matches(CafeFaces source, Set<String> exclude) =>
      identical(source, originals) &&
      source.revision == revision &&
      exclude.length == omitted.length &&
      omitted.containsAll(exclude);

  List<CafeFace> ordered(
    CafeCamera camera,
    Rect clip,
    Size size,
    Iterable<CafeFace> dynamicFaces,
    String? omit,
    String? omitSecondary,
    Set<String> distant,
  ) {
    final result = <CafeFace>[...portals];
    final f = CafeRenderer.focalLength(size) * camera.lens;
    final r = camera.right,
        u = camera.up,
        v = camera.forward,
        eye = camera.position;
    _FacePlane plane(CafePoint n, [double extra = 0]) =>
        _FacePlane(n, n.dot(eye) + extra);
    final frustum = [
      plane(v, CafeRenderer.near),
      plane(r * f + v * (size.width / 2 - clip.left)),
      plane(r * (-f) + v * (clip.right - size.width / 2)),
      plane(u * (-f) + v * (size.height / 2 - clip.top)),
      plane(u * f + v * (clip.bottom - size.height / 2)),
    ];

    final dynamic = <int, List<_SceneFace>>{};
    final changingInView = <CafeFace>[];
    for (final face in dynamicFaces) {
      if (face.doubleSided ||
          face.unlit ||
          face.color.a <= .99 ||
          face.normal.dot(eye - face.center) >= -.015) {
        changingInView.add(face);
      }
    }
    for (final face in _sceneTriangles(changingInView)) {
      if (face.bounds.visible(frustum, _SceneBounds.allPlanes)) {
        dynamic.putIfAbsent(face.layer, () => []).add(face);
      }
    }
    // Animated fragments have already been culled. Emit them in the same
    // painter order without constructing a disposable tree on every frame.
    void emitMoving(List<_SceneFace> faces) {
      if (faces.isEmpty) return;
      final plane = faces.length == 1 ? null : _partitionPlane(faces);
      final (front, back, on) = plane == null
          ? (const <_SceneFace>[], const <_SceneFace>[], faces)
          : _partition(faces, plane);
      final ahead = plane == null || plane.normal.dot(eye) >= plane.offset;
      if (plane != null) emitMoving(ahead ? back : front);
      if (on.length > 1) {
        on.sort((a, b) => b.center.dot(v).compareTo(a.center.dot(v)));
      }
      for (final face in on) {
        // Splitting a visible face can still produce a hidden fragment.
        if (face.triangle.facesEye(eye) && face.bounds.visible(frustum)) {
          result.add(face);
        }
      }
      if (plane != null) emitMoving(ahead ? front : back);
    }

    bool visibleStatic(_SceneFace face, int mask) =>
        face.triangle.facesEye(eye) &&
        (omit == null || face.objectId != omit) &&
        (omitSecondary == null || face.objectId != omitSecondary) &&
        (face.objectId == null || !distant.contains(face.objectId)) &&
        (mask == 0 || face.bounds.visible(frustum, mask));

    void visit(_SceneNode? node, List<_SceneFace> changing, int parentMask) {
      final mask = node?.bounds.intersectingPlanes(frustum, parentMask) ?? -1;
      if (node == null || mask < 0 || distant.contains(node.bounds.detailId)) {
        // Dynamic geometry may extend beyond the static node's bounds.
        emitMoving(changing);
        return;
      }
      node.expand();
      final plane = node.plane;
      final (front, back, on) = plane == null
          ? (const <_SceneFace>[], const <_SceneFace>[], changing)
          : changing.isEmpty
          ? (const <_SceneFace>[], const <_SceneFace>[], const <_SceneFace>[])
          : _partition(changing, plane);
      final ahead = plane == null || plane.normal.dot(eye) >= plane.offset;
      if (plane != null) {
        visit(ahead ? node.back : node.front, ahead ? back : front, mask);
      }
      // Most fixed partitions have zero or one face. Avoid a temporary
      // sort list for each of those nodes when the camera moves.
      if (node.faces.length + on.length <= 1) {
        if (node.faces.isNotEmpty && visibleStatic(node.faces.first, mask)) {
          result.add(node.faces.first);
        }
        if (on.isNotEmpty) result.add(on.first);
      } else {
        final visible = [
          for (final face in node.faces)
            if (visibleStatic(face, mask)) face,
          ...on,
        ]..sort((a, b) => b.center.dot(v).compareTo(a.center.dot(v)));
        result.addAll(visible);
      }
      if (plane != null) {
        visit(ahead ? node.front : node.back, ahead ? front : back, mask);
      }
    }

    for (final layer in {...roots.keys, ...dynamic.keys}.toList()..sort()) {
      visit(roots[layer], dynamic[layer] ?? const [], _SceneBounds.allPlanes);
    }
    return result;
  }
}
