import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_avatar.dart';
import 'package:writing_human/cafe/cafe_body.dart';
import 'package:writing_human/cafe/cafe_chase_camera.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';

void main() {
  test(
    'Both characters have complete lit meshes in standing, walking and seated poses',
    () {
      for (final character in CafeCharacter.values) {
        for (final seated in [false, true]) {
          for (final phase in [0.0, math.pi / 2, math.pi, 3 * math.pi / 2]) {
            final a = CafeAvatar(
              character: character,
              eye: CafeCamera(position: CafePoint(0, seated ? 1.18 : 1.62, 0)),
              yaw: .4,
              phase: phase,
              stride: 1,
            );
            expect(a.faces.length, inInclusiveRange(1000, 3500));
            final parts = a.faces.map((f) => f.part).toSet();
            expect(
              parts,
              containsAll([
                'face',
                'iris',
                'eye.glint',
                'mouth',
                'neck',
                'shirt.neckline',
                'hair',
                'hair.sweep',
                'knit.collar',
                if (character == CafeCharacter.man) 'knit.pocket',
                'knit.button',
                'knit.cuff',
                'knit.hem',
                'finger',
                'thumb',
                'shoe.sole',
                if (character == CafeCharacter.man) 'shoe.stitch',
                if (character == CafeCharacter.woman) ...[
                  'shoe.binding',
                  'shoe.strap',
                  'shoe.buckle',
                ],
              ]),
            );
            for (final f in a.faces) {
              expect(f.layer, 2);
              expect(f.unlit, isFalse);
              expect(f.points.every((p) => p.isFinite), isTrue);
              expect(f.normal.isFinite, isTrue);
              expect(
                f.vertexNormals!.every(
                  (n) => n.isFinite && (n.length - 1).abs() < 1e-8,
                ),
                isTrue,
              );
            }
            final skin = a.faces.where((f) => f.part == 'face');
            expect(skin.every((f) => f.litVertexColors), isTrue);
            expect(
              skin.expand((f) => f.vertexColors!).toSet().length,
              greaterThan(3),
            );
            final bottom = a.faces
                .expand((f) => f.points)
                .map((p) => p.y)
                .reduce(math.min);
            expect(
              bottom,
              seated ? greaterThanOrEqualTo(0) : inInclusiveRange(0, .03),
            );
          }
        }
      }
    },
  );
  test('Both outfits leave room through the waist and down to the hems', () {
    for (final character in CafeCharacter.values) {
      final avatar = CafeAvatar(
        character: character,
        eye: const CafeCamera(position: CafePoint(0, 1.62, 0)),
        yaw: 0,
      );
      Iterable<double> across(String part, double low, double high) => avatar
          .faces
          .where((face) => face.part == part)
          .expand((face) => face.points)
          .where((p) => p.y >= low && p.y <= high)
          .map((p) => p.x);
      double width(Iterable<double> xs) =>
          xs.reduce(math.max) - xs.reduce(math.min);

      expect(width(across('knit.body', .54, .71)), greaterThan(.34));
      final sleeve = across('knit.sleeve', .63, .73).where((x) => x > 0);
      expect(width(sleeve), greaterThan(.10));
      final hem = across('trousers', .106, .17);
      final rightSide = hem.where((x) => x > 0);
      expect(width(rightSide), greaterThan(.104));
      expect(rightSide.reduce(math.min), greaterThan(.006));
    }
  });
  test('The saved character changes appearance without moving the camera', () {
    final original = const CafeSpace(
      poses: {'shared.cup': CafePose(x: -.2)},
      selectedBookId: 'desk-book',
    );
    expect(CafeSpace.decode(original.encode()).character, CafeCharacter.man);
    final room = CafeSpace.decode(
      original.copy(character: CafeCharacter.woman).encode(),
    );
    final controller = CafeViewController(space: room);
    addTearDown(controller.dispose);
    final world = controller.world, eye = controller.camera;
    final woman = controller.avatar;
    controller.chooseCharacter(CafeCharacter.man);
    final man = controller.avatar;
    expect(woman.character, CafeCharacter.woman);
    expect(man.character, CafeCharacter.man);
    expect(controller.space.encode(), original.encode());
    expect(controller.camera, same(eye));
    expect(controller.world, same(world));
    expect(woman.skeleton.steps, equals(man.skeleton.steps));

    double hairline(CafeAvatar avatar) => avatar.faces
        .where((face) => face.part!.startsWith('hair'))
        .expand((face) => face.points)
        .map((p) => p.y)
        .reduce(math.min);
    expect(hairline(woman), lessThan(hairline(man) - .02));
    expect(
      woman.faces.firstWhere((f) => f.part == 'knit.body').color,
      isNot(man.faces.firstWhere((f) => f.part == 'knit.body').color),
    );
  });
  test('A wall corner never pushes the observer through a wall', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    for (final x in [-4.14, .94]) {
      for (final z in [-3.66, 3.66]) {
        if (!c.world.canStand(CafePoint(x, 1.62, z))) continue;
        for (final yaw in [-2.5, -1.5, 0.0, 1.5, 2.5]) {
          c.updateCamera(
            CafeCamera(position: CafePoint(x, 1.62, z), yaw: yaw, pitch: -.72),
          );
          final eye = c.viewCamera;
          expect(eye.position.x, inInclusiveRange(-4.4 - .13, 1.2 + .13));
          expect(eye.position.z.abs(), lessThan(3.9 + .13));
          expect(
            CafeRenderer.project(
              CafePoint(x, 1.77, z),
              eye,
              const Size(390, 844),
            ),
            isNotNull,
          );
        }
      }
    }
  });
  test('Tight courtyard orbits keep both heads past the near plane', () {
    final yard = CafeWorld(courtyard: true, reducedDetail: true);
    for (final (position, heading) in [
      (const CafePoint(-3.69, 1.62, .775), -math.pi / 6),
      (const CafePoint(-.66, 1.62, .775), math.pi),
      (const CafePoint(2.44, 1.62, .58), -math.pi / 6),
    ]) {
      expect(yard.canStand(position), isTrue);
      for (final turn in [-.35, 0.0, .35]) {
        final yaw = heading + turn;
        final actor = CafeCamera(position: position, yaw: yaw, pitch: -.72);
        final eye = cafeChaseCamera(actor, yard, bodyYaw: yaw);
        expect(cafeCameraWithinRoom(yard, eye.position), isTrue);
        for (final character in CafeCharacter.values) {
          final avatar = CafeAvatar(eye: actor, yaw: yaw, character: character);
          for (final faces in [avatar.faces, avatar.walkingFaces]) {
            final head = faces.where(
              (face) =>
                  face.part == 'face' ||
                  (face.part?.startsWith('hair') ?? false),
            );
            expect(head, isNotEmpty);
            final frontDepth = head
                .expand((face) => face.points)
                .map((point) => eye.toView(point).z)
                .reduce(math.min);
            expect(frontDepth, greaterThan(CafeRenderer.near + .025));
          }
        }
      }
    }
  });

  test('Orbit preserves the body; gait advances only by actual travel', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    final body = c.bodyYaw, origin = c.camera.position;
    c.look(.5, .1);
    expect(c.bodyYaw, body);
    expect(c.camera.position, same(origin));
    expect(c.walkPhase, 0);
    final still = c.avatar;
    expect(c.avatar, same(still));
    c.advanceCamera(
      CafeCamera(position: origin + const CafePoint(.1, 0, 0)),
      dt: .1,
      walking: true,
    );
    expect(c.walkPhase, closeTo(.1 * 2 * math.pi / CafeBody.gaitLength, 1e-8));
    c.stopWalking();
    expect(c.avatar.stride, 0);
    expect(
      c.avatar.faces
          .where((f) => f.part == 'shoe.sole')
          .expand((f) => f.points)
          .map((p) => p.y)
          .reduce(math.min),
      greaterThanOrEqualTo(0),
    );
  });
  test('Walking keeps the rig and silhouette in a smaller moving mesh', () {
    for (final character in CafeCharacter.values) {
      final avatar = CafeAvatar(
        eye: CafeCamera.entrance,
        yaw: -.7,
        phase: 1.4,
        stride: 1,
        character: character,
      );
      final walks = avatar.walkingFaces;
      expect(walks.length, lessThan(avatar.faces.length * .76));
      for (final part in ['face', 'finger', 'knit.body', 'shoe.sole']) {
        expect(walks.any((f) => f.part == part), isTrue, reason: part);
      }
      final high = walks
          .expand((f) => f.points)
          .map((p) => p.y)
          .reduce(math.max);
      final full = avatar.faces
          .expand((f) => f.points)
          .map((p) => p.y)
          .reduce(math.max);
      expect(high, closeTo(full, .02));
    }
  });

  test(
    'Following camera remains inside both rooms; lens picking round trips',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      for (final garden in [false, true]) {
        c.inCourtyard = garden;
        for (final target in c.world.targets) {
          for (final yaw in [-math.pi, -1.0, 0.0, 1.0, math.pi]) {
            c.updateCamera(
              CafeCamera(position: c.world.targetApproach(target), yaw: yaw),
            );
            final observer = c.viewCamera;
            expect(observer.isFinite, isTrue);
            expect(
              cafeCameraWithinRoom(c.world, observer.position),
              isTrue,
              reason:
                  'garden=$garden target=$target heading=$yaw '
                  'eye=(${observer.position.x}, ${observer.position.y}, '
                  '${observer.position.z})',
            );
            const size = Size(390, 844);
            final p =
                observer.position + observer.forward * 2 + observer.right * .2;
            final screen = CafeRenderer.project(p, observer, size)!;
            final ray = CafeRenderer.ray(screen, observer, size);
            expect(
              ray.dot((p - observer.position).normalized),
              closeTo(1, 1e-9),
            );
          }
        }
      }
    },
  );
  test(
    'Cup and open book remain in world depth at the same hand anchor',
    () async {
      final c = CafeViewController(seat: CafeSeat.shared);
      addTearDown(c.dispose);
      final original = c.space.toJson();
      final volume = c.world.objects.values
          .firstWhere((o) => o.type == CafeItemType.volume)
          .id;
      for (final id in ['shared.cup', volume]) {
        final done = c.performUse(id, CafeUseKind.pickUp);
        c.advanceUse(.5);
        expect(
          c.avatar.faces.every((f) => f.points.every((p) => p.isFinite)),
          isTrue,
        );
        c.advanceUse(1);
        c.finishUse();
        expect(await done, isTrue);
        final presented = c.world
            .presentedFaces(c.actorCamera, c.useFrame, thirdPerson: true)
            .where((f) => f.objectId == id);
        expect(presented, isNotEmpty);
        expect(presented.any((f) => f.layer == 5), isFalse);
        final anchor = cafeHeldPoint(
          c.actorCamera,
          c.world.objects[id]!.type,
          c.useFrame!,
          thirdPerson: true,
        );
        expect(
          presented
              .expand((f) => f.points)
              .any((p) => (p - anchor).length < .2),
          isTrue,
        );
        if (id == volume) {
          final opening = c.performUse(id, CafeUseKind.open);
          c.advanceUse(.5);
          final openFaces = c.world
              .presentedFaces(c.actorCamera, c.useFrame, thirdPerson: true)
              .where((f) => f.objectId == id)
              .toList();
          expect(openFaces, isNotEmpty);
          expect(
            openFaces.every(
              (f) => f.layer == 2 && f.points.every((p) => p.isFinite),
            ),
            isTrue,
          );
          c.finishUse();
          expect(await opening, isTrue);
        }
        final body = c.bodyYaw;
        c.look(.4, 0);
        expect(c.bodyYaw, body);
        expect(c.actorCamera.yaw, body);
        c.cancelUse();
      }
      expect(c.space.toJson(), original);
    },
  );
}
