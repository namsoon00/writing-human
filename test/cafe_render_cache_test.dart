import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_world.dart';

const camera = CafeCamera(position: CafePoint(0, 0, 0), pitch: 0);
const size = ui.Size(120, 180);
CafeFace panel(ui.Color color, {double z = -2}) => CafeFace(
  [
    CafePoint(-1, -1, z),
    CafePoint(1, -1, z),
    CafePoint(1, 1, z),
    CafePoint(-1, 1, z),
  ],
  color,
  unlit: true,
);
CafeWorld fixture() {
  final world = CafeWorld();
  world.faces.clear();
  world.pendantLights.clear();
  return world;
}

Future<Uint8List> pixels(CafeRenderer painter) async {
  final recorder = ui.PictureRecorder();
  painter.paint(ui.Canvas(recorder), size);
  final picture = recorder.endRecording();
  final image = await picture.toImage(size.width.toInt(), size.height.toInt());
  try {
    return Uint8List.fromList(
      (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!.buffer.asUint8List(),
    );
  } finally {
    image.dispose();
    picture.dispose();
  }
}

void main() {
  test('Reduced geometry keeps the walkable rooms and desk picking intact', () {
    final regular = CafeWorld();
    final compact = CafeWorld(reducedDetail: true);
    for (final (a, b) in [
      (regular, compact),
      (regular.linkedWorld, compact.linkedWorld),
    ]) {
      expect(b.faces.length, lessThan(a.faces.length * .84));
      expect(b.obstacles, orderedEquals(a.obstacles));
      expect(b.objects.keys, orderedEquals(a.objects.keys));
      expect(b.validateLayout(), a.validateLayout());
    }
    const id = 'desk.window.book';
    final target = regular.objects[id]!.pivot + const CafePoint(0, .03, 0);
    final eye = CafeCamera(
      position: target + const CafePoint(0, .44, .34),
      pitch: -.91,
    );
    final point = CafeRenderer.project(target, eye, size)!;
    expect(CafeRenderer.pick(point, eye, size, regular)?.objectId, id);
    expect(CafeRenderer.pick(point, eye, size, compact)?.objectId, id);
  });

  test('Walking into plant detail reuses the static scene tree', () {
    final garden = CafeWorld().linkedWorld;
    final timings = <CafeRenderTiming>[];
    const x = 3.25, treeZ = -2.05;
    for (final distance in [4.54, 4.46, 4.54]) {
      final recorder = ui.PictureRecorder();
      CafeRenderer(
        world: garden,
        camera: CafeCamera(position: CafePoint(x, 1.62, treeZ + distance)),
        onTiming: timings.add,
      ).paint(ui.Canvas(recorder), size);
      recorder.endRecording().dispose();
    }
    expect(
      timings
          .where((sample) => sample.courtyard)
          .map((sample) => sample.cacheHit),
      [false, true, true],
    );
  });

  test('Small painted plants keep their bounds and UVs with fewer patches', () {
    final yard = CafeWorld(courtyard: true, reducedDetail: true);
    for (final plant in [
      const CafePlant(CafePoint(0, 0, -32), 1.7, 2.2, CafeSurface.tree),
      const CafePlant(CafePoint(0, 0, -12), .45, .36, CafeSurface.flowers),
    ]) {
      final full = yard.plantFaces(
        camera,
        source: [plant],
        reducedDetail: true,
      );
      final simple = yard.plantFaces(
        camera,
        source: [plant],
        reducedDetail: true,
        canvasFocalLength: 400,
      );
      expect(full.length, greaterThan(1));
      final face = simple.single;
      expect(face.color, full.first.color);
      expect(face.surface, plant.surface);
      expect(face.textureCoordinates!.toSet(), {
        ui.Offset.zero,
        const ui.Offset(0, 1),
        const ui.Offset(1, 0),
        const ui.Offset(1, 1),
      });
      expect(
        full
            .expand((face) => face.points)
            .map((point) => (point.x, point.y, point.z)),
        containsAll(face.points.map((point) => (point.x, point.y, point.z))),
      );
    }
  });

  test('The distant interior keeps furnished positions and finishes', () {
    const desk = 'desk.window.table';
    const book = 'desk.window.book';
    final room = CafeWorld(
      reducedDetail: true,
      deskBookmark: true,
      space: const CafeSpace(
        poses: {
          desk: CafePose(x: .15, z: .10, turn: .3),
          book: CafePose(x: .01, z: -.01, turn: -.15),
        },
        finishes: {book: 1},
      ),
    );
    final distant = room.distantInterior;
    expect(distant.faces.length, lessThan(room.faces.length * .85));
    expect(distant.objects.keys, orderedEquals(room.objects.keys));
    expect(distant.pendantLights.length, room.pendantLights.length);
    expect(distant.pendantGains, room.pendantGains);
    for (final id in [desk, book]) {
      final p = distant.objects[id]!.pivot;
      final q = room.objects[id]!.pivot;
      expect((p - q).length, 0);
      expect(distant.objects[id]!.yaw, room.objects[id]!.yaw);
    }
    final full = room.facesForObject(book);
    final compact = distant.facesForObject(book);
    expect(compact.length, lessThan(full.length));
    expect(compact.any((face) => face.part == 'ritual.print'), isTrue);
    expect(compact.any((face) => face.part == 'desk.bookmark'), isTrue);
    expect(
      compact
          .where((face) => face.surface == CafeSurface.cord)
          .map((face) => face.materialTint)
          .toSet(),
      full
          .where((face) => face.surface == CafeSurface.cord)
          .map((face) => face.materialTint)
          .toSet(),
    );
  });

  test(
    'The opening restores nearby detail and reuses the distant interior',
    () {
      final yard = CafeWorld(courtyard: true, reducedDetail: true);
      const far = CafeCamera(position: CafePoint(0, 1.62, -.5), yaw: math.pi);
      const near = CafeCamera(position: CafePoint(0, 1.62, 2.5), yaw: math.pi);
      CafeRenderTiming interior(CafeCamera view, {bool mobile = true}) {
        final timings = <CafeRenderTiming>[];
        final recorder = ui.PictureRecorder();
        CafeRenderer(
          world: yard,
          camera: view,
          reducedDetail: mobile,
          onTiming: timings.add,
        ).paint(ui.Canvas(recorder), const ui.Size(390, 844));
        recorder.endRecording().dispose();
        return timings.singleWhere((sample) => !sample.courtyard);
      }

      final compact = interior(far);
      expect(
        compact.visibleFaces,
        lessThan(interior(far, mobile: false).visibleFaces),
      );
      expect(
        interior(near).visibleFaces,
        interior(near, mobile: false).visibleFaces,
      );
      final distantAgain = interior(far);
      expect(distantAgain.cacheHit, isTrue);
      expect(distantAgain.visibleFaces, compact.visibleFaces);
    },
  );

  testWidgets(
    'Distant plant replacement remains visible and restores solids when approached',
    (tester) async {
      await tester.runAsync(() async {
        final world = CafeWorld(courtyard: true);
        world.faces.clear();
        world.plants.clear();
        world.objects.clear();
        world.pendantLights.clear();
        const id = 'garden.tree.probe';
        world.objects[id] = CafeObject(
          id,
          'tree',
          CafeObjectKind.garden,
          const CafePoint(0, -1, -8),
        );
        final solid = CafeFace(
          const [
            CafePoint(-1, -1, -8),
            CafePoint(1, -1, -8),
            CafePoint(1, 1, -8),
            CafePoint(-1, 1, -8),
          ],
          const ui.Color(0xffff0000),
          objectId: id,
          unlit: true,
        );
        world.faces.add(solid);
        final recorder = ui.PictureRecorder();
        ui.Canvas(
          recorder,
        ).drawColor(const ui.Color(0xff247a36), ui.BlendMode.src);
        final picture = recorder.endRecording();
        final texture = await picture.toImage(8, 8);
        try {
          Future<Uint8List> render(
            CafeCamera eye, {
            bool reduced = false,
            void Function(CafeRenderTiming)? timing,
          }) => pixels(
            CafeRenderer(
              world: world,
              camera: eye,
              tree: texture,
              allowPortal: false,
              reducedDetail: reduced,
              onTiming: timing,
            ),
          );
          final waiting = await pixels(
            CafeRenderer(world: world, camera: camera, allowPortal: false),
          );
          final waitingCenter = (90 * 120 + 60) * 4;
          expect(
            waiting[waitingCenter + 1],
            greaterThan(waiting[waitingCenter]),
            reason:
                'Loading must not expand distant detailed solids or leave a blank plant',
          );
          final far = await render(camera);
          final center = (90 * 120 + 60) * 4;
          expect(far[center + 1], greaterThan(far[center]));
          expect(await render(camera), far);
          const near = CafeCamera(position: CafePoint(0, 0, -5), pitch: 0);
          final approached = await render(near);
          expect(approached[center], greaterThan(approached[center + 1]));
          expect(await render(camera), far);
          expect(world.faces.single, same(solid));
        } finally {
          texture.dispose();
          picture.dispose();
        }
      });
    },
  );

  testWidgets('Reuse static geometry and invalidate replacement faces', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final world = fixture()..faces.add(panel(const ui.Color(0xffff0000)));
      final hits = <bool>[];
      Future<Uint8List> render() => pixels(
        CafeRenderer(
          world: world,
          camera: camera,
          allowPortal: false,
          onTiming: (t) => hits.add(t.cacheHit),
        ),
      );
      final red = await render();
      expect(await render(), red);
      expect(hits, [false, true]);
      world.faces[0] = panel(const ui.Color(0xff0000ff));
      final blue = await render();
      expect(hits.last, isFalse);
      expect(blue, isNot(red));
      expect(await render(), blue);
      world.faces.clear();
      expect(await render(), isNot(blue));
      expect(hits.last, isFalse);
    });
  });

  testWidgets(
    'Cached cuts retain colour, transparency and near-plane ordering',
    (tester) async {
      await tester.runAsync(() async {
        final world = fixture()
          ..faces.addAll([
            panel(const ui.Color(0xffab4115)),
            CafeFace(
              const [
                CafePoint(-.7, -.6, -1),
                CafePoint(.7, -.6, -3),
                CafePoint(.7, .6, -3),
                CafePoint(-.7, .6, -1),
              ],
              const ui.Color(0xff287c65),
              unlit: true,
            ),
            panel(const ui.Color(0x556f87c0), z: -.8),
          ]);
        for (final eye in [
          camera,
          const CafeCamera(
            position: CafePoint(.35, .1, -.74),
            yaw: -.2,
            pitch: .02,
          ),
        ]) {
          final reference = await pixels(
            CafeRenderer(
              world: world,
              camera: eye,
              cacheGeometry: false,
              allowPortal: false,
            ),
          );
          final cached = await pixels(
            CafeRenderer(world: world, camera: eye, allowPortal: false),
          );
          // Shared triangle edges can differ by an 8-bit blend rounding step.
          var differing = 0;
          for (var i = 0; i < cached.length; i++) {
            if ((cached[i] - reference[i]).abs() > 2) differing++;
          }
          expect(differing / cached.length, lessThan(.008));
          expect(
            await pixels(
              CafeRenderer(world: world, camera: eye, allowPortal: false),
            ),
            cached,
          );
        }
      });
    },
  );

  testWidgets('A full vertex batch preserves the rest of the surface', (
    tester,
  ) async {
    await tester.runAsync(() async {
      const ground = ui.Color(0xff287c65);
      final world = fixture();
      for (var row = 0; row < 34; row++) {
        for (var column = 0; column < 34; column++) {
          final x = (column - 17) * .05;
          final y = (row - 17) * .05;
          world.faces.add(
            CafeFace(
              [
                CafePoint(x, y, -2),
                CafePoint(x + .05, y, -2),
                CafePoint(x + .05, y + .05, -2),
                CafePoint(x, y + .05, -2),
              ],
              ground,
              unlit: true,
            ),
          );
        }
      }
      world.faces.add(panel(const ui.Color(0x6680b4ec), z: -2.5));
      final image = await pixels(
        CafeRenderer(world: world, camera: camera, allowPortal: false),
      );
      for (final (x, y) in [(12, 130), (61, 91), (106, 44)]) {
        final offset = (y * size.width.toInt() + x) * 4;
        expect(image.sublist(offset, offset + 4), [40, 124, 101, 255]);
      }
    });
  });

  testWidgets('Loading a plant image rebuilds the cached dynamic order', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final world = fixture();
      world.plants.clear();
      world.plants.add(
        const CafePlant(CafePoint(0, -1, -2), 2, 2, CafeSurface.tree),
      );
      final empty = await pixels(
        CafeRenderer(world: world, camera: camera, allowPortal: false),
      );
      final recorder = ui.PictureRecorder();
      ui.Canvas(
        recorder,
      ).drawColor(const ui.Color(0xff247a36), ui.BlendMode.src);
      final picture = recorder.endRecording();
      final texture = await picture.toImage(8, 8);
      try {
        final loaded = await pixels(
          CafeRenderer(
            world: world,
            camera: camera,
            tree: texture,
            allowPortal: false,
          ),
        );
        final center = (90 * 120 + 60) * 4;
        expect(loaded, isNot(empty));
        expect(loaded[center + 1], greaterThan(loaded[center]));
        expect(
          await pixels(
            CafeRenderer(
              world: world,
              camera: camera,
              tree: texture,
              allowPortal: false,
            ),
          ),
          loaded,
        );
        expect(
          await pixels(
            CafeRenderer(world: world, camera: camera, allowPortal: false),
          ),
          empty,
        );
      } finally {
        texture.dispose();
        picture.dispose();
      }
    });
  });

  testWidgets(
    'Moving geometry still crosses behind and in front of a cached wall',
    (tester) async {
      await tester.runAsync(() async {
        final world = fixture()..faces.add(panel(const ui.Color(0xff0000ff)));
        Future<Uint8List> frame(double z) => pixels(
          CafeRenderer(
            world: world,
            camera: camera,
            allowPortal: false,
            avatar: [panel(const ui.Color(0xffff0000), z: z)],
          ),
        );
        final behind = await frame(-3);
        final ahead = await frame(-1);
        final center = (90 * 120 + 60) * 4;
        expect(behind[center], 0);
        expect(behind[center + 2], 255);
        expect(ahead[center], 255);
        expect(ahead[center + 2], 0);
        expect(await frame(-3), behind);
      });
    },
  );

  testWidgets('Turning keeps moving geometry outside the static bounds', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final world = fixture()..faces.add(panel(const ui.Color(0xff0000ff)));
      final moving = CafeFace(
        const [
          CafePoint(6, -1, -1),
          CafePoint(6, -1, 1),
          CafePoint(6, 1, 1),
          CafePoint(6, 1, -1),
        ],
        const ui.Color(0xffff0000),
        unlit: true,
      );
      Future<Uint8List> render(CafeCamera eye) => pixels(
        CafeRenderer(
          world: world,
          camera: eye,
          avatar: [moving],
          allowPortal: false,
        ),
      );
      const towardMoving = CafeCamera(
        position: CafePoint(0, 0, 0),
        yaw: 1.5707963267948966,
        pitch: 0,
      );
      final center = (90 * 120 + 60) * 4;
      for (final (eye, expected) in [
        (camera, [0, 0, 255, 255]),
        (towardMoving, [255, 0, 0, 255]),
        (camera, [0, 0, 255, 255]),
      ]) {
        final image = await render(eye);
        expect(image.sublist(center, center + 4), expected);
      }
    });
  });

  testWidgets(
    'Static projection reuse does not freeze changing light or textures',
    (tester) async {
      await tester.runAsync(() async {
        final world = fixture()
          ..faces.add(
            CafeFace(
              const [
                CafePoint(-1, -1, -2),
                CafePoint(1, -1, -2),
                CafePoint(1, 1, -2),
                CafePoint(-1, 1, -2),
              ],
              CafeWorld.oak,
              surface: CafeSurface.oak,
            ),
          );
        final textureRecorder = ui.PictureRecorder();
        ui.Canvas(
          textureRecorder,
        ).drawColor(const ui.Color(0xffc8a36c), ui.BlendMode.src);
        final picture = textureRecorder.endRecording();
        final texture = await picture.toImage(8, 8);
        try {
          final plain = await pixels(
            CafeRenderer(world: world, camera: camera, allowPortal: false),
          );
          final textured = await pixels(
            CafeRenderer(
              world: world,
              camera: camera,
              wood: texture,
              allowPortal: false,
            ),
          );
          expect(textured, isNot(plain));
          final dusk = await pixels(
            CafeRenderer(
              world: world,
              camera: camera,
              wood: texture,
              lightTime: 360,
              allowPortal: false,
            ),
          );
          expect(dusk, isNot(textured));
          final reference = await pixels(
            CafeRenderer(
              world: world,
              camera: camera,
              wood: texture,
              lightTime: 360,
              cacheGeometry: false,
              allowPortal: false,
            ),
          );
          expect(dusk, reference);
          expect(
            await pixels(
              CafeRenderer(
                world: world,
                camera: camera,
                wood: texture,
                allowPortal: false,
              ),
            ),
            textured,
          );
        } finally {
          texture.dispose();
          picture.dispose();
        }
      });
    },
  );
}
