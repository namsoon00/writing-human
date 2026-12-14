import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_chase_camera.dart';
import 'package:writing_human/cafe/cafe_layout.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/ui/cafe_scene.dart';
import 'package:writing_human/ui/cafe_screen.dart';

Future<void> _enter(WidgetTester tester, {TextScaler? textScaler}) async {
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      builder: textScaler == null
          ? null
          : (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
      home: const Scaffold(body: Text('Previous screen')),
    ),
  );
  navigator.currentState!.push<void>(
    MaterialPageRoute(
      builder: (context) => Scaffold(
        body: CafeScreen(
          books: const [],
          onWrite: (seat, book) async {
            Navigator.of(context).pop();
            return true;
          },
          onLeave: () => Navigator.of(context).pop(),
          onRetry: () {},
        ),
      ),
    ),
  );
  // Fish and changing light intentionally keep scheduling frames at the new
  // entrance. Wait for the usable screen, not for all scenery to become idle.
  for (var i = 0; i < 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    final edit = find.byKey(const ValueKey('room-edit'));
    if (edit.evaluate().isNotEmpty &&
        tester.widget<IconButton>(edit).onPressed != null) {
      await tester.pump(const Duration(milliseconds: 400));
      return;
    }
  }
  fail('Cafe did not become ready');
}

