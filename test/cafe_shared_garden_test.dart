import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_yard.dart';
import 'package:writing_human/cafe/cafe_world.dart';

Future<ui.Image> render(
  CafeWorld world,
  CafeCamera camera,
  double time, {
  bool portal = true,
}) async {
  final recorder = ui.PictureRecorder();
  CafeRenderer(
    world: world,
    camera: camera,
    time: time,
    allowPortal: portal,
  ).paint(ui.Canvas(recorder), const ui.Size(800, 600));
  final picture = recorder.endRecording();
  final image = await picture.toImage(800, 600);
  picture.dispose();
  return image;
}

void main() {
  test(
    'The skyline is shared by the window and yard, outside its walking bounds',
    () {
      final room = CafeWorld();
      final yard = room.linkedWorld;
      final buildings = yard.faces.where((f) => f.part == 'city.building');
      expect(buildings, isNotEmpty);
      expect(
        buildings.every(
          (f) => f.points.every(
            (point) => !CafeYard.bounds.contains(Offset(point.x, point.z)),
          ),
        ),
        isTrue,
      );
      expect(yard.faces.any((f) => f.part == 'city.window'), isTrue);
      expect(yard.linkedWorld, same(room));
      expect(room.validateLayout(), isNull);
      expect(yard.validateLayout(), isNull);
    },
  );

  test(
    'Veranda stones and joints meet on the same plane and keep their grain',
    () {
      final cafe = CafeWorld();
      final yard = cafe.linkedWorld;
      Map<ui.Offset, ui.Color> edge(CafeWorld room) {
        final edge = <ui.Offset, ui.Color>{};
        for (final face in room.faces.where(
          (face) => face.part == CafeWorld.verandaPaving,
        )) {
          expect(face.normal.y, closeTo(1, 1e-10));
          expect(face.surface, CafeSurface.limestone);
          for (final (i, point) in face.points.indexed) {
            expect(room.doorDistance(point), lessThanOrEqualTo(1e-9));
            expect(point.y, inInclusiveRange(0, .025));
            if (room.doorDistance(point).abs() > 1e-9) continue;
            final yardPoint = room.courtyard ? point : room.linkedPoint(point);
            final uv = face.textureCoordinates![i];
            expect(yardPoint.x, closeTo(uv.dx * 1.8, 1e-10));
            expect(yardPoint.z, closeTo(uv.dy * 1.8, 1e-10));
            expect(
              room.verandaLight(point).weight,
              closeTo(
                room.linkedWorld.verandaLight(room.linkedPoint(point)).weight,
                1e-9,
              ),
            );
            edge[ui.Offset(uv.dx, point.y)] = face.color;
          }
        }
        return edge;
      }

      final inside = edge(cafe);
      expect(inside.length, greaterThan(8));
      expect(edge(yard), inside);
      List<double> widths(String part) =>
          yard.faces
              .where((face) => face.part == part)
              .expand((face) => face.points)
              .where((p) => (p.z - 1.4).abs() < 1e-9)
              .map((p) => p.x)
              .toSet()
              .toList()
            ..sort();
      expect(widths('yard.stone'), [-.675, .675]);
      expect(widths(CafeWorld.verandaPaving), [-.675, .675]);
      const size = ui.Size(390, 810);
      const above = CafeCamera(
        position: CafePoint(.25, 1.62, 2.61),
        pitch: -1.35,
      );
      final paving = CafeRenderer.project(
        const CafePoint(.25, .018, 2.63),
        above,
        size,
      )!;
      final hit = CafeRenderer.pick(paving, above, size, yard);
      expect(hit?.face?.part, CafeWorld.verandaPaving);
      expect(hit?.floor, isTrue);
      expect(
        cafe.clearWalkingSegment(
          const CafePoint(-3.94, 1.62, 0),
          const CafePoint(-4.46, 1.62, 0),
        ),
        isTrue,
      );
    },
  );

  test('The eave and stone landing make one open threshold', () {
    final yard = CafeWorld(courtyard: true);
    final cafe = yard.linkedWorld;
    final landing = yard.faces.where((f) => f.part == CafeWorld.verandaPaving);
    final eave = yard.faces.where((f) => f.part == 'veranda.eave');
    final fascia = eave
        .expand((f) => f.points)
        .map((p) => p.z)
        .reduce((a, b) => a < b ? a : b);
    final edge = landing
        .expand((f) => f.points)
        .where((p) => (p.z - fascia).abs() < 1e-9);
    expect(edge.any((p) => (p.x - 2.30).abs() < 1e-9), isTrue);
    expect(edge.any((p) => (p.x + 2.30).abs() < 1e-9), isTrue);
    expect(cafe.faces.any((f) => f.part == 'veranda.frame'), isTrue);
    expect(cafe.faces.any((f) => f.part == 'veranda.eave'), isFalse);
    for (final offset in [-.35, 0.0, .35]) {
      expect(
        yard.clearWalkingSegment(
          CafePoint(offset, 1.62, 2.77),
          CafePoint(offset, 1.62, 3.35),
        ),
        isTrue,
        reason: 'The opening should stay clear at offset $offset',
      );
    }
  });

  test('Bay light spans the paving and the floor on both sides', () {
    final yard = CafeWorld(courtyard: true);
    final cafe = yard.linkedWorld;
    for (final room in [yard, cafe]) {
      for (final surface in [
        CafeSurface.limestone,
        if (room.courtyard) CafeSurface.gravel,
      ]) {
        expect(
          room.faces.any(
            (face) =>
                face.surface == surface &&
                face.part != CafeWorld.verandaPaving &&
                face.receivesVerandaLight &&
                room.verandaLight(face.center).weight > .5,
          ),
          isTrue,
        );
      }
    }
    for (final x in [0.0, 2.08, 2.8, 4.05]) {
      for (final z in [-1.4, -.2, 1.4, 2.6, 3.2, 3.8, 5.4, 6.5]) {
        final point = CafePoint(x, 0, z);
        final outside = yard.verandaLight(point);
        final inside = cafe.verandaLight(yard.linkedPoint(point));
        expect(outside.weight, closeTo(inside.weight, 1e-9));
        expect(outside.bounce, closeTo(inside.bounce, 1e-9));
      }
    }
    final outsideJoin = yard.verandaLight(const CafePoint(0, 0, 1.4));
    final insideJoin = cafe.verandaLight(const CafePoint(-2.94, 0, 0));
    expect(outsideJoin.weight, inInclusiveRange(.55, .8));
    expect(insideJoin.weight, inInclusiveRange(.55, .8));
    final doorway = yard.verandaLight(const CafePoint(0, 0, 3.2));
    expect(insideJoin.bounce, greaterThan(doorway.bounce));
    expect(doorway.bounce, greaterThan(outsideJoin.bounce));
    expect(
      yard.verandaLight(const CafePoint(2.8, 0, 2.6)).weight,
      inInclusiveRange(.6, .9),
    );
    expect(yard.verandaLight(const CafePoint(0, 0, -1.4)).weight, 0);
    expect(yard.verandaLight(const CafePoint(4.05, 0, 3.2)).weight, 0);
    expect(cafe.verandaLight(const CafePoint(0, 0, 0)).weight, 0);
  });

  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Entering the garden visits the exact world seen through the windows',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      final cafe = c.world, garden = c.world.linkedWorld;
      expect(garden.courtyard, isTrue);
      expect(identical(garden.linkedWorld, cafe), isTrue);
      final eye = CafeCamera.seated(CafeSeat.window);
      final roundTrip = garden.linkedCamera(cafe.linkedCamera(eye));
      expect((roundTrip.position - eye.position).length, lessThan(1e-9));
      expect((roundTrip.forward - eye.forward).length, lessThan(1e-9));
      expect(c.visit(CafeTarget.courtyard), isTrue);
      c.updateCamera(c.destination!);
      c.finishTravel();
      expect(identical(c.world, garden), isTrue);
      expect(c.world.canStand(c.camera.position), isTrue);
      expect(c.visit(CafeTarget.cafeReturn), isTrue);
      c.updateCamera(c.destination!);
      c.finishTravel();
      expect(identical(c.world, cafe), isTrue);
      expect(c.world.canStand(c.camera.position), isTrue);
    },
  );

  test(
    'A visible pond patch matches its direct garden render at two times',
    () async {
      final cafe = CafeWorld();
      const camera = CafeCamera(
        position: CafePoint(-3, 1.18, 1.9),
        yaw: -1.57079632679,
        pitch: -.10,
      );
      final outsideCamera = cafe.linkedCamera(camera);
      final point = CafeRenderer.project(
        const CafePoint(-.9, .13, 1.0),
        outsideCamera,
        const ui.Size(800, 600),
      )!;
      for (final time in [0.0, 2.0]) {
        final inside = await render(cafe, camera, time);
        final outside = await render(
          cafe.linkedWorld,
          outsideCamera,
          time,
          portal: false,
        );
        try {
          final a = (await inside.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!.buffer.asUint8List();
          final b = (await outside.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!.buffer.asUint8List();
          var matches = 0, count = 0;
          for (var dy = -5; dy <= 5; dy++) {
            for (var dx = -12; dx <= 12; dx++) {
              final i =
                  ((point.dy.round() + dy) * 800 + point.dx.round() + dx) * 4;
              final delta =
                  (a[i] - b[i]).abs() +
                  (a[i + 1] - b[i + 1]).abs() +
                  (a[i + 2] - b[i + 2]).abs();
              if (delta < 15) matches++;
              count++;
            }
          }
          expect(
            matches / count,
            greaterThan(.9),
            reason: 'window must show the same pond at time=$time',
          );
        } finally {
          inside.dispose();
          outside.dispose();
        }
      }
    },
  );

  test('Low garden stepping stones remain directly walkable', () {
    final world = CafeWorld(courtyard: true);
    const camera = CafeCamera(position: CafePoint(0, 1.62, 2.2), pitch: -.5);
    const size = ui.Size(800, 600);
    final pixel = CafeRenderer.project(
      const CafePoint(0, .028, .95),
      camera,
      size,
    )!;
    final hit = CafeRenderer.pick(pixel, camera, size, world)!;
    expect(hit.floor, isTrue);
    expect(hit.position.y, closeTo(.028, .002));
  });
}
