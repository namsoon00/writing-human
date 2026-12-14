import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_avatar.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_layout.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/cafe/cafe_yard.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_body.dart';
import 'package:writing_human/cafe/cafe_atmosphere.dart';

void main() {
  test('Looking around keeps the walking route through the open bay', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    final source = c.world;
    expect(c.visit(CafeTarget.courtyard), isTrue);
    final request = c.request;
    const before = CafeCamera(
      position: CafePoint(-4.20, 1.62, 0),
      yaw: -math.pi / 2,
    );
    c.advanceCamera(before, dt: .12, walking: true);
    final phase = c.walkPhase;
    c.lookAround(.26, .11);
    expect(c.request, request);
    expect(c.travelling, isTrue);
    expect(c.bodyYaw, isNot(c.camera.yaw));
    const across = CafeCamera(
      position: CafePoint(-4.26, 1.62, 0),
      yaw: -math.pi / 2,
    );
    c.advanceCamera(across, dt: .12, walking: true);
    expect(c.world, same(source.linkedWorld));
    expect(
      (c.camera.position - source.linkedPoint(before.position)).length,
      closeTo(.06, 1e-8),
    );
    expect(
      c.walkPhase - phase,
      closeTo(.06 * math.pi * 2 / CafeBody.gaitLength, 1e-8),
    );
    expect(c.camera.yaw, closeTo(-.26, 1e-8));
    c.advanceCamera(c.journey.last, dt: .12, walking: true);
    final last = c.camera;
    c.finishTravel();
    expect((c.camera.position - last.position).length, lessThan(1e-8));
    expect(c.camera.yaw, closeTo(last.yaw, 1e-8));
    expect(c.travelling, isFalse);
  });

  test('Seasonal scenery and waterable plants keep independent identities', () {
    final c = CafeViewController(season: CafeSeason.at(DateTime(2026, 12, 2)));
    addTearDown(c.dispose);
    c.inCourtyard = true;
    final winter = c.world;
    expect(winter.season, CafeSeason.winter);
    expect(winter.linkedWorld.season, CafeSeason.winter);
    expect(winter.weather, CafeWeather.clear);
    expect(winter.faces.any((face) => face.part == 'yard.frost'), isTrue);
    final flower = winter.objects.values.firstWhere(
      (o) => o.id.startsWith('garden.bed.'),
    );
    final tree = winter.objects.values.firstWhere(
      (o) => o.id.startsWith('garden.canopy.'),
    );
    final facade = winter.objects['city.building.0']!;
    expect(facade.kind, CafeObjectKind.architecture);
    expect(winter.facesForObject(facade.id).length, greaterThan(6));
    for (final plant in [flower, tree]) {
      expect(plant.type, CafeItemType.plant);
      expect(winter.facesForObject(plant.id), isNotEmpty);
      expect(winter.plants.any((p) => p.objectId == plant.id), isTrue);
      expect(plant.wateringPoint.y, closeTo(.07, 1e-8));
    }
    c.markGardenWatered(flower.id);
    expect(c.world, same(winter));
    expect(CafeSpace.decode(c.space.encode()).uses[flower.id], isTrue);
    expect(c.space.uses[tree.id], isNull);
    c.updateSeason(CafeSeason.spring);
    expect(c.world.objects.containsKey(flower.id), isTrue);
    expect(c.space.uses[flower.id], isTrue);
    expect(c.world.faces.any((face) => face.part == 'yard.frost'), isFalse);
    expect(c.world.season, CafeSeason.spring);
  });

  test('Larger stone ornaments leave room to walk and use the tray', () {
    final yard = CafeWorld().linkedWorld;
    final tower = yard.objects['garden.pagoda']!;
    final lamp = yard.objects[CafeWorld.stoneLanternId]!;
    final tray = yard.objects[CafeWorld.stoneStackId]!;
    double height(String id) => yard
        .facesForObject(id)
        .expand((face) => face.points)
        .map((point) => point.y)
        .reduce(math.max);

    expect(height(tower.id), closeTo(1.10, 1e-8));
    expect(height(lamp.id), closeTo(.90, 1e-8));
    expect(tower.footprint!.width, closeTo(.74, 1e-8));
    expect(lamp.footprint!.width, closeTo(.44, 1e-8));
    expect(lamp.footprint!.overlaps(tower.footprint!), isFalse);
    expect(lamp.footprint!.overlaps(tray.footprint!), isFalse);
    expect(
      yard.wallLights.any((point) => (point - lamp.pivot).length < 1e-8),
      isTrue,
    );
    expect(
      yard.clearSegment(
        const CafePoint(-.48, 1.62, -8.65),
        const CafePoint(-.48, 1.62, -6.35),
      ),
      isTrue,
    );
    const visit = CafePoint(.30, 1.62, -6.15);
    expect(yard.path(CafeYard.meditationApproach, visit), isNotEmpty);
    expect(tray.canUseFrom(visit), isTrue);
    expect(lamp.canUseFrom(visit), isTrue);
  });

  test('The hand carries one stone while the others stay put', () {
    CafeWorld yard(int count) =>
        CafeWorld(space: CafeSpace(stackedStones: count)).linkedWorld;
    final before = yard(1), after = yard(2);
    const id = CafeWorld.stoneStackId;
    const eye = CafeCamera.courtyardEntrance;
    expect(before.objects.containsKey('garden.pagoda'), isTrue);
    expect(before.objects[CafeWorld.stoneLanternId]?.type, CafeItemType.lamp);
    final all = before.facesForObject(id).toList();
    List<CafeFace> shown(double t) => before
        .presentedObjectFaces(
          eye,
          CafeUseFrame(id, CafeUseKind.stackStone, progress: t),
        )
        .toList();
    final middle = shown(.50), end = shown(1);
    expect(middle.length, all.length);
    expect(
      middle.where((f) => f.part != 'stone.next'),
      orderedEquals(all.where((f) => f.part != 'stone.next')),
    );
    double centerY(Iterable<CafeFace> faces) {
      final heights = faces.expand((f) => f.points).map((p) => p.y).toList();
      return heights.reduce((a, b) => a + b) / heights.length;
    }

    final moving = middle.where((f) => f.part == 'stone.next');
    final landed = end.where((f) => f.part == 'stone.next');
    expect(centerY(moving), greaterThan(centerY(landed) + .06));
    expect(
      centerY(landed),
      closeTo(
        centerY(
          after
              .facesForObject(id)
              .where((f) => f.part == 'stone.placed')
              .skip(60),
        ),
        1e-8,
      ),
    );
    expect(CafeSpace.decode(after.space.encode()).stackedStones, 2);
    expect(CafeSpace.decode(const CafeSpace().encode()).stackedStones, 0);
    expect(before.canStand(const CafePoint(2.8, 1.62, -6.65)), isTrue);
    final tray = before.objects[id]!;
    expect(before.canStand(before.stoneStackApproach(tray)), isTrue);
    final view = CafeViewController(seat: CafeSeat.garden, space: before.space)
      ..seat = null;
    addTearDown(view.dispose);
    view.updateCamera(CafeCamera(position: before.stoneStackApproach(tray)));
    final use = view.performUse(id, CafeUseKind.stackStone);
    for (final step in [.24, .50, .76]) {
      view.advanceUse(step);
      final fingers = view.avatar.faces
          .where((face) => face.part == 'finger' || face.part == 'thumb')
          .expand((face) => face.points)
          .toSet();
      final stone = shown(step)
          .where((face) => face.part == 'stone.next')
          .expand((face) => face.points)
          .toSet();
      final closest = fingers
          .expand((finger) => stone.map((point) => (point - finger).length))
          .reduce(math.min);
      expect(closest, lessThan(.018), reason: 'progress $step');
    }
    view.finishUse();
    expect(view.space.stackedStones, 1);
    return use.then((completed) => expect(completed, isTrue));
  });

  test('The night floor survives with the observer across the bay', () async {
    final view = CafeViewController();
    addTearDown(view.dispose);
    const size = Size(390, 844);
    Future<({int paints, int foreground})> paint(
      CafeViewController controller, {
      bool allowPortal = true,
    }) async {
      final recorder = PictureRecorder();
      var paints = 0;
      CafeRenderer(
        world: controller.world,
        camera: controller.viewCamera,
        useCamera: controller.firstPerson ? null : controller.actorCamera,
        localTime: DateTime(2026, 12, 1, 21, 40),
        onTiming: (_) => paints++,
        allowPortal: allowPortal,
      ).paint(Canvas(recorder), size);
      final picture = recorder.endRecording();
      final image = await picture.toImage(390, 844);
      try {
        final bytes = (await image.toByteData())!;
        return (
          paints: paints,
          foreground: bytes.getUint32((794 * 390 + 162) * 4),
        );
      } finally {
        image.dispose();
        picture.dispose();
      }
    }

    for (final target in [CafeTarget.courtyard, CafeTarget.cafeReturn]) {
      expect(view.visit(target), isTrue);
      view.updateCamera(view.destination!);
      view.finishTravel();
      final crossing = await paint(view);
      final background = await paint(view, allowPortal: false);
      expect(crossing.paints, 1, reason: 'crossing ${target.name}');
      expect(
        crossing.foreground,
        isNot(background.foreground),
        reason: 'floor ${target.name}',
      );
    }

    final desk = CafeViewController(
      seat: CafeSeat.window,
      focusWindowDesk: true,
    );
    addTearDown(desk.dispose);
    expect(
      (await paint(desk)).paints,
      2,
      reason: 'the seated view still draws the yard',
    );
  });

  test('Both soles stay grounded and stay in place when flat', () {
    for (final character in CafeCharacter.values) {
      for (final barefoot in [false, true]) {
        for (final side in [-1, 1]) {
          double? planted;
          for (final local in [.0, .08, .18, .25, .32, .42, .54, .58]) {
            final phase = local + (side < 0 ? .5 : 0);
            final a = CafeAvatar(
              character: character,
              eye: CafeCamera(
                position: CafePoint(0, 1.62, -CafeBody.gaitLength * phase),
              ),
              yaw: 0,
              stride: 1,
              phase: phase * 2 * math.pi,
              barefoot: barefoot,
            );
            final foot = a.faces
                .where((face) => face.part == (barefoot ? 'foot' : 'shoe.sole'))
                .expand((face) => face.points)
                .where((p) => p.x * side > 0)
                .toList();
            final z =
                foot.map((p) => p.z).reduce((a, b) => a + b) / foot.length;
            if (local >= .18 && local <= .32) {
              planted ??= z;
              expect(z, closeTo(planted, .015));
            }
            expect(
              foot.map((p) => p.y).reduce(math.min),
              inInclusiveRange(0, .013),
            );
          }
        }
      }
    }
  });
  test('Rendered feet land on the heel and leave the floor at the toes', () {
    for (final character in CafeCharacter.values) {
      for (final barefoot in [false, true]) {
        for (final side in [-1.0, 1.0]) {
          (double, double, double) edges(double cycle) {
            final phase = cycle + (side < 0 ? .5 : 0.0);
            final avatar = CafeAvatar(
              character: character,
              eye: const CafeCamera(position: CafePoint(0, 1.62, 0)),
              yaw: 0,
              phase: phase * 2 * math.pi,
              stride: 1,
              barefoot: barefoot,
            );
            final leg = avatar.skeleton.legs[side < 0 ? 0 : 1];
            final center = avatar.origin.z + leg.ankle.z - .027;
            final edge = barefoot ? .026 : .037;
            final points = avatar.faces
                .where((face) => face.part == (barefoot ? 'foot' : 'shoe.sole'))
                .expand((face) => face.points)
                .where((p) => p.x * side > 0);
            final heel = points
                .where((p) => p.z > center + edge)
                .map((p) => p.y)
                .reduce(math.min);
            final toe = points
                .where((p) => p.z < center - edge)
                .map((p) => p.y)
                .reduce(math.min);
            return (heel, toe, leg.pitch);
          }

          final (heelAtLanding, toesAtLanding, landingPitch) = edges(0);
          final (heelFlat, toesFlat, _) = edges(.23);
          final (heelAtTakeoff, toesAtTakeoff, takeoffPitch) = edges(.58);
          expect(heelAtLanding, inInclusiveRange(0, .013));
          expect(toesAtLanding - heelAtLanding, greaterThan(.004));
          expect(landingPitch, greaterThan(.18));
          expect((heelFlat - toesFlat).abs(), lessThan(.006));
          expect(toesAtTakeoff, inInclusiveRange(0, .013));
          expect(heelAtTakeoff - toesAtTakeoff, greaterThan(.004));
          expect(takeoffPitch, lessThan(-.16));
        }
      }
    }
  });

  test(
    'Arriving across the bay does not turn a floor tap into a return trip',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      const size = Size(390, 844);
      for (var trip = 0; trip < 3; trip++) {
        expect(c.visit(CafeTarget.courtyard), isTrue);
        c.updateCamera(c.destination!);
        c.finishTravel();
        expect(c.inCourtyard, isTrue);
        final observer = c.viewCamera;
        expect(observer.position.z, greaterThan(3.16));
        // The arrival slab is floor as well, not a return button underfoot.
        for (final point in const [
          CafePoint(1.1, .018, 2.5),
          CafePoint(-.5, .018, 2.5),
        ]) {
          expect(c.world.canStand(point), isTrue);
          final landing = CafeRenderer.project(point, observer, size)!;
          final landingHit = CafeRenderer.pick(
            landing,
            observer,
            size,
            c.world,
            useCamera: c.actorCamera,
          );
          expect(
            landingHit?.floor,
            isTrue,
            reason:
                'trip=$trip point=${point.x},${point.z} hit=${landingHit?.position.x},${landingHit?.position.y},${landingHit?.position.z} target=${landingHit?.target} stand=${landingHit == null ? null : c.world.canStand(landingHit.position)}',
          );
          expect(landingHit?.target, isNull);
        }
        final floor = CafeRenderer.project(
          const CafePoint(0, .014, -.5),
          observer,
          size,
        )!;
        final hit = CafeRenderer.pick(
          floor,
          observer,
          size,
          c.world,
          useCamera: c.actorCamera,
        );
        expect(hit?.floor, isTrue);
        expect(hit?.target, isNot(CafeTarget.cafeReturn));
        expect(c.walkTo(hit!.position), isTrue);
        c.updateCamera(c.destination!);
        c.finishTravel();
        expect(c.inCourtyard, isTrue);
        // The explicit return remains available, including after another visit.
        expect(c.visit(CafeTarget.cafeReturn), isTrue);
        c.updateCamera(c.destination!);
        c.finishTravel();
        expect(c.inCourtyard, isFalse);
        final inner = c.viewCamera;
        const insideFloor = CafePoint(0, .001, CafeLayout.gardenAisle);
        expect(c.world.clearSegment(c.camera.position, insideFloor), isTrue);
        final inside = CafeRenderer.project(insideFloor, inner, size)!;
        expect(
          CafeRenderer.pick(
            inside,
            inner,
            size,
            c.world,
            useCamera: c.actorCamera,
          )?.floor,
          isTrue,
        );
      }
    },
  );
  test('Both hands follow the held mug through lift, sip and lowering', () {
    final c = CafeViewController(seat: CafeSeat.shared);
    addTearDown(c.dispose);
    final saved = c.space.encode();
    final pickup = c.performUse('shared.cup', CafeUseKind.pickUp);
    c.advanceUse(1);
    c.finishUse();
    expect(pickup, completion(isTrue));
    for (final kind in [
      CafeUseKind.hold,
      CafeUseKind.sip,
      CafeUseKind.putDown,
    ]) {
      for (final t in [0.0, .25, .5, .75, 1.0]) {
        final frame = CafeUseFrame('shared.cup', kind, held: true, progress: t);
        final a = CafeAvatar(
          eye: c.actorCamera,
          yaw: c.bodyYaw,
          use: frame,
          object: c.world.objects['shared.cup'],
        );
        final palms = a.faces
            .where((f) => f.part == 'hand')
            .expand((f) => f.points)
            .toList();
        expect(palms.every((p) => p.isFinite), isTrue);
        if (kind != CafeUseKind.putDown) {
          final anchor = cafeHeldPoint(
            c.actorCamera,
            CafeItemType.cup,
            frame,
            thirdPerson: true,
          );
          for (final s in [-1.0, 1.0]) {
            final side = palms.where(
              (p) =>
                  (p - c.actorCamera.position).dot(c.actorCamera.right) * s > 0,
            );
            expect(side, isNotEmpty);
            expect(
              side.map((p) => (p - anchor).length).reduce(math.min),
              lessThan(.16),
            );
          }
        }
      }
    }
    expect(c.space.encode(), saved);
  });
  test('Enclosure expands around existing calm places and remains bounded', () {
    final yard = CafeWorld(courtyard: true);
    expect(CafeYard.bounds.width * CafeYard.bounds.height, greaterThan(700));
    expect(yard.faces.where((f) => f.part == 'yard.wall.plaster'), isEmpty);
    expect(yard.faces.where((f) => f.part == 'yard.wall.coping'), isNotEmpty);
    expect(yard.canStand(const CafePoint(-20, 1.62, -18)), isTrue);
    expect(yard.canStand(const CafePoint(-22.4, 1.62, -18)), isFalse);
    expect(yard.validateLayout(), isNull);
    expect(yard.faces.length, lessThan(35000));
  });
}
