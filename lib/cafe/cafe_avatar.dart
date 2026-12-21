import 'dart:math' as math;
import 'dart:ui';

import 'cafe_camera.dart';
import 'cafe_body.dart';
import 'cafe_recorded_motion.dart';
import 'cafe_space.dart';
import 'cafe_world.dart';

part 'cafe_cozy_avatar.dart';
part 'cafe_skeleton.dart';

/// Both characters use the room’s proportions, lighting and depth ordering.
/// The pose is transient. Dimensions are metres.
class CafeAvatar {
  CafeAvatar({
    required this.eye,
    required this.yaw,
    this.character = CafeCharacter.man,
    this.phase = 0,
    this.stride = 0,
    this.gaitLength = CafeBody.gaitLength,
    this.use,
    this.object,
    this.stoneInHand,
    this.barefoot = false,
    this.atDesk = true,
    this.onBench = false,
    this.meditation = 0,
    this.settleFrom = 0,
    this.settleProgress = 1,
    this.transitionSteps,
    this.restSteps,
    this.contacts = (left: null, right: null),
    this.stepBlend = 1,
    this.turn = (shoulderYaw: 0, sway: 0),
  });
  static const id = 'cafe.avatar';

  /// A continuous knit sleeve for the seated first-person view. The Meshy
  /// hand is retained and the cuff meets its real wrist coordinate. Rounding
  /// the elbow prevents overlapping skin weights from opening holes in fabric.
  static List<CafeFace> deskSleeve({
    required CafePoint start,
    required CafePoint elbow,
    required CafePoint wrist,
    required CafePoint handDirection,
    required bool woman,
    required bool compact,
  }) {
    final mesh = _AvatarMesh((p) => p, (n) => n, compact: compact);
    final color = woman ? const Color(0xff81936a) : const Color(0xff967b62);
    final cuff = woman ? const Color(0xff748662) : const Color(0xff826951);
    final towardElbow = (elbow - wrist).normalized;
    mesh.tube(
      _roundedLimb(start, elbow, wrist + towardElbow * .022),
      [.060, .057, .052, .049, .045, .039, .031],
      color,
      'knit.sleeve',
      sides: 12,
      caps: false,
    );
    mesh.tube(
      [
        wrist + towardElbow * .043,
        wrist + towardElbow * .022,
        wrist - towardElbow * .003,
        wrist + handDirection * .018,
      ],
      [.035, .034, .030, .027],
      cuff,
      'knit.cuff',
      sides: 12,
    );
    return mesh.faces;
  }

  static List<CafeFace> deskHem({
    required CafePoint center,
    required bool woman,
    required bool compact,
  }) {
    final mesh = _AvatarMesh((p) => p, (n) => n, compact: compact);
    final color = woman ? const Color(0xff81936a) : const Color(0xff967b62);
    mesh.ellipsoid(
      center,
      const CafePoint(.18, .055, .14),
      color,
      'knit.hem',
      slices: 14,
      rings: 5,
    );
    return mesh.faces;
  }

  final CafeCamera eye;
  final CafeCharacter character;
  final double yaw, phase, stride, gaitLength;
  final CafeUseFrame? use;
  final CafeObject? object;
  final CafePoint? stoneInHand;
  final bool barefoot, atDesk, onBench;
  final double meditation;
  final double settleFrom, settleProgress, stepBlend;
  final CafeStepPair? transitionSteps, restSteps;
  final ({CafeFootContact? left, CafeFootContact? right}) contacts;
  final ({double shoulderYaw, double sway}) turn;
  late final CafeSkeleton skeleton = CafeSkeleton(this);
  bool get meditating => meditation > 0;
  late final double seated = CafeBody.seated(eye) * (1 - meditation);
  late final CafePoint origin = CafePoint(eye.position.x, 0, eye.position.z);
  late final List<CafeFace> faces = _cozyBuild();
  late final List<CafeFace> walkingFaces = _cozyBuild(compact: true);
  late final double _cos = math.cos(yaw), _sin = math.sin(yaw);
  CafePoint _rotate(CafePoint p) =>
      CafePoint(p.x * _cos - p.z * _sin, p.y, p.x * _sin + p.z * _cos);
  CafePoint _local(CafePoint p) {
    final d = p - origin;
    return CafePoint(d.x * _cos + d.z * _sin, d.y, -d.x * _sin + d.z * _cos);
  }
}

/// Two-bone IK; unreachable targets are clamped instead of stretching limbs.
CafePoint _joint(
  CafePoint a,
  CafePoint b,
  double upper,
  double lower,
  CafePoint bend,
) {
  final axis = (b - a).normalized;
  final d = (b - a).length.clamp(.025, upper + lower - .00001);
  final along = (upper * upper - lower * lower + d * d) / (2 * d);
  final perpendicular = (bend - axis * bend.dot(axis)).normalized;
  return a +
      axis * along +
      perpendicular * math.sqrt(math.max(0, upper * upper - along * along));
}

