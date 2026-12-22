part of 'cafe_world.dart';

extension CafeModelGeometry on CafeWorld {
  Color _clothModelTint(Color color) =>
      Color.lerp(const Color(0xffffffff), color, .61)!;

  /// [base] is the floor or furnishing contact point. Normalized vertical
  /// alignment can keep the tabletop, chair seat or mat at its gameplay level
  /// even when the imported object's feet or post heights differ slightly.
  bool _model(
    CafeModel model,
    CafePoint base,
    CafePoint size, {
    double turn = 0,
    CafePoint? axis,
    List<CafeFace>? into,
    String? component,
    bool doubleSided = false,
    int layer = 2,
    Color tint = const Color(0xffffffff),
    Color Function(CafePoint center, CafePoint normal)? tintAt,
    double Function(double)? heightAt,
    bool Function(CafePoint center, CafePoint normal)? include,
  }) {
    final mesh = models.meshes[model];
    if (mesh == null) return false;
    final sine = math.sin(turn), cosine = math.cos(turn);
    final up = axis?.normalized ?? const CafePoint(0, 1, 0);
    final across =
        (up.y.abs() > .95
                ? up.cross(const CafePoint(0, 0, 1))
                : up.cross(const CafePoint(0, 1, 0)))
            .normalized;
    final forward = across.cross(up).normalized;
    CafePoint rotate(double x, double y, double z) {
      final xx = x * cosine - z * sine, zz = x * sine + z * cosine;
      return axis == null
          ? CafePoint(xx, y, zz)
          : across * xx + up * y + forward * zz;
    }

    final positions = [
      for (final p in mesh.positions)
        base +
            rotate(
              p.x * size.x,
              heightAt?.call(p.y) ?? p.y * size.y,
              p.z * size.z,
            ),
    ];
    final normals = [
      for (final n in mesh.normals)
        rotate(n.x / size.x, n.y / size.y, n.z / size.z).normalized,
    ];
    final part = component ?? 'model.${model.name}';
    final output = into ?? faces;
    for (var i = 0; i < mesh.indices.length; i += 3) {
      final a = mesh.indices[i],
          b = mesh.indices[i + 1],
          c = mesh.indices[i + 2];
      final p = positions[a], q = positions[b], r = positions[c];
      final normal = (q - p).cross(r - p);
      if (normal.length < 1e-8 ||
          (include != null &&
              !include((p + q + r) * (1 / 3), normal.normalized))) {
        continue;
      }
      output.add(
        CafeFace(
          [p, q, r],
          tintAt?.call((p + q + r) * (1 / 3) - base, normal.normalized) ?? tint,
          layer: layer,
          part: part,
          modelMaterial: true,
          doubleSided: doubleSided,
          target: _target,
          textureCoordinates: [mesh.uv[a], mesh.uv[b], mesh.uv[c]],
          vertexNormals: [normals[a], normals[b], normals[c]],
        ),
      );
    }
    return true;
  }
}
