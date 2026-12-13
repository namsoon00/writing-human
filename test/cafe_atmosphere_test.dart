import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:writing_human/audio/cafe_soundscape.dart';
import 'package:writing_human/cafe/cafe_atmosphere.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_home.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/cafe/cafe_layout.dart';
import 'package:writing_human/ui/cafe_scene.dart';
import 'package:writing_human/ui/cafe_screen.dart';

class _Store extends MemoryCafeSpaceStore {
  bool reject = false;
  @override
  Future<void> save(CafeSpace value) async {
    if (reject) throw StateError('injected');
    await super.save(value);
  }
}

void main() {
  test('Local time dims daylight and warms the lamp without motion', () {
    CafeLightFrame at(int hour, [int minute = 0]) => CafeLightFrame(
      seconds: 0,
      flow: false,
      mood: 0,
      localTime: DateTime(2026, 11, 30, hour, minute),
    );
    final noon = at(12), dusk = at(18, 30), midnight = at(0);
    expect(noon.night, 0);
    expect(dusk.night, closeTo(.5, .01));
    expect(midnight.night, 1);
    expect(midnight.indoor.x, inInclusiveRange(.8, noon.indoor.x));
    expect(midnight.veranda.y, greaterThan(.59));
    expect(midnight.outdoor.x, lessThan(midnight.indoor.x));
    expect(midnight.lamps, greaterThan(noon.lamps));
  });

  test('Night hides bright clouds and shares its stars through the window', () {
    final localTime = DateTime(2026, 11, 30, 23);
    final night = CafeLightFrame(
      seconds: 0,
      flow: false,
      mood: 0,
      localTime: localTime,
    );
    final noon = CafeLightFrame(
      seconds: 0,
      flow: false,
      mood: 0,
      localTime: DateTime(2026, 11, 30, 12),
    );
    final room = CafeWorld();
    final yard = room.linkedWorld;
    const eye = CafeCamera(position: CafePoint(-2, 1.28, 3.45), pitch: -.15);
    final roomView = CafeRenderer(
      world: room,
      camera: yard.linkedCamera(eye),
      localTime: localTime,
    );
    final yardView = CafeRenderer(
      world: yard,
      camera: eye,
      localTime: localTime,
    );
    final fromRoom = CafeGpuGeometry(roomView).rooms(roomView).first;
    final fromYard = CafeGpuGeometry(yardView).rooms(yardView).first;
    expect(fromRoom['skyCloud'], 0);
    expect(night.skyHorizon.computeLuminance(), lessThan(.035));
    expect(
      night.skyTop.computeLuminance(),
      lessThan(night.skyHorizon.computeLuminance()),
    );
    expect(noon.cloudLight, 1);
    expect(noon.stars(eye, CafeWeather.clear), isEmpty);
    expect(night.stars(eye, CafeWeather.rain), isEmpty);
    final stars = fromYard['skyStars'] as List<double>;
    expect(stars, isNotEmpty);
    final windowStars = fromRoom['skyStars'] as List<double>;
    expect(windowStars, hasLength(stars.length));
    for (var i = 0; i < stars.length; i++) {
      expect(windowStars[i], closeTo(stars[i], 1e-9));
    }
    final daylight = yard.pondLightFaces(eye, 0, 0).toList();
    final lamplight = yard.pondLightFaces(eye, 1, .5).toList();
    expect(daylight, isNotEmpty);
    expect(daylight.map((f) => f.part), everyElement('pond.sky'));
    expect(lamplight, isNotEmpty);
    expect(lamplight.map((f) => f.part), everyElement('pond.light'));
    expect(
      [...daylight, ...lamplight].expand((f) => f.points),
      everyElement(predicate<CafePoint>(CafeLayout.inPond)),
    );
    final water = yard.faces.firstWhere((f) => f.surface == CafeSurface.water);
    expect(water.color.a, lessThan(1));
    const surfaceSize = Size(390, 844);
    const shore = CafeCamera(position: CafePoint(-2, 1.28, 2.3), pitch: -.65);
    final middle = CafeRenderer.project(CafeLayout.pond, shore, surfaceSize)!;
    expect(
      CafeRenderer.pick(middle, shore, surfaceSize, yard)?.target,
      CafeTarget.pond,
    );
    expect(
      yard.animatedFaces(.5).first.points.map((point) => point.y),
      everyElement(lessThan(CafeLayout.pond.y)),
    );
    expect(yard.faces.any((f) => f.part == 'city.lamp.glass'), isTrue);
    expect(yard.faces.length, lessThan(35000));
  });

  test('Master volume scales all layers and actions, including old mixes', () {
    const mix = CafeAtmosphere(rain: .55, water: .40, leaves: .30, music: .18);
    CafeSoundFrame frame(CafeAtmosphere value) => CafeSoundFrame.at(
      mix: value,
      camera: const CafeCamera(position: CafePoint(0, 1.62, 0)),
      courtyard: true,
      doorOpen: true,
    );
    final full = frame(mix.copy(volume: 1));
    final quiet = frame(mix);
    final silent = frame(mix.copy(volume: 0));
    for (final sound in CafeSound.values) {
      expect(
        quiet.levels[sound]!.volume,
        closeTo(full.levels[sound]!.volume * .20, 1e-10),
      );
      expect(silent.levels[sound]!.volume, 0);
    }
    expect(mix.copy(volume: 0).actionVolume, 0);
    expect(mix.actionVolume, closeTo(.04, 1e-10));
    const defaults = CafeAtmosphere();
    expect(defaults.rain, 0);
    expect(defaults.water, 0);
    expect(defaults.leaves, 0);
    expect(defaults.music, 0);
    // Worst-case sum of gains, even with every source next to the listener.
    expect(
      .48 * defaults.volume * (defaults.rain + .4 * defaults.water),
      lessThan(.04),
    );
  });

  testWidgets('Old maximum mixes open no audio resources or ambient assets', (
    tester,
  ) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (_) async {
        calls.add('asset');
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'flutter/assets',
        null,
      ),
    );
    const audioChannel = MethodChannel('xyz.luan/audioplayers');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      audioChannel,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        audioChannel,
        null,
      ),
    );
    final errors = <Object>[];
    final output = createCafeSoundscape(errors.add);
    final frame = CafeSoundFrame.at(
      mix: const CafeAtmosphere(
        volume: 1,
        rain: 1,
        water: 1,
        leaves: 1,
        music: 1,
      ),
      camera: const CafeCamera(position: CafePoint(-7.4, 1.62, 0)),
      courtyard: true,
      doorOpen: true,
    );
    for (var visit = 0; visit < 2; visit++) {
      output.update(frame);
      await output.start();
      await output.stop();
    }
    await output.dispose();
    expect(errors, isEmpty);
    expect(calls, isEmpty);
  });

  testWidgets('Leaf shadows remain visible and move under a bright desk lamp', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final world = CafeWorld();
      world.faces.clear();
      world.linkedWorld.faces.clear();
      world.pendantLights.add(const CafePoint(-3.75, 1.1, .16));
      world.pendantGains.add(2);
      world.faces.add(
        CafeFace(const [
          CafePoint(-3.77, .75, .18),
          CafePoint(-3.73, .75, .18),
          CafePoint(-3.73, .75, .14),
          CafePoint(-3.77, .75, .14),
        ], Colors.white),
      );
      const camera = CafeCamera(
        position: CafePoint(-3.75, 1.6, .16),
        pitch: -math.pi / 2,
      );
      final red = <int>[];
      for (final time in [0.0, math.pi / .9]) {
        final recorder = ui.PictureRecorder();
        CafeRenderer(
          world: world,
          camera: camera,
          time: time,
          allowPortal: false,
        ).paint(ui.Canvas(recorder), const Size(240, 400));
        final picture = recorder.endRecording();
        final image = await picture.toImage(240, 400);
        try {
          final pixels = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!.buffer.asUint8List();
          red.add(pixels[(200 * 240 + 120) * 4]);
        } finally {
          image.dispose();
          picture.dispose();
        }
      }
      expect(red.first, lessThan(235));
      expect((red.first - red.last).abs(), greaterThan(4));
    });
  });

  test(
    'v1-v4 preserve private room settings; v5 migrates quietly; v6 strictly validates the mix',
    () {
      const old = CafeSpace(
        home: CafeHome(mood: 1, pinned: '남겨 둔 문장'),
        amounts: {'shared.cup': 1},
        poses: {'shared.pen': CafePose(x: .02)},
      );
      for (final version in [1, 2, 3, 4]) {
        final json = old.toJson()
          ..['version'] = version
          ..remove('atmosphere');
        final migrated = CafeSpace.decode(jsonEncode(json));
        expect(migrated.amount('shared.cup'), 1);
        expect(migrated.pose('shared.pen').x, .02);
        expect(migrated.atmosphere.music, 0);
        expect(migrated.atmosphere.volume, .20);
        if (version == 4) expect(migrated.home.pinned, old.home.pinned);
      }
      const mix = CafeAtmosphere(
        flow: false,
        rain: 0,
        water: .9,
        leaves: .1,
        music: .3,
      );
      expect(
        CafeSpace.decode(
          old.copy(atmosphere: mix).encode(),
        ).atmosphere.toJson(),
        mix.toJson(),
      );
      final legacy = old.copy(atmosphere: mix).toJson()..['version'] = 5;
      (legacy['atmosphere'] as Map).remove('volume');
      final restored = CafeSpace.decode(jsonEncode(legacy));
      expect(restored.atmosphere.volume, .20);
      expect(restored.atmosphere.water, .9);
      expect(restored.atmosphere.music, .3);
      expect(restored.home.pinned, old.home.pinned);
      expect(restored.pose('shared.pen').x, .02);
      for (final bad in [
        mix.toJson()..remove('water'),
        mix.toJson()..remove('volume'),
        mix.toJson()..['volume'] = -0.1,
        mix.toJson()..['volume'] = 1.1,
        mix.toJson()..['music'] = 1.1,
        mix.toJson()..['rain'] = '0.5',
        mix.toJson()..['flow'] = 1,
      ]) {
        expect(
          () =>
              CafeSpace.decode(jsonEncode(old.toJson()..['atmosphere'] = bad)),
          throwsFormatException,
        );
      }
      expect(
        () => CafeSpace.decode(jsonEncode(old.toJson()..remove('atmosphere'))),
        throwsFormatException,
      );
      expect(
        () => CafeAtmosphere.read(mix.toJson()..['water'] = double.nan),
        throwsFormatException,
      );
    },
  );

  test(
    'Distance, door and listener direction alter the same continuous sound field',
    () {
      CafeSoundFrame at(
        CafeCamera camera, {
        bool garden = false,
        bool open = true,
      }) => CafeSoundFrame.at(
        mix: const CafeAtmosphere(rain: .35, water: .15),
        camera: camera,
        courtyard: garden,
        doorOpen: open,
      );
      const window = CafeCamera(position: CafePoint(-3, 1.18, .1), yaw: 0);
      final near = at(window),
          far = at(const CafeCamera(position: CafePoint(3, 1.62, .1)));
      expect(
        near.levels[CafeSound.rain]!.volume,
        greaterThan(far.levels[CafeSound.rain]!.volume),
      );
      expect(
        at(window, open: false).levels[CafeSound.water]!.volume,
        lessThan(near.levels[CafeSound.water]!.volume),
      );
      final turned = at(CafeCamera(position: window.position, yaw: math.pi));
      expect(
        turned.levels[CafeSound.rain]!.pan,
        closeTo(-near.levels[CafeSound.rain]!.pan, 1e-9),
      );
      // The two coordinate systems map to exactly the same listener location.
      const gardenCamera = CafeCamera(position: CafePoint(1, 1.62, 0), yaw: .3);
      final transformed = CafeCamera(
        position: const CafePoint(-7.4, 1.62, -1),
        yaw: .3 - math.pi / 2,
      );
      final a = at(gardenCamera, garden: true);
      final delta = a.levels[CafeSound.water]!;
      expect(delta.volume, greaterThan(near.levels[CafeSound.water]!.volume));
      expect(delta.pan.isFinite, isTrue);
      final sameListener = at(transformed);
      for (final sound in CafeSound.values) {
        expect(
          a.levels[sound]!.pan,
          closeTo(sameListener.levels[sound]!.pan, 1e-9),
        );
      }
      final silent = CafeSoundFrame.at(
        mix: const CafeAtmosphere(rain: 0, water: 0, leaves: 0, music: 0),
        camera: window,
        courtyard: false,
        doorOpen: true,
      );
      expect(
        silent.levels.values.every((l) => l.volume == 0 && l.pan.abs() <= .72),
        isTrue,
      );
    },
  );

  test(
    'Light passage stays readable, returns smoothly and preserves the chosen mood',
    () {
      final start = CafeLightFrame(seconds: 0, flow: true, mood: 0);
      final dusk = CafeLightFrame(seconds: 360, flow: true, mood: 0);
      final cycle = CafeLightFrame(seconds: 720, flow: true, mood: 0);
      expect(start.indoor.x, 1);
      expect(cycle.indoor.x, closeTo(1, 1e-10));
      expect(dusk.indoor.z, greaterThan(.65));
      expect(dusk.lamps, greaterThan(start.lamps));
      expect(CafeLightFrame(seconds: 360, flow: false, mood: 0).indoor.x, 1);
      expect(
        dusk.shadow(const CafePoint(0, .75, 0), const CafePoint(0, 1, 0), 5),
        1,
      );
      expect(
        CafeLightFrame(
          seconds: 20,
          flow: true,
          mood: 2,
        ).shadow(const CafePoint(-3.75, .75, .16), const CafePoint(0, 1, 0), 5),
        1,
      );
      expect(
        start.shadow(
          const CafePoint(-3.75, .75, .16),
          const CafePoint(0, 1, 0),
          0,
        ),
        lessThan(1),
      );
    },
  );

  Future<CafeViewController> open(WidgetTester tester, _Store store) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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
    return tester.widget<CafeScene>(find.byType(CafeScene)).controller;
  }

  Future<void> mixer(WidgetTester tester) async {
    await tester.tap(find.byTooltip('공간 안내'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('공간 설정'));
    await tester.pumpAndSettle();
    final entry = find.byKey(const ValueKey('cafe-ritual-ambience'));
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
  }

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  }

  testWidgets('A saved audio mix stays silent on entry, travel and reopening', (
    tester,
  ) async {
    final events = <String>[];
    const channel = MethodChannel('xyz.luan/audioplayers');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      events.add(call.method);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final store = _Store()
      ..value = const CafeSpace(
        soundEnabled: true,
        atmosphere: CafeAtmosphere(
          weather: CafeWeather.rain,
          melody: CafeMelody.paper,
          environment: 1,
          musicVolume: 1,
          actions: 1,
        ),
      );
    final legacy = store.value.encode();
    final c = await open(tester, store);
    c.visit(CafeTarget.courtyard);
    await tester.pumpAndSettle();
    expect(c.inCourtyard, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await end(tester);
    await open(tester, store);
    await mixer(tester);
    expect(find.text('빛과 날씨'), findsOneWidget);
    expect(find.byTooltip('소리 끄기'), findsNothing);
    expect(find.byKey(const ValueKey('cafe-mix-listen')), findsNothing);
    expect(events, isEmpty);
    expect(store.value.encode(), legacy);
    await end(tester);
  });

  testWidgets(
    'Weather and light settings retain a failed draft and can retry',
    (tester) async {
      final store = _Store();
      await open(tester, store);
      await mixer(tester);
      store.reject = true;
      final flow = find.byKey(const ValueKey('cafe-light-flow'));
      await tester.ensureVisible(flow);
      await tester.tap(flow);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('cafe-atmosphere-retry')),
        findsOneWidget,
      );
      expect(store.value.atmosphere.flow, isTrue);
      store.reject = false;
      await tester.tap(find.byKey(const ValueKey('cafe-atmosphere-retry')));
      await tester.pumpAndSettle();
      expect(store.value.atmosphere.flow, isFalse);
      await tester.tap(find.byKey(const ValueKey('cafe-weather-snow')));
      await tester.pumpAndSettle();
      expect(store.value.atmosphere.weather, CafeWeather.snow);
      await end(tester);
    },
  );

  testWidgets(
    'The room follows local time on visible ticks and after resuming',
    (tester) async {
      final c = CafeViewController();
      final visible = ValueNotifier(true);
      var now = DateTime(2026, 11, 30, 17);
      await tester.pumpWidget(
        MaterialApp(
          home: ValueListenableBuilder<bool>(
            valueListenable: visible,
            builder: (_, value, _) => TickerMode(
              enabled: value,
              child: CafeScene(controller: c, clock: () => now),
            ),
          ),
        ),
      );
      CafeRenderer painter() =>
          tester
                  .widgetList<CustomPaint>(find.byType(CustomPaint))
                  .firstWhere((w) => w.painter is CafeRenderer)
                  .painter!
              as CafeRenderer;
      expect(painter().localTime, now);
      now = DateTime(2026, 11, 30, 18);
      await tester.pump(const Duration(minutes: 1));
      expect(painter().localTime, now);
      visible.value = false;
      await tester.pump();
      final beforeHidden = now;
      now = DateTime(2026, 11, 30, 19);
      await tester.pump(const Duration(minutes: 1));
      expect(painter().localTime, beforeHidden);
      visible.value = true;
      await tester.pump();
      expect(painter().localTime, now);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      final beforeBackground = now;
      now = DateTime(2026, 11, 30, 20);
      await tester.pump(const Duration(minutes: 1));
      expect(painter().localTime, beforeBackground);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(painter().localTime, now);
      now = DateTime(2026, 11, 30, 21);
      await tester.pump(const Duration(minutes: 1));
      expect(painter().localTime, now);
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      await end(tester);
      visible.dispose();
      c.dispose();
    },
  );
}
