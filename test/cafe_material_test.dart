import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_materials.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_watercolor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Long grain follows a table top and its upright legs without collapsing',
    () {
      CafeFace face(CafeGrain grain, List<CafePoint> points) => CafeFace(
        points,
        CafeWorld.oak,
        surface: CafeSurface.oak,
        grain: grain,
      );
      final top = face(CafeGrain.z, const [
        CafePoint(0, .75, 1),
        CafePoint(1, .75, 1),
        CafePoint(1, .75, 0),
        CafePoint(0, .75, 0),
      ]);
      final leg = face(CafeGrain.y, const [
        CafePoint(0, 0, 0),
        CafePoint(.05, 0, 0),
        CafePoint(.05, .7, 0),
        CafePoint(0, .7, 0),
      ]);
      for (final mesh in [top, leg]) {
        final uv = mesh.points
            .map((p) => CafeRenderer.materialUv(mesh, p))
            .toList();
        expect(uv.map((p) => p.dx).toSet().length, greaterThan(1));
        expect(uv.map((p) => p.dy).toSet().length, greaterThan(1));
      }
      expect(
        CafeRenderer.materialUv(top, top.points[0]).dx,
        CafeRenderer.materialUv(top, top.points[3]).dx,
      );
      expect(
        CafeRenderer.materialUv(leg, leg.points[0]).dx,
        CafeRenderer.materialUv(leg, leg.points[3]).dx,
      );
    },
  );

  test(
    'Framed wall art stays visible from straight and oblique first-person views',
    () async {
      final world = CafeWorld(), art = await CafeMaterials.artwork();
      try {
        final fixture = world.objects['frame.entry.botanical']!;
        final target = fixture.pivot;
        for (final dx in [0.0, .62]) {
          final camera = CafeCamera(
            position: target + CafePoint(dx, -.08, -1.45),
            yaw: math.atan2(-dx, -1.45),
            pitch: .055,
          );
          const size = ui.Size(800, 600);
          final recorder = ui.PictureRecorder();
          CafeRenderer(
            world: world,
            camera: camera,
            artwork: art,
          ).paint(ui.Canvas(recorder), size);
          final picture = recorder.endRecording();
          final image = await picture.toImage(800, 600);
          try {
            final pixels = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!.buffer.asUint8List();
            final touches = <int>[];
            for (final face
                in world
                    .facesForObject(fixture.id)
                    .where((face) => face.surface == CafeSurface.artwork)) {
              final point = CafeRenderer.project(face.center, camera, size)!;
              final i = (point.dy.round() * 800 + point.dx.round()) * 4;
              touches.add(pixels[i] + pixels[i + 1] + pixels[i + 2]);
            }
            touches.sort();
            expect(touches, isNotEmpty);
            expect(touches.last - touches.first, greaterThan(35));
          } finally {
            image.dispose();
            picture.dispose();
          }
        }
      } finally {
        art.dispose();
      }
    },
  );

  test(
    'Tabletop does not paint across the seated notebook, pencil or cup',
    () async {
      final world = CafeWorld(
        space: const CafeSpace().withAmount('desk.window.cup', 3),
      );
      final camera = world.seatedCamera(CafeSeat.window);
      final pencil = world.objects['desk.window.pen']!.pivot;
      final notebook = world.objects['desk.window.book']!.pivot;
      final cup = world.objects['desk.window.cup']!.pivot;
      const size = ui.Size(1000, 800);
      final recorder = ui.PictureRecorder();
      CafeRenderer(
        world: world,
        camera: camera,
      ).paint(ui.Canvas(recorder), size);
      final picture = recorder.endRecording();
      final image = await picture.toImage(1000, 800);
      try {
        final pixels = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!.buffer.asUint8List();
        int brightness(CafePoint point) {
          final p = CafeRenderer.project(point, camera, size)!;
          final x = p.dx.round(), y = p.dy.round();
          expect(x, inInclusiveRange(1, 998));
          expect(y, inInclusiveRange(1, 798));
          final i = (y * 1000 + x) * 4;
          return pixels[i] + pixels[i + 1] + pixels[i + 2];
        }

        // At the pencil's rotated midpoint the pencil, not the table, is picked.
        final spot = CafeRenderer.project(
          pencil + const CafePoint(0, .006, 0),
          camera,
          size,
        )!;
        expect(
          CafeRenderer.pick(spot, camera, size, world)?.objectId,
          'desk.window.pen',
        );
        final paper = notebook + const CafePoint(.09, .026, .06);
        expect(brightness(paper), greaterThan(525));
        final rim = brightness(cup + const CafePoint(.047, .100, 0));
        final tea = brightness(cup + const CafePoint(0, .100, 0));
        expect(
          rim,
          greaterThan(480),
          reason: 'ceramic rim must remain visible',
        );
        expect(
          tea,
          lessThan(rim - 90),
          reason: 'tea must be visible below the hollow rim',
        );
      } finally {
        image.dispose();
        picture.dispose();
      }
    },
  );
  test(
    'A charcoal chair remains visibly different with a real timber shader',
    () async {
      const id = 'desk.window.chair', size = ui.Size(240, 240);
      final worlds = [
        CafeWorld(),
        CafeWorld(space: const CafeSpace(finishes: {id: 2})),
      ];
      final wood = await CafeWatercolor.wood(walnut: true);
      final camera = CafeCamera(
        position:
            worlds.first.objects[id]!.pivot + const CafePoint(.55, 1.10, .8),
        yaw: -.602,
        pitch: -.45,
      );
      final pixels = <List<int>>[];
      try {
        for (final world in worlds) {
          world.faces.removeWhere(
            (f) => f.objectId != id || f.surface != CafeSurface.walnut,
          );
          final recorder = ui.PictureRecorder();
          CafeRenderer(
            world: world,
            camera: camera,
            walnut: wood,
            allowPortal: false,
          ).paint(ui.Canvas(recorder), size);
          final picture = recorder.endRecording();
          final image = await picture.toImage(240, 240);
          try {
            pixels.add(
              (await image.toByteData(
                format: ui.ImageByteFormat.rawRgba,
              ))!.buffer.asUint8List(),
            );
          } finally {
            image.dispose();
            picture.dispose();
          }
        }
        var before = 0, after = 0, samples = 0;
        for (var y = 18; y < 222; y += 3) {
          for (var x = 18; x < 222; x += 3) {
            final hit = CafeRenderer.pick(
              ui.Offset(x.toDouble(), y.toDouble()),
              camera,
              size,
              worlds.first,
            );
            if (hit?.objectId != id) continue;
            final index = (y * 240 + x) * 4;
            for (var c = 0; c < 3; c++) {
              before += pixels[0][index + c];
              after += pixels[1][index + c];
            }
            samples++;
          }
        }
        expect(samples, greaterThan(30));
        expect(
          after,
          lessThan(before * .86),
          reason:
              'The third finish must tint the timber texture as well as the untextured model.',
        );
      } finally {
        wood.dispose();
      }
    },
  );
}
