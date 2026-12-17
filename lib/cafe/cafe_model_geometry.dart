part of 'cafe_world.dart';

extension CafeModelGeometry on CafeWorld {
  /// [base] is the floor or furnishing contact point. Normalized vertical
  /// alignment can keep the tabletop, chair seat or mat at its gameplay level
  /// even when the imported object's feet or post heights differ slightly.
  bool _model(
    CafeModel model,
    CafePoint base,
    CafePoint size, {
    double turn = 0,
    int layer = 2,
    Color tint = const Color(0xffffffff),
    double Function(double)? heightAt,
    bool Function(CafePoint center, CafePoint normal)? include,
  }) {
    final mesh = models.meshes[model];
    if (mesh == null) return false;
    final sine = math.sin(turn), cosine = math.cos(turn);
    CafePoint rotate(double x, double y, double z) =>
        CafePoint(x * cosine - z * sine, y, x * sine + z * cosine);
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
    final part = 'model.${model.name}';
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
      final tabletop =
          model == CafeModel.table &&
          normal.normalized.y > .90 &&
          (p.y + q.y + r.y) / 3 > base.y + size.y * .97;
      faces.add(
        CafeFace(
          [p, q, r],
          tabletop ? const Color(0xffa5784d) : tint,
          layer: layer,
          part: part,
          target: _target,
          surface: tabletop ? CafeSurface.oak : CafeSurface.plain,
          materialTint: tabletop
              ? Color.from(
                  alpha: 1,
                  red: tint.r * .76,
                  green: tint.g * .80,
                  blue: tint.b * .80,
                )
              : tint,
          grain: CafeGrain.z,
          textureCoordinates: tabletop
              ? null
              : [mesh.uv[a], mesh.uv[b], mesh.uv[c]],
          vertexNormals: [normals[a], normals[b], normals[c]],
        ),
      );
    }
    return true;
  }
}