void main() {
  test('Eye-height cameras have orthonormal axes and valid seated poses', () {
    for (final c in [
      CafeCamera.entrance,
      ...CafeSeat.values.map(CafeCamera.seated),
    ]) {
      expect(c.isFinite, isTrue);
      expect(c.forward.length, closeTo(1, 1e-10));
      expect(c.up.length, closeTo(1, 1e-10));
      expect(c.forward.dot(c.up), closeTo(0, 1e-10));
      expect(c.right.dot(c.forward), closeTo(0, 1e-10));
    }
    expect(CafeCamera.entrance.position.y, 1.62);
    for (final seat in CafeSeat.values) {
      expect(CafeCamera.seated(seat).position.y, 1.18);
    }
  });

  test('Invalid pointer and camera values cannot poison the view', () {
    final view = CafeViewController();
    addTearDown(view.dispose);
    final before = view.camera;
    view.look(double.nan, 0);
    view.look(0, double.infinity);
    view.step(double.infinity, 0);
    view.updateCamera(const CafeCamera(position: CafePoint(double.nan, 1, 0)));
    expect(view.camera, same(before));
    view.look(20000, 200);
    expect(view.camera.pitch, .65);
    expect(view.camera.yaw.abs(), lessThanOrEqualTo(math.pi));
    view.look(0, -200);
    expect(view.camera.pitch, -.72);
    expect(view.world.canStand(const CafePoint(double.nan, 1, 0)), isFalse);
  });

  test(
    'A close obstacle changes camera distance without rotating the view',
    () {
      final world = CafeWorld();
      world.obstacles
        ..clear()
        ..add(const Rect.fromLTWH(-.4, .30, .9, .70));
      for (final hands in [0.0, .50]) {
        CafeCamera? previous;
        var minHeight = double.infinity, maxHeight = 0.0;
        for (var i = 0; i <= 50; i++) {
          final actor = CafeCamera(
            position: CafePoint(-.94 + i * .02, 1.62, 0),
          );
          final view = cafeChaseCamera(
            actor,
            world,
            bodyYaw: actor.yaw,
            hands: hands,
          );
          expect(view.isFinite, isTrue);
          expect(view.yaw, closeTo(-hands * .85, 1e-8));
          expect(cafeCameraWithinRoom(world, view.position), isTrue);
          if (previous != null) {
            expect(
              (view.position - previous.position).length,
              lessThan(.37),
              reason: 'hands=$hands at x=${actor.position.x}',
            );
          }
          minHeight = math.min(minHeight, view.position.y);
          maxHeight = math.max(maxHeight, view.position.y);
          previous = view;
        }
        expect(maxHeight - minHeight, greaterThan(.15));
      }
    },
  );

  test(
    'Projection rejects geometry behind the camera and shrinks distant objects',
    () {
      const c = CafeCamera(position: CafePoint(0, 1.62, 0), pitch: 0);
      const size = Size(390, 844);
      expect(
        CafeRenderer.project(const CafePoint(0, 1.62, 1), c, size),
        isNull,
      );
      expect(
        CafeRenderer.project(const CafePoint(0, 1.62, -.01), c, size),
        isNull,
      );
      expect(
        CafeRenderer.project(const CafePoint(0, 1.62, -2), c, size),
        const Offset(195, 422),
      );
      final a = CafeRenderer.project(const CafePoint(1, 1.62, -2), c, size)!;
      final b = CafeRenderer.project(const CafePoint(1, 1.62, -4), c, size)!;
      expect(a.dx - 195, closeTo((b.dx - 195) * 2, 1e-9));
    },
  );

  test(
    'The writing desk hides the floor beneath it, but the aisle is pickable',
    () {
      final world = CafeWorld();
      final deskCamera = world.seatedCamera(CafeSeat.window);
      const size = Size(1200, 800);
      final notebook = CafeRenderer.project(
        world.targetDesk(CafeSeat.window) + const CafePoint(0, .035, 0),
        deskCamera,
        size,
      )!;
      final hit = CafeRenderer.pick(notebook, deskCamera, size, world)!;
      expect(hit.target, CafeTarget.window);
      expect(hit.objectId, 'desk.window.book');
      expect(hit.floor, isFalse);

      const aisleCamera = CafeCamera(
        position: CafePoint(-.35, 1.62, CafeLayout.gardenAisle),
        yaw: -math.pi / 2,
        pitch: -.55,
      );
      const aisle = CafePoint(-2.30, 0, CafeLayout.gardenAisle);
      final blank = CafeRenderer.project(aisle, aisleCamera, size)!;
      expect(CafeRenderer.pick(blank, aisleCamera, size, world)!.floor, isTrue);
    },
  );

  test('Every visible fixture can be hit by its own physical surface', () {
    const size = Size(390, 844);
    for (final target in CafeTarget.values.where(
      (t) => t.seat?.availableSeat == t.seat,
    )) {
      final world = CafeWorld(courtyard: target.inCourtyard);
      final origin = world.targetApproach(target);
      final delta = world.targetAnchor(target) - origin;
      final camera = CafeCamera(
        position: origin,
        yaw: math.atan2(delta.x, -delta.z),
        pitch: math.atan2(
          delta.y,
          math.sqrt(delta.x * delta.x + delta.z * delta.z),
        ),
      );
      final hit = CafeRenderer.pick(
        const Offset(195, 422),
        camera,
        size,
        world,
      );
      expect(hit?.target, target, reason: target.name);
    }
  });

  test(
    'Floor routes go around the lounge chair with no wall or corner cutting',
    () {
      final world = CafeWorld();
      final chair = world.objects[CafeWorld.readingChairId]!.pivot;
      const from = CafePoint(-3.85, 1.62, 1.95),
          to = CafePoint(.24, 1.62, 2.88);
      expect(world.canStand(from), isTrue);
      expect(world.canStand(to), isTrue);
      expect(world.clearSegment(from, to), isFalse);
      final path = world.path(from, to);
      expect(path, isNotEmpty);
      expect(path.length, greaterThan(1));
      var current = from;
      for (final p in path) {
        expect(world.canStand(p), isTrue);
        expect(world.clearSegment(current, p), isTrue);
        current = p;
      }
      expect(current.x, to.x);
      expect(world.path(from, CafePoint(chair.x, 1.62, chair.z)), isEmpty);
      expect(world.clearSegment(from, const CafePoint(100, 1.62, 0)), isFalse);
    },
  );

  test(
    'Every object has a walkable reachable approach, including the quiet desk',
    () {
      for (final target in CafeTarget.values.where(
        (t) => t.seat?.availableSeat == t.seat,
      )) {
        final world = CafeWorld(courtyard: target.inCourtyard);
        final entrance = target.inCourtyard
            ? CafeCamera.courtyardEntrance
            : CafeCamera.entrance;
        final approach = world.targetApproach(target);
        expect(world.canStand(approach), isTrue, reason: target.name);
        final path = world.path(entrance.position, approach);
        expect(path, isNotEmpty, reason: target.name);
        var current = entrance.position;
        for (final point in path) {
          expect(
            world.clearSegment(current, point),
            isTrue,
            reason: target.name,
          );
          current = point;
        }
      }
    },
  );

  test(
    'Standing returns beside the current chair and walking never tunnels',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      c.sit(CafeSeat.window);
      expect(c.destination!.position.y, 1.18);
      c.updateCamera(c.destination!);
      c.finishTravel();
      c.stand();
      final beside = c.destination!.position;
      final chair = c.world.objects['desk.window.chair']!;
      expect(c.world.canStand(beside), isTrue);
      expect((beside.z - chair.pivot.z).abs(), greaterThanOrEqualTo(.39));
      expect((beside - c.world.chairApproach(chair.id)).length, lessThan(1e-9));
      c.updateCamera(c.destination!);
      c.finishTravel();
      final before = c.camera;
      c.step(100, 0);
      expect(c.camera, same(before));
    },
  );

  test('Seat travel takes the short turn across the angle boundary', () {
    const a = CafeCamera(position: CafePoint(0, 1.62, 1), yaw: math.pi - .1);
    const b = CafeCamera(position: CafePoint(1, 1.18, 0), yaw: -math.pi + .1);
    final halfway = CafeCamera.interpolate(a, b, .5);
    expect(halfway.yaw, closeTo(math.pi, 1e-9));
    expect(halfway.position.x, .5);
  });

  testWidgets(
    'Narrow cafe entrance keeps the decorate and guide buttons in the header',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _enter(tester, textScaler: const TextScaler.linear(1.6));
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.byTooltip('앞으로 걷기'), findsNothing);
      expect(find.byKey(const ValueKey('cafe-start-writing')), findsNothing);
      final edit = find.byKey(const ValueKey('room-edit'));
      final guide = find.byTooltip('공간 안내');
      final title = find.text('필사 카페');
      expect(edit, findsOneWidget);
      expect(guide, findsOneWidget);
      expect(tester.getCenter(edit).dy, tester.getCenter(guide).dy);
      expect(tester.getCenter(edit).dx, lessThan(tester.getCenter(guide).dx));
      expect(tester.getCenter(title).dx, 160);
      expect(tester.getSize(edit).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(edit).height, greaterThanOrEqualTo(48));
      expect(find.byTooltip('공간 꾸미기'), findsOneWidget);
      expect(
        find.descendant(of: edit, matching: find.byIcon(Icons.chair_outlined)),
        findsOneWidget,
      );
      await tester.tap(edit);
      await tester.pumpAndSettle();
      expect(find.text('공간 꾸미기'), findsOneWidget);
      expect(edit, findsNothing);
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(edit, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(CafeScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Clicking empty floor walks there; dragging only turns the view',
    (tester) async {
      await _enter(tester);
      final scene = find.byKey(const ValueKey('cafe-third-person-view'));
      final c = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      final size = tester.getSize(scene);
      // The entrance camera changed with the wide central passage. Choose a
      // visible, reachable patch of actual floor rather than an old world point
      // that may now be outside the viewport.
      final point =
          [
            for (final y in [.8, .7, .6])
              for (final x in [.5, .6, .4, .7, .3])
                Offset(size.width * x, size.height * y),
          ].firstWhere((point) {
            final hit = CafeRenderer.pick(point, c.viewCamera, size, c.world);
            return hit != null &&
                hit.floor &&
                c.world.canStand(hit.position) &&
                (hit.position - c.camera.position).length > .5 &&
                c.world.path(c.camera.position, hit.position).isNotEmpty;
          });
      final hit = CafeRenderer.pick(point, c.viewCamera, size, c.world)!;
      expect(hit.floor, isTrue);
      await tester.tapAt(tester.getTopLeft(scene) + point);
      await tester.pump();
      for (var i = 0; i < 120 && c.travelling; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(c.travelling, isFalse);
      expect(c.camera.position.x, closeTo(hit.position.x, 1e-6));
      expect(c.camera.position.z, closeTo(hit.position.z, 1e-6));
      final origin = c.camera.position, yaw = c.camera.yaw;
      await tester.dragFrom(const Offset(380, 250), const Offset(-70, 30));
      await tester.pump();
      expect(c.travelling, isFalse);
      await tester.pump(const Duration(milliseconds: 300));
      expect(c.camera.position, same(origin));
      expect(c.camera.yaw, isNot(yaw));
      expect(c.seat, isNull);
    },
  );

  testWidgets(
    'A real lounge chair click sits and offers books in the same seat',
    (tester) async {
      await _enter(tester);
      final scene = find.byKey(const ValueKey('cafe-third-person-view'));
      final c = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      final centre = c.world.targetAnchor(CafeTarget.shared);
      final eye = c.world.targetApproach(CafeTarget.shared);
      c.updateCamera(
        CafeCamera(
          position: eye,
          yaw: math.atan2(centre.x - eye.x, eye.z - centre.z),
          pitch: -.45,
        ),
      );
      await tester.pump();
      final size = tester.getSize(scene);
      final local = c.world.faces
          .where((face) => face.objectId == CafeWorld.readingChairId)
          .map((face) => CafeRenderer.project(face.center, c.viewCamera, size))
          .nonNulls
          .where((point) => (Offset.zero & size).contains(point))
          .firstWhere(
            (point) =>
                CafeRenderer.pick(
                  point,
                  c.viewCamera,
                  size,
                  c.world,
                )?.objectId ==
                CafeWorld.readingChairId,
          );
      await tester.tapAt(tester.getTopLeft(scene) + local);
      // The window fish keep painting while seated; wait for the route,
      // rather than requiring the whole live scene to become idle.
      await tester.pump();
      for (var i = 0; i < 120 && c.travelling; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(c.travelling, isFalse);
      expect(c.seat, CafeSeat.shared);
      expect(c.camera.position.y, closeTo(1.18, 1e-9));
      expect(c.viewCamera, same(c.camera));
      expect(
        find.byKey(const ValueKey('cafe-reading-chair-shelf')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('cafe-start-writing')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Reduced motion finishes the full route without a walking ticker',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _enter(tester);
      await tester.tap(find.byTooltip('공간 안내'));
      await tester.pumpAndSettle();
      final choice = find.byKey(const ValueKey('cafe-seat-shared'));
      await tester.ensureVisible(choice);
      await tester.pumpAndSettle();
      await tester.tap(choice);
      await tester.pumpAndSettle();
      final c = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      expect(c.camera.position.y, closeTo(1.18, 1e-9));
      expect(c.travelling, isFalse);
      expect(c.seat, CafeSeat.shared);
      expect(tester.takeException(), isNull);
    },
  );
}
