import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_models.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_tea.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';

void main() {
  testWidgets(
    'Actual Meshy avatars sit at the desk and use the same moving props',
    (tester) async {
      await tester.runAsync(() async {
        final models = await CafeModels.load();
        expect(models.avatars.length, 2);
        for (final character in CafeCharacter.values) {
          final view = CafeViewController(
            seat: CafeSeat.window,
            focusWindowDesk: true,
            writingDesk: true,
            space: CafeSpace(character: character),
          );
          addTearDown(view.dispose);
          view.useModels(models);
          expect(view.showSeatedCharacter, isTrue);
          final idle = view.seatedAvatarFaces;
          expect(idle.length, greaterThan(8000));
          final mobile = CafeViewController(
            seat: CafeSeat.window,
            focusWindowDesk: true,
            writingDesk: true,
            reducedDetail: true,
            space: CafeSpace(character: character),
          );
          addTearDown(mobile.dispose);
          mobile.useModels(models);
          final lightweight = mobile.seatedAvatarFaces;
          expect(lightweight.length, lessThan(idle.length));
          expect(lightweight.length, greaterThan(4000));
          expect(
            lightweight.every((face) => face.points.every((p) => p.isFinite)),
            isTrue,
          );
          expect(view.seatedAvatarFaces, same(idle));
          expect(view.viewCamera, same(view.viewCamera));
          // Character selection doesn't rebuild the static world or its GPU
          // geometry. Each generated face must still select its own texture.
          final other = character == CafeCharacter.man
              ? CafeCharacter.woman
              : CafeCharacter.man;
          final initialWorld = view.world;
          final geometry = CafeGpuGeometry(
            CafeRenderer(world: initialWorld, camera: view.viewCamera),
          );
          view.chooseCharacter(other);
          expect(view.world, same(initialWorld));
          expect(
            geometry.texture(view.seatedAvatarFaces.first),
            same(models.avatars[other.index].texture),
          );
          view.chooseCharacter(character);

          const size = Size(390, 844);
          Future<void> capture(String name) async {
            const folder = String.fromEnvironment('CAFE_CAPTURE');
            if (folder.isEmpty) return;
            final recorder = PictureRecorder();
            CafeRenderer(
              world: view.world,
              camera: view.viewCamera,
              useCamera: view.actorCamera,
              avatar: view.seatedAvatarFaces,
              use: view.useFrame,
              localTime: DateTime(2026, 12, 21, 14),
              reducedDetail: true,
            ).paint(Canvas(recorder), size);
            final picture = recorder.endRecording();
            final image = await picture.toImage(
              size.width.toInt(),
              size.height.toInt(),
            );
            final bytes = (await image.toByteData(
              format: ImageByteFormat.png,
            ))!;
            final file = File('$folder/${character.name}-$name.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes.buffer.asUint8List());
            image.dispose();
            picture.dispose();
          }

          expect(
            idle.every((face) => face.points.every((p) => p.isFinite)),
            isTrue,
          );
          await capture('seat');
          final chair = view.actorCamera.position;
          final book = view.world.targetDesk(CafeSeat.window);
          expect(CafeRenderer.project(book, view.viewCamera, size), isNotNull);
          for (final viewport in [const Size(320, 690), size]) {
            for (final id in [
              CafeDeskTea.cupId,
              CafeDeskTea.potId,
              CafeDeskTea.kettleId,
              CafeWorld.penTrayId,
              CafeWorld.sourceBookId,
              'desk.window.book',
            ]) {
              final candidates = view.world
                  .facesForObject(id)
                  .where((f) => f.modelMaterial);
              final found = candidates.any((face) {
                final point = CafeRenderer.project(
                  face.center,
                  view.viewCamera,
                  viewport,
                );
                return point != null &&
                    (Offset.zero & viewport).deflate(4).contains(point) &&
                    CafeRenderer.pick(
                          point,
                          view.viewCamera,
                          viewport,
                          view.world,
                          blockers: idle,
                        )?.objectId ==
                        id;
              });
              expect(
                found,
                isTrue,
                reason:
                    '$id can be selected around the seated avatar at $viewport',
              );
            }
          }
          final actions = <(String, CafeUseKind)>[
            (CafeDeskTea.cupId, CafeUseKind.sipDeskTea),
            (CafeDeskTea.potId, CafeUseKind.pourDeskTea),
            (CafeDeskTea.kettleId, CafeUseKind.fillTeapot),
            (CafeDeskTea.potId, CafeUseKind.addTeaLeaves),
            (CafeWorld.sourceBookId, CafeUseKind.touch),
            (
              view.world.objects.values
                  .firstWhere(
                    (object) => view.world.deskPenFor(object.id) != null,
                  )
                  .id,
              CafeUseKind.pickUp,
            ),
          ];
          for (final (id, action) in actions) {
            final done = view.performUse(id, action);
            view.advanceUse(.5);
            final moving = view.seatedAvatarFaces;
            expect(moving, isNot(same(idle)));
            expect(
              moving.every((face) => face.points.every((p) => p.isFinite)),
              isTrue,
            );
            expect(view.actorCamera.position.x, chair.x);
            expect(view.actorCamera.position.z, chair.z);
            await capture(action.name);
            view.advanceUse(1);
            view.finishUse();
            expect(await done, isTrue);
          }
        }
      });
    },
  );
}
