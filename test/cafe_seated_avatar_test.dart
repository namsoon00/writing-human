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
  testWidgets('First-person desk has no avatar and keeps moving Meshy props', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final models = await CafeModels.load(includeAvatars: false);
      expect(models.avatars, isEmpty);
      // Earlier saved character selections must not affect the desk view.
      final legacyModels = await CafeModels.load();
      expect(legacyModels.avatars.length, 2);
      expect(legacyModels.meshes, same(models.meshes));
      for (final character in CafeCharacter.values) {
        final view = CafeViewController(
          seat: CafeSeat.window,
          focusWindowDesk: true,
          writingDesk: true,
          space: CafeSpace(character: character),
        );
        addTearDown(view.dispose);
        expect(view.firstPerson, isTrue);
        expect(view.usesActorForProps, isTrue);
        final camera = view.viewCamera;
        view.useModels(legacyModels);
        expect(view.visibleAvatarFaces(), isEmpty);
        view.useModels(models);
        expect(view.visibleAvatarFaces(compact: true), isEmpty);
        expect(view.viewCamera, same(camera));

        const size = Size(390, 844);
        Future<void> capture(String name, {CafeViewController? detail}) async {
          final renderView = detail ?? view;
          const folder = String.fromEnvironment('CAFE_CAPTURE');
          if (folder.isEmpty) return;
          final recorder = PictureRecorder();
          CafeRenderer(
            world: renderView.world,
            camera: renderView.viewCamera,
            useCamera: renderView.actorCamera,
            avatar: renderView.visibleAvatarFaces(),
            use: renderView.useFrame,
            localTime: DateTime(2026, 12, 21, 14),
            reducedDetail: true,
          ).paint(Canvas(recorder), size);
          final picture = recorder.endRecording();
          final image = await picture.toImage(
            size.width.toInt(),
            size.height.toInt(),
          );
          final bytes = (await image.toByteData(format: ImageByteFormat.png))!;
          final file = File('$folder/${character.name}-$name.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes.buffer.asUint8List());
          image.dispose();
          picture.dispose();
        }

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
                      )?.objectId ==
                      id;
            });
            expect(
              found,
              isTrue,
              reason: '$id can be selected on the desk at $viewport',
            );
          }
        }
        final actions = <(String, CafeUseKind)>[
          (CafeDeskTea.cupId, CafeUseKind.sipDeskTea),
          (CafeDeskTea.potId, CafeUseKind.pourDeskTea),
          (CafeDeskTea.kettleId, CafeUseKind.fillTeapot),
          (CafeDeskTea.potId, CafeUseKind.addTeaLeaves),
          (CafeDeskTea.cupId, CafeUseKind.emptyDeskCup),
          (CafeDeskTea.potId, CafeUseKind.emptyTeapot),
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
          final moving = view.world
              .presentedObjectFaces(
                view.actorCamera,
                view.useFrame!,
                thirdPerson: view.usesActorForProps,
              )
              .toList();
          expect(moving, isNotEmpty);
          expect(
            moving.every((face) => face.points.every((p) => p.isFinite)),
            isTrue,
          );
          expect(view.visibleAvatarFaces(), isEmpty);
          expect(view.actorCamera.position.x, chair.x);
          expect(view.actorCamera.position.z, chair.z);
          await capture(action.name);
          view.advanceUse(1);
          view.finishUse();
          expect(await done, isTrue);
        }
        final tea = CafeViewController(
          seat: CafeSeat.window,
          focusWindowDesk: true,
          writingDesk: true,
          preparingDeskTea: true,
          space: view.space,
        );
        addTearDown(tea.dispose);
        tea.useModels(models);
        for (final (id, action) in [
          (CafeDeskTea.kettleId, CafeUseKind.fillTeapot),
          (CafeDeskTea.potId, CafeUseKind.pourDeskTea),
          (CafeDeskTea.cupId, CafeUseKind.sipDeskTea),
        ]) {
          final done = tea.performUse(id, action);
          tea.advanceUse(.5);
          expect(tea.firstPerson, isTrue);
          expect(tea.visibleAvatarFaces(), isEmpty);
          expect(
            (tea.viewCamera.position - view.viewCamera.position).length,
            lessThan(.001),
          );
          await capture('tea-${action.name}', detail: tea);
          tea.advanceUse(1);
          tea.finishUse();
          expect(await done, isTrue);
        }
        final pen = CafeViewController(
          seat: CafeSeat.window,
          focusWindowDesk: true,
          writingDesk: true,
          selectingDeskPen: true,
          space: view.space,
        );
        addTearDown(pen.dispose);
        pen.useModels(models);
        final penId = pen.world.objects.values
            .firstWhere((object) => pen.world.deskPenFor(object.id) != null)
            .id;
        final picked = pen.performUse(penId, CafeUseKind.pickUp);
        pen.advanceUse(1);
        pen.finishUse();
        expect(await picked, isTrue);
        expect(pen.firstPerson, isTrue);
        expect(pen.visibleAvatarFaces(), isEmpty);
        expect(pen.heldId, penId);
        await capture('pen-held', detail: pen);
        final placed = pen.performUse(penId, CafeUseKind.putDown);
        pen.advanceUse(1);
        pen.finishUse();
        expect(await placed, isTrue);
        expect(pen.heldId, isNull);
      }
    });
  });
}
