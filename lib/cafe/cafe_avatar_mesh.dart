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
  // Draw the original hand skin and fingers in the first-person pass.
  // The sleeves are connected to the solved wrists; the head and seated
  // body remain part of the character used in the other view.
  late final List<double> _handWeight = List.generate(positions.length, (i) {
    var weight = 0.0;
    for (var slot = i * 4; slot < i * 4 + 4; slot++) {
      if (names[joints[slot]].contains('Hand')) weight += weights[slot];
    }
    return weight;
  });
  Uint16List _viewHands(Uint16List source) {
    final result = <int>[];
    for (var i = 0; i < source.length; i += 3) {
      final a = source[i], b = source[i + 1], c = source[i + 2];
      if (_handWeight[a] > .22 &&
          _handWeight[b] > .22 &&
          _handWeight[c] > .22 &&
          _handWeight[a] + _handWeight[b] + _handWeight[c] > 1.85) {
        result.addAll([a, b, c]);
      }
    }
    return Uint16List.fromList(result);
  }

  late final firstPersonIndices = _viewHands(indices);
  late final compactFirstPersonIndices = _viewHands(compactIndices);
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
