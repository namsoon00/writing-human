import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart';

import 'cafe_camera.dart';

/// Meshy's bind mesh, joint positions and four skin weights per vertex.
final class CafeAvatarMesh {
  CafeAvatarMesh._(
    this.name,
    this.positions,
    this.normals,
    this.uv,
    this.weights,
    this.joints,
    this.indices,
    this.compactIndices,
    this.names,
    this.bones,
    this.texture,
  );
  final String name;
  final List<CafePoint> positions, normals, bones;
  final List<Offset> uv;
  final Float32List weights;
  final Uint8List joints;
  final Uint16List indices, compactIndices;
  late final List<int> compactVertices = compactIndices.toSet().toList(
    growable: false,
  );
  // Keep the original skinned hands, fingers and lap. The connected knit sleeves
  // are constructed along the same elbow and wrist positions for close views.
  late final List<double> _armWeight = List.generate(positions.length, (i) {
    var weight = 0.0;
    for (var slot = i * 4; slot < i * 4 + 4; slot++) {
      final name = names[joints[slot]];
      if (name.contains('Hand') || name.endsWith('Leg')) {
        weight += weights[slot];
      }
    }
    return weight;
  });
  Uint16List _viewArms(Uint16List source) {
    final arm = <int>[];
    for (var i = 0; i < source.length; i += 3) {
      final a = _armWeight[source[i]];
      final b = _armWeight[source[i + 1]];
      final c = _armWeight[source[i + 2]];
      if (a > .22 && b > .22 && c > .22 && a + b + c > 1.85) {
        arm.addAll(source.sublist(i, i + 3));
      }
    }
    return Uint16List.fromList(arm);
  }

  late final firstPersonIndices = _viewArms(indices);
  late final compactFirstPersonIndices = _viewArms(compactIndices);
  late final firstPersonVertices = firstPersonIndices.toSet().toList(
    growable: false,
  );
  late final compactFirstPersonVertices = compactFirstPersonIndices
      .toSet()
      .toList(growable: false);
  final List<String> names;
  final Image texture;
  late final Map<String, int> boneIndices = {
    for (var i = 0; i < names.length; i++) names[i]: i,
  };
  CafePoint bone(String name) => bones[boneIndices[name]!];

  static Future<CafeAvatarMesh> load(String name) async {
    final prefix = 'assets/cafe_models/avatar-$name-v1';
    final data = await rootBundle.load('$prefix.bin');
    if (data.getUint32(0) != 0x43415631) {
      throw const FormatException('Unsupported cafe avatar mesh');
    }
    final vertexCount = data.getUint32(4, Endian.little);
    final indexCount = data.getUint32(8, Endian.little);
    final boneCount = data.getUint32(12, Endian.little);
    var offset = 16;
    double number() {
      final value = data.getFloat32(offset, Endian.little);
      offset += 4;
      return value;
    }

    CafePoint point() => CafePoint(number(), number(), number());
    final names = <String>[], bones = <CafePoint>[];
    for (var i = 0; i < boneCount; i++) {
      final length = data.getUint8(offset++);
      names.add(
        ascii.decode(
          data.buffer.asUint8List(data.offsetInBytes + offset, length),
        ),
      );
      offset += length;
      bones.add(point());
    }
    final positions = List.generate(vertexCount, (_) => point());
    final normals = List.generate(vertexCount, (_) => point());
    final uv = List.generate(vertexCount, (_) => Offset(number(), number()));
    final weights = Float32List.fromList(
      List.generate(vertexCount * 4, (_) => number()),
    );
    final joints = Uint8List.fromList(
      data.buffer.asUint8List(data.offsetInBytes + offset, vertexCount * 4),
    );
    offset += vertexCount * 4;
    final indices = Uint16List(indexCount);
    for (var i = 0; i < indexCount; i++) {
      indices[i] = data.getUint16(offset, Endian.little);
      offset += 2;
    }
    var compactIndices = indices;
    if (offset < data.lengthInBytes) {
      final count = data.getUint32(offset, Endian.little);
      offset += 4;
      compactIndices = Uint16List(count);
      for (var i = 0; i < count; i++) {
        compactIndices[i] = data.getUint16(offset, Endian.little);
        offset += 2;
      }
    }
    if (offset != data.lengthInBytes) {
      throw const FormatException('Invalid cafe avatar mesh');
    }
    final pixels = await rootBundle.load('$prefix.webp');
    final codec = await instantiateImageCodec(
      pixels.buffer.asUint8List(pixels.offsetInBytes, pixels.lengthInBytes),
    );
    try {
      final image = (await codec.getNextFrame()).image;
      return CafeAvatarMesh._(
        name,
        positions,
        normals,
        uv,
        weights,
        joints,
        indices,
        compactIndices,
        names,
        bones,
        image,
      );
    } finally {
      codec.dispose();
    }
  }
}
