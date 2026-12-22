import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_home.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_tea.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/ui/cafe_scene.dart';
import 'package:writing_human/ui/cafe_screen.dart';

class _RejectStore extends MemoryCafeSpaceStore {
  bool reject = false;
  @override
  Future<void> save(CafeSpace value) async {
    if (reject) throw StateError('injected action save failure');
    await super.save(value);
  }
}

void main() {
  testWidgets('Tea and watering begin immediately and take time to finish', (
    tester,
  ) async {
    final c = CafeViewController(seat: CafeSeat.window, focusWindowDesk: true);
    addTearDown(c.dispose);
    await tester.pumpWidget(MaterialApp(home: CafeScene(controller: c)));
    final plant = c.world.objects.values
        .firstWhere((item) => item.type == CafeItemType.plant)
        .id;
    for (final (id, kind, middle, rest) in [
      ('desk.window.cup', CafeUseKind.sip, 1550, 1600),
      ('desk.window.cup', CafeUseKind.refill, 2400, 2450),
      (plant, CafeUseKind.water, 1800, 2150),
      ('desk.window.cup', CafeUseKind.putDown, 1650, 600),
    ]) {
      final done = c.performUse(id, kind);
      expect(c.useFrame!.kind, kind);
      await tester.pump();
      await tester.pump(Duration(milliseconds: middle));
      expect(c.using, isTrue);
      expect(c.useFrame!.progress, inExclusiveRange(0, 1));
      await tester.pump(Duration(milliseconds: rest));
      expect(c.using, isFalse);
      expect(await done, isTrue);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  test('The cup rests at the mouth between the approach and retreat', () {
    const camera = CafeCamera.entrance;
    CafePoint at(double progress) => cafeHeldPoint(
      camera,
      CafeItemType.cup,
      CafeUseFrame(
        'desk.window.cup',
        CafeUseKind.sip,
        progress: progress,
        held: true,
      ),
    );
    expect((at(.40) - at(.60)).length, lessThan(1e-6));
    expect((at(.20) - at(.40)).length, greaterThan(.02));
    expect((at(.85) - at(.60)).length, greaterThan(.02));
  });

  test(
    'v1 and v2 migrate without refilling an empty legacy cup; v3 is strict',
    () {
      for (final version in [1, 2]) {
        final old = const CafeSpace(cupFull: false).toJson()
          ..['version'] = version;
        old.remove('amounts');
        old.remove('uses');
        final read = CafeSpace.decode(jsonEncode(old));
        expect(read.amount('shared.cup'), 0);
        expect(read.amount('garden.cup'), 0);
        expect(read.withAmount('shared.cup', 1).amount('shared.cup'), 1);
      }
      expect(
        const CafeSpace(
          cupFull: false,
          states: {'shared.cup': true},
        ).amount('shared.cup'),
        3,
      );
      final original = const CafeSpace()
          .withAmount('shared.cup', 2)
          .withUse('plant.3.77_-3.9', true);
      expect(CafeSpace.decode(original.encode()).encode(), original.encode());
      expect(original.withState('shared.cup', false).amount('shared.cup'), 0);
      expect(original.withState('shared.cup', true).amount('shared.cup'), 3);
      expect(original.resetItem('shared.cup').amounts, isEmpty);
      for (final value in [-1, 4, 1.1, '2', null]) {
        final broken = original.toJson()..['amounts'] = {'shared.cup': value};
        expect(
          () => CafeSpace.decode(jsonEncode(broken)),
          throwsFormatException,
        );
      }
      final broken = original.toJson()..remove('uses');
      expect(() => CafeSpace.decode(jsonEncode(broken)), throwsFormatException);
    },
  );

  test(
    'hold locks walking; cancellation and disposal return items without changing saved data',
    () async {
      final c = CafeViewController();
      final original = c.space.encode();
      final pending = c.performUse('shared.cup', CafeUseKind.pickUp);
      c.advanceUse(.5);
      expect(c.walkTo(const CafePoint(1, 1.62, 2)), isFalse);
      c.cancelUse();
      expect(await pending, isFalse);
      expect(c.heldId, isNull);
      expect(c.useFrame, isNull);
      expect(c.space.encode(), original);
      final picked = c.performUse('shared.cup', CafeUseKind.pickUp);
      c.finishUse();
      expect(await picked, isTrue);
      expect(c.heldId, 'shared.cup');
      expect(c.freeStep(.1, 0, .1), isFalse);
      final sip = c.performUse('shared.cup', CafeUseKind.sip);
      c.dispose();
      expect(await sip, isFalse);
    },
  );

  test(
    'cup mesh moves rigidly, saucer stays, and lifted mesh is the picking surface',
    () {
      final world = CafeWorld();
      final pivot = world.objects['shared.cup']!.pivot;
      final camera = CafeCamera(
        position: pivot + const CafePoint(0, .65, .7),
        pitch: -.5,
      );
      final original = world.faces
          .where((f) => f.objectId == 'shared.cup')
          .toList();
      final presented = world
          .presentedFaces(
            camera,
            const CafeUseFrame('shared.cup', CafeUseKind.hold, held: true),
          )
          .where((f) => f.objectId == 'shared.cup')
          .toList();
      final saucer = original.where((f) => f.part == null).toList();
      expect(saucer, isNotEmpty);
      expect(
        presented.where((f) => f.part == null).toList(),
        orderedEquals(saucer),
      );
      final old = original.firstWhere((f) => f.part == 'vessel');
      final moved = presented.firstWhere((f) => f.part == 'vessel');
      expect(
        (old.points[0] - old.points[1]).length,
        closeTo((moved.points[0] - moved.points[1]).length, 1e-9),
      );
      expect((moved.center - old.center).length, greaterThan(.15));
      final center =
          camera.position +
          camera.forward * .48 +
          camera.right * .13 +
          camera.up * (-.05) +
          camera.up * .055;
      const size = Size(390, 844);
      final point = CafeRenderer.project(center, camera, size)!;
      expect(
        CafeRenderer.pick(
          point,
          camera,
          size,
          world,
          use: const CafeUseFrame('shared.cup', CafeUseKind.hold, held: true),
        )?.objectId,
        'shared.cup',
      );
      final sip = world
          .presentedFaces(
            camera,
            const CafeUseFrame(
              'shared.cup',
              CafeUseKind.sip,
              held: true,
              progress: .5,
            ),
          )
          .firstWhere((f) => f.objectId == 'shared.cup' && f.part == 'vessel');
      expect(
        (sip.center - camera.position).length,
        lessThan((moved.center - camera.position).length),
      );
      expect(
        world.faces.where((f) => f.objectId == 'shared.cup').toList(),
        orderedEquals(original),
      );
    },
  );

  test(
    'Desk pours move each vessel from its own place and keep the mesh cached',
    () {
      final now = DateTime(2026, 12, 16, 10);
      final ready = const CafeDeskTea()
          .withLeaves(CafeTea.dongDing)
          .addWater(now.subtract(const Duration(minutes: 1)));
      final world = CafeWorld(space: CafeSpace(deskTea: ready));
      final revision = world.faces.revision;
      final camera = CafeCamera.seated(CafeSeat.window);

      List<CafeFace> sample(String id, CafeUseKind kind, double p) => world
          .presentedObjectFaces(camera, CafeUseFrame(id, kind, progress: p))
          .toList();

      final pot = world.objects[CafeDeskTea.potId]!;
      final water = sample(CafeDeskTea.kettleId, CafeUseKind.fillTeapot, .53);
      final wet = water.firstWhere((face) => face.part == 'tea-liquid');
      expect((wet.points.first - pot.pivot).length, lessThan(.065));
      final before = sample(pot.id, CafeUseKind.pourDeskTea, 0);
      final midway = sample(pot.id, CafeUseKind.pourDeskTea, .53);
      final after = sample(pot.id, CafeUseKind.pourDeskTea, 1);
      final cup = world.objects[CafeDeskTea.cupId]!;
      expect(
        (before.first.center - after.first.center).length,
        lessThan(1e-10),
      );
      expect(
        (midway.first.center - before.first.center).length,
        greaterThan(.1),
      );
      final liquid = after.firstWhere((face) => face.part == 'tea-liquid');
      expect(liquid.points.first.x, cup.pivot.x);
      expect(liquid.points.first.z, cup.pivot.z);
      expect(liquid.color, CafeTea.dongDing.color);
      final saved = CafeWorld(
        space: world.space.withAmount(cup.id, 3).copy(deskTea: ready.pour(3)),
      );
      final restored = saved
          .facesForObject(cup.id)
          .firstWhere((face) => face.part == 'drink' && face.normal.y > .9);
      expect(liquid.center.y, closeTo(restored.center.y, 1e-10));
      expect(midway.where((face) => face.part == 'tea-stream'), isNotEmpty);
      expect(after.where((face) => face.part == 'tea-stream'), isEmpty);
      expect(world.faces.revision, revision);

      final sip = sample(cup.id, CafeUseKind.sipDeskTea, .80);
      final last = sample(cup.id, CafeUseKind.sipDeskTea, 1);
      CafeFace vessel(List<CafeFace> faces) =>
          faces.firstWhere((face) => face.part == 'vessel');
      expect(vessel(sip).center.y, greaterThan(vessel(last).center.y));
      expect(
        (vessel(last).center - vessel(world.facesForObject(cup.id)).center)
            .length,
        lessThan(1e-10),
      );
    },
  );

  test('Tea vessels can be touched with the portrait desk camera', () {
    final controller = CafeViewController(
      seat: CafeSeat.window,
      focusWindowDesk: true,
    );
    addTearDown(controller.dispose);
    final world = controller.world;
    final camera = controller.viewCamera;
    final kettle = world.objects[CafeDeskTea.kettleId]!;
    final cup = world.objects[CafeDeskTea.cupId]!;
    final pot = world.objects[CafeDeskTea.potId]!;
    final tray = world.objects[CafeWorld.teaTrayId]!;
    final vase = world.objects['desk.window.vase']!;
    expect(world.validateLayout(), isNull);
    const marked = CafeSpace(
      home: CafeHome(
        lineBookmark: CafeLineBookmark(
          RegisteredOriginal('tea-line', '한 줄을 남겨요.'),
          PencilMark(0, 3),
        ),
      ),
    );
    expect(CafeWorld(space: marked).validateLayout(), isNull);
    for (final vessel in [kettle, cup, pot]) {
      expect((vessel.pivot - tray.pivot).length, lessThan(.21));
    }
    expect(cup.pivot.x, greaterThan(kettle.pivot.x));
    expect(cup.pivot.x, greaterThan(pot.pivot.x));
    expect(kettle.footprint!.overlaps(cup.footprint!), isFalse);
    expect(kettle.footprint!.overlaps(vase.footprint!), isFalse);
    for (final viewport in [const Size(320, 690), const Size(390, 844)]) {
      Offset project(CafeObject object) =>
          CafeRenderer.project(object.pivot, camera, viewport)!;
      expect(project(kettle).dx, lessThan(project(cup).dx));
      expect(
        (project(kettle).dx - project(vase).dx).abs(),
        greaterThan(viewport.width * .30),
      );
      for (final id in [
        CafeDeskTea.kettleId,
        CafeDeskTea.potId,
        CafeDeskTea.cupId,
      ]) {
        final visible = world
            .facesForObject(id)
            .map((face) => CafeRenderer.project(face.center, camera, viewport))
            .nonNulls
            .where(
              (point) => (Offset.zero & viewport).deflate(8).contains(point),
            )
            .any(
              (point) =>
                  CafeRenderer.pick(point, camera, viewport, world)?.objectId ==
                  id,
            );
        expect(visible, isTrue, reason: '$id should be usable in $viewport');
      }
    }
  });

  test(
    'A pen clears the holder before turning and returns to its exact pose',
    () {
      final view = CafeViewController(
        seat: CafeSeat.window,
        focusWindowDesk: true,
        writingDesk: true,
        selectingDeskPen: true,
      );
      addTearDown(view.dispose);
      final world = view.world;
      final id = CafeWorld.deskPenId(CafeDeskPen.pencil);
      CafePoint center(CafeUseKind kind, double progress) => world
          .presentedObjectFaces(
            view.viewCamera,
            CafeUseFrame(
              id,
              kind,
              progress: progress,
              held: kind != CafeUseKind.pickUp,
            ),
          )
          .first
          .center;
      final original = world.facesForObject(id).first.center;
      expect((center(CafeUseKind.pickUp, 0) - original).length, lessThan(1e-9));
      expect(center(CafeUseKind.pickUp, .36).y, greaterThan(original.y + .12));
      expect(
        (center(CafeUseKind.pickUp, 1) - center(CafeUseKind.hold, 0)).length,
        lessThan(1e-9),
      );
      expect(
        (center(CafeUseKind.putDown, 1) - original).length,
        lessThan(1e-9),
      );
    },
  );

  test('Tea lid lifts and a cup empties without moving its saucer', () {
    final camera = CafeCamera.seated(CafeSeat.window);
    final empty = CafeWorld(writingDesk: true);
    Iterable<CafeFace> leaves(double progress) => empty.presentedObjectFaces(
      camera,
      CafeUseFrame(
        CafeDeskTea.potId,
        CafeUseKind.addTeaLeaves,
        progress: progress,
      ),
    );
    CafePoint lid(double progress) => leaves(
      progress,
    ).firstWhere((face) => face.part == 'tea-lid.closed').center;
    expect(lid(.12).y, greaterThan(lid(0).y));
    expect(lid(.75).y, lessThan(lid(0).y));

    final dish = empty.objects[CafeDeskTea.leafDishId]!;
    CafePoint dishCenter(double progress) =>
        leaves(progress).firstWhere((face) => face.objectId == dish.id).center;
    final restingDish = empty.facesForObject(dish.id).first.center;
    expect((dishCenter(0) - restingDish).length, lessThan(1e-9));
    expect(dishCenter(.55).y, greaterThan(restingDish.y + .08));
    expect((dishCenter(1) - restingDish).length, lessThan(1e-9));
    final selected = CafeUseFrame(
      CafeDeskTea.potId,
      CafeUseKind.addTeaLeaves,
      progress: .62,
      tea: CafeTea.hojicha,
    );
    expect(selected.replaces(dish.id), isTrue);
    expect(
      empty
          .presentedObjectFaces(camera, selected)
          .any((face) => face.color == CafeTea.hojicha.dryColor),
      isTrue,
    );

    final tea = const CafeDeskTea()
        .withLeaves(CafeTea.hojicha)
        .addWater(DateTime(2026, 12, 17))
        .pour(3);
    final full = CafeWorld(
      writingDesk: true,
      space: CafeSpace(deskTea: tea).withAmount(CafeDeskTea.cupId, 3),
    );
    Iterable<CafeFace> drain(double progress) => full.presentedObjectFaces(
      camera,
      CafeUseFrame(
        CafeDeskTea.cupId,
        CafeUseKind.emptyDeskCup,
        progress: progress,
      ),
    );
    expect(drain(.10).any((face) => face.part == 'tea-stream'), isFalse);
    expect(drain(.52).any((face) => face.part == 'tea-stream'), isTrue);
    expect(drain(.52).any((face) => face.part == 'tea-ripple'), isTrue);
    expect(
      drain(.52).firstWhere((face) => face.part == null).center,
      drain(0).firstWhere((face) => face.part == null).center,
    );
    expect(drain(.99).any((face) => face.part == 'tea-stream'), isFalse);
    final sipping = full
        .presentedObjectFaces(
          camera,
          const CafeUseFrame(
            CafeDeskTea.cupId,
            CafeUseKind.sipDeskTea,
            progress: .47,
          ),
        )
        .where((face) => face.part == 'drink' && face.normal.y > .9);
    expect(sipping, isNotEmpty);
    for (final face in sipping) {
      expect(
        face.points.every(
          (point) => (point.y - face.points.first.y).abs() < 1e-8,
        ),
        isTrue,
      );
    }
    expect(tea.emptyPot().leaves, CafeTea.hojicha);
    expect(tea.emptyCup().remaining, 3);
  });

  test('Steeping changes the water and leaves without rebuilding the room', () {
    final now = DateTime(2026, 12, 16, 10);
    final tea = const CafeDeskTea().withLeaves(CafeTea.hojicha).addWater(now);
    final world = CafeWorld(space: CafeSpace(deskTea: tea));
    final revision = world.faces.revision;
    final camera = CafeCamera.seated(CafeSeat.window);
    List<CafeFace> sample(double p) => world
        .presentedObjectFaces(
          camera,
          CafeUseFrame(
            CafeDeskTea.potId,
            CafeUseKind.watchInfusion,
            progress: p,
          ),
        )
        .toList();

    final begin = sample(0), finish = sample(1);
    CafeFace water(List<CafeFace> faces) =>
        faces.firstWhere((face) => face.part == 'infusion');
    expect(water(begin).color, isNot(water(finish).color));
    expect(water(finish).color, CafeTea.hojicha.color);
    expect(water(begin).points, water(finish).points);
    final steam = sample(.25).where((face) => face.part == 'tea-steam');
    expect(steam, isNotEmpty);
    expect(
      steam.any(
        (face) =>
            face.vertexColors!.any((color) => color.a == 0) &&
            face.vertexColors!.any((color) => color.a > 0),
      ),
      isTrue,
    );
    final cupWorld = CafeWorld(
      space: CafeSpace(deskTea: tea.pour(3)).withAmount(CafeDeskTea.cupId, 3),
    );
    final cupSteam = cupWorld.presentedObjectFaces(
      camera,
      const CafeUseFrame(
        CafeDeskTea.cupId,
        CafeUseKind.watchInfusion,
        progress: .5,
      ),
    );
    expect(cupSteam.where((face) => face.part == 'tea-steam'), isNotEmpty);
    expect(cupSteam.where((face) => face.part == 'drink'), isNotEmpty);
    expect(tea.infusionProgress(now), 0);
    expect(
      tea.infusionProgress(now.add(const Duration(seconds: 3))),
      closeTo(3 / 7, 1e-8),
    );
    expect(tea.infusionProgress(tea.readyAt!), 1);
    expect(world.faces.revision, revision);
    expect(world.space.deskTea.remaining, CafeDeskTea.potCapacity);
  });

  test(
    'Preferred leaves, steeping and cup contents survive the room round trip',
    () {
      final now = DateTime(2026, 12, 16, 10);
      final tea = const CafeDeskTea().withLeaves(CafeTea.saejak).addWater(now);
      final space = CafeSpace(deskTea: tea).withAmount(CafeDeskTea.cupId, 0);
      final restored = CafeSpace.decode(space.encode());
      expect(restored.deskTea.steeping(now), isTrue);
      expect(restored.deskTea.canPour(now), isFalse);
      final ready = now.add(Duration(seconds: CafeTea.saejak.cafeSeconds));
      expect(restored.deskTea.canPour(ready), isTrue);
      final poured = restored
          .withAmount(CafeDeskTea.cupId, 3)
          .copy(deskTea: restored.deskTea.pour(3));
      final reopened = CafeSpace.decode(poured.encode());
      expect(reopened.amount(CafeDeskTea.cupId), 3);
      expect(reopened.deskTea.cupTea, CafeTea.saejak);
      expect(reopened.deskTea.remaining, 3);
      expect(CafeSpace.decode(const CafeSpace().encode()).deskTea.remaining, 0);
      expect(CafeTea.values.length, 12);
    },
  );

  test(
    'The ribbon emerges at the foot of the binding and the same paper folds',
    () {
      const id = 'desk.window.book';
      final world = CafeWorld(deskBookmark: true);
      final note = world.objects[id]!;
      final along = CafePoint(-math.sin(note.yaw), 0, math.cos(note.yaw));
      double depth(CafePoint point) => (point - note.pivot).dot(along);
      final stationary = world.faces.where((face) => face.objectId == id);
      final ribbon = stationary.where((face) => face.part == 'desk.bookmark');
      expect(ribbon.length, greaterThan(2));
      expect(depth(ribbon.first.points.first), inInclusiveRange(-.135, -.09));
      expect(depth(ribbon.last.points.last), lessThan(-.18));
      expect(ribbon.last.points.last.y, lessThan(note.pivot.y));
      final segments = ribbon.toList();
      for (var i = 1; i < segments.length; i++) {
        expect(
          (segments[i - 1].points.last - segments[i].points.first).length,
          lessThan(1e-10),
        );
      }

      Iterable<CafeFace> pages(Iterable<CafeFace> faces) => faces.where(
        (face) =>
            face.surface == CafeSurface.paper &&
            face.part == null &&
            face.normal.y > .95 &&
            (face.center.y - note.pivot.y) > .027 &&
            (face.center.y - note.pivot.y) < .042,
      );
      final opening = world.presentedObjectFaces(
        CafeCamera.entrance,
        const CafeUseFrame(id, CafeUseKind.open, progress: 1),
      );
      expect(pages(stationary).first.color, const Color(0xfff1e6d1));
      expect(
        pages(opening).map((f) => f.color).toSet(),
        pages(stationary).map((f) => f.color).toSet(),
      );
      expect(
        opening.where((face) => face.part == 'desk.bookmark').length,
        ribbon.length,
      );
    },
  );

  test(
    'real page mesh folds around the spine and shelf volumes open without mutating the room',
    () {
      final world = CafeWorld();
      final length = world.faces.length;
      const camera = CafeCamera.entrance;
      final frames = [0.0, .25, .5, .75, 1.0]
          .map(
            (p) => world
                .presentedFaces(
                  camera,
                  CafeUseFrame(
                    'desk.window.book',
                    CafeUseKind.close,
                    progress: p,
                  ),
                )
                .where((f) => f.objectId == 'desk.window.book')
                .toList(),
          )
          .toList();
      for (final frame in frames) {
        expect(frame, isNotEmpty);
        expect(frame.every((f) => f.points.every((p) => p.isFinite)), isTrue);
      }
      final base = world.objects['desk.window.book']!.pivot;
      expect(
        frames[2]
            .expand((f) => f.points)
            .map((p) => p.y)
            .reduce((a, b) => a > b ? a : b),
        greaterThan(base.y + .18),
      );
      final id = world.objects.values
          .firstWhere((o) => o.type == CafeItemType.volume)
          .id;
      final open = world
          .presentedFaces(
            camera,
            CafeUseFrame(id, CafeUseKind.open, held: true, progress: 1),
          )
          .where((f) => f.objectId == id)
          .toList();
      expect(open.any((f) => f.surface == CafeSurface.artwork), isTrue);
      expect(world.faces.length, length);
    },
  );

  test('looking from a selected chair preserves its exact seated position', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    expect(c.visitChair('desk.window.chair'), isTrue);
    c.updateCamera(c.destination!);
    c.finishTravel();
    final point = c.camera.position;
    c.look(.12, .02);
    expect(c.activeChairId, 'desk.window.chair');
    c.applySpace(c.space.withAmount('shared.cup', 2));
    expect((c.camera.position - point).length, lessThan(1e-9));
  });

  Future<CafeViewController> room(
    WidgetTester tester, {
    CafeSpaceStore? store,
    Future<bool> Function(CafeSeat, String?)? write,
    bool reduced = true,
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScreen(
          books: const [],
          spaceStore: store,
          onWrite: write ?? (_, _) async => true,
          onLeave: () {},
          onRetry: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widget<CafeScene>(find.byType(CafeScene)).controller;
  }

  Future<void> use(WidgetTester tester, String id) async {
    final scene = tester.widget<CafeScene>(find.byType(CafeScene));
    final c = scene.controller;
    if (c.heldId == null) {
      c.updateCamera(
        CafeCamera(
          position: c.world.objects[id]!.pivot + const CafePoint(0, .6, .7),
          pitch: -.5,
        ),
      );
    }
    await tester.pumpAndSettle();
    expect(scene.onItemActivated!(id), isTrue);
    await tester.pumpAndSettle();
  }

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  }

  testWidgets(
    'sip save failure retains visible draft and retry commits only that amount',
    (tester) async {
      final store = _RejectStore();
      final c = await room(tester, store: store);
      await use(tester, 'shared.cup');
      store.reject = true;
      c.look(.1, .03);
      final yaw = c.camera.yaw;
      await tester.tap(find.byKey(const ValueKey('cafe-use-sip')));
      await tester.pumpAndSettle();
      expect(c.camera.yaw, yaw);
      expect(c.space.amount('shared.cup'), 2);
      expect(store.value.amount('shared.cup'), 3);
      expect(find.byKey(const ValueKey('room-error')), findsOneWidget);
      store.reject = false;
      await tester.tap(find.text('다시 저장'));
      await tester.pumpAndSettle();
      expect(store.value.amount('shared.cup'), 2);
      await tester.tap(find.byKey(const ValueKey('cafe-use-put-down')));
      await tester.pumpAndSettle();
      expect(c.heldId, isNull);
      expect(c.space.poses, isEmpty);
      await end(tester);
    },
  );

  testWidgets(
    'backgrounding during sip cancels consumption and shows cup at its original support',
    (tester) async {
      final store = MemoryCafeSpaceStore();
      final c = await room(tester, store: store);
      await use(tester, 'shared.cup');
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: false);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('cafe-use-sip')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(c.using, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(c.heldId, isNull);
      expect(c.using, isFalse);
      expect(store.value.amount('shared.cup'), 3);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await end(tester);
    },
  );

  testWidgets(
    'plant care, lamp and vase actions persist separately; held pencil opens existing writer',
    (tester) async {
      const lamp = 'lamp.desk.window';
      final store = MemoryCafeSpaceStore();
      await store.save(const CafeSpace().withLight(lamp, .5));
      var writes = 0;
      final c = await room(
        tester,
        store: store,
        write: (_, _) async {
          writes++;
          return true;
        },
      );
      final plant = c.world.objects.values
          .firstWhere((o) => o.id.startsWith('plant.'))
          .id;
      await use(tester, plant);
      final watering = find.byKey(const ValueKey('cafe-use-water'));
      final viewport = tester.getRect(find.byType(CafeScene));
      expect(tester.getRect(watering).top, greaterThan(viewport.center.dy));
      expect(find.byKey(const ValueKey('cafe-use-controls')), findsNothing);
      await tester.tap(watering);
      await tester.pumpAndSettle();
      expect(store.value.uses[plant], isTrue);
      expect(find.text('물을 주었어요'), findsOneWidget);
      await use(tester, lamp);
      expect(store.value.state(lamp), isFalse);
      expect(find.byKey(const ValueKey('cafe-use-controls')), findsNothing);
      await use(tester, lamp);
      expect(store.value.state(lamp), isTrue);
      expect(store.value.light(lamp), .5);
      await use(tester, 'shared.vase');
      expect(store.value.accent('shared.vase'), 1);
      c.visit(CafeTarget.window);
      await tester.pumpAndSettle();
      expect(c.seat, CafeSeat.window);
      final scene = tester.widget<CafeScene>(find.byType(CafeScene));
      scene.onItemActivated!('desk.window.pen');
      await tester.pumpAndSettle();
      expect(c.heldId, 'desk.window.pen');
      await tester.tap(find.byKey(const ValueKey('cafe-use-write')));
      await tester.pumpAndSettle();
      expect(writes, 1);
      expect(c.heldId, isNull);
      expect(store.value.uses[plant], isTrue);
      await end(tester);
    },
  );
  testWidgets(
    'chair pulls, seats, stands and returns without moving its siblings',
    (tester) async {
      final store = MemoryCafeSpaceStore();
      final c = await room(tester, store: store);
      const id = 'desk.window.chair';
      final origin = c.world.objects[id]!.pivot;
      final sibling = c.world.objects['reading.chair']!.pivot;
      await use(tester, id);
      expect(c.activeChairId, id);
      expect(store.value.uses[id], isTrue);
      expect((c.world.objects[id]!.pivot - origin).length, closeTo(.06, 1e-8));
      tester.widget<CafeScene>(find.byType(CafeScene)).onItemActivated!(id);
      await tester.pumpAndSettle();
      expect(c.seat, isNull);
      await tester.tap(find.byKey(const ValueKey('cafe-use-push-chair')));
      await tester.pumpAndSettle();
      expect(store.value.uses[id], isFalse);
      expect((c.world.objects[id]!.pivot - origin).length, lessThan(1e-8));
      expect(
        (c.world.objects['reading.chair']!.pivot - sibling).length,
        lessThan(1e-8),
      );
      await end(tester);
    },
  );
}
