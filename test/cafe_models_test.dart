import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:writing_human/ui/cafe_product_mesh.dart';
import 'package:writing_human/ui/paper.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_atmosphere.dart';
import 'package:writing_human/cafe/cafe_models.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_tea.dart';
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
        expect(room.pendantGains[lightIndex], closeTo(.42, 1e-8));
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

        final stationarySaucer = room
            .facesForObject(CafeDeskTea.cupId)
            .where((face) => face.part == 'vessel.saucer');
        expect(stationarySaucer, isNotEmpty);
        final lifted = room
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
            expect(
              onScreen.every(
                (point) => point != null && viewport.contains(point),
              ),
              isTrue,
              reason: '$id fully fits the seated view at $size',
            );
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
              expect(bounds.width, greaterThan(size.width * .20));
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
}
