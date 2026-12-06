import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/ui/cafe_focus_header.dart';

class _Player implements AudioPlayer {
  final completions = StreamController<void>.broadcast(sync: true);
  final assets = <String>[];
  final releaseModes = <ReleaseMode>[];
  int stops = 0;
  bool disposed = false;

  @override
  Stream<void> get onPlayerComplete => completions.stream;

  @override
  Future<void> setReleaseMode(ReleaseMode releaseMode) async =>
      releaseModes.add(releaseMode);

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    assets.add((source as AssetSource).path);
  }

  @override
  Future<void> stop() async {
    stops++;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await completions.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final music = find.byKey(const ValueKey('cafe-focus-music'));
  const tracks = [
    'audio/cafe-focus-satie.m4a',
    'audio/cafe-focus-satie-3.m4a',
    'audio/cafe-score-paper.m4a',
    'audio/cafe-score-dusk.m4a',
  ];

  Future<void> open(
    WidgetTester tester,
    MemoryCafeSpaceStore room,
    _Player player,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CafeFocusHeader(
            room: room,
            title: '따라 쓰기',
            onBack: null,
            onCafe: null,
            typing: false,
            onReview: null,
            createPlayer: () => player,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('cafe notebook title and all controls fit a narrow header', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    const titleText = '필사 책상';
    final room = MemoryCafeSpaceStore();
    final title = find.text(titleText);
    final back = find.byTooltip('책상으로 돌아가기');
    final review = find.byTooltip('첫 문장 다시 보기');
    final notebook = find.byKey(const ValueKey('cafe-focus-choose-notebook'));
    final actions = <String>[];
    final typing = ValueNotifier(false);
    addTearDown(typing.dispose);

    for (final scale in [1.0, 1.6]) {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ValueListenableBuilder(
                valueListenable: typing,
                builder: (context, typing, child) => CafeFocusHeader(
                  room: room,
                  title: titleText,
                  typing: typing,
                  inCafe: true,
                  onBack: () => actions.add('back'),
                  onCafe: null,
                  onReview: () => actions.add('review'),
                  onChooseNotebook: () => actions.add('notebook'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.renderObject<RenderParagraph>(title).didExceedMaxLines,
        false,
      );
      expect(tester.getCenter(title).dx, 160);
      expect(tester.getCenter(title).dy, tester.getCenter(back).dy);
      expect(tester.getCenter(title).dy, tester.getCenter(music).dy);
      expect(
        tester.getRect(review).top,
        greaterThan(tester.getRect(title).bottom),
      );
      expect(
        tester.getRect(notebook).top,
        greaterThan(tester.getRect(title).bottom),
      );
      expect(tester.takeException(), isNull);
    }

    await tester.tap(back);
    await tester.tap(review);
    await tester.tap(notebook);
    expect(actions, ['back', 'review', 'notebook']);

    final header = find.byKey(const ValueKey('cafe-focus-header'));
    final height = tester.getSize(header).height;
    typing.value = true;
    await tester.pumpAndSettle();
    expect(tester.getSize(header).height, height);
    expect(review.hitTestable(), findsNothing);
    expect(notebook.hitTestable(), findsNothing);
    typing.value = false;

    tester.view.physicalSize = const Size(640, 640);
    await tester.pumpAndSettle();
    expect(tester.getCenter(title).dx, 320);
    expect(tester.getCenter(title).dy, tester.getCenter(notebook).dy);
    expect(tester.getCenter(title).dy, tester.getCenter(review).dy);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tracks play in order and the last one returns to the first', (
    tester,
  ) async {
    final room = MemoryCafeSpaceStore();
    final player = _Player();
    await open(tester, room, player);
    expect(player.assets, isEmpty);

    await tester.tap(music);
    await tester.pumpAndSettle();
    expect(player.assets, [tracks.first]);
    expect((await room.load()).focusMusicEnabled, isTrue);

    player.completions.add(null);
    player.completions.add(null);
    await tester.idle();
    await tester.pumpAndSettle();
    expect(player.assets, tracks.take(2).toList());
    expect(find.byTooltip('음악 끄기 · 짐노페디 3번'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      player.completions.add(null);
      await tester.idle();
      await tester.pumpAndSettle();
    }
    expect(player.assets, [...tracks, tracks.first]);
    expect(player.releaseModes, everyElement(ReleaseMode.stop));
    expect(find.byTooltip('음악 끄기 · 짐노페디 1번'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(player.disposed, isTrue);
  });

  testWidgets('completion cannot restart stopped or backgrounded music', (
    tester,
  ) async {
    final room = MemoryCafeSpaceStore();
    final player = _Player();
    await open(tester, room, player);
    await tester.tap(music);
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    player.completions.add(null);
    await tester.idle();
    await tester.pumpAndSettle();
    expect(player.stops, greaterThan(0));
    expect(player.assets, [tracks.first]);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(player.assets, [tracks.first, tracks.first]);

    await tester.tap(music);
    player.completions.add(null);
    await tester.idle();
    await tester.pumpAndSettle();
    expect(player.assets, [tracks.first, tracks.first]);
    expect((await room.load()).focusMusicEnabled, isFalse);
  });
}