// Adjacent faces share these posed vertices. Keep the local values for
// winding and the original texture coordinates for every frame of the rig.
typedef _AvatarVertex = ({
  CafePoint local,
  CafePoint outward,
  CafePoint position,
  CafePoint normal,
  Offset uv,
});

class _AvatarMesh {
  _AvatarMesh(this.at, this.normal, {this.normalAt, this.compact = false});
  final bool compact;
  final CafePoint Function(CafePoint point, CafePoint normal)? normalAt;
  final CafePoint Function(CafePoint) at, normal;
  final faces = <CafeFace>[];
  static final _sphereDirections = <(int, int), List<List<CafePoint>>>{};
  static final _circleDirections = <int, List<({double cos, double sin})>>{};

  static List<({double cos, double sin})> _circle(int sides) =>
      _circleDirections.putIfAbsent(
        sides,
        () => [
          for (var j = 0; j <= sides; j++)
            (
              cos: math.cos(j * 2 * math.pi / sides),
              sin: math.sin(j * 2 * math.pi / sides),
            ),
        ],
      );

  static List<List<CafePoint>> _sphere(int slices, int rings) =>
      _sphereDirections.putIfAbsent((slices, rings), () {
        final columns = _circle(slices);
        return List.generate(rings + 1, (i) {
          final v = math.pi * (i + .001) / (rings + .002);
          final latitude = math.sin(v), y = math.cos(v);
          return [
            for (final d in columns)
              CafePoint(latitude * d.cos, y, latitude * d.sin),
          ];
        });
      });

  void patch(
    List<CafePoint> points,
    Color color,
    String part, {
    List<CafePoint>? normals,
    List<Color>? shades,
  }) {
    final knit = part.startsWith('knit');
    final vertices = [
      for (var i = 0; i < points.length; i++)
        _vertex(points[i], normals?[i] ?? const CafePoint(0, 0, -1), knit),
    ];
    _patch(vertices, color, part, shades: shades);
  }

  _AvatarVertex _vertex(CafePoint point, CafePoint outward, bool knit) => (
    local: point,
    outward: outward,
    position: at(point),
    normal: (normalAt?.call(point, outward) ?? normal(outward)).normalized,
    uv: knit
        ? Offset(point.x * 1.2 + point.z * .4, point.y * 2)
        : Offset(point.x * 5 + point.z * 2, point.y * 5),
  );

  void _patch(
    List<_AvatarVertex> vertices,
    Color color,
    String part, {
    List<Color>? shades,
  }) {
    CafePoint cross() => (vertices[1].local - vertices[0].local).cross(
      vertices[2].local - vertices[0].local,
    );

    var perpendicular = cross();
    if (perpendicular.dot(vertices.first.outward) < 0) {
      vertices = vertices.reversed.toList();
      shades = shades?.reversed.toList();
      perpendicular = cross();
    }
    if (perpendicular.length < 1e-10) return;
    faces.add(
      CafeFace(
        [for (final v in vertices) v.position],
        color,
        objectId: CafeAvatar.id,
        doubleSided: part.startsWith('hair'),
        part: part,
        surface: (part.startsWith('linen') || part.startsWith('knit'))
            ? CafeSurface.cord
            : CafeSurface.plain,
        materialTint: color,
        vertexNormals: [for (final v in vertices) v.normal],
        vertexColors: shades,
        litVertexColors: shades != null,
        textureCoordinates: [for (final v in vertices) v.uv],
      ),
    );
  }

  void _bands(List<List<_AvatarVertex>> rows, Color color, String part) {
    for (var i = 0; i < rows.length - 1; i++) {
      final near = rows[i], far = rows[i + 1];
      for (var j = 0; j < near.length - 1; j++) {
        _patch([near[j], far[j], far[j + 1], near[j + 1]], color, part);
      }
    }
  }

