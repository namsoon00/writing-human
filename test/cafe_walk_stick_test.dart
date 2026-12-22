import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_layout.dart';
import 'package:writing_human/cafe/cafe_checkpoint.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/ui/cafe_scene.dart';

void main() {
  final ring = find.byKey(const ValueKey('cafe-walk-stick'));
  test(
    'Held movement crosses the veranda both ways with a continuous camera and gait',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      c.updateCamera(
        const CafeCamera(
          position: CafePoint(-3.75, 1.62, 0),
          yaw: -math.pi / 2,
          pitch: -.1,
        ),
      );
      int crossings = 0;
      CafeCamera inCafe(CafeCamera camera) =>
          c.inCourtyard ? c.world.linkedCamera(camera) : camera;
      for (final step in [.025, -.025]) {
        for (var i = 0; i < 42; i++) {
          final outside = c.inCourtyard;
          final actor = inCafe(c.camera), observer = inCafe(c.viewCamera);
          final phase = c.walkPhase;
          expect(c.freeStep(0, step, .04), isTrue);
          expect(c.world.canStand(c.camera.position), isTrue);
          expect(
            (inCafe(c.camera).position - actor.position).length,
            closeTo(step.abs(), .000001),
          );
          expect(c.walkSpeed, closeTo(step.abs() / .04, .00001));
          expect(c.walkPhase, greaterThan(phase));
          if (outside != c.inCourtyard) {
            crossings++;
            final next = inCafe(c.viewCamera);
            expect((next.position - observer.position).length, lessThan(.055));
            expect((next.forward - observer.forward).length, lessThan(.01));
            expect((next.lens - observer.lens).abs(), lessThan(.02));
          }
        }
        expect(c.inCourtyard, step > 0);
      }
      expect(crossings, 2);
    },
  );
  test(
    'Door accepts reversible threshold steps and rejects the closed wall and moved furniture',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      final room = c.world;
      expect(
        room.clearWalkingSegment(
          const CafePoint(-4.1, 1.62, 2.45),
          const CafePoint(-4.7, 1.62, 2.45),
        ),
        isFalse,
      );
      const near = CafePoint(-4.15, 1.62, 0), far = CafePoint(-4.25, 1.62, 0);
      expect(room.clearWalkingSegment(near, far), isTrue);
      final yard = room.linkedWorld;
      expect(
        yard.clearWalkingSegment(room.linkedPoint(far), room.linkedPoint(near)),
        isTrue,
      );
      yard.obstacles.add(const Rect.fromLTWH(-.1, 3.06, .2, .1));
      expect(room.clearWalkingSegment(near, far), isFalse);
    },
  );

  test(
    'A saved position just inside either side of the threshold can resume walking',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      c.updateCamera(
        const CafeCamera(
          position: CafePoint(-4.19, 1.62, 0),
          yaw: -math.pi / 2,
        ),
      );
      for (final delta in [.025, -.025]) {
        c.step(0, delta);
        expect(c.inCourtyard, delta > 0);
        final saved = CafeCheckpoint(
          camera: c.camera,
          bodyYaw: c.bodyYaw,
          courtyard: c.inCourtyard,
        );
        expect(
          c.restoreCheckpoint(CafeCheckpoint.decode(saved.encode())),
          isTrue,
        );
        expect(c.inCourtyard, delta > 0);
        expect(
          (c.camera.position - saved.camera.position).length,
          lessThan(1e-8),
        );
      }
    },
  );
  test('Diagonal walking keeps its clear component along furniture', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.world.obstacles
      ..clear()
      ..add(const Rect.fromLTWH(0, -2, 1, 4));
    c.updateCamera(const CafeCamera(position: CafePoint(-.23, 1.62, 0)));
    for (var i = 0; i < 10; i++) {
      expect(c.freeStep(.035, .04, .1), isTrue);
      expect(c.world.canStand(c.camera.position), isTrue);
    }
    expect(c.camera.position.x, closeTo(-.23, 1e-8));
    expect(c.camera.position.z, closeTo(-.4, 1e-8));
    expect(c.freeStep(.04, 0, .1), isFalse);
    var repaints = 0;
    c.addListener(() => repaints++);
    expect(c.freeStep(.04, 0, .1), isFalse);
    expect(repaints, 0);
  });

  test(
    'A held direction slips past either nearby edge and stops at the middle',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      c.world.obstacles
        ..clear()
        ..add(const Rect.fromLTWH(-.8, -1.2, 1.0, 1.2));
      for (final x in [-.97, .37]) {
        c.updateCamera(CafeCamera(position: CafePoint(x, 1.62, .24)));
        for (var frame = 0; frame < 32; frame++) {
          expect(c.freeStep(0, .026, .04), isTrue);
          expect(c.world.canStand(c.camera.position), isTrue);
          expect((c.camera.position.x - x).abs(), lessThan(.10));
          expect(c.viewCamera.yaw, closeTo(0, .02));
        }
        expect(c.camera.position.z, lessThan(-.40));
        expect((c.camera.position.x - x).abs(), greaterThanOrEqualTo(.05));
        final stoppedAt = c.camera.position;
        c.stopWalking(smooth: true);
        c.advanceSettle(1);
        expect(c.camera.position, stoppedAt);
      }
      const blocked = CafeCamera(position: CafePoint(-.3, 1.62, .24));
      c.updateCamera(blocked);
      expect(c.freeStep(0, .026, .04), isFalse);
      expect(c.camera.position, blocked.position);
    },
  );

  test('The path turns immediately and the view leads the body', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.world.obstacles.clear();
    for (final fps in [30, 60, 120]) {
      for (final angle in [-math.pi / 2, math.pi / 2, math.pi]) {
        c.updateCamera(const CafeCamera(position: CafePoint(-.5, 1.62, 0)));
        final step = .64 / fps;
        c.freeStep(0, step, 1 / fps);
        final start = c.camera.position;
        var reached = 0;
        for (var i = 1; i <= fps; i++) {
          expect(
            c.freeStep(step * math.sin(angle), step * math.cos(angle), 1 / fps),
            isTrue,
          );
          final view = c.viewCamera.yaw;
          if (i == 1) {
            expect(
              c.camera.position.x - start.x,
              closeTo(step * math.sin(angle), 1e-8),
            );
            expect(
              c.camera.position.z - start.z,
              closeTo(-step * math.cos(angle), 1e-8),
            );
            expect(view.abs(), greaterThan(c.bodyYaw.abs()));
          }
          if (reached == 0 && (view.abs() - angle.abs()).abs() < math.pi / 36) {
            reached = i;
          }
        }
        expect(reached, greaterThan(0));
        expect(reached / fps, lessThan(angle.abs() > 2 ? .5 : .3));
        expect(c.bodyYaw.abs(), closeTo(angle.abs(), .001));
        c.stopWalking();
      }
    }
  });

  test('Release mid-turn holds the view and the next stick starts from it', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.world.obstacles.clear();
    c.updateCamera(const CafeCamera(position: CafePoint(-.5, 1.62, 0)));
    c.freeStep(.04, 0, .06);
    final yaw = c.viewCamera.yaw;
    c.stopWalking(smooth: true);
    c.advanceSettle(.4);
    expect(c.viewCamera.yaw, closeTo(yaw, 1e-8));
    c.advanceSettle(1);
    expect(c.viewCamera.yaw, closeTo(yaw, 1e-8));
    c.freeStep(0, .02, .04);
    c.lookAround(2.3, 0);
    final looked = c.viewCamera.yaw;
    c.freeStep(-.03, 0, .04);
    expect(c.viewCamera.yaw, closeTo(looked, 1e-8));
    c.stopWalking(smooth: true);
    c.advanceSettle(1);
    final start = c.camera.position;
    c.freeStep(0, .03, .04);
    expect(
      c.camera.position.x - start.x,
      closeTo(.03 * math.sin(looked), 1e-8),
    );
    expect(
      c.camera.position.z - start.z,
      closeTo(-.03 * math.cos(looked), 1e-8),
    );
    expect(c.viewCamera.yaw, closeTo(looked, 1e-8));
  });

  testWidgets('A slow start on open ground can still steer and look', (
    tester,
  ) async {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.updateCamera(const CafeCamera(position: CafePoint(-.9, 1.62, 0)));
    c.world.faces.clear();
    c.world.plants.clear();
    c.world.obstacles.clear();
    final selected = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScene(
          controller: c,
          hardwareRendering: false,
          onObjectSelected: selected.add,
        ),
      ),
    );
    final start = c.camera.position;
    final left = await tester.startGesture(const Offset(120, 500));
    await left.moveBy(const Offset(0, -5));
    await tester.pump(const Duration(milliseconds: 600));
    expect(c.camera.position, start);
    await left.moveBy(const Offset(0, -30));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    expect(ring, findsOneWidget);
    expect(c.camera.position.z, lessThan(start.z));
    await left.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    final stopped = c.camera.position;
    final yaw = c.viewCamera.yaw;
    final right = await tester.startGesture(const Offset(600, 320));
    await tester.pump(const Duration(milliseconds: 650));
    await right.moveBy(const Offset(-50, 0));
    await tester.pump();
    await right.up();
    expect(c.viewCamera.yaw, greaterThan(yaw + .20));
    expect(c.camera.position, stopped);
    expect(selected, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('A delayed short desk touch still uses the object once', (
    tester,
  ) async {
    final c = CafeViewController(
      seat: CafeSeat.window,
      focusWindowDesk: true,
      writingDesk: true,
      reducedDetail: true,
    );
    addTearDown(c.dispose);
    final selected = <String>[], actions = <String>[];
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 690);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScene(
          controller: c,
          deskOnly: true,
          hardwareRendering: false,
          onObjectSelected: selected.add,
          onItemActivated: (id) {
            actions.add(id);
            return true;
          },
        ),
      ),
    );
    await tester.pump();
    const id = 'desk.window.cup';
    final camera = c.viewCamera;
    const size = Size(320, 690);
    final point = c.world
        .facesForObject(id)
        .map((f) => CafeRenderer.project(f.center, camera, size))
        .nonNulls
        .firstWhere(
          (p) =>
              (Offset.zero & size).contains(p) &&
              CafeRenderer.pick(p, camera, size, c.world)?.objectId == id,
        );
    final quick = await tester.startGesture(point);
    // Deliver the release after the timer has fired, but preserve the
    // original hardware event time of the user's 120ms touch.
    await tester.pump(const Duration(milliseconds: 800));
    expect(selected, isEmpty);
    await quick.up(timeStamp: const Duration(milliseconds: 120));
    await tester.pump();
    expect(actions, [id]);
    expect(selected, isEmpty);
    final hold = await tester.startGesture(point);
    await tester.pump(const Duration(milliseconds: 800));
    expect(selected, isEmpty);
    await hold.up(timeStamp: const Duration(milliseconds: 800));
    await tester.pump();
    expect(selected, [id]);
    expect(actions, [id]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('A hold selects an object once and never becomes a tap', (
    tester,
  ) async {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.world.faces.clear();
    c.world.plants.clear();
    c.world.obstacles.clear();
    c.updateCamera(const CafeCamera(position: CafePoint(-.9, 1.62, 0)));
    const aim = Offset(560, 300);
    final view = c.viewCamera;
    final center =
        view.position + CafeRenderer.ray(aim, view, const Size(800, 600)) * 3;
    final u = view.up * .25, r = view.right * .25;
    c.world.faces.add(
      CafeFace(
        [center - u - r, center - u + r, center + u + r, center + u - r],
        const Color(0xff886644),
        objectId: 'lamp',
        doubleSided: true,
      ),
    );
    final selected = <String>[], actions = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScene(
          controller: c,
          hardwareRendering: false,
          onObjectSelected: selected.add,
          onItemActivated: (id) {
            actions.add(id);
            return true;
          },
        ),
      ),
    );
    await tester.longPressAt(aim);
    await tester.pump();
    expect(selected, ['lamp']);
    expect(actions, isEmpty);
    await tester.tapAt(aim);
    await tester.pump();
    expect(actions, ['lamp']);
    expect(selected, ['lamp']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('A long swipe keeps the next turn within thumb reach', (
    tester,
  ) async {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.updateCamera(const CafeCamera(position: CafePoint(-.9, 1.62, 0)));
    c.world.faces.clear();
    c.world.plants.clear();
    c.world.obstacles.clear();
    await tester.pumpWidget(
      MaterialApp(home: CafeScene(controller: c, hardwareRendering: false)),
    );
    final thumb = await tester.startGesture(const Offset(100, 520));
    await thumb.moveBy(const Offset(0, -150));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final start = c.camera.position;
    await thumb.moveBy(const Offset(40, 40));
    await tester.pump(const Duration(milliseconds: 32));
    expect(c.camera.position.x, greaterThan(start.x));
    expect(c.camera.position.z, closeTo(start.z, .0001));
    await thumb.up();
    final stop = c.camera.position;
    await tester.pump(const Duration(milliseconds: 100));
    expect(c.camera.position, stop);
    await tester.pumpWidget(const SizedBox());
  });

  test('Looking with a held control keeps its world direction', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.world.obstacles.clear();
    c.updateCamera(const CafeCamera(position: CafePoint(-.5, 1.62, 0)));
    expect(c.freeStep(0, .03, .04), isTrue);
    final before = c.viewCamera.yaw;
    c.lookAround(1.4, .06);
    expect(c.viewCamera.yaw, closeTo(before - 1.4, .015));
    c.lookAround(2.0, 0);
    final looked = c.viewCamera.yaw;
    expect(looked, closeTo(before - 3.4 + 2 * math.pi, .001));
    for (var frame = 0; frame < 15; frame++) {
      expect(c.freeStep(0, .03, .04), isTrue);
      expect(c.viewCamera.yaw, closeTo(looked, .015));
    }
    expect(c.camera.position.x, closeTo(-.5, 1e-8));
    expect(c.camera.position.z, closeTo(-.48, 1e-8));
    final restYaw = c.viewCamera.yaw;
    c.stopWalking(smooth: true);
    c.advanceSettle(1);
    expect(c.viewCamera.yaw, closeTo(restYaw, .01));
    c.lookAround(0, .70);
    expect(c.viewCamera.pitch, greaterThan(-.13));
  });

  test(
    'Looking sideways during a crossing keeps the observer on the same path',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      for (final z in [-.9, 0.0, .9]) {
        for (final yaw in [-math.pi * .75, -math.pi * .5, 0.0, math.pi * .5]) {
          c.inCourtyard = false;
          c.updateCamera(
            CafeCamera(
              position: CafePoint(-4.195, 1.62, z),
              yaw: yaw,
              pitch: -.12,
            ),
          );
          final before = c.viewCamera;
          expect(
            c.freeStep(-.01 * math.cos(yaw), -.01 * math.sin(yaw), .02),
            isTrue,
          );
          expect(c.inCourtyard, isTrue);
          final after = c.world.linkedCamera(c.viewCamera);
          expect(
            (after.position - before.position).length,
            lessThan(.05),
            reason: 'z=$z yaw=$yaw',
          );
          expect((after.forward - before.forward).length, lessThan(.015));
        }
      }
    },
  );
  test('A wide orbit keeps its height and angle as it crosses the doorway', () {
    final c = CafeViewController(reducedDetail: true);
    addTearDown(c.dispose);
    CafeCamera inCafe(CafeCamera pose) =>
        c.inCourtyard ? c.world.linkedCamera(pose) : pose;
    var crossings = 0;
    for (final side in [-1.0, 1.0]) {
      c.inCourtyard = false;
      c.updateCamera(
        const CafeCamera(
          position: CafePoint(-3.82, 1.62, 0),
          yaw: -math.pi / 2,
          pitch: -.10,
        ),
      );
      expect(c.freeStep(0, .022, .04), isTrue);
      c.lookAround(side * .98, .27);
      for (final step in [.022, -.022]) {
        for (var frame = 0; frame < 50; frame++) {
          final outside = c.inCourtyard;
          final view = inCafe(c.viewCamera);
          final actor = inCafe(c.camera);
          expect(c.freeStep(0, step, .04), isTrue);
          expect(
            (inCafe(c.camera).position - actor.position).length,
            closeTo(step.abs(), 1e-9),
          );
          expect(c.world.canStand(c.camera.position), isTrue);
          if (outside == c.inCourtyard) continue;
          crossings++;
          final next = inCafe(c.viewCamera);
          expect((view.position - next.position).length, lessThan(.055));
          expect((view.forward - next.forward).length, lessThan(.035));
        }
        expect(c.inCourtyard, step > 0);
      }
    }
    expect(crossings, 4);
  });

  testWidgets(
    'The held thumb crosses the central doorway in both directions on slow frames',
    (tester) async {
      final c = CafeViewController();
      addTearDown(c.dispose);
      c.updateCamera(
        const CafeCamera(
          position: CafePoint(-4.02, 1.62, 0),
          yaw: -math.pi / 2,
        ),
      );
      for (final room in [c.world, c.world.linkedWorld]) {
        room.faces.clear();
        room.plants.clear();
      }
      await tester.pumpWidget(
        MaterialApp(home: CafeScene(controller: c, hardwareRendering: false)),
      );
      final left = await tester.startGesture(const Offset(100, 480));
      await left.moveBy(const Offset(0, -40));
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(c.inCourtyard, isTrue);
      expect(ring, findsOneWidget);
      final z = c.camera.position.z;
      await tester.pump(const Duration(milliseconds: 200));
      expect(c.camera.position.z, lessThan(z));
      await left.moveTo(const Offset(100, 520));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(c.inCourtyard, isFalse);
      expect(ring, findsOneWidget);
      await left.up();
      await tester.pump();
      expect(ring, findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
  test('A cold room can prepare moving picks without scanning all faces', () {
    final world = CafeWorld(reducedDetail: true);
    final surface = CafeFace(
      const [
        CafePoint(-1, 0, -1),
        CafePoint(1, 0, -1),
        CafePoint(1, 2, -1),
        CafePoint(-1, 2, -1),
      ],
      const Color(0xff806843),
      objectId: 'probe',
    );
    world.faces
      ..clear()
      ..addAll(
        List.filled(1500, CafeFace(surface.points, const Color(0x00806843))),
      )
      ..add(surface);
    const camera = CafeCamera(position: CafePoint(0, 1, 0), pitch: 0);
    const size = Size(390, 844);
    final center = size.center(Offset.zero);

    expect(CafeRenderer.prepareMovingPick(world), isFalse);
    expect(
      CafeRenderer.pick(center, camera, size, world, moving: true),
      isNull,
    );
    for (var i = 0; i < 60 && !CafeRenderer.prepareMovingPick(world); i++) {}
    expect(
      CafeRenderer.pick(center, camera, size, world, moving: true)?.objectId,
      'probe',
    );
    expect(
      CafeRenderer.movingHintAnchor(world, 'probe', surface.center).y,
      surface.center.y,
    );
  });

  testWidgets(
    'Walking shows one visible nearby cue and release restores rest outlines',
    (tester) async {
      final c = CafeViewController(reducedDetail: true);
      addTearDown(c.dispose);
      c.updateCamera(const CafeCamera(position: CafePoint(-1.22, 1.62, 0)));
      c.world.faces.clear();
      c.world.plants.clear();
      c.world.obstacles.clear();

      // Put a small tappable plane on the first side probe of the real
      // third-person camera and a second action further to the other side.
      const viewport = Size(800, 600);
      final view = c.viewCamera;
      void prop(String id, double x) {
        final ray = CafeRenderer.ray(Offset(x, 312), view, viewport);
        final center = view.position + ray * 3.3;
        final right = view.right * .2, up = view.up * .19;
        c.world.objects[id] = CafeObject(
          id,
          id,
          CafeObjectKind.prop,
          center,
          type: CafeItemType.lamp,
        );
        c.world.faces.add(
          CafeFace(
            [
              center - right - up,
              center + right - up,
              center + right + up,
              center - right + up,
            ],
            const Color(0xff806843),
            objectId: id,
            doubleSided: true,
          ),
        );
      }

      const front = 'test-cue-front', other = 'test-cue-side';
      final actions = <String>[];
      prop(front, .66 * viewport.width);
      prop(other, .34 * viewport.width);
      await tester.pumpWidget(
        MaterialApp(
          home: CafeScene(
            controller: c,
            hardwareRendering: false,
            moment: DateTime(2026, 12, 7, 12),
            onItemActivated: (id) {
              actions.add(id);
              return true;
            },
          ),
        ),
      );
      await tester.pump();
      final cue = find.byKey(const ValueKey('cafe-moving-item-hint'));
      final rest = find.byKey(const ValueKey('cafe-item-edges'));
      expect(cue, findsNothing);
      final thumb = await tester.startGesture(const Offset(105, 520));
      await thumb.moveBy(const Offset(0, -40));
      final start = c.camera.position;
      for (var i = 0; i < 6 && cue.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(cue, findsOneWidget);
      expect(tester.widget<Text>(cue).data, '조명 끄기');
      expect(tester.getSize(cue).width, lessThan(viewport.width / 2));
      expect(
        find.ancestor(of: cue, matching: find.byType(IgnorePointer)),
        findsWidgets,
      );
      await tester.pump(const Duration(milliseconds: 34));
      expect(cue, findsOneWidget);
      expect(tester.widget<Text>(cue).data, '조명 끄기');
      expect(actions, isEmpty);
      expect(rest, findsNothing);
      expect((c.camera.position - start).length, greaterThan(0));

      // A new opaque foreground face must win the next visibility probe.
      final face = c.world.faces.first;
      c.world.faces.add(
        CafeFace(
          face.points
              .map((p) => CafePoint.lerp(p, view.position, .35))
              .toList(),
          const Color(0xff28231e),
        ),
      );
      await tester.pump(const Duration(milliseconds: 180));
      expect(cue, findsNothing);
      c.world.faces.removeLast();

      await thumb.up();
      final stopped = c.camera.position;
      await tester.pump();
      expect(cue, findsNothing);
      for (var i = 0; i < 22 && rest.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(rest, findsOneWidget);
      expect(c.camera.position, stopped);
      expect(actions, isEmpty);

      final aim = CafeRenderer.project(
        c.world.objects[front]!.pivot,
        c.viewCamera,
        viewport,
      )!;
      final nudge = await tester.startGesture(aim);
      await nudge.moveBy(const Offset(8, 0));
      await nudge.up();
      await tester.pump();
      expect(actions, isEmpty);
      await tester.tapAt(aim);
      await tester.pump();
      expect(actions, [front]);

      c.updateCamera(const CafeCamera(position: CafePoint(-1.22, 1.62, 0)));
      await tester.pump();
      final continued = await tester.startGesture(const Offset(105, 520));
      await continued.moveBy(const Offset(0, -40));
      for (var i = 0; i < 6 && cue.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(cue, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1101));
      expect(cue, findsNothing);
      expect(rest, findsNothing);
      await continued.up();
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('An immediate second thumb drag interrupts pending outlines', (
    tester,
  ) async {
    final c = CafeViewController(reducedDetail: true);
    addTearDown(c.dispose);
    final desk = c.world.targetAnchor(CafeTarget.window);
    c.updateCamera(
      CafeCamera(position: CafePoint(-2.2, 1.62, desk.z), yaw: -math.pi / 2),
    );
    c.world.obstacles.clear();
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScene(
          controller: c,
          hardwareRendering: false,
          moment: DateTime(2026, 12, 7, 12),
          onItemActivated: (_) => true,
        ),
      ),
    );
    final glow = find.byKey(const ValueKey('cafe-item-edges'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(glow, findsNothing);

    Future<TestGesture> startWalking() async {
      final thumb = await tester.startGesture(const Offset(100, 480));
      await thumb.moveBy(const Offset(0, -42));
      await tester.pump();
      expect(ring, findsOneWidget);
      return thumb;
    }

    final first = await startWalking();
    await tester.pump(const Duration(milliseconds: 90));
    await first.up();
    await tester.pump();
    final start = c.camera.position;

    final second = await startWalking();
    for (var i = 0; i < 7; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(ring, findsOneWidget);
      expect(glow, findsNothing);
    }
    expect((c.camera.position - start).length, greaterThan(.05));
    await second.up();
    await tester.pump();
    for (var i = 0; i < 45 && glow.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(glow, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'A held thumb travels the same distance across uneven frame intervals',
    (tester) async {
      final c = CafeViewController();
      addTearDown(c.dispose);
      c.world.faces.clear();
      c.world.plants.clear();
      const start = CafeCamera(position: CafePoint(-.90, 1.62, 0));
      c.updateCamera(start);
      await tester.pumpWidget(
        MaterialApp(home: CafeScene(controller: c, hardwareRendering: false)),
      );
      Future<double> walk(List<int> intervals) async {
        final left = await tester.startGesture(const Offset(100, 480));
        await left.moveBy(const Offset(0, -40));
        await tester.pump();
        for (final ms in intervals) {
          await tester.pump(Duration(milliseconds: ms));
        }
        final distance = (start.position - c.camera.position).length;
        await left.up();
        final stopped = c.camera.position;
        await tester.pump(const Duration(milliseconds: 250));
        expect(c.camera.position, stopped);
        c.updateCamera(start);
        await tester.pump();
        return distance;
      }

      final regular = await walk(List.filled(25, 40));
      final uneven = await walk([
        for (var i = 0; i < 5; i++) ...[120, 80],
      ]);
      final slow = await walk([
        for (var i = 0; i < 5; i++) ...[180, 20],
      ]);
      final onThreshold = await walk([239, 239, 239, 239]);
      final overThreshold = await walk([241, 241, 241, 241]);
      final suspended = await walk([1000]);
      expect(regular, greaterThan(.4));
      expect(overThreshold, closeTo(onThreshold, .006));
      expect(uneven, closeTo(regular, .003));
      expect(slow, closeTo(regular, .003));
      expect(suspended, lessThan(.08));
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Left thumb walks while the right thumb looks; release stops', (
    tester,
  ) async {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.updateCamera(const CafeCamera(position: CafePoint(-.90, 1.62, 0)));
    c.world.faces.clear();
    c.world.plants.clear();
    await tester.pumpWidget(
      MaterialApp(home: CafeScene(controller: c, hardwareRendering: false)),
    );
    final start = c.camera.position;
    final left = await tester.startGesture(const Offset(100, 480));
    await tester.pump();
    expect(ring, findsNothing);
    await left.moveBy(const Offset(0, -35));
    await tester.pump();
    expect(tester.getCenter(ring), const Offset(100, 480));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 32));
    }
    expect((c.camera.position - start).length, greaterThan(.015));
    final yaw = c.camera.yaw, position = c.camera.position;
    final right = await tester.startGesture(const Offset(600, 420));
    await right.moveBy(const Offset(11, 0));
    await tester.pump(const Duration(milliseconds: 32));
    expect(c.viewCamera.yaw, closeTo(yaw - .0572, .002));
    await right.moveBy(const Offset(80, 0));
    await tester.pump(const Duration(milliseconds: 32));
    expect(c.viewCamera.yaw, lessThan(yaw - .32));
    await right.up();
    await tester.pump(const Duration(milliseconds: 32));
    expect(ring, findsOneWidget);
    expect((c.camera.position - position).length, greaterThan(.001));
    // A second fingertip can briefly land and lift between look gestures.
    await tester.tapAt(const Offset(590, 385));
    await tester.pump(const Duration(milliseconds: 32));
    expect(ring, findsOneWidget);
    expect(c.travelling, isFalse);
    await left.up();
    await tester.pump();
    final end = c.camera.position;
    expect(ring, findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(c.camera.position, end);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Returning to the center stops; cancel and covering the scene discard the thumb',
    (tester) async {
      final c = CafeViewController();
      addTearDown(c.dispose);
      c.updateCamera(const CafeCamera(position: CafePoint(-.90, 1.62, 0)));
      c.world.faces.clear();
      c.world.plants.clear();
      Widget scene(bool active) => MaterialApp(
        home: TickerMode(
          enabled: active,
          child: CafeScene(controller: c, hardwareRendering: false),
        ),
      );
      await tester.pumpWidget(scene(true));
      const center = Offset(100, 480);
      final left = await tester.startGesture(center);
      await left.moveBy(const Offset(25, -30));
      await tester.pump(const Duration(milliseconds: 32));
      await left.moveTo(center);
      await tester.pump(const Duration(milliseconds: 32));
      final pos = c.camera.position;
      await tester.pump(const Duration(milliseconds: 32));
      expect(c.camera.position, pos);
      await left.cancel();
      await tester.pump();
      expect(ring, findsNothing);
      final again = await tester.startGesture(center);
      await again.moveBy(const Offset(0, -32));
      await tester.pump();
      expect(ring, findsOneWidget);
      await tester.pumpWidget(scene(false));
      await tester.pump();
      expect(ring, findsNothing);
      final interrupted = c.camera.position;
      await tester.pumpWidget(scene(true));
      await again.up();
      await tester.pump();
      expect(c.camera.position, interrupted);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('Lifting the steering finger stops with a second finger down', (
    tester,
  ) async {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.updateCamera(const CafeCamera(position: CafePoint(-.90, 1.62, 0)));
    c.world.faces.clear();
    c.world.plants.clear();
    await tester.pumpWidget(
      MaterialApp(home: CafeScene(controller: c, hardwareRendering: false)),
    );

    for (final cancel in [false, true]) {
      final thumb = await tester.startGesture(const Offset(100, 480));
      await thumb.moveBy(const Offset(0, -42));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(ring, findsOneWidget);

      // Two touches in the same corner used to be combined into one drag.
      final other = await tester.startGesture(const Offset(160, 505));
      await tester.pump();
      final stop = c.camera.position;
      if (cancel) {
        await thumb.cancel();
      } else {
        await thumb.up();
      }
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 80));
        expect(c.camera.position, stop);
        expect(ring, findsNothing);
      }
      await other.moveBy(const Offset(0, -40));
      await tester.pump(const Duration(milliseconds: 80));
      expect(c.camera.position, stop);
      await other.up();
      await tester.pump();
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('A touch during joystick movement does not become a floor tap', (
    tester,
  ) async {
    final c = CafeViewController(reducedDetail: true);
    addTearDown(c.dispose);
    c.updateCamera(
      const CafeCamera(
        position: CafePoint(.05, 1.62, CafeLayout.gardenAisle),
        yaw: -math.pi / 2,
        pitch: -.25,
      ),
    );
    var floorTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScene(
          controller: c,
          hardwareRendering: false,
          onWalk: (_) => floorTaps++,
        ),
      ),
    );
    final scene = find.byKey(const ValueKey('cafe-third-person-view'));
    final size = tester.getSize(scene);
    final floor =
        [
              for (final x in [-2.7, -3.0, -3.3])
                for (final dz in [-.38, .32])
                  CafeRenderer.project(
                    CafePoint(x, 0, CafeLayout.gardenAisle + dz),
                    c.viewCamera,
                    size,
                  ),
            ].nonNulls
            .where((p) => (Offset.zero & size).contains(p))
            .firstWhere(
              (p) =>
                  CafeRenderer.pick(
                    p,
                    c.viewCamera,
                    size,
                    c.world,
                    useCamera: c.actorCamera,
                  )?.floor ==
                  true,
            );
    await tester.tapAt(floor);
    expect(floorTaps, 1);

    final thumb = await tester.startGesture(const Offset(100, 480));
    await thumb.moveBy(const Offset(0, -35));
    // Deliver both contacts before the next frame rebuilds the tap handlers.
    final other = await tester.startGesture(floor);
    await thumb.up();
    await tester.pump();
    await other.up();
    await tester.pump(const Duration(milliseconds: 300));
    expect(floorTaps, 1);
    expect(ring, findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('A short joystick swipe stops without starting a route', (
    tester,
  ) async {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.updateCamera(const CafeCamera(position: CafePoint(-.90, 1.62, 0)));
    var floorTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScene(
          controller: c,
          hardwareRendering: false,
          onWalk: (_) => floorTaps++,
        ),
      ),
    );
    final thumb = await tester.startGesture(const Offset(110, 480));
    await thumb.moveBy(const Offset(0, -12));
    await tester.pump();
    expect(ring, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 80));
    final stop = c.camera.position;
    await thumb.up();
    await tester.pump(const Duration(seconds: 1));
    expect(c.camera.position, stop);
    expect(c.walkSpeed, 0);
    expect(floorTaps, 0);
    expect(ring, findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Mouse drags and seated touch drags only look around', (
    tester,
  ) async {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.world.faces.clear();
    c.world.plants.clear();
    await tester.pumpWidget(
      MaterialApp(home: CafeScene(controller: c, hardwareRendering: false)),
    );
    Future<void> look(PointerDeviceKind kind) async {
      final position = c.camera.position, yaw = c.camera.yaw;
      final pointer = await tester.startGesture(
        const Offset(110, 460),
        kind: kind,
      );
      await pointer.moveBy(const Offset(26, 0));
      await pointer.moveBy(const Offset(21, 0));
      await tester.pump();
      expect(ring, findsNothing);
      expect(c.camera.yaw, isNot(closeTo(yaw, .01)));
      expect(c.camera.position, position);
      await pointer.up();
    }

    await look(PointerDeviceKind.mouse);
    c.sit(CafeSeat.window);
    c.updateCamera(c.destination!);
    c.finishTravel();
    await tester.pump();
    await look(PointerDeviceKind.touch);
    await tester.pumpWidget(const SizedBox());
  });
}
