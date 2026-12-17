import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_models.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';

void main() {
  testWidgets(
    'The actual Meshy bundle joins both rooms and retains pen picks',
    (tester) async {
      await tester.runAsync(() async {
        final models = await CafeModels.load();
        expect(models.texture!.width, 1280);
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
        expect(view.viewCamera, same(initialCamera));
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
        for (final model in CafeModel.values) {
          expect(
            [
              ...room.faces,
              ...yard.faces,
            ].any((face) => face.part == 'model.${model.name}'),
            isTrue,
            reason: model.name,
          );
        }
        expect(yard.faces.length, lessThan(35000));
        expect(room.obstacles, original.obstacles);
        expect(room.validateLayout(), isNull);

        for (final size in [const Size(320, 690), const Size(390, 844)]) {
          for (final camera in [initialCamera, closeUp.viewCamera]) {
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
