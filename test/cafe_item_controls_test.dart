import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/ui/cafe_desk_edge.dart';
import 'package:writing_human/ui/cafe_scene.dart';
import 'package:writing_human/ui/cafe_screen.dart';

class _FailOnceCharacterStore extends MemoryCafeSpaceStore {
  bool failNext = true;

  @override
  Future<void> save(CafeSpace value) async {
    if (failNext) {
      failNext = false;
      throw StateError('Could not save');
    }
    await super.save(value);
  }
}

// In exploration, outlines are projected in small batches after the view rests.
Future<void> _waitForOutlines(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 160));
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 17));
  }
}

void main() {
  testWidgets('Writing desk presents its loaded materials together', (
    tester,
  ) async {
    final controller = CafeViewController(
      seat: CafeSeat.window,
      focusWindowDesk: true,
      writingDesk: true,
      reducedDetail: true,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScene(
          controller: controller,
          deskOnly: true,
          hardwareRendering: false,
          moment: DateTime(2026, 12, 23, 10),
        ),
      ),
    );
    final loading = find.byKey(const ValueKey('cafe-desk-loading'));
    expect(loading, findsOneWidget);
    CafeRenderer scenePainter() =>
        tester
                .widget<CustomPaint>(
                  find.byWidgetPredicate(
                    (widget) =>
                        widget is CustomPaint && widget.painter is CafeRenderer,
                  ),
                )
                .painter!
            as CafeRenderer;
    expect(scenePainter().waitingForAssets, isTrue);
    if (kIsWeb) {
      // The browser widget fixture leaves rootBundle model/image requests
      // pending. Verify that the pending scene never paints interim models;
      // the normal browser preview verifies actual asset completion.
      await tester.pump(const Duration(milliseconds: 100));
      expect(loading, findsOneWidget);
      expect(scenePainter().waitingForAssets, isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      return;
    }
    for (var i = 0; i < 300 && loading.evaluate().isNotEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    final painter = scenePainter();
    expect(
      loading,
      findsNothing,
      reason:
          'waiting=${painter.waitingForAssets}; models=${painter.world.models.texture != null}; wood=${painter.wood != null}; sign=${painter.sign != null}; walnut=${painter.walnut != null}; plaster=${painter.plaster != null}; tree=${painter.tree != null}; flowers=${painter.flowers != null}; atlas=${painter.letterAtlas != null}',
    );
    expect(painter.waitingForAssets, isFalse);
    expect(painter.world.models.texture, isNotNull);
    expect(
      [
        painter.wood,
        painter.walnut,
        painter.plaster,
        painter.tree,
        painter.flowers,
        painter.letterAtlas,
      ].every((image) => image != null),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('Choose a character in the cafe, retry saving and reopen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final store = _FailOnceCharacterStore();
    Widget cafe() => MaterialApp(
      home: CafeScreen(
        books: const [],
        spaceStore: store,
        initialSeat: CafeSeat.window,
        onWrite: (_, _) async => true,
        onLeave: () {},
        onRetry: () {},
      ),
    );
    await tester.pumpWidget(cafe());
    await tester.pumpAndSettle();
    final controller = tester
        .widget<CafeScene>(find.byType(CafeScene))
        .controller;
    final camera = controller.camera;
    Future<void> openPicker() async {
      await tester.tap(find.byTooltip('공간 안내'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('공간 설정'));
      await tester.pumpAndSettle();
      final entry = find.byKey(const ValueKey('cafe-pick-character'));
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
    }

    await openPicker();
    final woman = find.byKey(const ValueKey('cafe-character-woman'));
    await tester.tap(woman);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('카페'));
    await tester.pumpAndSettle();
    expect(controller.avatar.character, CafeCharacter.man);

    await openPicker();
    await tester.tap(woman);
    await tester.pumpAndSettle();
    final apply = find.byKey(const ValueKey('cafe-character-save'));
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(find.text('다시 저장'), findsOneWidget);
    expect(store.value.character, CafeCharacter.man);
    expect(controller.avatar.character, CafeCharacter.man);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(find.text('캐릭터 고르기'), findsNothing);
    expect(controller.camera, same(camera));
    expect(controller.seat, CafeSeat.window);
    expect(controller.avatar.character, CafeCharacter.woman);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(cafe());
    await tester.pumpAndSettle();
    final reopened = tester
        .widget<CafeScene>(find.byType(CafeScene))
        .controller;
    expect(reopened.avatar.character, CafeCharacter.woman);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('Trees and flower beds can be watered separately', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final store = MemoryCafeSpaceStore();
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScreen(
          books: const [],
          initialSeat: CafeSeat.garden,
          spaceStore: store,
          onWrite: (_, _) async => true,
          onLeave: () {},
          onRetry: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scene = tester.widget<CafeScene>(find.byType(CafeScene));
    final view = scene.controller, world = view.world;
    final bed = world.objects.values.firstWhere(
      (o) => o.id.startsWith('garden.bed.'),
    );
    final tree = world.objects.values.firstWhere(
      (o) => o.id.startsWith('garden.canopy.'),
    );
    for (final plant in [bed, tree]) {
      view.updateCamera(
        CafeCamera(position: plant.pivot + const CafePoint(.80, 1.62, 0)),
      );
      await tester.pumpAndSettle();
      expect(scene.onItemActivated!(plant.id), isTrue);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cafe-use-water')));
      await tester.pumpAndSettle();
      expect((await store.load()).uses[plant.id], isTrue);
      expect(view.world, same(world));
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('Build and reset a stone stack in the yard', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final store = MemoryCafeSpaceStore();
    Widget yard() => MaterialApp(
      home: CafeScreen(
        books: const [],
        initialSeat: CafeSeat.garden,
        spaceStore: store,
        onWrite: (_, _) async => true,
        onLeave: () {},
        onRetry: () {},
      ),
    );
    CafeScene scene() => tester.widget<CafeScene>(find.byType(CafeScene));
    const camera = CafeCamera(position: CafePoint(2.65, 1.30, -6.04));
    await tester.pumpWidget(yard());
    await tester.pumpAndSettle();
    expect(scene().controller.inCourtyard, isTrue);
    scene().controller.updateCamera(camera);
    await tester.pumpAndSettle();
    expect(scene().onItemActivated!(CafeWorld.stonePagodaId), isTrue);
    await tester.pumpAndSettle();
    expect(store.value.stackedStones, 0);
    final add = find.byKey(const ValueKey('cafe-use-add-stone'));
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(store.value.stackedStones, 1);
    final world = scene().controller.world;
    final stand = world.stoneStackApproach(
      world.objects[CafeWorld.stoneStackId]!,
    );
    expect((scene().controller.camera.position - stand).length, lessThan(.01));
    for (var i = 2; i <= CafeSpace.stoneStackLimit; i++) {
      expect(scene().onItemActivated!(CafeWorld.stoneStackId), isTrue);
      await tester.pumpAndSettle();
      expect(store.value.stackedStones, i);
    }
    expect((scene().controller.camera.position - stand).length, lessThan(.01));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(yard());
    await tester.pumpAndSettle();
    final view = scene().controller;
    expect(view.space.stackedStones, CafeSpace.stoneStackLimit);
    view.updateCamera(camera);
    await tester.pumpAndSettle();
    scene().onItemActivated!(CafeWorld.stoneStackId);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cafe-use-reset-stones')));
    await tester.pumpAndSettle();
    expect(store.value.stackedStones, 0);
    const lanternId = CafeWorld.stoneLanternId;
    const eye = CafePoint(.30, 1.30, -6.15);
    final toLantern = view.world.objects[lanternId]!.pivot - eye;
    view.updateCamera(
      CafeCamera(
        position: eye,
        yaw: math.atan2(toLantern.x, -toLantern.z),
        pitch: math.atan2(
          toLantern.y,
          math.sqrt(toLantern.x * toLantern.x + toLantern.z * toLantern.z),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final viewport = find.byKey(const ValueKey('cafe-third-person-view'));
    await tester.tapAt(tester.getCenter(viewport));
    await tester.pumpAndSettle();
    expect(store.value.state(lanternId), isFalse);

    for (final (label, enabled) in [('석등 켜기', true), ('석등 끄기', false)]) {
      await tester.tap(find.byTooltip('공간 안내'));
      await tester.pumpAndSettle();
      final action = find.text(label);
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(store.value.state(lanternId), enabled);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('A nearer avatar hides the far edge but leaves exposed edges', (
    tester,
  ) async {
    final distant = CafeItemEdge(
      'chair',
      Path()..addRect(const Rect.fromLTWH(32, 20, 24, 26)),
      const Offset(40, 27),
      2,
    );
    final avatar = CafeItemEdge(
      'avatar',
      Path()..addRect(const Rect.fromLTWH(23, 26, 20, 9)),
      const Offset(28, 30),
      1,
    );
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      CafeDeskEdgePainter(
        [distant],
        const AlwaysStoppedAnimation(1.0),
        avatar: avatar,
      ).paint(Canvas(recorder), const Size(70, 55));
      final picture = recorder.endRecording();
      final rendered = await picture.toImage(70, 55);
      try {
        final bytes = (await rendered.toByteData())!;
        int alpha(int x, int y) => bytes.getUint8(4 * (y * 70 + x) + 3);
        expect(alpha(31, 23), greaterThan(20));
        expect(alpha(31, 30), 0);
      } finally {
        picture.dispose();
        rendered.dispose();
      }
    });
  });

  testWidgets('The pen holder hides outlines below its rim', (tester) async {
    final pen = CafeItemEdge(
      'desk.window.pen',
      Path()..addRect(const Rect.fromLTWH(32, 12, 10, 34)),
      const Offset(37, 17),
      1,
    );
    final holder = CafeItemEdge(
      CafeWorld.penTrayId,
      Path()..addRect(const Rect.fromLTWH(23, 26, 30, 25)),
      const Offset(38, 39),
      1.05,
    );
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      CafeDeskEdgePainter(
        [pen],
        const AlwaysStoppedAnimation(1.0),
        avatar: holder,
      ).paint(Canvas(recorder), const Size(70, 55));
      final picture = recorder.endRecording();
      final rendered = await picture.toImage(70, 55);
      try {
        final bytes = (await rendered.toByteData())!;
        int alpha(int x, int y) => bytes.getUint8(4 * (y * 70 + x) + 3);
        expect(alpha(31, 17), greaterThan(20));
        expect(alpha(31, 35), 0);
      } finally {
        picture.dispose();
        rendered.dispose();
      }
    });
  });

  testWidgets('Usable props have quiet edges and can be touched without dots', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final controller = CafeViewController(
      seat: CafeSeat.window,
      focusWindowDesk: true,
      reducedDetail: true,
    );
    addTearDown(controller.dispose);
    final tapped = <String>[];
    Widget desk({bool interactive = true, bool reduceMotion = false}) =>
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 844),
              disableAnimations: reduceMotion,
            ),
            child: CafeScene(
              controller: controller,
              interactive: interactive,
              hardwareRendering: false,
              moment: DateTime(2026, 11, 30, 12),
              onItemActivated: (id) {
                tapped.add(id);
                return true;
              },
            ),
          ),
        );
    final scene = find.byKey(const ValueKey('cafe-third-person-view'));
    final glow = find.byKey(const ValueKey('cafe-item-edges'));
    final pulse = find.byKey(const ValueKey('cafe-item-edge-pulse'));
    CafeDeskEdgePainter painter(Finder finder) =>
        tester.widget<CustomPaint>(finder).painter! as CafeDeskEdgePainter;
    Future<void> touch(String id) => tester.tapAt(
      tester.getTopLeft(scene) +
          painter(glow).edges.singleWhere((edge) => edge.action == id).anchor,
    );

    await tester.pumpWidget(desk());
    await tester.pump();
    expect(painter(pulse).welcome, isTrue);
    expect(painter(pulse).edges, hasLength(2));
    const usable = [
      'desk.window.book',
      'ritual.window.today',
      'desk.window.sourceBook',
      'desk.window.pen',
      'desk.window.cup',
      'desk.window.vase',
      'lamp.desk.window',
    ];
    expect(painter(glow).edges.map((e) => e.action), containsAll(usable));
    expect(
      find.byKey(const ValueKey('cafe-desk-item-lamp.desk.window')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('cafe-item-action-lamp.desk.window')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 1580));
    expect(pulse, findsNothing);
    expect(glow, findsOneWidget);

    for (final id in [
      'lamp.desk.window',
      'desk.window.pen',
      'desk.window.cup',
    ]) {
      await touch(id);
      await tester.pump();
      expect(tapped.last, id);
      expect(painter(pulse).welcome, isFalse);
      expect(painter(pulse).edges.single.action, id);
    }

    await tester.pumpWidget(desk(interactive: false));
    expect(glow, findsNothing);
    await tester.pumpWidget(desk());
    await tester.pump();
    expect(pulse, findsNothing);
    expect(glow, findsOneWidget);

    await tester.pumpWidget(desk(reduceMotion: true));
    await touch('desk.window.vase');
    await tester.pump();
    expect(pulse, findsNothing);
    expect(glow, findsOneWidget);
    expect(tapped.last, 'desk.window.vase');
    final plant = controller.world.objects[CafeWorld.windowFloorPlant]!;
    expect(controller.atWindowDesk, isTrue);
    controller.stand();
    if (controller.destination case final destination?) {
      controller.updateCamera(destination);
      controller.finishTravel();
    }
    final eye = plant.pivot + const CafePoint(.30, 1.62, -1);
    expect(controller.world.canStand(eye), isTrue);
    expect(plant.canUseFrom(eye), isTrue);
    final to = plant.pivot + const CafePoint(0, .28, 0) - eye;
    controller.updateCamera(
      CafeCamera(
        position: eye,
        yaw: math.atan2(to.x, -to.z),
        pitch: math.atan2(to.y, math.sqrt(to.x * to.x + to.z * to.z)),
      ),
    );
    await _waitForOutlines(tester);
    await touch(plant.id);
    expect(tapped.last, plant.id);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('The wall and garden objects have directly usable edges', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final controller = CafeViewController(reducedDetail: true);
    addTearDown(controller.dispose);
    final tapped = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScene(
          controller: controller,
          hardwareRendering: false,
          moment: DateTime(2026, 11, 30, 19),
          onItemActivated: (id) {
            tapped.add(id);
            return true;
          },
        ),
      ),
    );
    await tester.pump();

    Future<void> checkEdge(String id, CafePoint position) async {
      final object = controller.world.objects[id]!;
      final to = object.pivot - position;
      controller.updateCamera(
        CafeCamera(position: position, yaw: math.atan2(to.x, -to.z)),
      );
      await _waitForOutlines(tester);
      final glow = find.byKey(const ValueKey('cafe-item-edges'));
      final edges =
          (tester.widget<CustomPaint>(glow).painter! as CafeDeskEdgePainter)
              .edges;
      final edge = edges.singleWhere((e) => e.action == id);
      final scene = find.byKey(const ValueKey('cafe-third-person-view'));
      await tester.tapAt(tester.getTopLeft(scene) + edge.anchor);
      expect(tapped.last, id);
    }

    await checkEdge('frame.entry.botanical', const CafePoint(-.47, 1.62, 1.74));
    controller.inCourtyard = true;
    await checkEdge('lamp.yard.pond', const CafePoint(.05, 1.62, .7));
    await checkEdge(CafeWorld.stonePagodaId, const CafePoint(1, 1.62, -9.45));
    await checkEdge(CafeWorld.stoneStackId, const CafePoint(2, 1.62, -5.2));

    final pond = controller.world.targetAnchor(CafeTarget.pond);
    final eye = pond + const CafePoint(1, 1.58, 1.45);
    controller.updateCamera(
      CafeCamera(position: eye, yaw: math.atan2(-1, 1.45), pitch: -.42),
    );
    await _waitForOutlines(tester);
    final painter =
        tester
                .widget<CustomPaint>(
                  find.byKey(const ValueKey('cafe-item-edges')),
                )
                .painter!
            as CafeDeskEdgePainter;
    final edge = painter.edges.singleWhere((e) => e.action == CafeTarget.pond);
    expect(
      CafeRenderer.pick(
        edge.anchor,
        controller.viewCamera,
        tester.getSize(find.byKey(const ValueKey('cafe-third-person-view'))),
        controller.world,
        useCamera: controller.actorCamera,
      )?.target,
      CafeTarget.pond,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('Decorations show where they can be selected in edit mode', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final controller = CafeViewController(reducedDetail: true);
    addTearDown(controller.dispose);
    controller.inCourtyard = true;
    const id = 'garden.table';
    final table = controller.world.objects[id]!;
    expect(table.interactionReach, 0);
    controller.updateCamera(
      CafeCamera(
        position: table.pivot + const CafePoint(-1.3, .92, .7),
        yaw: math.atan2(1.3, .7),
        pitch: -.26,
      ),
    );
    String? selected;
    Widget scene({bool editing = false, String? placingId}) => MaterialApp(
      home: CafeScene(
        controller: controller,
        editing: editing,
        placingId: placingId,
        hardwareRendering: false,
        moment: DateTime(2026, 11, 30, 12),
        onItemActivated: (_) => true,
        onObjectSelected: (id) => selected = id,
      ),
    );
    final glow = find.byKey(const ValueKey('cafe-item-edges'));
    List<CafeItemEdge> edges() {
      if (glow.evaluate().isEmpty) return const [];
      final paint = tester.widget<CustomPaint>(glow);
      return (paint.painter! as CafeDeskEdgePainter).edges;
    }

    await tester.pumpWidget(scene());
    await tester.pump();
    expect(edges().map((edge) => edge.action), isNot(contains(id)));

    await tester.pumpWidget(scene(editing: true));
    final edge = edges().singleWhere((edge) => edge.action == id);
    final stage = find.byKey(const ValueKey('cafe-third-person-view'));
    await tester.tapAt(tester.getTopLeft(stage) + edge.anchor);
    expect(selected, id);

    await tester.pumpWidget(scene(editing: true, placingId: id));
    expect(glow, findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'A real cup hit lifts, sips, refills and returns only that cup; editing remains item scoped',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final store = MemoryCafeSpaceStore();
      await tester.pumpWidget(
        MaterialApp(
          home: CafeScreen(
            books: const [],
            spaceStore: store,
            onWrite: (_, _) async => true,
            onLeave: () {},
            onRetry: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final c = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      final cup = c.world.objects['shared.cup']!.pivot;
      c.updateCamera(
        CafeCamera(position: cup + const CafePoint(0, .65, .7), pitch: -.70),
      );
      await tester.pumpAndSettle();
      await _waitForOutlines(tester);
      final painter =
          tester
                  .widget<CustomPaint>(
                    find.byKey(const ValueKey('cafe-item-edges')),
                  )
                  .painter!
              as CafeDeskEdgePainter;
      expect(painter.edges.map((e) => e.action), contains('shared.cup'));
      final scene = find.byKey(const ValueKey('cafe-third-person-view'));
      final size = tester.getSize(scene);
      final point = CafeRenderer.project(
        cup + const CafePoint(0, .055, 0),
        c.viewCamera,
        size,
      )!;
      expect(
        CafeRenderer.pick(point, c.viewCamera, size, c.world)?.objectId,
        'shared.cup',
      );
      await tester.tapAt(tester.getTopLeft(scene) + point);
      await tester.pumpAndSettle();
      expect(c.heldId, 'shared.cup');
      expect(store.value.amounts, isEmpty);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const ValueKey('cafe-use-sip')));
        await tester.pumpAndSettle();
      }
      expect(store.value.amount('shared.cup'), 0);
      expect(c.heldId, 'shared.cup');
      await tester.tap(find.byKey(const ValueKey('cafe-use-sip')));
      await tester.pumpAndSettle();
      expect(store.value.amount('shared.cup'), 3);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const ValueKey('cafe-use-sip')));
        await tester.pumpAndSettle();
      }
      expect(store.value.amount('shared.cup'), 0);
      expect(store.value.states.containsKey('desk.window.cup'), isFalse);
      await tester.tap(find.byKey(const ValueKey('room-edit')));
      await tester.pumpAndSettle();
      tester.widget<CafeScene>(find.byType(CafeScene)).onObjectSelected!(
        'desk.window.cup',
      );
      await tester.pumpAndSettle();
      final finish = find.byKey(
        const ValueKey('room-option-desk.window.cup-색-2'),
      );
      await tester.ensureVisible(finish);
      await tester.tap(finish);
      await tester.pumpAndSettle();
      expect(c.space.finish('desk.window.cup'), 2);
      expect(c.space.finishes.containsKey('shared.cup'), isFalse);
      final save = find.byKey(const ValueKey('room-finish'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(store.value.finish('desk.window.cup'), 2);
      expect(store.value.state('shared.cup'), isFalse);
      await tester.tap(find.byKey(const ValueKey('room-edit')));
      await tester.pumpAndSettle();
      tester.widget<CafeScene>(find.byType(CafeScene)).onObjectSelected!(
        'desk.window.cup',
      );
      await tester.pumpAndSettle();
      final reset = find.byKey(const ValueKey('room-reset-item'));
      await tester.ensureVisible(reset);
      await tester.tap(reset);
      await tester.pumpAndSettle();
      expect(c.space.finishes.containsKey('desk.window.cup'), isFalse);
      expect(c.space.state('shared.cup'), isFalse);
      final cancel = find.byKey(const ValueKey('room-cancel'));
      await tester.ensureVisible(cancel);
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      expect(c.space.finish('desk.window.cup'), 2);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'A pre-upgrade overhanging layout is retained and can be corrected',
    (tester) async {
      // This case checks persisted layout correction, not ambient animation.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final store = MemoryCafeSpaceStore()
        ..value = const CafeSpace(poses: {'shared.cup': CafePose(x: .36)});
      await tester.pumpWidget(
        MaterialApp(
          home: CafeScreen(
            books: const [],
            spaceStore: store,
            onWrite: (_, _) async => true,
            onLeave: () {},
            onRetry: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final c = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      expect(c.space.pose('shared.cup').x, .36);
      expect(store.value.pose('shared.cup').x, .36);
      await tester.tap(find.byKey(const ValueKey('room-edit')));
      await tester.pumpAndSettle();
      tester.widget<CafeScene>(find.byType(CafeScene)).onObjectSelected!(
        'shared.cup',
      );
      await tester.pumpAndSettle();
      final reset = find.byKey(const ValueKey('room-reset-item'));
      await tester.ensureVisible(reset);
      await tester.tap(reset);
      await tester.pumpAndSettle();
      expect(c.space.pose('shared.cup').x, 0);
      expect(c.world.validateLayout(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
