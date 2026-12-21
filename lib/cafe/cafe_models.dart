import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart';

import 'cafe_camera.dart';
import 'cafe_avatar_mesh.dart';

enum CafeModel {
  table,
  chair,
  penHolder,
  deskLamp,
  bookshelf,
  gardenPavilion,
  gardenWall,
  stoneLantern,
  stonePagoda,
  pathStone,
  pondRock,
  budVase,
  sideboard,
  kettle,
  teapot,
  cafeRoof,
  windowFrame,
  hydrangea,
  openNotebook,
  closedBook,
  fountainPen,
  pencil,
  hexPen,
  smoothPen,
  gelPen,
  lightPen,
  teaCup,
  infusionPot,
  teapotLid,
  saucer,
  wasteBowl,
  teaTray,
  cardStand,
  pictureFrame,
  pendantShade,
  wallSconce,
  loungeChair,
  sideTable,
  gardenBench,
  meditationMat,
  shoeRack,
  gardenLantern,
  rinseBasin,
  stoneTable,
  pottedPlant,
  greenTree,
  blossomTree,
  daisy,
  reedClump,
  mapleTree,
  pebble,
  goldfish,
  lilyPad,
  wateringCan,
  gardenBell,
  teaTin,
  sourceCard,
  floralSprig,
  washStand,
  seatPad,
  leafDish,
  gardenGate,
  musicBox,
  winterTree,
  pineTree,
  ornamentalGrass,
  gardenSlipper,
  trailSign,
  penHolderOak,
  penHolderCeladon,
  kettleCeladon,
  infusionPotCeladon,
  teapotLidCeladon,
  teaCupCeladon,
  saucerCeladon,
  wasteBowlCeladon,
  leafDishCeladon,
  kettleChestnut,
  infusionPotChestnut,
  teapotLidChestnut,
  teaCupChestnut,
  saucerChestnut,
  wasteBowlChestnut,
  leafDishChestnut,
  deskClosedBook,
  deskTable,
  notebookCoverBrown,
  notebookCoverIvory,
  notebookCoverBlue,
  notebookPaperCotton,
  notebookPaperWarm,
  notebookPaperGray,
  notebookPaperCream,
  notebookRibbonBrown,
  notebookRibbonIvory,
  notebookRibbonBlue,
}

/// The build-time Meshy conversion packs all static props into one atlas.
/// Interaction, lights and collision stay with the existing room objects.
final class CafeModels {
  const CafeModels.empty()
    : meshes = const {},
      texture = null,
      avatars = const [];
  const CafeModels._(this.meshes, this.texture, this.avatars);

  final Map<CafeModel, CafeModelMesh> meshes;
  final Image? texture;
  final List<CafeAvatarMesh> avatars;

  static Future<CafeModels>? _loading;
  static Future<CafeModels>? _loadingWithAvatars;

  static Future<CafeModels> load({bool includeAvatars = true}) {
    final room = _loading ??= _load();
    if (!includeAvatars) return room;
    return _loadingWithAvatars ??= _loadWithAvatars(room);
  }

  static Future<CafeModels> _loadWithAvatars(Future<CafeModels> room) async {
    try {
      final models = await room;
      final avatars = await Future.wait([
        CafeAvatarMesh.load('man'),
        CafeAvatarMesh.load('woman'),
      ]);
      return CafeModels._(models.meshes, models.texture, avatars);
    } catch (_) {
      _loadingWithAvatars = null;
      rethrow;
    }
  }

  static Future<CafeModels> _load() async {
    try {
      const folder = 'assets/cafe_models';
      final meshes = _decode(await rootBundle.load('$folder/geometry-v3.bin'));
      final data = await rootBundle.load('$folder/atlas-v3.webp');
      final codec = await instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      try {
        final frame = await codec.getNextFrame();
        return CafeModels._(meshes, frame.image, const []);
      } finally {
        codec.dispose();
      }
    } catch (_) {
      _loading = null;
      rethrow;
    }
  }

  // Version, count, then each ASCII key followed by positions, normals,
  // atlas UVs and triangle indices, all quantized little-endian 16-bit.
  static Map<CafeModel, CafeModelMesh> _decode(ByteData bytes) {
    if (bytes.getUint32(0) != 0x43464d31) {
      throw const FormatException('Unsupported cafe model bundle');
    }
    var offset = 4;
    int unsigned() {
      final value = bytes.getUint16(offset, Endian.little);
      offset += 2;
      return value;
    }

    double signed() {
      final value = bytes.getInt16(offset, Endian.little);
      offset += 2;
      return value / 32767;
    }

    final count = unsigned();
    final models = <CafeModel, CafeModelMesh>{};
    for (var model = 0; model < count; model++) {
      final nameLength = bytes.getUint8(offset++);
      final vertices = unsigned();
      final triangles = unsigned();
      final name = String.fromCharCodes([
        for (var i = 0; i < nameLength; i++) bytes.getUint8(offset++),
      ]);
      final kind = CafeModel.values.byName(name);
      final positions = List.generate(
        vertices,
        (_) => CafePoint(signed(), signed(), signed()),
        growable: false,
      );
      final normals = List.generate(
        vertices,
        (_) => CafePoint(signed(), signed(), signed()),
        growable: false,
      );
      final uv = List.generate(
        vertices,
        (_) => Offset(unsigned() / 65535, unsigned() / 65535),
        growable: false,
      );
      final indices = Uint16List(triangles * 3);
      for (var i = 0; i < indices.length; i++) {
        indices[i] = unsigned();
      }
      models[kind] = CafeModelMesh._(positions, normals, uv, indices);
    }
    if (offset != bytes.lengthInBytes ||
        models.length != CafeModel.values.length) {
      throw const FormatException('Incomplete cafe model bundle');
    }
    return models;
  }
}

final class CafeModelMesh {
  const CafeModelMesh._(this.positions, this.normals, this.uv, this.indices);

  final Uint16List indices;
  final List<CafePoint> positions, normals;
  final List<Offset> uv;
}
