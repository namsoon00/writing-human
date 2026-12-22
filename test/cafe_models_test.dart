import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:writing_human/ui/cafe_product_mesh.dart';
import 'package:writing_human/ui/paper.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_atmosphere.dart';
import 'package:writing_human/cafe/cafe_models.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_tea.dart';
import 'package:writing_human/cafe/cafe_tea_leaf.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';

void main() {
  testWidgets('Close-up notebook uses the selected product and real pen tips', (
    tester,
  ) async {
    await tester.runAsync(CafeModels.load);
    final rendered = <List<int>>[];
    for (final pen in CafeDeskPen.values) {
      final pixels = await tester.runAsync(() async {
        final image = await renderCafePenTip(pen);
        expect(image.width, 128);
        expect(image.height, 96);
        final data = (await image.toByteData(format: ImageByteFormat.rawRgba))!;
        final bytes = data.buffer.asUint8List();
        image.dispose();
        expect(
          [
            for (var y = 5; y <= 15; y++)
              for (var x = 5; x <= 15; x++) bytes[(y * 128 + x) * 4 + 3],
          ],
          contains(greaterThan(0)),
          reason: '${pen.name} has a visible contact point',
        );
        return bytes;
      });
      expect(pixels, isNotNull);
      for (final previous in rendered) {
        expect(pixels, isNot(orderedEquals(previous)));
      }
      rendered.add(pixels!);
      await tester.pump();
    }
    expect(
      CafeDeskPen.pencil.writingPreset,
      isNot(CafeDeskPen.light.writingPreset),
    );
    for (final (cover, stock) in [(2, 0), (1, 3)]) {
      await tester.pumpWidget(
        MaterialApp(
          home: PaperBackdrop(
            atDesk: true,
            coverIndex: cover,
            color: paperColors[stock],
            child: const SizedBox.expand(),
          ),
        ),
      );
      for (
        var i = 0;
        i < 50 &&
            find
                .byKey(const ValueKey('cafe-notebook-model-surface'))
                .evaluate()
                .isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      final model = tester.widget<CafeNotebookModelSurface>(
        find.byType(CafeNotebookModelSurface),
      );
      expect(model.cover, cover);
      expect(model.paper, stock);
      expect(
        find.byKey(const ValueKey('cafe-notebook-model-surface')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });

  test('desk material choices survive a cafe visit', () {
    final preferences = const CafeSpace().withTeaSet(2).withPenHolder(1);
    final restored = CafeSpace.decode(preferences.encode());
    expect(restored.teaSetIndex, 2);
    expect(restored.penHolderIndex, 1);
    expect(const CafeSpace().teaSetIndex, 0);
    expect(const CafeSpace().penHolderIndex, 0);
  });

  testWidgets(
    'The actual Meshy bundle joins both rooms and retains pen picks',
    (tester) async {
      await tester.runAsync(() async {
        final models = await CafeModels.load(includeAvatars: false);
        expect(models.texture!.width, 2048);
        expect(models.meshes.keys, unorderedEquals(CafeModel.values));
        final view = CafeViewController(
          seat: CafeSeat.window,
          focusWindowDesk: true,
          writingDesk: true,
          reducedDetail: true,
        );
        addTearDown(view.dispose);

        final closeUp = CafeViewController(
          seat: CafeSeat.window,
          focusWindowDesk: true,
          writingDesk: true,
          selectingDeskPen: true,
          reducedDetail: true,
        );
        addTearDown(closeUp.dispose);
        closeUp.useModels(models);

        final initialCamera = view.viewCamera;
        final original = view.world;
        view.useModels(models);
        final room = view.world;
        final yard = room.linkedWorld;
        expect(models.avatars, isEmpty);
        expect(view.visibleAvatarFaces(), isEmpty);
        expect(view.usesActorForProps, isTrue);
        expect(view.viewCamera, same(initialCamera));
        expect(view.viewCamera, same(view.viewCamera));
        expect(room.faces.any((face) => face.part == 'model.table'), isTrue);
        final tabletop = room.faces.where(
          (face) => face.part == 'model.table' && face.normal.y > .90,
        );
        expect(tabletop, isNotEmpty);
        expect(
          tabletop.every((face) => face.textureCoordinates != null),
          isTrue,
          reason:
              'The timber on the face uses the same loaded atlas as the table',
        );
        final stand = room.objects['lamp.desk.window']!;
        final lightIndex = room.pendantLights.indexWhere(
          (point) => (point - stand.pivot).length < .35,
        );
        expect(room.pendantGains[lightIndex], closeTo(.39, 1e-8));
        expect(initialCamera.position.y, closeTo(1.22, .001));
        expect(
          room
              .facesForObject('desk.window.vase')
              .where((face) => face.part == 'vase.flower'),
          isNotEmpty,
        );
        expect(
          room
              .facesForObject(stand.id)
              .where((face) => face.part == 'lamp.shade.rim'),
          isNotEmpty,
        );
        expect(room.faces.any((face) => face.part == 'model.chair'), isTrue);
        expect(
          room
              .facesForObject(CafeWorld.penTrayId)
              .any((face) => face.part == 'model.penHolder'),
          isTrue,
        );
        expect(
          yard.faces.any((face) => face.part == 'model.gardenPavilion'),
          isTrue,
        );
        expect(
          yard.faces.any((face) => face.part == 'model.pathStone'),
          isTrue,
        );
        // The expanded atlas includes actual alternative materials, visible
        // only when the corresponding choice is selected.
        final visibleUv = <Offset>{};
        void collect(Iterable<CafeFace> faces) {
          for (final face in faces.where((face) => face.modelMaterial)) {
            visibleUv.addAll(face.textureCoordinates!);
          }
        }

        collect(room.faces);
        collect(yard.faces);
        collect(yard.animatedFaces(.2));
        for (final season in CafeSeason.values) {
          final seasonal = CafeWorld(
            models: models,
            season: season,
            reducedDetail: true,
            space: const CafeSpace(
              poses: {'ritual.window.today': CafePose(z: .015)},
            ),
          );
          collect(seasonal.faces);
          collect(seasonal.linkedWorld.faces);
        }
        for (var i = 0; i < 4; i++) {
          final alternative = CafeWorld(
            models: models,
            writingDesk: true,
            deskBookmark: true,
            deskCover: i % 3,
            deskPaper: i,
            space: const CafeSpace().withTeaSet(i % 3).withPenHolder(i % 3),
          );
          collect(alternative.faces);
        }
        for (final model in CafeModel.values) {
          expect(
            models.meshes[model]!.uv.any(visibleUv.contains),
            isTrue,
            reason: model.name,
          );
        }

        expect(
          room
              .facesForObject(CafeDeskTea.cupId)
              .where((face) => face.part == 'drink'),
          isEmpty,
        );
        final filled = CafeWorld(
          models: models,
          reducedDetail: true,
          writingDesk: true,
          space: const CafeSpace()
              .copy(
                deskTea: const CafeDeskTea()
                    .withLeaves(CafeTea.saejak)
                    .addWater(DateTime(2026, 12, 21))
                    .pour(3),
              )
              .withAmount(CafeDeskTea.cupId, 3),
        );
        final stationarySaucer = filled
            .facesForObject(CafeDeskTea.cupId)
            .where((face) => face.part == 'vessel.saucer');
        expect(stationarySaucer, isNotEmpty);
        final lifted = filled
            .presentedObjectFaces(
              initialCamera,
              const CafeUseFrame(
                CafeDeskTea.cupId,
                CafeUseKind.sipDeskTea,
                progress: .45,
              ),
            )
            .toList();
        expect(
          lifted.where((face) => face.part == 'vessel.saucer'),
          orderedEquals(stationarySaucer),
        );
        expect(
          lifted.any((face) => face.modelMaterial && face.part == 'vessel'),
          isTrue,
        );
        expect(lifted.any((face) => face.part == 'drink'), isTrue);

        expect(room.faces.length, lessThan(35000));
        expect(yard.faces.length, lessThan(35000));
        expect(room.obstacles, original.obstacles);
        expect(room.validateLayout(), isNull);

        for (final size in [const Size(320, 690), const Size(390, 844)]) {
          final viewport = (Offset.zero & size).deflate(4);
          for (final id in [
            'desk.window.book',
            CafeWorld.sourceBookId,
            CafeWorld.penTrayId,
            CafeWorld.activeDeskPenId,
            CafeWorld.teaTrayId,
            CafeDeskTea.kettleId,
            CafeDeskTea.potId,
            CafeDeskTea.cupId,
            CafeDeskTea.wasteId,
            CafeDeskTea.leafDishId,
            'desk.window.vase',
            'lamp.desk.window',
          ]) {
            final modelPoints = room
                .facesForObject(id)
                .where((face) => face.modelMaterial)
                .expand((face) => face.points)
                .toList();
            expect(modelPoints, isNotEmpty, reason: id);
            final onScreen = modelPoints.map(
              (point) => CafeRenderer.project(point, initialCamera, size),
            );
            final visible = onScreen
                .where(
                  (point) =>
                      point != null && (Offset.zero & size).contains(point),
                )
                .length;
            if (id == CafeWorld.teaTrayId) {
              // The close framing may crop part of the decorative tray edge.
              expect(
                visible / modelPoints.length,
                greaterThan(.55),
                reason: id,
              );
            } else {
              expect(
                visible / modelPoints.length,
                greaterThan(.94),
                reason: '$id is visible in the closer seated view at $size',
              );
            }
            if (id != CafeWorld.activeDeskPenId && id != CafeWorld.teaTrayId) {
              expect(
                room.facesForObject(id).where((face) => face.modelMaterial).any(
                  (face) {
                    final projected = CafeRenderer.project(
                      face.center,
                      initialCamera,
                      size,
                    );
                    return projected != null &&
                        viewport.contains(projected) &&
                        CafeRenderer.pick(
                              projected,
                              initialCamera,
                              size,
                              room,
                            )?.objectId ==
                            id;
                  },
                ),
                isTrue,
                reason: '$id can be selected directly at $size',
              );
            }
            if (id == 'desk.window.book') {
              final bounds = onScreen.nonNulls.fold<Rect?>(null, (
                bounds,
                point,
              ) {
                final edge = Rect.fromPoints(point, point);
                return bounds?.expandToInclude(edge) ?? edge;
              })!;
              expect(bounds.width, greaterThan(size.width * .48));
            }
          }
          for (final camera in [closeUp.viewCamera]) {
            for (final pen in CafeDeskPen.displayOrder.where(
              (pen) => pen != room.space.deskPen,
            )) {
              final id = CafeWorld.deskPenId(pen);
              final picked = room
                  .facesForObject(id)
                  .map(
                    (face) => CafeRenderer.project(face.center, camera, size),
                  )
                  .nonNulls
                  .where((point) => (Offset.zero & size).contains(point))
                  .any(
                    (point) =>
                        CafeRenderer.pick(
                          point,
                          camera,
                          size,
                          room,
                        )?.objectId ==
                        id,
                  );
              expect(picked, isTrue, reason: '${pen.label} at $size');
            }
          }
        }
      });
    },
  );
  testWidgets('Tea vessels sit inside the tray rim and have open interiors', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final models = await CafeModels.load(includeAvatars: false);
      for (var material = 0; material < 3; material++) {
        final view = CafeViewController(
          seat: CafeSeat.window,
          focusWindowDesk: true,
          writingDesk: true,
          preparingDeskTea: true,
          reducedDetail: true,
          space: const CafeSpace()
              .withTeaSet(material)
              .copy(deskTea: const CafeDeskTea().withLeaves(CafeTea.genmaicha)),
        );
        addTearDown(view.dispose);
        view.useModels(models);
        final room = view.world;
        Rect bounds(Iterable<CafeFace> source) {
          final points = source.expand((face) => face.points);
          return Rect.fromLTRB(
            points.map((p) => p.x).reduce(math.min),
            points.map((p) => p.z).reduce(math.min),
            points.map((p) => p.x).reduce(math.max),
            points.map((p) => p.z).reduce(math.max),
          );
        }

        final tray = bounds(
          room
              .facesForObject(CafeWorld.teaTrayId)
              .where((face) => face.modelMaterial),
        );
        final inside = Rect.fromLTRB(
          tray.left + tray.width * .071,
          tray.top + tray.height * .071,
          tray.right - tray.width * .071,
          tray.bottom - tray.height * .071,
        );
        for (final id in [
          CafeDeskTea.potId,
          CafeDeskTea.kettleId,
          CafeDeskTea.cupId,
          CafeDeskTea.wasteId,
          CafeDeskTea.leafDishId,
        ]) {
          final prop = room
              .facesForObject(id)
              .where((face) => face.modelMaterial);
          final actual = bounds(prop);
          expect(
            inside.contains(actual.topLeft) &&
                inside.contains(actual.bottomRight),
            isTrue,
            reason: '$id clears the physical rim for material $material',
          );
          final lowest = prop
              .expand((face) => face.points)
              .map((point) => point.y)
              .reduce(math.min);
          expect(
            lowest,
            closeTo(.759, .001),
            reason: '$id contacts the tray floor',
          );
        }
        final pot = room.facesForObject(CafeDeskTea.potId);
        final lid = bounds(pot.where((face) => face.part == 'tea-lid.rest'));
        final cup = bounds(
          room
              .facesForObject(CafeDeskTea.cupId)
              .where((face) => face.part == 'vessel.saucer'),
        );
        final waste = bounds(
          room
              .facesForObject(CafeDeskTea.wasteId)
              .where((face) => face.modelMaterial),
        );
        for (final other in [cup, waste]) {
          expect(
            (lid.center - other.center).distance,
            greaterThan(lid.longestSide / 2 + other.longestSide / 2),
          );
        }
        final leaves = pot.where((face) => face.part == 'tea-pot-leaf');
        expect(leaves, isNotEmpty);
        const size = Size(390, 530);
        expect(
          leaves.any((face) {
            final pixel = CafeRenderer.project(
              face.center,
              view.viewCamera,
              size,
            );
            if (pixel == null) return false;
            final hit = CafeRenderer.pick(pixel, view.viewCamera, size, room);
            return hit != null && (hit.position - face.center).length < .003;
          }),
          isTrue,
          reason: 'Dry leaves remain visible inside the open pot',
        );
        expect(
          pot.where(
            (face) =>
                face.modelMaterial &&
                face.part != 'tea-lid.rest' &&
                face.color != const Color(0xffffffff),
          ),
          isNotEmpty,
        );
        expect(
          room
              .facesForObject(CafeDeskTea.cupId)
              .where((face) => face.part == 'drink'),
          isEmpty,
        );
        expect(room.validateLayout(), isNull);
      }
    });
  });

  testWidgets(
    'Tea tray props stay selectable and the camera follows the pour',
    (tester) async {
      await tester.runAsync(() async {
        final models = await CafeModels.load(includeAvatars: false);
        final ready = const CafeDeskTea()
            .withLeaves(CafeTea.dongDing)
            .addWater(DateTime(2026, 12, 21));
        final ids = [
          CafeDeskTea.kettleId,
          CafeDeskTea.potId,
          CafeDeskTea.cupId,
          CafeDeskTea.wasteId,
          CafeDeskTea.leafDishId,
        ];
        final size = const Size(320, 510);
        for (var material = 0; material < 3; material++) {
          final view = CafeViewController(
            seat: CafeSeat.window,
            focusWindowDesk: true,
            writingDesk: true,
            preparingDeskTea: true,
            reducedDetail: true,
            space: const CafeSpace().withTeaSet(material),
          );
          addTearDown(view.dispose);
          view.useModels(models);
          final room = view.world;
          final camera = view.viewCamera;
          expect(room.validateLayout(), isNull);
          for (final id in ids) {
            final faces = room.facesForObject(id).where((f) => f.modelMaterial);
            final pixels = faces
                .expand((f) => f.points)
                .map((p) => CafeRenderer.project(p, camera, size));
            expect(
              pixels.every(
                (p) => p != null && (Offset.zero & size).contains(p),
              ),
              isTrue,
              reason: '$id material $material',
            );
            expect(
              faces.any((f) {
                final p = CafeRenderer.project(f.center, camera, size);
                return p != null &&
                    CafeRenderer.pick(p, camera, size, room)?.objectId == id;
              }),
              isTrue,
              reason: '$id is independently selectable',
            );
          }
          view.applySpace(
            view.space.copy(deskTea: ready),
            validate: false,
            preserveCamera: true,
          );
          final before = view.viewCamera;
          for (final (id, action) in [
            (CafeDeskTea.kettleId, CafeUseKind.fillTeapot),
            (CafeDeskTea.potId, CafeUseKind.pourDeskTea),
          ]) {
            final original = view.world
                .facesForObject(id)
                .where(
                  (face) =>
                      face.modelMaterial && !face.part!.startsWith('tea-lid'),
                )
                .toList();
            for (final progress in [.24, .88]) {
              final raised = view.world
                  .presentedObjectFaces(
                    view.actorCamera,
                    CafeUseFrame(id, action, progress: progress),
                    thirdPerson: true,
                  )
                  .where(
                    (face) =>
                        face.objectId == id &&
                        face.modelMaterial &&
                        !face.part!.startsWith('tea-lid'),
                  )
                  .toList();
              expect(raised.length, original.length);
              for (var i = 0; i < raised.length; i++) {
                final shift = raised[i].center - original[i].center;
                expect(shift.x, closeTo(0, 1e-8));
                expect(shift.z, closeTo(0, 1e-8));
                expect(shift.y, closeTo(.135, 1e-8));
              }
            }
          }
          final pouring = view.performUse(
            CafeDeskTea.potId,
            CafeUseKind.pourDeskTea,
          );
          for (final p in [.30, .52, .78]) {
            view.advanceUse(p);
            expect(view.viewCamera.yaw, isNot(before.yaw));
            final dynamic = view.world.presentedObjectFaces(
              view.actorCamera,
              view.useFrame!,
              thirdPerson: true,
            );
            final vessel = dynamic.where(
              (f) =>
                  f.modelMaterial &&
                  (f.objectId == CafeDeskTea.potId ||
                      f.objectId == CafeDeskTea.cupId),
            );
            expect(vessel, isNotEmpty);
            final pixels = vessel
                .expand((f) => f.points)
                .map(
                  (point) => CafeRenderer.project(point, view.viewCamera, size),
                );
            expect(
              pixels.every(
                (point) =>
                    point != null && (Offset.zero & size).contains(point),
              ),
              isTrue,
              reason: 'Both vessels fit the close-up at $p',
            );
          }
          view.advanceUse(1);
          view.finishUse();
          expect(await pouring, isTrue);
          expect(view.viewCamera, same(before));
        }
      });
    },
  );

  testWidgets(
    'Desk cup clears other vessels before travelling and returns level',
    (tester) async {
      await tester.runAsync(() async {
        final models = await CafeModels.load(includeAvatars: false);
        final ready = const CafeDeskTea()
            .withLeaves(CafeTea.genmaicha)
            .addWater(DateTime(2026, 12, 21))
            .pour(3);
        final view = CafeViewController(
          seat: CafeSeat.window,
          focusWindowDesk: true,
          writingDesk: true,
          preparingDeskTea: true,
          reducedDetail: true,
          space: const CafeSpace()
              .copy(deskTea: ready)
              .withAmount(CafeDeskTea.cupId, 3),
        );
        addTearDown(view.dispose);
        view.useModels(models);
        final world = view.world;
        final cup = world.objects[CafeDeskTea.cupId]!;
        final original = world
            .facesForObject(cup.id)
            .where((face) => face.part == 'vessel')
            .toList();
        final saucer = world
            .facesForObject(cup.id)
            .where((face) => face.part == 'vessel.saucer')
            .toList();
        final done = view.performUse(cup.id, CafeUseKind.sipDeskTea);
        for (final progress in [
          0.0,
          .20,
          .26,
          .32,
          .41,
          .50,
          .60,
          .72,
          .82,
          .90,
          1.0,
        ]) {
          view.advanceUse(progress);
          final moving = world
              .presentedObjectFaces(
                view.actorCamera,
                view.useFrame!,
                thirdPerson: true,
              )
              .toList();
          final vessel = moving.where((face) => face.part == 'vessel').toList();
          expect(
            moving.where((face) => face.part == 'vessel.saucer'),
            orderedEquals(saucer),
          );
          if (progress <= .26 || progress >= .82) {
            for (var i = 0; i < vessel.length; i++) {
              expect(vessel[i].center.x, closeTo(original[i].center.x, 1e-8));
              expect(vessel[i].center.z, closeTo(original[i].center.z, 1e-8));
            }
          }
          if (progress >= .26 && progress <= .82) {
            expect(
              vessel
                  .expand((face) => face.points)
                  .map((point) => point.y)
                  .reduce(math.min),
              greaterThan(cup.pivot.y + .12),
            );
          }
          for (final size in [const Size(320, 510), const Size(390, 530)]) {
            expect(
              vessel.expand((face) => face.points).every((point) {
                final pixel = CafeRenderer.project(
                  point,
                  view.viewCamera,
                  size,
                );
                return pixel != null && (Offset.zero & size).contains(pixel);
              }),
              isTrue,
              reason: 'Cup remains in view at $progress / $size',
            );
          }
          if (progress == 1) {
            for (var i = 0; i < vessel.length; i++) {
              expect(
                (vessel[i].center - original[i].center).length,
                lessThan(1e-8),
              );
            }
          }
        }
        view.finishUse();
        expect(await done, isTrue);
      });
    },
  );

  test('Tea leaves have distinct dry shapes and keep their form when brewed', () {
    final profiles = <String>{};
    for (final tea in CafeTea.values) {
      final facets = cafeTeaLeafFacets(tea, 1);
      expect(facets.every((f) => f.points.every((p) => p.isFinite)), isTrue);
      profiles.add(
        facets
            .expand((f) => f.points)
            .map(
              (p) =>
                  '${p.x.toStringAsFixed(3)},${p.y.toStringAsFixed(3)},${p.z.toStringAsFixed(3)}',
            )
            .join(';'),
      );
    }
    expect(profiles.length, CafeTea.values.length);
    final dry = cafeTeaLeafFacets(CafeTea.dongDing, 0);
    final wet = cafeTeaLeafFacets(CafeTea.dongDing, 0, wet: true);
    double length(List<CafeTeaLeafFacet> facets) {
      final x = facets.expand((f) => f.points).map((p) => p.x);
      return x.reduce(math.max) - x.reduce(math.min);
    }

    expect(length(wet), greaterThan(length(dry) * 2));
    expect(
      length(cafeTeaLeafFacets(CafeTea.rooibos, 0, wet: true)),
      lessThan(length(wet) / 2),
    );
  });

  testWidgets('Every spare desk pen stays visible and clears the holder', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final models = await CafeModels.load(includeAvatars: false);
      const size = Size(320, 690);
      final slots = <CafeDeskPen, CafePoint>{};
      for (final (variant, selected) in CafeDeskPen.displayOrder.indexed) {
        final space = const CafeSpace()
            .withDeskPen(selected)
            .withPenHolder(variant % 3);
        final closeup = CafeViewController(
          seat: CafeSeat.window,
          focusWindowDesk: true,
          writingDesk: true,
          selectingDeskPen: true,
          reducedDetail: true,
          space: space,
        );
        addTearDown(closeup.dispose);
        closeup.useModels(models);
        final world = closeup.world;
        final camera = closeup.viewCamera;
        final ids = [
          for (final pen in CafeDeskPen.displayOrder)
            if (pen != selected) CafeWorld.deskPenId(pen),
        ];
        final counts = {for (final id in ids) id: 0};
        Rect? scanBounds;
        for (final pen in CafeDeskPen.displayOrder.where(
          (p) => p != selected,
        )) {
          final id = CafeWorld.deskPenId(pen);
          final pivot = world.objects[id]!.pivot;
          final old = slots.putIfAbsent(pen, () => pivot);
          expect((old - pivot).length, lessThan(1e-9));
          for (final point
              in world.facesForObject(id).expand((f) => f.points)) {
            final pixel = CafeRenderer.project(point, camera, size);
            expect(pixel, isNotNull);
            expect((Offset.zero & size).deflate(4).contains(pixel!), isTrue);
            final edge = Rect.fromPoints(pixel, pixel);
            scanBounds = scanBounds?.expandToInclude(edge) ?? edge;
          }
        }
        // Count actual unobscured hits instead of just finding one triangle
        // behind a neighbouring pen. At 320px even the narrowest visible
        // barrel must have appreciable selectable surface.
        final scan = scanBounds!;
        for (var y = scan.top; y <= scan.bottom; y += 6) {
          for (var x = scan.left; x <= scan.right; x += 6) {
            final id = CafeRenderer.pick(
              Offset(x, y),
              camera,
              size,
              world,
            )?.objectId;
            if (counts.containsKey(id)) counts[id!] = counts[id]! + 1;
          }
        }
        for (final entry in counts.entries) {
          expect(
            entry.value,
            greaterThanOrEqualTo(22),
            reason: '${entry.key} with ${selected.name} on the desk',
          );
        }

        final id = ids.last;
        final others = [
          for (final other in ids.where((item) => item != id))
            ...world.facesForObject(other).expand((face) => face.points),
        ];
        final tallest = others.map((point) => point.y).reduce(math.max);
        final lifted = world
            .presentedObjectFaces(
              closeup.actorCamera,
              CafeUseFrame(id, CafeUseKind.pickUp, progress: .43),
              thirdPerson: true,
            )
            .expand((face) => face.points);
        expect(
          lifted.map((point) => point.y).reduce(math.min),
          greaterThan(tallest),
          reason: 'The pen clears the other pen tips before moving sideways',
        );
        final pick = closeup.performUse(id, CafeUseKind.pickUp);
        for (final progress in [.16, .30, .43, .65, 1.0]) {
          closeup.advanceUse(progress);
          final presented = world.presentedObjectFaces(
            closeup.actorCamera,
            closeup.useFrame!,
            thirdPerson: true,
          );
          final pixels = presented
              .expand((face) => face.points)
              .map(
                (point) =>
                    CafeRenderer.project(point, closeup.viewCamera, size),
              )
              .toList();
          expect(
            pixels.every(
              (point) =>
                  point != null &&
                  (Offset.zero & size).deflate(12).contains(point),
            ),
            isTrue,
            reason: '$id stays within the close-up at $progress',
          );
          if (progress == 1.0) {
            expect(
              pixels.nonNulls.map((point) => point.dy).reduce(math.max),
              lessThan(size.height * .52),
              reason: 'The trial paper does not hide the displayed pen',
            );
          }
        }
        closeup.finishUse();
        expect(await pick, isTrue);
        final put = closeup.performUse(id, CafeUseKind.putDown);
        closeup.advanceUse(1);
        closeup.finishUse();
        expect(await put, isTrue);

        // The note, book, current pen and holder have separate tabletop
        // footprints. The book cover is also clear of the holder in the
        // ordinary seated view.
        final desk = CafeViewController(
          seat: CafeSeat.window,
          focusWindowDesk: true,
          writingDesk: true,
          reducedDetail: true,
          space: space,
          recentBookIndex: 2,
        );
        addTearDown(desk.dispose);
        desk.useModels(models);
        final items = [
          for (final item in [
            CafeWorld.sourceBookId,
            CafeWorld.activeDeskPenId,
            CafeWorld.penTrayId,
            'desk.window.book',
          ])
            desk.world.objects[item]!,
        ];
        for (var i = 0; i < items.length; i++) {
          for (final other in items.skip(i + 1)) {
            expect(
              items[i].footprint!.overlaps(other.footprint!),
              isFalse,
              reason: '${items[i].id} and ${other.id}',
            );
          }
        }
      }
    });
  });
}