  void ellipsoid(
    CafePoint center,
    CafePoint radii,
    Color color,
    String part, {
    int slices = 10,
    int rings = 6,
    List<CafePoint>? axes,
  }) {
    // Fine facial features and cloth trim need their shape, not dozens of
    // sub-pixel patches. Keep the head silhouette and articulated fingers.
    final budget = switch (part) {
      'face' => (24, 12),
      'iris' => (8, 5),
      'eye.glint' => (4, 2),
      'nose' => (10, 5),
      'ear' => (10, 5),
      'knit.pocket' => (10, 4),
      'knit.hem' => (16, 3),
      'knit.shoulder' => (8, 4),
      'shirt' => (12, 5),
      'neck' => (10, 4),
      'hand' => (8, 5),
      'hand.web' => (6, 4),
      'shoe.sole' => (12, 4),
      'shoe' => (12, 5),
      'trousers' => (12, 4),
      'knee' => (8, 4),
      'knit.button' => (8, 3),
      'button.hole' => (3, 2),
      _ => (slices, rings),
    };
    slices = compact ? math.min(budget.$1, 8) : budget.$1;
    rings = compact ? math.min(budget.$2, 4) : budget.$2;
    CafePoint orient(CafePoint q) =>
        axes == null ? q : axes[0] * q.x + axes[1] * q.y + axes[2] * q.z;
    final knit = part.startsWith('knit');
    _bands(
      [
        for (final row in _sphere(slices, rings))
          [
            for (final q in row)
              _vertex(
                center +
                    orient(
                      CafePoint(q.x * radii.x, q.y * radii.y, q.z * radii.z),
                    ),
                orient(
                  CafePoint(
                    q.x / radii.x,
                    q.y / radii.y,
                    q.z / radii.z,
                  ).normalized,
                ),
                knit,
              ),
          ],
      ],
      color,
      part,
    );
  }

  void loft(
    List<(CafePoint, double, double)> rings,
    Color color,
    String part, {
    int sides = 12,
  }) {
    if (compact) sides = math.min(sides, 8);
    final circle = _circle(sides);
    final points = [
      for (final (c, rx, rz) in rings)
        [for (final d in circle) c + CafePoint(rx * d.cos, 0, rz * d.sin)],
    ];
    final knit = part.startsWith('knit');
    _bands(
      List.generate(rings.length, (i) {
        final previous = points[math.max(0, i - 1)];
        final next = points[math.min(rings.length - 1, i + 1)];
        final (_, rx, rz) = rings[i];
        return [
          for (var j = 0; j <= sides; j++)
            _vertex(
              points[i][j],
              (next[j] - previous[j])
                  .cross(CafePoint(-rx * circle[j].sin, 0, rz * circle[j].cos))
                  .normalized,
              knit,
            ),
        ];
      }),
      color,
      part,
    );
  }

  void tube(
    List<CafePoint> centers,
    List<double> radii,
    Color color,
    String part, {
    int sides = 8,
    double flatten = 1,
    bool caps = true,
  }) {
    if (compact) sides = math.min(sides, 8);
    final axes = <(CafePoint, CafePoint)>[];
    for (var i = 0; i < centers.length; i++) {
      final direction =
          (centers[math.min(i + 1, centers.length - 1)] -
                  centers[math.max(0, i - 1)])
              .normalized;
      // Parallel transport keeps adjacent rings aligned through an elbow.
      // Switching reference axes per ring twists the sleeve into spikes.
      final reference = axes.isEmpty
          ? (direction.y.abs() > .85
                ? const CafePoint(1, 0, 0)
                : const CafePoint(0, 1, 0))
          : axes.last.$1;
      final u = axes.isEmpty
          ? direction.cross(reference).normalized
          : (reference - direction * reference.dot(direction)).normalized;
      axes.add((u, direction.cross(u).normalized));
    }
    final circle = _circle(sides);
    final knit = part.startsWith('knit');
    final rows = List.generate(centers.length, (i) {
      final (u, v) = axes[i];
      return [
        for (final d in circle)
          _tubeVertex(
            centers[i],
            radii[i],
            u * d.cos + v * (d.sin * flatten),
            knit,
          ),
      ];
    });
    _bands(rows, color, part);
    if (!caps) return;
    for (final end in [0, centers.length - 1]) {
      final ns = end == 0
          ? (centers[0] - centers[1]).normalized
          : (centers.last - centers[centers.length - 2]).normalized;
      final center = _vertex(centers[end], ns, knit);
      final edge = [for (final v in rows[end]) _vertex(v.local, ns, knit)];
      for (var j = 0; j < sides; j++) {
        _patch([center, edge[j], edge[j + 1]], color, part);
      }
    }
  }

  _AvatarVertex _tubeVertex(
    CafePoint center,
    double radius,
    CafePoint normal,
    bool knit,
  ) => _vertex(center + normal * radius, normal, knit);

  void hairCap(CafePoint center, Color color) {
    const slices = 20, rings = 6;
    CafePoint p(int i, int j) {
      final u = j * math.pi * 2 / slices;
      final back = (math.sin(u) + 1) / 2;
      final v = (.001 + i / rings * (1.20 + back * .95));
      return center +
          CafePoint(
            .116 * math.sin(v) * math.cos(u),
            .137 * math.cos(v),
            .110 * math.sin(v) * math.sin(u),
          );
    }

    for (var i = 0; i < rings; i++) {
      for (var j = 0; j < slices; j++) {
        final ps = [p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)];
        patch(
          ps,
          color,
          'hair',
          normals: ps.map((q) => (q - center).normalized).toList(),
        );
      }
    }
  }
}
