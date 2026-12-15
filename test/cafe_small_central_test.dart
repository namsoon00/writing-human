import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_avatar.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_layout.dart';
import 'package:writing_human/cafe/cafe_chase_camera.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';

void main() {
  test(
    'Open bay keeps the observer at a comfortable distance across the room boundary',
    () {
      final c = CafeViewController()..inCourtyard = true;
      addTearDown(c.dispose);
      c.updateCamera(CafeCamera.courtyardEntrance);
      final eye = c.viewCamera;
      expect(eye.position.z, greaterThan(3.2));
      expect((eye.position - c.camera.position).length, greaterThan(1.8));
      expect(eye.lens, greaterThan(.7));
      expect(cafeCameraWithinRoom(c.world, eye.position), isTrue);
      expect(
        cafeCameraWithinRoom(c.world, const CafePoint(2.5, 1, 4)),
        isFalse,
      );
      expect(cafeCameraWithinRoom(c.world, const CafePoint(0, 1, 7)), isFalse);
      expect(c.world.canStand(c.camera.position), isTrue);
      expect(
        c.world.canStand(eye.position),
        isFalse,
        reason: 'Observer freedom does not extend the walking boundary',
      );
    },
  );

  test(
    'Relocated window notebook is visible and selectable on a short wide screen',
    () {
      final c = CafeViewController(seat: CafeSeat.window);
      addTearDown(c.dispose);
      const size = Size(800, 600);
      final anchor = c.world.targetDesk(CafeSeat.window);
      final pixel = CafeRenderer.project(anchor, c.viewCamera, size)!;
      expect(pixel.dy, inInclusiveRange(130, 544));
      expect(
        CafeRenderer.pick(pixel, c.viewCamera, size, c.world)?.target,
        CafeTarget.window,
      );
    },
  );

  test('The higher view follows walking indoors and in the yard', () {
    for (final start in [CafeCamera.entrance, CafeCamera.courtyardEntrance]) {
      final c = CafeViewController()
        ..inCourtyard = start == CafeCamera.courtyardEntrance;
      addTearDown(c.dispose);
      c.updateCamera(start);
      final standingPitch = c.viewCamera.pitch;
      expect(standingPitch, lessThan(-.49));
      final next = start.moved(0, .6);
      c.advanceCamera(next, dt: .8, walking: true);
      expect(c.avatar.stride, greaterThan(0));
      final observer = c.viewCamera;
      expect(observer.pitch, closeTo(standingPitch, .001));
      expect(observer.position.y, greaterThan(1.65));
      const phone = Size(390, 844);
      final feet = CafeRenderer.project(c.avatar.origin, observer, phone)!;
      final path = CafeRenderer.project(
        c.avatar.origin + CafePoint(next.forward.x, 0, next.forward.z) * 1.5,
        observer,
        phone,
      )!;
      expect(path.dy, inInclusiveRange(80, feet.dy - 40));
    }
  });

  test('Sideways walking keeps the back view and looking up raises it', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.updateCamera(const CafeCamera(position: CafePoint(-.50, 1.62, -1.26)));
    for (var i = 0; i < 42; i++) {
      c.freeStep(.014, 0, .025);
      final front = c.actorCamera.forward;
      final position = c.viewCamera.position - c.camera.position;
      expect(position.x * front.x + position.z * front.z, lessThan(.04));
      expect(c.viewCamera.pitch, lessThan(-.42));
    }
    expect(c.camera.position.x, closeTo(.088, .001));
    c.stopWalking(smooth: true);
    final still = c.viewCamera;
    c.advanceSettle(1);
    expect((c.viewCamera.position - still.position).length, lessThan(.16));
    final walkingPitch = c.viewCamera.pitch;
    expect(walkingPitch, lessThan(-.42));
    c.lookAround(1.5, .43);
    final offset = c.viewCamera.position - c.camera.position;
    expect(offset.dot(c.actorCamera.forward), lessThan(.05));
    final manualPitch = c.viewCamera.pitch;
    expect(manualPitch, greaterThan(walkingPitch + .3));
    c.advanceSettle(1);
    expect(c.viewCamera.pitch, closeTo(manualPitch, .001));
  });

  test('Small A leaves the garden visible and keeps grounded short legs', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    final a = c.avatar;
    final points = a.faces.expand((f) => f.points).toList();
    expect(
      points.map((p) => p.y).reduce(math.max),
      inInclusiveRange(1.20, 1.33),
    );
    expect(points.map((p) => p.y).reduce(math.min), inInclusiveRange(0, .025));
    final face = a.faces.where((f) => f.part == 'face').expand((f) => f.points);
    final height =
        face.map((p) => p.y).reduce(math.max) -
        face.map((p) => p.y).reduce(math.min);
    expect(height, greaterThan(.25));
    const size = Size(390, 844);
    final top = CafeRenderer.project(
      CafePoint(0, 1.27, 0),
      c.viewCamera,
      size,
    )!;
    final feet = CafeRenderer.project(CafePoint(0, 0, 0), c.viewCamera, size)!;
    expect((top.dy - feet.dy).abs(), lessThan(size.height * .44));
    for (var i = 0; i < 12; i++) {
      final walk = CafeAvatar(
        eye: c.actorCamera,
        yaw: c.bodyYaw,
        stride: 1,
        phase: i * math.pi / 6,
      );
      expect(
        walk.faces.every((f) => f.points.every((p) => p.isFinite)),
        isTrue,
      );
      expect(
        walk.faces
            .where((f) => f.part == 'shoe.sole')
            .expand((f) => f.points)
            .map((p) => p.y)
            .reduce(math.min),
        greaterThanOrEqualTo(0),
      );
    }
  });

  test(
    'The wide garden opening lines up with a clear aisle beside the table',
    () {
      final room = CafeWorld();
      final yard = room.linkedWorld;
      final inner = room.faces.singleWhere(
        (f) => f.garden && f.target == CafeTarget.courtyard,
      );
      final outer = yard.faces.singleWhere(
        (f) => f.garden && f.target == CafeTarget.cafeReturn,
      );
      final zs = inner.points.map((p) => p.z),
          xs = outer.points.map((p) => p.x);
      expect((zs.reduce(math.max) + zs.reduce(math.min)).abs(), lessThan(1e-9));
      expect((xs.reduce(math.max) + xs.reduce(math.min)).abs(), lessThan(1e-9));
      expect(zs.reduce(math.max) - zs.reduce(math.min), greaterThan(4));
      for (final offset in [-.5, 0.0, .5]) {
        final side = CafeLayout.gardenAisle + offset;
        for (var x = -3.7; x < .14; x += .1) {
          expect(
            room.canStand(CafePoint(x, 1.62, side)),
            isTrue,
            reason: 'aisle $x,$side',
          );
        }
      }
      expect(
        yard.clearSegment(
          const CafePoint(0, 1.62, 2.35),
          const CafePoint(0, 1.62, 0),
        ),
        isTrue,
      );
      expect(room.validateLayout(), isNull);
      expect(yard.validateLayout(), isNull);
      expect(room.objects['shared.table'], isNull);
      expect(
        room.objects[CafeWorld.readingChairId]!.footprint!.bottom,
        lessThan(room.walkBounds.bottom),
      );
    },
  );

  test(
    'Relocated parents retain saved offsets, states and item identities',
    () {
      const space = CafeSpace(
        poses: {
          'shared.cup': CafePose(x: -.03),
          'desk.window.book': CafePose(z: .02),
        },
        bookOpen: false,
        cupFull: false,
        doorOpen: false,
      );
      final before = space.encode();
      final original = CafeWorld(), room = CafeWorld(space: space);
      expect(room.objects.keys.toSet(), original.objects.keys.toSet());
      expect(
        (room.objects['shared.cup']!.pivot -
                original.objects['shared.cup']!.pivot)
            .x,
        closeTo(-.03, 1e-9),
      );
      expect(room.space.encode(), before);
      expect(CafeSpace.decode(before).encode(), before);
    },
  );

  test(
    'Small seated hands can meet a held cup without moving its world anchor',
    () {
      final c = CafeViewController(seat: CafeSeat.shared);
      addTearDown(c.dispose);
      c.performUse('shared.cup', CafeUseKind.pickUp);
      c.advanceUse(1);
      c.finishUse();
      final cup = c.world.objects['shared.cup']!;
      final held = cafeHeldPoint(
        c.actorCamera,
        cup.type,
        c.useFrame!,
        thirdPerson: true,
      );
      final hands = c.avatar.faces
          .where((f) => f.part == 'hand')
          .map((f) => f.center);
      expect(
        hands.map((p) => (p - held).length).reduce(math.min),
        lessThan(.14),
      );
      expect(held.y, greaterThanOrEqualTo(.75));
      expect(c.space.poses, isEmpty);
    },
  );
}
