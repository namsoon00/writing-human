import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_body.dart';
import 'package:writing_human/cafe/cafe_layout.dart';
import 'package:writing_human/cafe/cafe_checkpoint.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_walk.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_yard.dart';
import 'package:writing_human/ui/cafe_scene.dart';
import 'package:writing_human/ui/cafe_screen.dart';

void main() {
  test(
    'The central table keeps a separate garden aisle and reachable chairs',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      final w = c.world;
      expect(CafeLayout.shelfWall - CafeLayout.gardenWall, closeTo(5.6, .001));
      expect(CafeLayout.halfSpan * 2, 7.8);
      final desk = w.objects['desk.window.table']!.footprint!;
      expect(desk.center.dx, closeTo(-1.86, .001));
      expect(desk.center.dy, closeTo(.49, .001));
      final writingFurniture = w.objects.values.where(
        (item) =>
            item.id.startsWith('desk.window.') &&
            item.kind == CafeObjectKind.floor,
      );
      final writingEdge = writingFurniture
          .map((item) => item.footprint!.bottom)
          .reduce(math.max);
      for (final id in [CafeWorld.readingChairId, CafeWorld.companionChairId]) {
        final chair = w.objects[id]!.footprint!;
        expect(chair.top - writingEdge, greaterThan(.94));
      }
      for (final lane in [1.82, 2.02, 2.22]) {
        expect(
          w.clearSegment(
            CafePoint(-3.55, 1.62, lane),
            CafePoint(-.45, 1.62, lane),
          ),
          isTrue,
          reason:
              'The clear strip between the writing and lounge seats, z=$lane',
        );
      }
      expect(desk.height, closeTo(2.12, .001));
      expect(
        w.clearSegment(
          const CafePoint(.37, 1.62, 0),
          const CafePoint(-4.05, 1.62, 0),
        ),
        isFalse,
      );
      for (final offset in [-.5, 0.0, .5]) {
        final lane = CafeLayout.gardenAisle + offset;
        expect(
          w.clearSegment(
            CafePoint(.08, 1.62, lane),
            CafePoint(-4.05, 1.62, lane),
          ),
          isTrue,
        );
      }
      expect(w.canStand(w.targetApproach(CafeTarget.brew)), isTrue);
      expect(w.targets, isNot(contains(CafeTarget.quiet)));
      expect(
        w.objects.values
            .where((item) => item.type == CafeItemType.table)
            .map((item) => item.id),
        ['desk.window.table', 'desk.windowRear.table'],
      );
      final chairs = w.objects.values.where((item) => item.seat != null);
      expect(chairs, hasLength(7));
      for (final chair in chairs) {
        expect(
          w
              .chairAccess(chair.id)
              .any(
                (lane) =>
                    w.path(CafeCamera.entrance.position, lane.first).isNotEmpty,
              ),
          isTrue,
          reason: chair.id,
        );
      }
      final single = w.objects['desk.windowRear.table']!.footprint!;
      expect(single.center.dy, closeTo(-CafeLayout.sideWindow, .001));
      expect(single.height, lessThan(desk.height * .55));
      expect(w.validateLayout(), isNull);
      final adjusted = CafeWorld(
        space: const CafeSpace(
          poses: {
            CafeWorld.readingChairId: CafePose(x: .001),
            CafeWorld.companionChairId: CafePose(x: .001),
          },
        ),
      );
      expect(adjusted.validateLayout(), isNull);
      expect(c.visit(CafeTarget.windowRear, viaWalkways: true), isTrue);
      c.updateCamera(c.destination!);
      c.finishTravel();
      expect(c.seat, CafeSeat.windowRear);
      expect(c.activeChairId, 'desk.windowRear.chair');
      expect(c.viewCamera, same(c.camera));
      expect(
        w.targetDesk(CafeSeat.windowRear).z,
        closeTo(single.center.dy, .01),
      );
      const id = CafeWorld.readingChairId;
      {
        expect(c.visitChair(id), isTrue, reason: id);
        c.updateCamera(c.destination!);
        c.finishTravel();
        expect(c.activeChairId, id);
        expect(c.seat, CafeSeat.shared);
        expect(c.visit(CafeTarget.window, viaWalkways: true), isTrue);
        c.updateCamera(c.destination!);
        c.finishTravel();
        expect(c.seat, CafeSeat.window);
      }
    },
  );

  test('An old shared chair visit resumes at the new reading chair', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    expect(
      c.restoreCheckpoint(
        const CafeCheckpoint(
          camera: CafeCamera(
            position: CafePoint(-2.47, 1.18, -2.34),
            yaw: -math.pi / 2,
          ),
          bodyYaw: -math.pi / 2,
          courtyard: false,
          seat: CafeSeat.shared,
          chair: 'shared.chair.right.2',
        ),
      ),
      isTrue,
    );
    final chair = c.world.objects[CafeWorld.readingChairId]!;
    expect(c.activeChairId, chair.id);
    expect(c.camera.yaw, chair.yaw);
    expect(c.bodyYaw, chair.yaw);
    c.stand();
    expect(c.world.canStand(c.destination!.position), isTrue);
  });

  test('Guided journeys stay close to the yard paths and reach the target', () {
    final world = CafeWorld().linkedWorld;
    final start = CafeCamera.courtyardEntrance.position;
    final end = world.targetApproach(CafeTarget.barefoot);
    final manual = world.path(start, end);
    final guided = world.path(start, end, viaWalkways: true);
    expect(manual, isNotEmpty);
    expect(guided.last, same(end));
    double pathShare(List<CafePoint> route) {
      var from = start;
      var onPath = 0.0, distance = 0.0;
      for (final to in route) {
        expect(world.clearSegment(from, to), isTrue);
        final length = (to - from).length;
        final samples = (length / .1).ceil().clamp(1, 1000);
        for (var i = 0; i < samples; i++) {
          final p = CafePoint.lerp(from, to, (i + .5) / samples);
          if (math.min(
                CafeYard.distanceToStone(p),
                CafeYard.distanceToTrail(p),
              ) <
              .72) {
            onPath += length / samples;
          }
        }
        distance += length;
        from = to;
      }
      return onPath / distance;
    }

    expect(pathShare(guided), greaterThan(.65));
    expect(pathShare(guided), greaterThan(pathShare(manual) + .25));
  });

  testWidgets('Dragging the view keeps a stroll moving after a long press', (
    tester,
  ) async {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.visit(CafeTarget.courtyard);
    c.updateCamera(c.destination!);
    c.finishTravel();
    c.world.faces.clear();
    c.world.linkedWorld.faces.clear();
    c.world.plants.clear();
    c.world.linkedWorld.plants.clear();
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox.expand(
          child: CafeScene(controller: c, hardwareRendering: false),
        ),
      ),
    );
    await tester.pump();
    expect(c.startStroll(), isTrue);
    await tester.pump();
    final surface = find.byKey(const ValueKey('cafe-third-person-view'));
    final gesture = await tester.startGesture(tester.getCenter(surface));
    await tester.pump(const Duration(milliseconds: 650));
    expect(c.travelling, isTrue);
    final before = c.camera.yaw;
    final request = c.request;
    await gesture.moveBy(const Offset(45, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(24, 0));
    await tester.pump();
    expect(c.travelling, isTrue);
    expect(c.strolling, isTrue);
    expect(c.request, request);
    expect(c.camera.yaw, isNot(closeTo(before, .01)));
    await gesture.up();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  test(
    'Speed ramps from rest, stays bounded, and reaches the exact destination',
    () {
      expect(CafeWalkTiming(5).seconds, lessThan(8.4));
      expect(
        CafeWalkTiming(5, speed: CafeBody.strollSpeed).seconds,
        lessThan(9.2),
      );
      for (final distance in [.02, .3, 1.0, 8.0, 15.0]) {
        final timing = CafeWalkTiming(distance);
        double last = 0, peak = 0;
        for (var i = 1; i <= 1000; i++) {
          final next = timing.at(i / 1000);
          expect(next, greaterThanOrEqualTo(last - 1e-9));
          peak = math.max(peak, (next - last) / (timing.seconds / 1000));
          last = next;
        }
        expect(last, closeTo(distance, 1e-9));
        expect(peak, lessThanOrEqualTo(CafeBody.walkSpeed + .001));
        if (distance >= 1) expect(peak, closeTo(CafeBody.walkSpeed, .001));
        expect(timing.at(.001), lessThan(distance * .001));
      }
    },
  );
  test(
    'A retarget keeps the incoming speed and still brakes before stopping',
    () {
      for (final distance in [.03, .30, 1.6]) {
        for (final speed in [.10, .37, CafeBody.walkSpeed]) {
          final timing = CafeWalkTiming(distance, initialSpeed: speed);
          const dt = .0001;
          expect(timing.at(dt / timing.seconds) / dt, closeTo(speed, .005));
          final beforeStop = timing.at(1 - dt / timing.seconds);
          expect((distance - beforeStop) / dt, lessThan(.005));
          expect(timing.at(1), distance);
          var previous = 0.0;
          for (var i = 1; i <= 100; i++) {
            final next = timing.at(i / 100);
            expect(next, greaterThanOrEqualTo(previous - 1e-9));
            expect(
              (next - previous) * 100 / timing.seconds,
              lessThan(CafeBody.walkSpeed + .001),
            );
            previous = next;
          }
        }
      }
    },
  );

  test('A new heading rounds into the route without an interruption', () {
    final world = CafeWorld();
    const start = CafeCamera(position: CafePoint(-.25, 1.62, 1.2));
    const goal = CafeCamera(position: CafePoint(-.25, 1.62, .2));
    const velocity = CafePoint(-.38, 0, 0);
    final route = cafeWalkRoute([start, goal], world, velocity: velocity);
    final walking = CafeWalkJourney(
      route,
      speed: CafeBody.walkSpeed,
      velocity: velocity,
    );
    final first = walking.at(.01);
    expect(first.walking, isTrue);
    expect(
      first.camera.position.x,
      closeTo(start.position.x + velocity.x * .01, .0002),
    );
    expect(first.camera.position.z, closeTo(start.position.z, 1e-8));
    expect(
      (walking.at(walking.seconds).camera.position - goal.position).length,
      lessThan(1e-9),
    );
    for (var i = 1; i < route.length; i++) {
      expect(
        world.clearSegment(route[i - 1].position, route[i].position),
        isTrue,
      );
    }
  });

  test('A distant destination is quicker and still comes to a full stop', () {
    final world = CafeWorld(courtyard: true);
    const start = CafeCamera(position: CafePoint(0, 1.62, -5));
    const goal = CafeCamera(position: CafePoint(0, 1.62, -15));
    const rest = CafePoint(0, 0, 0);
    final walk = CafeWalkJourney(
      [start, goal],
      speed: CafeBody.walkSpeed,
      velocity: rest,
    );
    final faster = CafeWalkJourney(
      [start, goal],
      speed: CafeBody.walkSpeed,
      velocity: rest,
      destinationWorld: world,
    );
    expect(walk.seconds, inInclusiveRange(15.5, 16.5));
    expect(faster.seconds, inInclusiveRange(10.4, 11.8));
    expect(faster.at(faster.seconds / 2).paced, isTrue);
    expect(faster.at(faster.seconds).camera.position.z, closeTo(-15, 1e-7));
    const interval = .01;
    final last = faster.at(faster.seconds - interval).camera.position;
    expect((last - goal.position).length / interval, lessThan(.025));

    const nearby = CafeCamera(position: CafePoint(0, 1.62, -8));
    final short = CafeWalkJourney(
      [start, nearby],
      speed: CafeBody.walkSpeed,
      velocity: rest,
      destinationWorld: world,
    );
    expect(short.seconds, CafeWalkTiming(3).seconds);
    expect(short.at(.5).paced, isFalse);
    final stroll = CafeWalkJourney(
      [start, goal],
      speed: CafeBody.strollSpeed,
      velocity: rest,
    );
    expect(stroll.at(.5).paced, isFalse);
    expect(stroll.seconds, greaterThan(walk.seconds));

    final redirect = CafeWalkJourney(
      [start, nearby],
      speed: CafeBody.walkSpeed,
      velocity: const CafePoint(0, 0, -.95),
      destinationWorld: world,
    );
    expect(redirect.at(.04).paced, isTrue);
    expect(
      (redirect.at(.04).camera.position - start.position).length / .04,
      inInclusiveRange(.89, .97),
    );
  });

  test(
    'A long walk eases around turns and uses the regular pace in the doorway',
    () {
      final world = CafeWorld(courtyard: true);
      const corner = CafePoint(0, 1.62, -5);
      final route = cafeWalkRoute(const [
        CafeCamera(position: CafePoint(-3, 1.62, -5)),
        CafeCamera(position: corner),
        CafeCamera(position: CafePoint(0, 1.62, -3)),
        CafeCamera(position: CafePoint(0, 1.62, 4.3)),
      ], world);
      final walk = CafeWalkJourney(
        route,
        speed: CafeBody.walkSpeed,
        velocity: const CafePoint(0, 0, 0),
        destinationWorld: world,
      );
      var fastest = 0.0, doorway = 0.0, bend = 0.0;
      for (var t = .02; t < walk.seconds; t += .02) {
        final b = walk.at(t).camera.position;
        final a = walk.at(t - .02).camera.position;
        final speed = (b - a).length / .02;
        fastest = math.max(fastest, speed);
        if (world.doorDistance(b).abs() < .25) {
          doorway = math.max(doorway, speed);
        }
        if ((b - corner).length < .25) bend = math.max(bend, speed);
      }
      expect(fastest, inInclusiveRange(.95, 1.001));
      expect(doorway, inInclusiveRange(.55, .66));
      expect(bend, inInclusiveRange(.50, .73));
    },
  );

  test(
    'Faster navigation increases the stride used by timing and the avatar',
    () {
      final controller = CafeViewController();
      addTearDown(controller.dispose);
      final start = controller.camera;
      const seconds = .1, distance = .1;
      controller.advanceCamera(
        CafeCamera(position: start.position + const CafePoint(0, 0, -distance)),
        dt: seconds,
        walking: true,
        paced: true,
      );
      final stride = controller.avatar.gaitLength;
      expect(stride, closeTo(.70, 1e-7));
      expect(
        controller.walkPhase,
        closeTo(distance * 2 * math.pi / stride, 1e-7),
      );
    },
  );

  test('The last footfall slows down before the seated motion starts', () {
    const start = CafeCamera(position: CafePoint(0, 1.62, 0));
    const front = CafeCamera(position: CafePoint(0, 1.62, -1));
    const chair = CafeCamera(position: CafePoint(0, 1.18, -1.2));
    const velocity = CafePoint(0, 0, -.4);
    final walking = CafeWalkJourney(
      [start, front, chair],
      speed: CafeBody.walkSpeed,
      velocity: velocity,
    );
    final seatStarts = CafeWalkTiming(1, initialSpeed: velocity.length).seconds;
    const dt = .01;
    final contact = walking.at(seatStarts);
    final earlier = walking.at(seatStarts - dt);
    final seated = walking.at(seatStarts + dt);
    expect(earlier.walking, isTrue);
    expect((contact.camera.position - front.position).length, lessThan(1e-9));
    expect(seated.walking, isFalse);
    expect(
      (contact.camera.position - earlier.camera.position).length / dt,
      lessThan(.005),
    );
    expect(
      (seated.camera.position - contact.camera.position).length / dt,
      lessThan(.005),
    );
    expect(
      (walking.at(walking.seconds).camera.position - chair.position).length,
      lessThan(1e-9),
    );
  });

  test('Rounded walking paths never cut the table, chair or pond corners', () {
    for (final courtyard in [false, true]) {
      final world = CafeWorld(courtyard: courtyard);
      final start = courtyard
          ? CafeCamera.courtyardEntrance
          : CafeCamera.entrance;
      for (final target in world.targets) {
        final path = world.path(start.position, world.targetApproach(target));
        expect(path, isNotEmpty, reason: target.name);
        final route = cafeWalkRoute([
          start,
          ...path.map((p) => CafeCamera(position: p)),
        ], world);
        for (var i = 1; i < route.length; i++) {
          expect(
            world.clearSegment(route[i - 1].position, route[i].position),
            isTrue,
            reason: target.name,
          );
        }
      }
    }
  });
  test('A chair is entered from its side and lowered into from the front', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    final w = c.world;
    for (final id in ['desk.window.chair']) {
      final chair = w.objects[id]!;
      expect(c.visitChair(id), isTrue, reason: id);
      final route = cafeWalkRoute([c.camera, ...c.journey], w);
      final front = route[route.length - 2].position;
      final offset = front - chair.pivot;
      final forward = CafePoint(math.sin(chair.yaw), 0, -math.cos(chair.yaw));
      final right = CafePoint(math.cos(chair.yaw), 0, math.sin(chair.yaw));
      expect(c.destination!.chairTransfer, isTrue, reason: id);
      expect(front.y, 1.62);
      expect(offset.dot(forward), inInclusiveRange(.209, .291));
      expect(offset.dot(right).abs(), lessThan(.0001));
      expect(
        route
            .take(route.length - 3)
            .any(
              (step) => (step.position - chair.pivot).dot(right).abs() > .38,
            ),
        isTrue,
      );
      expect(
        route.where(
          (step) =>
              step.position.y == 1.62 &&
              (step.position - chair.pivot).dot(forward).abs() < .12 &&
              (step.position - chair.pivot).dot(right).abs() < .28,
        ),
        isEmpty,
      );
      c.updateCamera(c.destination!);
      c.finishTravel();
      c.stand();
      final exit = cafeWalkRoute([c.camera, ...c.journey], w);
      expect(exit[1].chairTransfer, isTrue);
      expect(exit[1].position.y, 1.62);
      expect(w.canStand(exit.last.position), isTrue);
      c.updateCamera(CafeCamera.entrance);
      c.finishTravel();
    }
  });
  test('Retargeting or cancelling a seat walk uses the current position', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    expect(c.visit(CafeTarget.window), isTrue);
    final approach = CafePoint.lerp(
      c.camera.position,
      c.journey.first.position,
      .45,
    );
    expect(c.world.canStand(approach), isTrue);
    c.advanceCamera(CafeCamera(position: approach), dt: .1, walking: true);
    final current = c.camera.position;
    expect(c.seat, isNull);
    expect(c.walkTo(const CafePoint(-.65, 0, CafeLayout.gardenAisle)), isTrue);
    expect(c.world.clearSegment(current, c.journey.first.position), isTrue);
    c.look(.01, 0);
    expect((c.camera.position - current).length, lessThan(1e-9));
    expect(c.seat, isNull);
    expect(c.arrival, isNull);
    expect(c.walkSpeed, 0);
    expect(c.walkTo(const CafePoint(-1.70, 0, CafeLayout.gardenAisle)), isTrue);
  });

  test('The last side step faces the desk before the avatar lowers', () {
    for (final id in ['desk.window.chair']) {
      final c = CafeViewController();
      addTearDown(c.dispose);
      expect(c.visitChair(id), isTrue);
      final end = c.destination!;
      final route = cafeWalkRoute([c.camera, ...c.journey], c.world);
      final front = route[route.length - 2];
      expect(front.chairTransfer, isTrue);
      expect(
        (front.position - route[route.length - 3].position).length,
        greaterThan(.02),
      );
      final motion = CafeWalkJourney(
        route,
        speed: CafeBody.walkSpeed,
        velocity: c.walkVelocity,
        destinationWorld: c.world,
      );
      var sideSteps = 0, lowering = 0;
      const dt = 1 / 60;
      for (var time = dt; time < motion.seconds; time += dt) {
        final frame = motion.at(time);
        c.advanceCamera(
          frame.camera,
          dt: dt,
          walking: frame.walking,
          paced: frame.paced,
        );
        final turn = (c.bodyYaw - end.yaw + math.pi) % (2 * math.pi) - math.pi;
        if (frame.walking &&
            frame.camera.chairTransfer &&
            (frame.camera.position - front.position).length < .12) {
          sideSteps++;
          expect(turn.abs(), lessThan(.32), reason: id);
        }
        if (frame.camera.position.y < 1.60) {
          lowering++;
          expect(turn.abs(), lessThan(.30), reason: id);
        }
      }
      expect(sideSteps, greaterThan(0));
      expect(lowering, greaterThan(0));
      c.advanceCamera(end, dt: dt, walking: false);
      c.finishTravel();
      expect(c.firstPerson, isTrue);
      expect(c.camera.yaw, end.yaw);
    }
  });
  testWidgets(
    'Third-person direct controls and clicking or holding W walks without writing',
    (tester) async {
      var writes = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: CafeScreen(
            books: const [],
            onWrite: (s, b) async {
              writes++;
              return true;
            },
            onLeave: () {},
            onRetry: () {},
          ),
        ),
      );
      // Live entrance scenery never settles; render the ready scene directly.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final c = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      c.updateCamera(const CafeCamera(position: CafePoint(-.25, 1.62, 1.2)));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('cafe-toggle-perspective')),
        findsNothing,
      );
      expect(find.byTooltip('3인칭으로 보기'), findsNothing);
      expect(find.byTooltip('1인칭으로 보기'), findsNothing);
      expect(writes, 0);
      // Pick a visible point on the shorter room's floor, away from its walls.
      final surface = find.byKey(const ValueKey('cafe-third-person-view'));
      final rect = tester.getRect(surface);
      final destination =
          [
            for (final y in [.75, .65, .55])
              for (final x in [.5, .4, .6])
                Offset(rect.width * x, rect.height * y),
          ].firstWhere((point) {
            final hit = CafeRenderer.pick(
              point,
              c.viewCamera,
              rect.size,
              c.world,
            );
            return hit?.floor == true &&
                c.world.canStand(hit!.position) &&
                (hit.position - c.camera.position).length > .4;
          });
      final floorHit = CafeRenderer.pick(
        destination,
        c.viewCamera,
        rect.size,
        c.world,
      )!;
      expect(floorHit.floor, isTrue);
      await tester.tapAt(rect.topLeft + destination);
      await tester.pump();
      expect(c.travelling, isTrue);
      expect(c.destination!.position.x, closeTo(floorHit.position.x, 1e-6));
      expect(c.destination!.position.z, closeTo(floorHit.position.z, 1e-6));
      // Focus the physical scene, without tapping a walk destination.
      tester
          .widget<KeyboardListener>(
            find.descendant(
              of: find.byType(CafeScene),
              matching: find.byType(KeyboardListener),
            ),
          )
          .focusNode
          .requestFocus();
      await tester.pump();
      final before = c.camera.position;
      c.look(0, 0);
      final beforeEffects = c.effectTime;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 30));
      }
      expect((c.camera.position - before).length, greaterThan(.12));
      expect(c.effectTime, greaterThan(beforeEffects));
      expect(c.world.canStand(c.camera.position), isTrue);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
      await tester.pump();
      final stopped = c.camera.position;
      await tester.pump(const Duration(seconds: 1));
      expect((c.camera.position - stopped).length, lessThan(1e-9));
      expect(c.walkSpeed, 0);
      expect(writes, 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
