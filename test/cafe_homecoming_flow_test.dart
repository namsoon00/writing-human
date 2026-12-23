import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_checkpoint.dart';
import 'package:writing_human/cafe/cafe_home.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_tea.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/ui/cafe_focus_header.dart';
import 'package:writing_human/ui/note_calendar.dart';
import 'package:writing_human/source/daily_transcription.dart';
import 'package:writing_human/ui/cafe_reading.dart';
import 'package:writing_human/data/demo_store.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/source/cafe_recommended_books.dart';
import 'package:writing_human/source/wikisource_preview.dart';
import 'package:writing_human/ui/cafe_desk.dart';
import 'package:writing_human/ui/cafe_tea.dart';
import 'package:writing_human/ui/cafe_product_mesh.dart';
import 'package:writing_human/ui/cafe_screen.dart';
import 'package:writing_human/ui/cafe_recommendation_shelf.dart';
import 'package:writing_human/ui/cafe_scene.dart';
import 'package:writing_human/ui/cafe_guide.dart';
import 'package:writing_human/ui/editor.dart';
import 'package:writing_human/ui/catalog_full_work_page.dart';
import 'package:writing_human/ui/pages_sheet.dart';
import 'package:writing_human/ui/page_turn.dart';
import 'package:writing_human/ui/paper.dart';
import 'package:writing_human/ui/paper_panel.dart'
    show PaperLayout, PaperMenuSurface;
import 'package:writing_human/ui/paper_swipe.dart';
import 'package:writing_human/ui/writing_pen.dart';
import 'package:writing_human/ui/work_illustration.dart';
import 'package:writing_human/ui/tools_screen.dart';
import 'package:writing_human/ui/transcription_reference.dart';
import 'package:writing_human/ui/transcription_scene_note.dart';

const _deskKey = ValueKey('cafe-desk-scene');
const _findOriginalKey = ValueKey('cafe-desk-find-original');
const _editorKey = ValueKey('page-text');
const _beginKey = ValueKey('cafe-begin-transcription');
const _roomReturnKey = ValueKey('cafe-return-to-room');

class _CafeStore extends DemoStore implements CafeSpaceStoreProvider {
  final room = MemoryCafeSpaceStore();

  @override
  Future<CafeSpaceStore> openSpaceStore(String scope) async => room;
}

class _CafeVisitStore extends MemoryCafeSpaceStore
    implements CafeCheckpointStore {
  _CafeVisitStore(this.visit);
  CafeCheckpoint visit;

  @override
  Future<CafeCheckpoint> loadCheckpoint() async => visit;

  @override
  Future<void> saveCheckpoint(CafeCheckpoint checkpoint) async =>
      visit = checkpoint;
}

class _SlowCafeStore extends _CafeStore {
  final roomGate = Completer<CafeSpaceStore>();
  int openRequests = 0;

  @override
  Future<CafeSpaceStore> openSpaceStore(String scope) {
    openRequests++;
    return roomGate.future;
  }
}

Future<void> _room(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('open-cafe')));
  await tester.pumpAndSettle();
  expect(find.byType(CafeScreen), findsOneWidget);
  expect(find.byKey(_beginKey).hitTestable(), findsOneWidget);
}

Future<void> _openDeskOriginal(WidgetTester tester) async {
  await tester.tap(find.byTooltip('책상 메뉴'));
  await tester.pumpAndSettle();
  expect(find.text('캐릭터 고르기'), findsNothing);
  final read = find.text('원문 읽기');
  expect(read.hitTestable(), findsOneWidget);
  await tester.tap(read);
  await tester.pumpAndSettle();
}

Future<void> _begin(WidgetTester tester) async {
  await tester.tap(find.byKey(_beginKey));
  await tester.pumpAndSettle();
  final fields = find.byType(TextFormField);
  if (fields.evaluate().isNotEmpty) {
    await tester.enterText(fields.first, '카페 노트');
    await tester.tap(find.text('책 만들고 쓰기'));
    await tester.pumpAndSettle();
  } else if (find.text('내 책장').evaluate().isNotEmpty) {
    expect(find.text('제본 없는 노트'), findsNothing);
    final cover = find
        .byWidgetPredicate(
          (widget) =>
              widget is InkWell &&
              widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.startsWith('shelf-book-'),
        )
        .hitTestable();
    await tester.tap(cover.first);
    await tester.pumpAndSettle();
  }
  expect(find.byType(CafeScreen), findsNothing);
  expect(find.byKey(_deskKey), findsOneWidget);
}

Future<void> _desk(WidgetTester tester) async {
  await _room(tester);
  await _begin(tester);
}

Future<void> _waitForRecommendedBook(WidgetTester tester) async {
  final page = find.byKey(const ValueKey('full-work-page'));
  for (var attempt = 0; attempt < 40 && page.evaluate().isEmpty; attempt++) {
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
  }
  expect(page, findsOneWidget);
  await tester.pumpAndSettle();
}

Future<void> _revealFullWorkTools(WidgetTester tester) async {
  if (find.byTooltip('읽기 도구').hitTestable().evaluate().isEmpty) {
    await tester.tap(find.byKey(const ValueKey('full-work-page')));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets(
    'Desk diary opens the shared calendar and only the exit control leaves the cafe',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = _CafeStore();
      final today = DateTime.now().toIso8601String().substring(0, 10);
      await store.save(
        Library(
          books: const [Book(id: 'diary-book', title: '하루 한 줄')],
          records: const [
            WritingRecord(
              id: 'diary-record',
              title: '오늘의 기록',
              bookId: 'diary-book',
            ),
          ],
          pages: [
            WritingPage(
              id: 'diary-page',
              recordId: 'diary-record',
              number: 1,
              text: '달력에서 다시 만난 문장',
              writtenOn: today,
            ),
          ],
          activePageId: 'diary-page',
        ),
      );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await _room(tester);
      final cafe = find.byType(CafeScene);
      final scene = tester.widget<CafeScene>(cafe).controller;
      final camera = scene.viewCamera;
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(cafe, findsOneWidget);
      await tester.dragFrom(const Offset(3, 420), const Offset(150, 0));
      await tester.pumpAndSettle();
      expect(cafe, findsOneWidget);
      final canvas = tester.getRect(cafe);
      final world = scene.world;
      final diary = world
          .facesForObject(CafeWorld.diaryId)
          .map(
            (f) =>
                CafeRenderer.project(f.center, scene.viewCamera, canvas.size),
          )
          .nonNulls
          .firstWhere(
            (p) =>
                (Offset.zero & canvas.size).contains(p) &&
                CafeRenderer.pick(
                      p,
                      scene.viewCamera,
                      canvas.size,
                      world,
                    )?.objectId ==
                    CafeWorld.diaryId,
          );
      await tester.tapAt(canvas.topLeft + diary);
      await tester.pumpAndSettle();
      expect(find.byType(NoteCalendar), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.widget<CafeScene>(cafe).controller, same(scene));
      expect(scene.viewCamera, camera);
      await tester.tapAt(canvas.topLeft + diary);
      await tester.pumpAndSettle();
      final entry = find.text('달력에서 다시 만난 문장');
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byKey(_editorKey)).controller!.text,
        '달력에서 다시 만난 문장',
      );
      await tester.tap(find.byKey(_roomReturnKey));
      await tester.pumpAndSettle();
      expect(tester.widget<CafeScene>(cafe).controller, same(scene));
      expect((await store.load()).pages.single.id, 'diary-page');
      await tester.tap(find.byTooltip('카페 나가기'));
      await tester.pumpAndSettle();
      expect(cafe, findsNothing);
      expect(find.text('책장'), findsOneWidget);
    },
  );

  testWidgets(
    'A daily passage begun in the common notebook resumes in the cafe',
    (tester) async {
      final store = _CafeStore();
      final original = DailyTranscription.forDay(
        const Library(),
        DateTime.now(),
        0,
      ).original;
      final partial = original.text.substring(0, 2);
      await store.save(
        Library(
          books: const [Book(id: 'daily-book', title: '하루 한 줄')],
          records: [
            WritingRecord(
              id: 'daily-record',
              title: '오늘의 필사',
              bookId: 'daily-book',
              originals: [original],
            ),
          ],
          pages: [
            WritingPage(
              id: 'daily-page',
              recordId: 'daily-record',
              number: 1,
              text: partial,
              base: partial.length,
              extent: partial.length,
              passages: [
                PagePassage(
                  id: original.id,
                  start: 0,
                  source: original.text,
                  citation: original.citation,
                  attached: true,
                  original: original,
                ),
              ],
            ),
          ],
          activePageId: 'daily-page',
        ),
      );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await _room(tester);
      expect(
        tester.widget<CafeScene>(find.byType(CafeScene)).deskSource?.text,
        original.text,
      );
      await _begin(tester);
      expect(
        tester.widget<TextField>(find.byKey(_editorKey)).controller!.text,
        partial,
      );
      expect((await store.load()).pages.single.id, 'daily-page');
      await tester.tap(find.byKey(_roomReturnKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('카페 나가기'));
      await tester.pumpAndSettle();
      expect((await store.load()).pages.single.id, 'daily-page');
    },
  );

  testWidgets(
    'Reading a physical shelf book sends only the marked passage to the window',
    (tester) async {
      var writingRequests = 0;
      var collectRequests = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CafeScreen(
              books: const [],
              initialSeat: CafeSeat.shared,
              moment: DateTime(2026, 1, 1),
              preparedOriginal: (
                title: '기존 원문',
                text: '창가에 열어 둔 문장이다.',
                citation: '',
              ),
              spaceStore: MemoryCafeSpaceStore(),
              onWrite: (_, _) async {
                writingRequests++;
                return true;
              },
              onTranscribe: (_, _, _) async {
                writingRequests++;
                return true;
              },
              onSavePassage: (_, _, _) async {
                collectRequests++;
                return true;
              },
              onLeave: () {},
              onRetry: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scene = tester.widget<CafeScene>(find.byType(CafeScene));
      final controller = scene.controller;
      expect(controller.seat, CafeSeat.shared);
      expect(
        find.byKey(const ValueKey('cafe-reading-chair-shelf')),
        findsOneWidget,
      );
      expect(controller.world.readingChairBook('reading.book.0')?.title, '서시');
      expect(scene.onItemActivated?.call('reading.book.0'), isTrue);
      await _waitForRecommendedBook(tester);
      await _revealFullWorkTools(tester);
      await tester.tap(find.text('구절 긋기'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      final button = find.text('필사 책상에 펼치기');
      expect(button, findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(controller.seat, CafeSeat.window);
      final returned = tester.widget<CafeScene>(find.byType(CafeScene));
      expect(returned.deskSource?.title, '서시');
      expect(returned.deskSource?.text, isNotEmpty);
      expect((writingRequests, collectRequests), (0, 0));
    },
  );

  testWidgets('Tea notes show brewing and origin before adding leaves', (
    tester,
  ) async {
    CafeTea? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push(
                  MaterialPageRoute<CafeTea>(
                    builder: (_) => const CafeTeaCounter(),
                  ),
                );
              },
              child: const Text('차 선반'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('차 선반'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, '흑차'));
    await tester.tap(find.widgetWithText(ChoiceChip, '흑차'));
    await tester.pumpAndSettle();
    expect(find.text('중국 윈난'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('cafe-tea-info')));
    await tester.pumpAndSettle();
    expect(find.text('중국 윈난'), findsOneWidget);
    expect(find.textContaining('100도 · 2~3분'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, '허브차'));
    await tester.tap(find.widgetWithText(ChoiceChip, '허브차'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cafe-tea-info')));
    await tester.pumpAndSettle();
    expect(find.text('남아프리카공화국 세더버그'), findsOneWidget);
    expect(find.byType(CafeTeaLeafPreview), findsNWidgets(2));
    expect(find.byType(CafeTeaCupPreview), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cafe-tea-info-choose')));
    await tester.pumpAndSettle();
    expect(result, CafeTea.rooibos);
    expect(find.byType(CafeTeaCounter), findsNothing);
  });

  testWidgets('Writing directly from tea returns to the existing desk path', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 690);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final room = MemoryCafeSpaceStore();
    final prepared = const CafeDeskTea()
        .withLeaves(CafeTea.hojicha)
        .addWater(DateTime(2026, 12, 21))
        .pour(3);
    await room.save(
      const CafeSpace()
          .copy(deskTea: prepared)
          .withAmount(CafeDeskTea.cupId, 3),
    );
    var writing = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScreen(
          books: const [],
          initialSeat: CafeSeat.window,
          deskOnly: true,
          spaceStore: room,
          moment: DateTime(2026, 12, 21),
          onWrite: (seat, _) async {
            expect(seat, CafeSeat.window);
            writing++;
            return true;
          },
          onTranscribe: (seat, _, _) async {
            expect(seat, CafeSeat.window);
            writing++;
            return true;
          },
          onLeave: () {},
          onRetry: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scene = find.byType(CafeScene);
    final view = tester.widget<CafeScene>(scene).controller;
    final size = tester.getSize(scene);
    final cup = view.world
        .facesForObject(CafeDeskTea.cupId)
        .map((face) => CafeRenderer.project(face.center, view.viewCamera, size))
        .nonNulls
        .firstWhere(
          (point) =>
              (Offset.zero & size).contains(point) &&
              CafeRenderer.pick(
                    point,
                    view.viewCamera,
                    size,
                    view.world,
                  )?.objectId ==
                  CafeDeskTea.cupId,
        );
    await tester.tapAt(tester.getTopLeft(scene) + cup);
    await tester.pumpAndSettle();
    final button = find.byKey(const ValueKey('cafe-tea-return-to-writing'));
    expect(button, findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(writing, 1);
    expect((await room.load()).deskTea.cupTea, CafeTea.hojicha);
    expect((await room.load()).amount(CafeDeskTea.cupId), 3);
    expect(find.byKey(const ValueKey('cafe-tea-closeup')), findsNothing);
  });

  testWidgets('Cafe spines fit upright titles at phone and large text sizes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const openShelf = ValueKey('test-open-cafe-shelf');
    final scroll = find.byKey(const ValueKey('cafe-recommendation-shelf'));
    for (final (width, scale) in [(390.0, 1.0), (320.0, 2.0)]) {
      tester.view.physicalSize = Size(width, 844);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => TextButton(
              key: openShelf,
              onPressed: () => showCafeRecommendationShelf(
                context,
                dailyBook: cafeRecommendedBooks.first,
              ),
              child: const Text('서가 열기'),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(openShelf));
      await tester.pumpAndSettle();

      for (final book in cafeRecommendedBooks) {
        final spine = find.byKey(ValueKey('cafe-recommended-${book.key}'));
        await tester.scrollUntilVisible(
          spine,
          140,
          scrollable: find.descendant(
            of: scroll,
            matching: find.byType(Scrollable),
          ),
        );
        final title = find.descendant(of: spine, matching: find.byType(Text));
        final titleWords = book.title.split(' ');
        expect(title, findsNWidgets(titleWords.length));
        expect(
          tester.widgetList<Text>(title).map((text) => text.data),
          titleWords.map((word) => word.characters.join('\n')),
        );
        expect(
          find.descendant(of: spine, matching: find.byType(RotatedBox)),
          findsNothing,
        );
        final spineRect = tester.getRect(spine);
        for (var i = 0; i < titleWords.length; i++) {
          final textRect = tester.getRect(title.at(i));
          expect(textRect.top, greaterThan(spineRect.top));
          expect(textRect.bottom, lessThan(spineRect.bottom));
          expect(textRect.left, greaterThan(spineRect.left));
          expect(textRect.right, lessThan(spineRect.right));
        }
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });

  testWidgets(
    'Window desk groups the writing controls and opens decor from the guide',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      CafeSeat? openedFrom;
      var shelfOpens = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: CafeScreen(
            books: const [],
            initialSeat: CafeSeat.window,
            preparedOriginal: (title: '원문', text: '창가에 앉았다.', citation: ''),
            onSavedOriginals: (seat, _) async {
              openedFrom = seat;
            },
            onChooseDeskBook: (_) async {
              shelfOpens++;
              return null;
            },
            onWrite: (_, _) async => true,
            onLeave: () {},
            onRetry: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final title = find.text('필사 카페');
      final more = find.byTooltip('공간 안내');
      final back = find.byKey(const ValueKey('paper-back'));
      final browse = find.byKey(const ValueKey('cafe-stand'));
      final group = find.byKey(const ValueKey('cafe-desk-quick-actions'));
      final originals = find.byKey(const ValueKey('cafe-saved-originals'));
      final notebook = find.byKey(const ValueKey('cafe-desk-choose-notebook'));
      final shelf = find.byKey(const ValueKey('cafe-desk-open-shelf'));
      expect(find.byKey(const ValueKey('room-edit')), findsNothing);
      expect(tester.getCenter(title).dx, closeTo(195, .1));
      expect(
        tester.getCenter(title).dy,
        closeTo(tester.getCenter(more).dy, .1),
      );
      expect(
        tester.getCenter(title).dy,
        closeTo(tester.getCenter(browse).dy, .1),
      );
      expect(tester.getCenter(back).dx, lessThan(tester.getCenter(more).dx));
      expect(tester.getRect(group).bottom, lessThan(120));
      expect(tester.getTopLeft(group).dx, lessThan(tester.getCenter(title).dx));
      expect(
        tester.getCenter(originals).dx,
        lessThan(tester.getCenter(notebook).dx),
      );
      expect(
        tester.getCenter(notebook).dx,
        lessThan(tester.getCenter(shelf).dx),
      );
      expect(
        tester.getCenter(notebook).dy,
        closeTo(tester.getCenter(shelf).dy, .1),
      );
      await tester.tap(originals);
      expect(openedFrom, CafeSeat.window);

      tester.view.physicalSize = const Size(320, 672);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      await tester.pumpAndSettle();
      expect(tester.getCenter(title).dx, closeTo(160, .1));
      expect(tester.getCenter(back).dy, closeTo(tester.getCenter(more).dy, .1));
      expect(tester.getTopLeft(group).dx, 10);
      expect(tester.getBottomRight(group).dx, lessThanOrEqualTo(310));
      for (final button in [back, more, browse, originals, notebook, shelf]) {
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      }
      await tester.tap(shelf);
      await tester.pumpAndSettle();
      expect(shelfOpens, 1);
      expect(shelf.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(more);
      await tester.pumpAndSettle();
      final edit = find.byKey(const ValueKey('cafe-guide-desk-edit'));
      expect(edit.hitTestable(), findsOneWidget);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('room-decoration-dock')),
        findsOneWidget,
      );
      expect(find.byType(CafeGuide), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('A seated cafe menu keeps both actions together and usable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 672);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    CafeSeat? openedFrom;
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScreen(
          books: const [],
          initialSeat: CafeSeat.shared,
          onSavedOriginals: (seat, _) async {
            openedFrom = seat;
          },
          onWrite: (_, _) async => true,
          onLeave: () {},
          onRetry: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final header = find.ancestor(
      of: find.text('필사 카페'),
      matching: find.byType(PaperMenuSurface),
    );
    final group = find.byKey(const ValueKey('cafe-seat-quick-actions'));
    final saved = find.descendant(of: group, matching: find.text('담은 원문'));
    final stand = find.descendant(of: group, matching: find.text('일어나기'));
    expect(tester.getRect(group).left, tester.getRect(header).left);
    expect(
      tester.getRect(group).top - tester.getRect(header).bottom,
      PaperLayout.actionGap,
    );
    expect(tester.getCenter(saved).dy, tester.getCenter(stand).dy);
    for (final key in ['cafe-saved-originals', 'cafe-stand']) {
      final target = tester.getSize(find.byKey(ValueKey(key)));
      expect(target.width, greaterThanOrEqualTo(PaperLayout.minTarget));
      expect(target.height, greaterThanOrEqualTo(PaperLayout.minTarget));
    }
    await tester.tap(saved);
    await tester.pumpAndSettle();
    expect(openedFrom, CafeSeat.shared);
    await tester.tap(stand);
    await tester.pumpAndSettle();
    expect(group, findsNothing);
    expect(tester.takeException(), isNull);
  });

  setUp(() {
    final dispatcher =
        TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
  });

  testWidgets(
    'The window book stays in the cafe and a passage opens on the table',
    (tester) async {
      tester.view.physicalSize = const Size(390, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      var writes = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CafeScreen(
              books: const [],
              initialSeat: CafeSeat.window,
              moment: DateTime(2026),
              preparedOriginal: (
                title: '오늘의 문장',
                text: '원래 펼친 원문',
                citation: '',
              ),
              onWrite: (_, _) async {
                writes++;
                return true;
              },
              onTranscribe: (_, _, _) async {
                writes++;
                return true;
              },
              onSavePassage: (_, _, _) async => true,
              onLeave: () {},
              onRetry: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final cafe = find.byType(CafeScene);
      final scene = tester.widget<CafeScene>(cafe).controller;
      final before = scene.viewCamera;
      final world = scene.world;
      final book = world.objects[CafeWorld.dailyBookId]!;
      expect(world.validateLayout(), isNull);
      expect(book.parent, 'desk.window.table');
      Future<void> tapVolume(String id, String surface) async {
        final deskScene = find.byKey(const ValueKey('cafe-third-person-view'));
        final rect = tester.getRect(deskScene);
        final view = scene.viewCamera;
        final room = scene.world;
        final button = tester.getRect(find.byKey(_beginKey));
        final exposed = room
            .facesForObject(id)
            .where((face) => face.part == surface)
            .map((face) => CafeRenderer.project(face.center, view, rect.size))
            .nonNulls
            .where(
              (point) =>
                  (Offset.zero & rect.size).contains(point) &&
                  !button.contains(rect.topLeft + point) &&
                  CafeRenderer.pick(point, view, rect.size, room)?.objectId ==
                      id,
            );
        await tester.tapAt(rect.topLeft + exposed.first);
      }

      await tapVolume(CafeWorld.dailyBookId, 'desk-book.cover-title');
      await _waitForRecommendedBook(tester);
      await _revealFullWorkTools(tester);
      expect(find.text('서시').hitTestable(), findsOneWidget);
      expect(
        tester.getRect(find.byKey(const ValueKey('cafe-original-book'))),
        tester.getRect(find.byType(CafeReadingTable)),
      );
      expect(cafe, findsNothing);
      await tester.tap(find.byTooltip('읽기 도구').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('출처 열기'), findsNothing);
      await tester.tap(find.text('출처 링크 복사'));
      await tester.pumpAndSettle();
      expect(copied, contains('wikisource.org'));
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('구절 긋기'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('책상에 펼치기'));
      await tester.pumpAndSettle();
      final resumed = tester.widget<CafeScene>(cafe);
      expect(resumed.controller.viewCamera, same(before));
      expect(resumed.deskSource?.text, startsWith('죽는 날까지'));
      expect(scene.world.objects[CafeWorld.sourceBookId]!.label, '읽던 책 · 서시');
      expect(
        scene.world.objects[CafeWorld.dailyBookId]!.label,
        isNot(contains('서시')),
      );
      await tapVolume(CafeWorld.sourceBookId, 'desk-book.spine-title');
      await _waitForRecommendedBook(tester);
      await _revealFullWorkTools(tester);
      expect(find.text('서시').hitTestable(), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(
        tester.widget<CafeScene>(cafe).controller.viewCamera,
        same(before),
      );
      expect(writes, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Bring a marked passage from a recommended book to the desk', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = _CafeStore();
    final before = await store.load();
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await _room(tester);

    final cafe = find.byType(CafeScene);
    final scene = tester.widget<CafeScene>(cafe).controller;
    Future<void> openSeoSi() async {
      await tester.tap(find.byKey(const ValueKey('cafe-desk-open-shelf')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('source-catalog-query')),
        '윤동주 서시',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('wikisource-work-1515')));
      await _waitForRecommendedBook(tester);
    }

    await openSeoSi();
    final readingPosition = scene.viewCamera;
    expect(cafe, findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('source-catalog-query')), findsOneWidget);
    expect(find.byKey(_editorKey), findsNothing);
    expect((await store.load()).activePageId, before.activePageId);
    await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
    await tester.pumpAndSettle();
    expect(tester.widget<CafeScene>(cafe).controller, same(scene));
    expect(scene.viewCamera, same(readingPosition));
    await openSeoSi();
    await _revealFullWorkTools(tester);
    await tester.tap(
      find.byKey(const ValueKey('catalog-shelf-pin')).hitTestable(),
    );
    await tester.pumpAndSettle();
    final pinned = await store.load();
    expect(pinned.sourceBooks.single.key, 'wikisource-1515');
    expect(find.byKey(const ValueKey('catalog-shelf-pinned')), findsOneWidget);
    expect(pinned.books.length, before.books.length);
    expect(pinned.activePageId, before.activePageId);

    await tester.tap(find.text('구절 긋기'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('원문 담기').hitTestable());
    await tester.pumpAndSettle();
    final saved = await store.load();
    final original = saved.activeBook!.originals.single;
    expect(original.text, startsWith('죽는 날까지'));
    expect(original.citation, contains('윤동주'));
    expect(saved.activePageId, before.activePageId);
    expect(saved.pages.length, before.pages.length);
    expect(find.byKey(const ValueKey('full-work-page')), findsOneWidget);

    await tester.tap(find.text('구절 긋기'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('필사하기'));
    await tester.pumpAndSettle();

    expect(scene.atWindowDesk, isTrue);
    expect(find.byKey(_editorKey), findsOneWidget);
    expect(find.byKey(const ValueKey('full-work-page')), findsNothing);
    expect((await store.load()).records.length, before.records.length);
    await tester.enterText(find.byKey(_editorKey), '죽는 날까지');
    await tester.pumpAndSettle();
    final written = await store.load();
    final excerpt = written.activeRecord!.originals.single;
    expect(excerpt.text, original.text);
    expect(excerpt.citation, original.citation);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Turn the cafe notebook in book order and add a sheet at the end',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = _CafeStore();
      await store.room.save(const CafeSpace().withNotebook('notebook'));
      await store.save(
        const Library(
          books: [Book(id: 'notebook', title: '창가 노트')],
          records: [
            WritingRecord(id: 'first', bookId: 'notebook', title: '먼저 쓴 글'),
            WritingRecord(id: 'second', bookId: 'notebook', title: '이어서 쓴 글'),
          ],
          pages: [
            WritingPage(
              id: 'first-page',
              recordId: 'first',
              number: 1,
              text: '첫 쪽',
            ),
            WritingPage(
              id: 'second-page',
              recordId: 'second',
              number: 1,
              text: '둘째 쪽',
              base: 2,
              extent: 2,
              passages: [
                PagePassage(
                  id: 'before-turn',
                  start: 0,
                  attached: true,
                  source: '둘째 쪽\n이어지는 원문',
                  citation: '시장의 기록',
                ),
              ],
            ),
          ],
          activePageId: 'second-page',
        ),
      );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await _desk(tester);
      TextEditingController editor() =>
          tester.widget<TextField>(find.byKey(_editorKey)).controller!;
      expect(editor().text, '둘째 쪽');
      final header = find.byKey(const ValueKey('cafe-focus-header'));
      final paper = find.byKey(const ValueKey('page-turn-live'));
      expect(
        tester.getRect(paper).top,
        greaterThanOrEqualTo(tester.getRect(header).bottom),
      );

      final desk = find.byKey(_deskKey);
      final deskRect = tester.getRect(desk);
      final leafRect =
          const CafeNotebookLeafClipper(bound: true, closeUp: false)
              .getClip(tester.getSize(paper))
              .getBounds()
              .shift(tester.getTopLeft(paper))
              .intersect(tester.getRect(paper));
      expect(deskRect.top, lessThan(leafRect.top));
      expect(deskRect.bottom, greaterThan(leafRect.bottom));
      final deskElement = tester.element(desk);
      final swipeRegion = find.byKey(const ValueKey('cafe-paper-swipe'));
      final turnView = find.descendant(
        of: swipeRegion,
        matching: find.byType(PageTurnView),
      );
      expect(find.descendant(of: turnView, matching: desk), findsNothing);

      final gesture = await tester.startGesture(const Offset(196, 300));
      await gesture.moveBy(const Offset(24, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(86, 0));
      await tester.pump();
      expect(
        tester.getRect(find.byKey(const ValueKey('page-turn-fold'))),
        leafRect,
      );
      expect(desk, findsOneWidget);
      expect(tester.element(desk), same(deskElement));
      expect(tester.getRect(desk), deskRect);
      expect(editor().text, '둘째 쪽');
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('page-turn-fold')), findsNothing);

      Future<void> swipe(double dx) async {
        await tester.dragFrom(const Offset(196, 300), Offset(dx, 0));
        await tester.pumpAndSettle();
        expect(desk, findsOneWidget);
      }

      await swipe(168);
      expect(editor().text, '첫 쪽');
      expect((await store.load()).activePageId, 'first-page');
      await swipe(-168);
      expect(editor().text, '둘째 쪽');
      expect(editor().selection.baseOffset, 2);
      await tester.tap(find.byTooltip('한 쪽 더'));
      await tester.pumpAndSettle();
      expect(editor().text, isEmpty);
      final added = (await store.load());
      expect(added.activePage!.recordId, 'second');
      expect(added.activePage!.number, 2);
      expect(added.activePage!.passages.single.sourceOffset, '둘째 쪽'.length);
      expect(find.byType(TranscriptionReference), findsOneWidget);
      expect(added.records, hasLength(2));
      expect(added.pages, hasLength(3));
      await tester.enterText(find.byKey(_editorKey), '새 쪽에 쓴 글');
      await tester.pumpAndSettle();
      final dismiss = find.byTooltip('키보드 내리기');
      if (dismiss.evaluate().isNotEmpty) {
        await tester.tap(dismiss);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('이전 쪽'));
      await tester.pumpAndSettle();
      expect(editor().text, '둘째 쪽');
      await tester.tap(find.byTooltip('다음 쪽'));
      await tester.pumpAndSettle();
      expect(editor().text, '새 쪽에 쓴 글');
      expect((await store.load()).pages, hasLength(3));

      await tester.showKeyboard(find.byKey(_editorKey));
      final composing = editor().value.copyWith(
        selection: const TextSelection.collapsed(offset: 1),
        composing: const TextRange(start: 0, end: 1),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pump();
      expect(editor().value.composing, composing.composing);
      expect(tester.widget<PaperSwipe>(swipeRegion).onNext, isNull);
      await swipe(-168);
      expect((await store.load()).activePageId, added.activePage!.id);
      expect((await store.load()).pages, hasLength(3));
      // A pointer on the paper can finish composition through the web text
      // engine. The notebook must keep the page and its text in either case.
      expect(editor().text, composing.text);
    },
  );

  testWidgets('Even blank cafe sheets turn over a fixed desk and footer', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = _CafeStore();
    await store.room.save(const CafeSpace().withNotebook('notebook'));
    await store.save(
      const Library(
        books: [Book(id: 'notebook', title: '카페 노트')],
        records: [WritingRecord(id: 'notes', title: '기록', bookId: 'notebook')],
        pages: [
          WritingPage(id: 'first', recordId: 'notes', number: 1, text: '첫 기록'),
          WritingPage(id: 'second', recordId: 'notes', number: 2, scroll: 160),
          WritingPage(id: 'third', recordId: 'notes', number: 3),
        ],
        activePageId: 'third',
      ),
    );
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await _desk(tester);
    const foldKey = ValueKey('page-turn-fold');
    final paper = find.byKey(const ValueKey('page-turn-live'));
    final desk = find.byKey(_deskKey);
    final footer = find.byType(CafeFocusFooter);
    final deskRect = tester.getRect(desk);
    final footerRect = tester.getRect(footer);
    final leafRect = const CafeNotebookLeafClipper(bound: true, closeUp: false)
        .getClip(tester.getSize(paper))
        .getBounds()
        .shift(tester.getTopLeft(paper))
        .intersect(tester.getRect(paper));

    Rect paintedFold() {
      expect(tester.getRect(desk), deskRect);
      expect(tester.getRect(footer), footerRect);
      expect(tester.getRect(find.byKey(foldKey)), leafRect);
      final clip = tester.widget<ClipRect>(paper).clipper! as PageRevealClipper;
      return clip.getClip(tester.getSize(paper));
    }

    expect((await store.load()).activePageId, 'third');
    await tester.tap(find.byTooltip('이전 쪽'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final early = paintedFold();
    await tester.pump(const Duration(milliseconds: 55));
    final later = paintedFold();
    expect(later.width, lessThan(early.width));
    expect(later.height, early.height);
    expect(later.right, early.right);
    await tester.pumpAndSettle();
    expect(find.byKey(foldKey), findsNothing);
    expect((await store.load()).activePageId, 'second');

    final gesture = await tester.startGesture(const Offset(204, 300));
    await gesture.moveBy(const Offset(-27, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(-132, 0));
    await tester.pump();
    paintedFold();
    await gesture.up();
    await tester.pumpAndSettle();
    expect((await store.load()).activePageId, 'third');

    await tester.tap(find.byTooltip('한 쪽 더'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    paintedFold();
    await tester.tap(find.byTooltip('한 쪽 더'));
    await tester.pumpAndSettle();
    final saved = await store.load();
    expect(saved.activePage!.number, 4);
    expect(saved.activePage!.text, isEmpty);
    expect(saved.activePage!.passages, isEmpty);
    expect(saved.pages, hasLength(4));
  });

  Future<void> verifyCafeReadingContinuation(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const written = '배가 좀 아파서유';
    final caret = '배가 '.length;
    const continued = '배가 정말 좀 아파서유';
    final originalParagraphs = [
      '“배가 좀 아파서유!”하고 풀 위에 슬며시 쓰러지니까 장인님은 약이 올랐다.\n'
          '저도 논에서 철벙철벙 둑으로 올라왔다.',
      for (var index = 1; index <= 24; index++) '$index. 검수용 원문의 다음 문단을 읽는다.',
    ];
    final quote = RegisteredOriginal(
      'spring',
      originalParagraphs.join('\n\n'),
      citation: '${WikisourceWork.reviewed[2036]!.citation} · 발췌 · 논에서 벌어진 일',
    );
    final store = _CafeStore();
    await store.save(
      Library(
        books: const [
          Book(
            id: 'day',
            title: '날장',
            coverIndex: 2,
            paperIndex: 1,
            shelfPlacement: (row: 1, order: 1, display: ShelfDisplay.cover),
          ),
          Book(
            id: 'night',
            title: '저녁 노트',
            coverIndex: 0,
            paperIndex: 2,
            shelfPlacement: (row: 1, order: 0, display: ShelfDisplay.spine),
          ),
          Book(
            id: 'notes',
            title: '쪽지',
            shelfPlacement: (row: 2, order: 0, display: ShelfDisplay.stack),
          ),
        ],
        records: const [
          WritingRecord(id: 'a', bookId: 'day', title: '봄·봄'),
          WritingRecord(id: 'b', bookId: 'night', title: '저녁'),
        ],
        pages: [
          WritingPage(
            id: 'p',
            recordId: 'a',
            number: 1,
            text: written,
            base: caret,
            extent: caret,
            passages: [
              PagePassage(
                id: quote.id,
                start: 0,
                source: quote.text,
                citation: quote.citation,
                attached: true,
                original: quote,
              ),
            ],
          ),
          const WritingPage(id: 'q', recordId: 'b', number: 1, text: '저녁에 쓴 글'),
        ],
        activePageId: 'q',
        style: const WritingStyle(useDevelopmentTypeface: false),
      ),
    );
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
    await tester.pumpAndSettle();
    Finder shelved(String id) => find.byKey(ValueKey('shelf-book-$id'));
    final libraryRects = {
      for (final id in ['day', 'night', 'notes'])
        id: tester.getRect(shelved(id)),
    };
    expect(libraryRects['night']!.left, lessThan(libraryRects['day']!.left));
    expect(libraryRects['night']!.width, lessThan(libraryRects['day']!.width));
    expect(libraryRects['day']!.bottom, lessThan(libraryRects['notes']!.top));
    await tester.tap(find.byKey(const ValueKey('open-cafe')));
    await tester.pumpAndSettle();
    final room = tester.widget<CafeScreen>(find.byType(CafeScreen));
    final scene = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
    final camera = scene.viewCamera;
    await tester.tap(find.byTooltip('책상 메뉴'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('쓰는 책 고르기'));
    await tester.pumpAndSettle();
    for (final entry in libraryRects.entries) {
      final rect = tester.getRect(shelved(entry.key));
      expect(rect.left, closeTo(entry.value.left, .01));
      expect(rect.width, closeTo(entry.value.width, .01));
      expect(rect.height, closeTo(entry.value.height, .01));
      expect(
        rect.top - tester.getRect(shelved('day')).top,
        closeTo(entry.value.top - libraryRects['day']!.top, .01),
      );
    }
    await tester.tap(shelved('day'));
    await tester.pumpAndSettle();
    expect(find.text('내 책장'), findsNothing);

    final field = find.byKey(_editorKey);
    final selected = tester.widget<TextField>(field);
    expect(selected.controller!.text, written);
    expect(selected.style!.fontFamily, serif);
    expect(find.text('날장'), findsOneWidget);
    final deskPaper = tester.widget<PaperBackdrop>(find.byKey(_deskKey));
    expect(deskPaper.atDesk, isFalse);
    expect(deskPaper.coverIndex, 2);
    expect(deskPaper.color, paperColors[1]);
    expect(deskPaper.grainOpacity, paperGrainOpacity[1]);
    expect(find.byKey(const ValueKey('cafe-notebook-window')), findsNothing);
    final context = find.byKey(const ValueKey('notebook-passage-scene'));
    expect(
      find.descendant(of: context, matching: find.byType(WorkIllustration)),
      findsOneWidget,
    );
    final reference = find.byType(TranscriptionReference);
    expect(reference, findsOneWidget);
    final heading = find.descendant(of: context, matching: find.text('글의 상황'));
    expect(heading, findsOneWidget);
    expect(
      tester.getTopLeft(heading).dy,
      greaterThan(tester.getBottomLeft(reference).dy),
    );
    expect((await store.room.load()).selectedBookId, 'day');
    final initialValue = selected.controller!.value;

    await tester.showKeyboard(field);
    tester.view.viewInsets = const FakeViewPadding(bottom: 310);
    await tester.pumpAndSettle();
    expect(context, findsNothing);
    expect(find.byType(TranscriptionReference), findsOneWidget);
    expect(selected.controller!.value, initialValue);

    selected.focusNode!.unfocus();
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(context, findsOneWidget);
    await tester.tap(find.byType(TranscriptionReference));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cafe-reading-original')), findsOneWidget);
    final book = find.byKey(const ValueKey('cafe-original-book'));
    expect(tester.widget<CafeDeskBook>(book).openSpread, isTrue);
    expect(tester.getSize(book), const Size(390, 844));
    expect(find.byKey(const ValueKey('cafe-notebook-window')), findsNothing);
    expect(find.text('봄봄'), findsOneWidget);
    expect(find.text('김유정'), findsOneWidget);
    expect(find.text(quote.citation), findsNothing);
    final reader = find.byKey(const ValueKey('cafe-reading-original'));
    final sourceScroll = find
        .descendant(of: reader, matching: find.byType(Scrollable))
        .first;
    final readingPosition = tester
        .state<ScrollableState>(sourceScroll)
        .position;
    readingPosition.jumpTo(400);
    await tester.pumpAndSettle();
    expect(readingPosition.pixels, 400);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 2));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(reader, findsOneWidget);
    expect(find.text('봄봄'), findsOneWidget);
    expect(tester.state<ScrollableState>(sourceScroll).position.pixels, 400);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(field).controller,
      same(selected.controller),
    );
    expect(selected.controller!.value, initialValue);
    expect(selected.focusNode!.hasFocus, isFalse);

    // Touch the restored caret on the paper before sending composing events.
    final editable = tester.state<EditableTextState>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );
    final render = editable.renderEditable;
    final caretRect = render.getLocalRectForCaret(TextPosition(offset: caret));
    await tester.tapAt(render.localToGlobal(caretRect.center));
    await tester.pumpAndSettle();
    expect(selected.focusNode!.hasFocus, isTrue);
    expect(selected.controller!.selection.baseOffset, caret);
    final composing = TextEditingValue(
      text: '배가 ㅈ좀 아파서유',
      selection: TextSelection.collapsed(offset: caret + 1),
      composing: TextRange(start: caret, end: caret + 1),
    );
    tester.testTextInput.updateEditingValue(composing);
    await tester.pumpAndSettle();
    expect(selected.controller!.value, composing);
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: continued,
        selection: TextSelection.collapsed(offset: caret + 3),
      ),
    );
    await tester.pumpAndSettle();
    final afterContinuation = await store.load();
    expect(afterContinuation.activePageId, 'p');
    expect(afterContinuation.activePage!.recordId, 'a');
    expect(afterContinuation.activePage!.text, continued);
    expect(afterContinuation.activePage!.base, caret + 3);
    expect(afterContinuation.activePage!.extent, caret + 3);
    expect(afterContinuation.activePage!.passages.single.source, quote.text);
    expect(afterContinuation.records, hasLength(2));
    expect(afterContinuation.pages, hasLength(2));

    // A phone keeps the typing header until the keyboard is dismissed.
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('키보드 내리기'));
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(selected.focusNode!.hasFocus, isFalse);

    final picker = find.byKey(const ValueKey('cafe-focus-choose-notebook'));
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(field).controller,
      same(selected.controller),
    );
    expect((await store.room.load()).selectedBookId, 'day');

    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(shelved('night'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, '저녁에 쓴 글');
    expect(
      tester.getTopLeft(field).dy - tester.getTopLeft(find.byKey(_deskKey)).dy,
      greaterThan(40),
    );
    expect(tester.widget<PaperBackdrop>(find.byKey(_deskKey)).coverIndex, 0);
    expect(
      tester.widget<PaperBackdrop>(find.byKey(_deskKey)).color,
      paperColors[2],
    );
    expect((await store.room.load()).selectedBookId, 'night');

    await tester.enterText(field, '저녁에 이어 쓴 글');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_roomReturnKey));
    await tester.pumpAndSettle();
    final returned = tester.widget<CafeScene>(find.byType(CafeScene));
    expect(
      tester.widget<CafeScreen>(find.byType(CafeScreen)).spaceStore,
      room.spaceStore,
    );
    expect(returned.controller, same(scene));
    expect(
      (returned.controller.viewCamera.position - camera.position).length,
      lessThan(1e-6),
    );
    expect(returned.deskWriting, '저녁에 이어 쓴 글');
    final saved = await store.load();
    expect(saved.pages.singleWhere((page) => page.id == 'p').text, continued);
    expect(saved.records.length, 2);
    expect(tester.takeException(), isNull);
  }

  testWidgets(
    'choose a notebook, read context, and keep writing in the cafe',
    verifyCafeReadingContinuation,
    variant: TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  test('focus piano preference survives serialization', () {
    final room = const CafeSpace(
      soundEnabled: true,
    ).copy(focusMusicEnabled: true);
    final restored = CafeSpace.decode(room.encode());
    expect(restored.focusMusicEnabled, isTrue);
    expect(restored.soundEnabled, isTrue);
    expect(
      CafeSpace.decode(const CafeSpace().encode()).focusMusicEnabled,
      isFalse,
    );
  });

  testWidgets('window slip opens the exact saved occurrence after re-entry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const line = '오늘 밤에도 별이 바람에 스치운다.';
    final source = [
      line,
      for (var i = 0; i < 22; i++) '그 사이에 읽을 문장이 더 있어요.',
      line,
    ].join('\n');
    const citation = '서시 · 윤동주 · 정본 · https://example.com/poem';
    var store = MemoryCafeSpaceStore();
    await store.save(const CafeSpace(home: CafeHome(pinned: '예전에 액자에 남긴 문장')));
    var writingRequests = 0;
    final app = MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => CafeScreen(
                  books: const [],
                  spaceStore: store,
                  initialSeat: CafeSeat.window,
                  moment: DateTime(2026, 12, 16, 12),
                  preparedOriginal: (
                    title: '서시',
                    text: source,
                    citation: citation,
                  ),
                  onChooseDeskBook: (_) async => const CafeSentence(
                    'other-source',
                    '다른 원문',
                    '이번에 펼친 새 문장.',
                  ),
                  onWrite: (_, _) async {
                    writingRequests++;
                    return true;
                  },
                  onLeave: () => Navigator.of(context).pop(),
                  onRetry: () {},
                ),
              ),
            ),
            child: const Text('카페 열기'),
          ),
        ),
      ),
    );
    await tester.pumpWidget(app);
    await tester.tap(find.text('카페 열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cafe-read-desk-original')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('원문 더 보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('창가에 한 줄 남기기'));
    await tester.pumpAndSettle();

    final start = source.lastIndexOf(line);
    final selectable = tester.widget<SelectableText>(
      find.byKey(const ValueKey('cafe-line-selection')),
    );
    selectable.onSelectionChanged!(
      TextSelection(baseOffset: start, extentOffset: start + line.length),
      SelectionChangedCause.drag,
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('cafe-save-line')));
    await tester.pumpAndSettle();
    final stored = CafeSpace.decode((await store.load()).encode());
    final bookmark = stored.home.lineBookmark!;
    expect(bookmark.line, line);
    expect(bookmark.range.start, start);
    expect(bookmark.original.citation, citation);
    expect(stored.home.pinned, '예전에 액자에 남긴 문장');
    expect(
      stored.home.copy(clearLineBookmark: true).pinned,
      stored.home.pinned,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('cafe-open-desk-bookmark'));
    expect(card.hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('카페 나가기'));
    await tester.pumpAndSettle();
    store = MemoryCafeSpaceStore();
    await store.save(stored);
    await tester.tap(find.text('카페 열기'));
    await tester.pumpAndSettle();
    final cafe = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
    final camera = cafe.camera;
    final semantics = tester.ensureSemantics();
    try {
      expect(tester.getSemantics(card).label, '원문 펼치기');
    } finally {
      semantics.dispose();
    }
    await tester.tap(card);
    await tester.pumpAndSettle();
    final reader = find.byKey(const ValueKey('cafe-desk-source'));
    final marked = tester.widget<Text>(
      find.descendant(of: reader, matching: find.byType(Text)).first,
    );
    final parts = (marked.textSpan! as TextSpan).children!.cast<TextSpan>();
    expect(parts[0].text, source.substring(0, start));
    expect(parts[1].text, line);
    expect(parts[1].style?.decoration, TextDecoration.underline);
    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable).last)
          .position
          .pixels,
      greaterThan(0),
    );
    expect(find.byKey(const ValueKey('cafe-reading-write')), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(cafe.camera, camera);
    expect(card.hitTestable(), findsOneWidget);

    // An explicit choice from the shelf still opens that source at the desk.
    await tester.tap(find.byKey(const ValueKey('cafe-desk-open-shelf')));
    await tester.pumpAndSettle();
    final prepared = find.byKey(const ValueKey('cafe-read-desk-original'));
    expect(prepared.hitTestable(), findsOneWidget);
    await tester.tap(prepared);
    await tester.pumpAndSettle();
    expect(find.text('이번에 펼친 새 문장.'), findsOneWidget);
    expect((await store.load()).home.lineBookmark?.line, line);
    expect(writingRequests, 0);
  });

  testWidgets('dismissing the keyboard cannot open tools during focus loss', (
    tester,
  ) async {
    var typing = true;
    var toolOpens = 0;
    late StateSetter changeFooter;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              changeFooter = setState;
              return Align(
                alignment: Alignment.bottomCenter,
                child: CafeFocusFooter(
                  status: '저장됨',
                  typing: typing,
                  pageLabel: '1쪽',
                  onTools: () => toolOpens++,
                  onDismissKeyboard: () => changeFooter(() => typing = false),
                ),
              );
            },
          ),
        ),
      ),
    );
    final press = await tester.startGesture(
      tester.getCenter(find.byTooltip('키보드 내리기')),
      kind: PointerDeviceKind.mouse,
    );
    // Web focus may leave the text field before pointer-up is dispatched.
    changeFooter(() => typing = false);
    await tester.pump();
    await press.up();
    await tester.pumpAndSettle();
    expect(toolOpens, 0);
    await tester.tap(find.byTooltip('쓰기 도구'));
    await tester.pumpAndSettle();
    expect(toolOpens, 1);
  });

  testWidgets('a prepared desk source and saved line are both reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const saved = CafeLineBookmark(
      RegisteredOriginal('saved', '남겨 둔 문장.'),
      PencilMark(0, 8),
    );
    final store = MemoryCafeSpaceStore();
    await store.save(const CafeSpace(home: CafeHome(lineBookmark: saved)));
    var writes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScreen(
          deskOnly: true,
          books: const [],
          spaceStore: store,
          initialSeat: CafeSeat.window,
          moment: DateTime(2026, 12, 21, 12),
          preparedOriginal: (title: '원문', text: '기존 원문.', citation: ''),
          onChooseDeskBook: (_) async =>
              const CafeSentence('new-source', '새 원문', '새로 펼친 문장.'),
          onWrite: (_, _) async {
            writes++;
            return true;
          },
          onLeave: () {},
          onRetry: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final menu = find.byTooltip('책상 메뉴');
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('작품 검색'));
    await tester.pumpAndSettle();

    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.text('원문 읽기'), findsOneWidget);
    expect(find.text('남긴 한 줄의 원문 펼치기'), findsOneWidget);
    await tester.tap(find.text('원문 읽기'));
    await tester.pumpAndSettle();
    expect(find.text('새로 펼친 문장.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    final scene = tester.widget<CafeScene>(find.byType(CafeScene));
    final rect = tester.getRect(
      find.byKey(const ValueKey('cafe-third-person-view')),
    );
    final view = scene.controller;
    final bookmarkFace = view.world
        .facesForObject(CafeWorld.lineBookmarkId)
        .firstWhere((face) => face.part == 'ritual.print');
    final point = CafeRenderer.project(
      bookmarkFace.center,
      view.viewCamera,
      rect.size,
    )!;
    expect(
      CafeRenderer.pick(
        point,
        view.viewCamera,
        rect.size,
        view.world,
      )?.objectId,
      CafeWorld.lineBookmarkId,
    );
    await tester.tapAt(rect.topLeft + point);
    await tester.pumpAndSettle();
    final body = find.byKey(const ValueKey('cafe-desk-source'));
    final marked = tester.widget<Text>(
      find.descendant(of: body, matching: find.byType(Text)).first,
    );
    final spans = (marked.textSpan! as TextSpan).children!.cast<TextSpan>();
    expect(spans[1].text, saved.line);
    expect(spans[1].style?.decoration, TextDecoration.underline);
    expect(find.byKey(const ValueKey('cafe-reading-write')), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect((await store.load()).home.lineBookmark?.line, saved.line);
    expect(writes, 0);

    await tester.tapAt(rect.topLeft + point);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('원문 더 보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('창가 쪽지 비우기'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect((await store.load()).home.lineBookmark, isNull);
    expect(view.world.objects[CafeWorld.lineBookmarkId], isNull);
    expect(view.world.facesForObject(CafeWorld.lineBookmarkId), isEmpty);
    expect(writes, 0);
  });

  testWidgets('a saved garden visit opens its notebook at the window desk', (
    tester,
  ) async {
    const passage = CafeSentence('saved-garden', '이전 원문', '정원에서 읽던 문장.');
    final store = _CafeVisitStore(
      const CafeCheckpoint(
        camera: CafeCamera.gardenRest,
        bodyYaw: 0,
        courtyard: true,
        seat: CafeSeat.garden,
        source: passage,
        notebook: (bookId: 'garden-book', pageId: 'past-page', source: passage),
      ),
    );
    CafeSeat? seat;
    CafeNotebookVisit? notebook;
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScreen(
          books: const [],
          deskOnly: true,
          spaceStore: store,
          onResumeNotebook: (value, visit) async {
            seat = value;
            notebook = visit;
          },
          onWrite: (_, _) async => true,
          onLeave: () {},
          onRetry: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scene = tester.widget<CafeScene>(find.byType(CafeScene));
    expect(scene.controller.atWindowDesk, isTrue);
    expect(scene.controller.inCourtyard, isFalse);
    expect(scene.deskSource?.text, passage.text);
    expect(seat, CafeSeat.window);
    expect(notebook?.pageId, 'past-page');
    expect(find.byKey(const ValueKey('cafe-stand')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the cafe button responds while opening one saved room', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = _SlowCafeStore();
    await store.save(const Library());
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
    await tester.pumpAndSettle();

    final button = find.byKey(const ValueKey('open-cafe'));
    await tester.tap(button);
    await tester.pump();
    expect(find.text('카페 여는 중'), findsOneWidget);
    expect(tester.widget<TextButton>(button).onPressed, isNull);
    expect(find.byType(CafeScene), findsNothing);
    expect(store.openRequests, 1);

    store.roomGate.complete(store.room);
    await tester.pumpAndSettle();
    expect(find.byType(CafeScene), findsOneWidget);
    expect(find.byKey(_beginKey), findsOneWidget);
    final cafe = find.byType(CafeScene);
    final desk = tester.widget<CafeScene>(cafe).controller;
    expect(desk.world.objects.containsKey('ritual.window.today'), isFalse);
    expect(find.text('원문 읽기'), findsNothing);
    await _openDeskOriginal(tester);
    expect(find.byKey(const ValueKey('cafe-reading-original')), findsOneWidget);
    expect((await store.load()).pages, isEmpty);
    final firstWrite = find.byKey(const ValueKey('cafe-reading-write'));
    expect(
      find.descendant(of: firstWrite, matching: find.text('필사하기')),
      findsOneWidget,
    );
    await tester.tap(firstWrite);
    await tester.pumpAndSettle();
    expect(find.byKey(_editorKey), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    expect((await store.load()).books, isEmpty);
    expect((await store.load()).records, isEmpty);
    await tester.enterText(find.byKey(_editorKey), '창가에서 한 줄을 쓴다.');
    await tester.pumpAndSettle();
    final saved = await store.load();
    expect(saved.activeRecord!.bookId, isNull);
    await tester.tap(find.byKey(_roomReturnKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('카페 나가기'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextButton>(button).onPressed, isNotNull);
    expect(find.text('필사 카페'), findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byKey(_editorKey), findsNothing);
    await _begin(tester);
    expect(
      tester.widget<TextField>(find.byKey(_editorKey)).controller!.text,
      '창가에서 한 줄을 쓴다.',
    );
    expect((await store.load()).activePageId, saved.activePageId);
  });

  testWidgets(
    'the cafe stays at the desk while picking books and resumes the same notebook',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = _CafeStore();
      const penId = 'desk.window.pen';
      const penPose = CafePose(x: .025);
      await store.room.save(
        const CafeSpace(poses: {penId: penPose}, finishes: {penId: 1}),
      );
      final initial = await store.load();
      await store.save(initial.copy(style: initial.style.copy(guides: true)));
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final today = DailyTranscription.forDay(
        await store.load(),
        DateTime.now(),
        0,
      ).original;
      final earlier = await store.load();
      await _room(tester);
      final cafe = find.byType(CafeScene);
      final scene = tester.widget<CafeScene>(cafe).controller;
      final viewport = tester.getSize(cafe);
      expect(scene.seat, CafeSeat.window);
      expect(scene.firstPerson, isTrue);
      expect(scene.atWindowDesk, isTrue);
      expect(scene.viewCamera.pitch, lessThan(-.30));
      expect(scene.space.pose(penId).x, penPose.x);
      expect(scene.space.finish(penId), 1);
      final notebookCenter =
          scene.world.objects['desk.window.book']!.pivot +
          const CafePoint(0, .03, 0);
      final notebookPixel = CafeRenderer.project(
        notebookCenter,
        scene.viewCamera,
        viewport,
      )!;
      expect((Offset.zero & viewport).contains(notebookPixel), isTrue);
      expect(find.byKey(const ValueKey('cafe-prepared-desk')), findsNothing);
      expect(find.text('노트 펼치기'), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(_beginKey)).dy,
        greaterThan(notebookPixel.dy),
      );
      expect(scene.world.objects.containsKey('ritual.window.today'), isFalse);
      final beforeReading = scene.viewCamera;
      await _openDeskOriginal(tester);
      expect(
        find.byKey(const ValueKey('cafe-reading-original')),
        findsOneWidget,
      );
      expect(cafe, findsNothing);
      expect(find.byKey(const ValueKey('cafe-desk-source')), findsOneWidget);
      expect(find.text(today.text), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(scene.atWindowDesk, isTrue);
      expect(scene.viewCamera, same(beforeReading));
      expect(scene.travelling, isFalse);
      expect(find.byKey(_editorKey), findsNothing);
      expect((await store.load()).records.length, earlier.records.length);
      expect(find.byKey(const ValueKey('cafe-stand')), findsNothing);
      expect(find.byTooltip('공간 안내'), findsNothing);
      final shelfButton = find.byKey(const ValueKey('cafe-desk-open-shelf'));
      expect(tester.getSize(shelfButton).height, greaterThanOrEqualTo(48));
      await tester.tapAt(tester.getTopLeft(cafe) + const Offset(170, 225));
      await tester.pumpAndSettle();
      expect(scene.seat, CafeSeat.window);
      expect(scene.viewCamera, same(beforeReading));
      await tester.tap(shelfButton);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('source-catalog-query')),
        findsOneWidget,
      );
      final seoSi = find.byKey(const ValueKey('wikisource-work-1515'));
      final azaleas = find.byKey(
        ValueKey('wikisource-work-$featuredSourcePageId'),
      );
      for (final (volume, text) in [
        (seoSi, '오늘 밤에도 별이'),
        (azaleas, '나 보기가 역겨워'),
      ]) {
        await tester.enterText(
          find.byKey(const ValueKey('source-catalog-query')),
          volume == seoSi ? '서시' : '진달래꽃',
        );
        await tester.pumpAndSettle();
        expect(volume.hitTestable(), findsOneWidget);
        await tester.tap(volume);
        await _waitForRecommendedBook(tester);
        expect(find.textContaining(text), findsOneWidget);
        await _revealFullWorkTools(tester);
        await tester.tap(
          find.byKey(const ValueKey('paper-back')).hitTestable(),
        );
        await tester.pumpAndSettle();
        expect(volume, findsOneWidget);
      }
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(scene.atWindowDesk, isTrue);
      expect(scene.viewCamera, same(beforeReading));
      expect((await store.load()).records.length, earlier.records.length);
      final deskCamera = scene.viewCamera;
      await _begin(tester);
      expect(find.byKey(const ValueKey('cafe-focus-music')), findsOneWidget);
      expect((await store.load()).records.length, earlier.records.length);
      final reference = find.byType(TranscriptionReference);
      final editor = find.byKey(_editorKey);
      final notebook = find.byKey(const ValueKey('cafe-desk-notebook'));
      expect(reference, findsOneWidget);
      expect(notebook, findsOneWidget);
      expect(
        tester.getTopLeft(reference).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(editor).dy),
      );
      expect(
        tester.getTopLeft(reference).dy - tester.getTopLeft(editor).dy,
        greaterThan(viewport.height * .24),
      );
      expect(
        tester.getBottomLeft(reference).dy,
        lessThanOrEqualTo(viewport.height - 48),
      );
      final field = tester.widget<TextField>(editor);
      expect(field.focusNode!.hasFocus, isFalse);
      expect(field.showCursor, isTrue);
      expect(find.byType(WritingPen), findsNothing);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is CustomPaint && widget.painter is WritingGuides,
        ),
        findsOneWidget,
      );
      expect((await store.load()).records.length, earlier.records.length);
      tester.view.viewInsets = const FakeViewPadding(bottom: 315);
      await tester.pumpAndSettle();
      expect(reference, findsOneWidget);
      expect(notebook, findsOneWidget);
      expect(editor.hitTestable(), findsOneWidget);
      expect(find.byKey(_findOriginalKey), findsNothing);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.enterText(editor, '책상에 앉아 한 줄을 남겼다.');
      await tester.pumpAndSettle();
      final saved = (await store.load()).activePage!;
      expect(saved.recordId, today.id);
      expect((await store.load()).activeRecord?.bookId, isNull);
      expect(saved.passages.single.source, today.text);

      final dismiss = find.byTooltip('키보드 내리기');
      if (dismiss.evaluate().isNotEmpty) {
        await tester.tap(dismiss);
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('cafe-focus-review')), findsNothing);
      await tester.tap(find.byTooltip('쓰기 도구'));
      await tester.pumpAndSettle();
      expect(find.byType(ToolsScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('paper-back')));
      await tester.pumpAndSettle();
      expect(notebook, findsOneWidget);
      expect((await store.load()).activePageId, saved.id);
      expect((await store.load()).activePage?.text, saved.text);
      await tester.tap(find.byKey(const ValueKey('bind-written-paper')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('새 책 만들기'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '카페 노트');
      await tester.tap(find.text('책 만들고 담기'));
      await tester.pumpAndSettle();
      expect(notebook, findsOneWidget);
      expect((await store.load()).activeBook?.title, '카페 노트');
      expect((await store.load()).activePageId, saved.id);

      await tester.tap(find.byKey(_roomReturnKey));
      await tester.pumpAndSettle();
      final returned = tester
          .widget<CafeScene>(find.byType(CafeScene))
          .controller;
      expect(returned, same(scene));
      expect(
        tester.widget<CafeScene>(find.byType(CafeScene)).deskWriting,
        saved.text,
      );
      expect(returned.atWindowDesk, isTrue);
      expect(returned.firstPerson, isTrue);
      expect(
        (returned.viewCamera.position - deskCamera.position).length,
        lessThan(1e-8),
      );
      expect(returned.viewCamera.yaw, closeTo(deskCamera.yaw, 1e-8));
      expect(returned.viewCamera.pitch, closeTo(deskCamera.pitch, 1e-8));
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('책장'), findsOneWidget);
      final savedLibrary = await store.load();
      final book = savedLibrary.activeBook!;
      final practice = find.byKey(ValueKey('shelf-book-${book.id}'));
      await tester.ensureVisible(practice);
      await tester.tap(practice);
      await tester.pumpAndSettle();
      if ((await store.load()).activePageId != saved.id) {
        await tester.tap(find.byKey(const ValueKey('open-book-contents')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(ValueKey('contents-record-${saved.recordId}')),
        );
        await tester.pumpAndSettle();
      }
      expect(notebook, findsNothing);
      expect((await store.load()).activePageId, saved.id);
      expect(find.byKey(const ValueKey('transcription-guide')), findsOneWidget);
      expect(reference, findsNothing);
      addTearDown(tester.view.resetViewInsets);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.showKeyboard(editor);
      await tester.pumpAndSettle();
      expect(reference, findsOneWidget);
      expect(
        tester.getTopLeft(reference).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(editor).dy),
      );
      final ordinary = (await store.load()).activePage!;
      expect(ordinary.text, saved.text);
      expect(ordinary.base, saved.base);
      expect(ordinary.extent, saved.extent);
      expect(ordinary.passages.single.toJson(), saved.passages.single.toJson());
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await _room(tester);
      final reopenedDesk = tester.widget<CafeScene>(cafe).controller;
      expect(reopenedDesk.space.pose(penId).x, penPose.x);
      expect(reopenedDesk.space.finish(penId), 1);
      expect(
        reopenedDesk.world.faces.any(
          (face) =>
              face.objectId == 'desk.window.book' &&
              face.part == 'desk.bookmark',
        ),
        isTrue,
      );
      expect(
        find.descendant(
          of: find.byKey(_beginKey),
          matching: find.text('이어서 쓰기'),
        ),
        findsOneWidget,
      );
      await _openDeskOriginal(tester);
      expect(
        find.byKey(const ValueKey('cafe-reading-original')),
        findsOneWidget,
      );
      final readingWrite = find.byKey(const ValueKey('cafe-reading-write'));
      expect(
        find.descendant(of: readingWrite, matching: find.text('이어서 쓰기')),
        findsOneWidget,
      );
      await tester.tap(readingWrite);
      await tester.pumpAndSettle();
      expect(find.byKey(_deskKey), findsOneWidget);
      final reopened = await store.load();
      expect(reopened.activePageId, saved.id);
      expect(reopened.activePage!.text, saved.text);
      expect(reopened.records.length, earlier.records.length + 1);
      expect(
        tester.getTopLeft(reference).dy,
        greaterThan(tester.getTopLeft(editor).dy),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'an older cafe notebook remains ready after opening other writing',
    (tester) async {
      final store = DemoStore();
      final stored = await store.load();
      const previous = WritingPage(
        id: 'cafe-daily-2025-01-01-page',
        recordId: 'cafe-daily-2025-01-01',
        number: 1,
        text: '어제 창가에서 쓰던 문장이다.',
      );
      await store.save(
        stored.copy(
          records: [
            ...stored.records,
            const WritingRecord(id: 'cafe-daily-2025-01-01', title: '창가에서'),
          ],
          pages: [...stored.pages, previous],
        ),
      );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await _room(tester);
      final cafe = tester.widget<CafeScene>(find.byType(CafeScene));
      expect(
        cafe.deskSource?.text,
        DailyTranscription.forDay(
          await store.load(),
          DateTime.now(),
          0,
        ).original.text,
      );
      expect(cafe.deskWriting, previous.text);
      expect(cafe.controller.deskBookmark, isTrue);
      await _begin(tester);
      final field = tester.widget<TextField>(find.byKey(_editorKey));
      expect(field.controller!.text, previous.text);
      expect((await store.load()).records.length, stored.records.length + 1);
      final converted = await store.load();
      expect(
        converted.activeRecord!.bookId,
        LibraryController.legacyNotebookId,
      );
      expect(converted.activeBook!.title, '이전 필사');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'the window desk can pour tea, choose ink and prepare a different book',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final store = _CafeStore();
      final before = await store.load();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await _room(tester);
      final cafe = find.byType(CafeScene);
      final desk = tester.widget<CafeScene>(cafe).controller;

      Future<void> touchObject(String id) async {
        final view = tester.widget<CafeScene>(cafe).controller;
        final size = tester.getSize(cafe);
        final camera = view.viewCamera;
        final point = view.world.faces
            .where((face) => face.objectId == id)
            .map((face) => CafeRenderer.project(face.center, camera, size))
            .nonNulls
            .firstWhere(
              (point) =>
                  (Offset.zero & size).contains(point) &&
                  CafeRenderer.pick(
                        point,
                        camera,
                        size,
                        view.world,
                      )?.objectId ==
                      id,
            );
        await tester.tapAt(tester.getTopLeft(cafe) + point);
        await tester.pumpAndSettle();
      }

      const lamp = 'lamp.desk.window';
      expect((await store.room.load()).state(lamp), isTrue);
      await touchObject(lamp);
      expect((await store.room.load()).state(lamp), isFalse);
      expect(find.byKey(const ValueKey('cafe-use-controls')), findsNothing);
      await touchObject(lamp);
      expect((await store.room.load()).state(lamp), isTrue);

      const cup = CafeDeskTea.cupId;
      final detailAction = find.byKey(const ValueKey('cafe-tea-detail-action'));
      final closeup = find.byKey(const ValueKey('cafe-tea-closeup'));
      Future<void> teaAction() async {
        await tester.tap(detailAction);
        await tester.pumpAndSettle();
      }

      Future<void> backToDesk() async {
        await tester.tap(find.byTooltip('카페 책상으로'));
        await tester.pumpAndSettle();
        expect(closeup, findsNothing);
      }

      await touchObject(CafeDeskTea.potId);
      expect(find.text('차 우리기'), findsOneWidget);
      expect(find.textContaining('추천 차'), findsOneWidget);
      expect(find.textContaining('향과 맛'), findsNothing);
      expect(closeup, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('cafe-tea-info')));
      await tester.pumpAndSettle();
      expect(find.textContaining('향과 맛'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(closeup, findsOneWidget);
      final initialTeaView = tester.widget<CafeScene>(closeup).controller;
      expect(initialTeaView.preparingDeskTea, isTrue);
      expect(
        (initialTeaView.viewCamera.position - desk.viewCamera.position).length,
        inInclusiveRange(.15, .30),
      );
      expect(initialTeaView.viewCamera.lens, greaterThan(desk.viewCamera.lens));
      expect(initialTeaView.viewCamera.yaw, isNot(desk.viewCamera.yaw));
      final previewSize = tester.getSize(closeup);
      expect(
        previewSize.height,
        greaterThan(tester.view.physicalSize.height * .62),
      );
      for (final id in [
        CafeDeskTea.kettleId,
        CafeDeskTea.potId,
        cup,
        CafeDeskTea.wasteId,
      ]) {
        final point = CafeRenderer.project(
          initialTeaView.world.objects[id]!.pivot,
          initialTeaView.viewCamera,
          previewSize,
        );
        expect(
          point != null && (Offset.zero & previewSize).contains(point),
          isTrue,
          reason: id,
        );
      }
      await teaAction();
      await tester.ensureVisible(find.widgetWithText(ChoiceChip, '볶은 차'));
      await tester.tap(find.widgetWithText(ChoiceChip, '볶은 차'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cafe-tea-hojicha')));
      await tester.tap(find.byKey(const ValueKey('cafe-tea-select')));
      await tester.pumpAndSettle();
      expect(closeup, findsOneWidget);
      expect(find.text('호지차'), findsOneWidget);
      final chosen = await store.room.load();
      expect(chosen.deskTea.leaves, CafeTea.hojicha);
      expect(chosen.deskTea.remaining, 0);
      expect(chosen.amount(cup, fallback: 0), 0);

      final kettleAction = find.byKey(
        ValueKey('cafe-item-action-${CafeDeskTea.kettleId}'),
      );
      expect(kettleAction, findsOneWidget);
      await tester.tapAt(tester.getCenter(kettleAction));
      await tester.pumpAndSettle();
      final brewing = (await store.room.load()).deskTea;
      expect(brewing.readyAt, isNotNull);
      // A loaded machine can finish the real-time infusion while the widget
      // animation settles. Both supported stages must retain the full pot.
      expect(
        find.text(
          brewing.steeping(DateTime.now()) ? '차 우리는 중' : '차가 우러났어요. 잔에 따라 보세요.',
        ),
        findsWidgets,
      );
      expect(brewing.remaining, 6);
      expect((await store.room.load()).amount(cup, fallback: 0), 0);
      await tester.runAsync(
        () => Future<void>.delayed(
          Duration(seconds: CafeTea.hojicha.cafeSeconds + 1),
        ),
      );
      await tester.pump(const Duration(seconds: 8));
      await teaAction();
      final poured = await store.room.load();
      expect(poured.amount(cup), 3);
      expect(poured.deskTea.remaining, 3);
      expect(poured.deskTea.cupTea, CafeTea.hojicha);
      tester.view.physicalSize = const Size(320, 690);
      await tester.pumpAndSettle();
      expect(tester.getRect(detailAction).bottom, lessThanOrEqualTo(690));
      expect(tester.takeException(), isNull);
      await backToDesk();
      tester.view.physicalSize = const Size(320, 690);
      await tester.pumpAndSettle();
      final writingButton = tester.getRect(find.byKey(_beginKey));
      for (final key in ['cafe-desk-tea-action', 'cafe-desk-tea-discard']) {
        expect(
          tester.getRect(find.byKey(ValueKey(key))).overlaps(writingButton),
          isFalse,
        );
      }
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cafe-use-controls')), findsNothing);
      final beforeSip = tester.widget<CafeScene>(cafe).controller.viewCamera;
      await touchObject(cup);
      expect(find.textContaining('호지차 ·'), findsOneWidget);
      await teaAction();
      expect((await store.room.load()).amount(cup, fallback: 0), 2);
      expect((await store.room.load()).deskTea.remaining, 3);
      Future<void> teaTool(String label) async {
        await tester.tap(find.byKey(const ValueKey('cafe-tea-tools')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
      }

      await teaTool('잔에 차 따르기');
      await tester.pumpAndSettle();
      expect((await store.room.load()).amount(cup, fallback: 0), 3);
      expect((await store.room.load()).deskTea.remaining, 2);
      await teaTool('잔 비우기');
      await tester.pumpAndSettle();
      final afterDiscard = await store.room.load();
      expect(afterDiscard.amount(cup, fallback: 0), 0);
      expect(afterDiscard.deskTea.cupTea, isNull);
      expect(afterDiscard.deskTea.remaining, 2);
      await teaAction();
      expect((await store.room.load()).amount(cup, fallback: 0), 2);
      expect((await store.room.load()).deskTea.remaining, 0);
      await teaTool('다관에 물 붓기');
      await tester.pumpAndSettle();
      final secondInfusion = await store.room.load();
      expect(secondInfusion.deskTea.leaves, CafeTea.hojicha);
      expect(secondInfusion.deskTea.remaining, CafeDeskTea.potCapacity);
      expect(secondInfusion.amount(CafeDeskTea.wasteId), greaterThan(0));
      final beforeRest = await store.room.load();
      await tester.tap(find.widgetWithText(TextButton, '잠시 쉬기'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cafe-tea-rest')), findsOneWidget);
      expect((await store.room.load()).encode(), beforeRest.encode());
      await backToDesk();
      final afterSip = tester.widget<CafeScene>(cafe).controller;
      expect(afterSip.heldId, isNull);
      expect(afterSip.viewCamera, same(beforeSip));

      tester.view.physicalSize = const Size(320, 690);
      await tester.pumpAndSettle();
      final deskView = tester.widget<CafeScene>(cafe).controller;
      final beforePick = deskView.viewCamera;
      final savedInk = (await store.load()).style.penIndex;
      final fountain = CafeWorld.deskPenId(CafeDeskPen.fountain);
      final ballpoint = CafeWorld.deskPenId(CafeDeskPen.ballpoint);
      final smooth = CafeWorld.deskPenId(CafeDeskPen.smooth);
      expect(deskView.world.objects[ballpoint], isNull);
      expect(deskView.world.objects[fountain]!.parent, CafeWorld.penTrayId);
      expect(find.text('필기구 고르기'), findsNothing);
      await touchObject(CafeWorld.activeDeskPenId);
      expect(find.text('필기구 고르기'), findsNothing);

      await touchObject(fountain);
      expect((await store.room.load()).deskPen, CafeDeskPen.fountain);
      expect((await store.load()).style.penPreset, WritingPenPreset.fountain);
      await touchObject(ballpoint);
      expect((await store.room.load()).deskPen, CafeDeskPen.ballpoint);
      expect((await store.load()).style.penPreset, WritingPenPreset.hexagonal);
      expect(deskView.world.objects[ballpoint], isNull);
      expect(deskView.world.objects[fountain]!.parent, CafeWorld.penTrayId);
      expect(find.text('필기구 고르기'), findsNothing);

      await touchObject(CafeWorld.penTrayId);
      expect(find.text('필기구 고르기'), findsOneWidget);
      final picker = find.byKey(const ValueKey('cafe-3d-pen-choice'));
      final pickerView = tester.widget<CafeScene>(picker).controller;
      expect(pickerView.world.objects[smooth]!.parent, CafeWorld.penTrayId);
      expect(
        (pickerView.world.objects[smooth]!.pivot -
                deskView.world.objects[smooth]!.pivot)
            .length,
        closeTo(0, 1e-9),
      );
      expect(pickerView.viewCamera.position, isNot(beforePick.position));
      await tester.tap(find.byTooltip('카페 책상으로'));
      await tester.pumpAndSettle();
      expect((await store.room.load()).deskPen, CafeDeskPen.ballpoint);
      expect(deskView.viewCamera, same(beforePick));

      await touchObject(CafeWorld.penTrayId);
      await tester.tapAt(
        tester.getCenter(find.byKey(ValueKey('cafe-item-action-$smooth'))),
      );
      await tester.pumpAndSettle();
      expect(picker, findsOneWidget);
      expect((await store.room.load()).deskPen, CafeDeskPen.ballpoint);
      final trial = find.byKey(const ValueKey('cafe-pen-sample-paper'));
      expect(trial, findsOneWidget);
      await tester.drag(trial, const Offset(54, 14));
      await tester.pumpAndSettle();
      expect((await store.load()).records.length, before.records.length);
      await tester.tap(find.byKey(const ValueKey('cafe-pen-take-to-desk')));
      await tester.pumpAndSettle();
      expect(picker, findsNothing);
      expect((await store.room.load()).deskPen, CafeDeskPen.smooth);
      expect((await store.load()).style.penPreset, WritingPenPreset.smooth);
      expect((await store.load()).style.penIndex, savedInk);
      expect((await store.load()).records.length, before.records.length);
      expect(deskView.atWindowDesk, isTrue);
      expect(deskView.viewCamera, same(beforePick));
      expect(
        deskView.world
            .facesForObject(CafeWorld.activeDeskPenId)
            .any((face) => face.part == 'pen.ballpoint'),
        isTrue,
      );

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(deskView.world.objects[CafeWorld.sourceBookId], isNull);
      expect(deskView.world.objects[CafeWorld.dailyBookId], isNotNull);
      await tester.tap(find.byTooltip('책상 메뉴'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('작품 검색'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('source-catalog-query')),
        findsOneWidget,
      );
      expect(find.byType(CafeScene), findsNothing);
      expect(find.text('웹 검색'), findsNothing);
      final query = find.byKey(const ValueKey('source-catalog-query'));
      await tester.enterText(query, '앨리스');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('translated-novel-23000')));
      await tester.pumpAndSettle();
      final fullWork = find.text('작품 전체 보기');
      await tester.ensureVisible(fullWork);
      await tester.pump();
      expect(fullWork.hitTestable(), findsOneWidget);
      await tester.tap(fullWork);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      await _waitForRecommendedBook(tester);
      final reader = find.byType(CatalogFullWorkPage);
      expect(reader, findsOneWidget);
      expect(
        tester.widget<CatalogFullWorkPage>(reader).backLabel,
        '읽던 대목으로 돌아가기',
      );
      expect(tester.widget<CatalogFullWorkPage>(reader).cafeCover, isNull);
      expect(find.byKey(const ValueKey('full-work-page')), findsOneWidget);
      expect(cafe, findsNothing);
      expect(
        find.byKey(const ValueKey('return-to-writing')).hitTestable(),
        findsNothing,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('catalog-passage-1')), findsOneWidget);
      expect(cafe, findsNothing);
      expect((await store.load()).activePageId, before.activePageId);
      final choose = find.descendant(
        of: find.byKey(const ValueKey('catalog-passage-1')),
        matching: find.text('책상에 펼치기'),
      );
      await tester.ensureVisible(choose);
      await tester.tap(choose);
      await tester.pumpAndSettle();
      final source = tester.widget<CafeScene>(cafe).deskSource!;
      expect(
        find.descendant(of: find.byKey(_beginKey), matching: find.text('필사하기')),
        findsOneWidget,
      );
      expect(source.citation, contains('앨리스'));
      expect((await store.load()).records.length, before.records.length);

      await _begin(tester);
      final editor = find.byKey(_editorKey);
      final field = tester.widget<TextField>(editor);
      expect(field.style!.color, penColors[savedInk]);
      final notebook = find.byKey(const ValueKey('cafe-desk-notebook'));
      final sourceBook = find.byKey(const ValueKey('cafe-desk-original'));
      final writingTop = tester.getTopLeft(editor);
      final header = find.byKey(const ValueKey('cafe-focus-header'));
      Offset notebookFromHeader() =>
          tester.getTopLeft(notebook) - tester.getBottomLeft(header);
      final notebookOffset = notebookFromHeader();
      expect(tester.getTopLeft(sourceBook).dy, greaterThan(writingTop.dy));

      void expectPaper({required bool closeUp, required double visibleBottom}) {
        expect(
          tester.widget<PaperBackdrop>(find.byKey(_deskKey)).deskCloseUp,
          isFalse,
        );
        final currentTop = tester.getTopLeft(editor);
        final currentField = tester.widget<TextField>(editor);
        expect(currentTop.dx, closeTo(writingTop.dx, .01));
        expect(
          currentTop.dy,
          closeUp ? lessThan(writingTop.dy - 8) : writingTop.dy,
        );
        expect(notebookFromHeader(), notebookOffset);
        expect(currentTop.dy - tester.getBottomLeft(header).dy, lessThan(36));
        expect(tester.getTopLeft(sourceBook).dy, greaterThan(currentTop.dy));
        expect(tester.getBottomRight(sourceBook).dy, lessThan(visibleBottom));
        expect(currentField.style!.fontSize, field.style!.fontSize);
        expect(currentField.style!.height, field.style!.height);
        expect(currentField.controller, same(field.controller));
      }

      // Native insets and browser viewport resizing show the same cropped paper.
      await tester.showKeyboard(editor);
      tester.view.viewInsets = const FakeViewPadding(bottom: 410);
      await tester.pumpAndSettle();
      expectPaper(closeUp: true, visibleBottom: 434);
      tester.view.resetViewInsets();
      tester.view.physicalSize = const Size(390, 434);
      await tester.pumpAndSettle();
      expectPaper(closeUp: true, visibleBottom: 434);

      const composing = TextEditingValue(
        text: '차',
        selection: TextSelection.collapsed(offset: 1),
        composing: TextRange(start: 0, end: 1),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pump();
      expectPaper(closeUp: true, visibleBottom: 434);
      expect(field.controller!.value, composing);
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expectPaper(closeUp: false, visibleBottom: 844);
      expect(field.controller!.value, composing);

      expect(find.byKey(const ValueKey('cafe-desk-citation')), findsNothing);
      expect(find.byType(TranscriptionSceneNote), findsNothing);
      expect(find.byType(TranscriptionReference), findsOneWidget);
      await tester.enterText(editor, '창가에서 고른 문장을 쓴다.');
      field.focusNode!.unfocus();
      await tester.pumpAndSettle();
      expectPaper(closeUp: false, visibleBottom: 844);
      expect(
        field.controller!.selection.extentOffset,
        '창가에서 고른 문장을 쓴다.'.length,
      );
      final library = await store.load();
      expect(library.records.length, before.records.length + 1);
      final saved = library.activePage!;
      expect(saved.passages.single.source, source.text);
      expect(saved.passages.single.citation, source.citation);
      expect(saved.text, '창가에서 고른 문장을 쓴다.');
      expect(saved.inkRuns.map((run) => run.ink).toSet(), {
        (pen: WritingPenPreset.smooth, color: savedInk),
      });
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Completing the original opens a free page without replacing the transcription',
    (tester) async {
      final store = _CafeStore();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await _desk(tester);
      final editor = find.byKey(_editorKey);
      final own = find.byKey(const ValueKey('cafe-write-own-page'));
      final original = tester
          .widget<TranscriptionReference>(find.byType(TranscriptionReference))
          .original;
      await tester.enterText(editor, original.text.substring(0, 2));
      await tester.pumpAndSettle();
      expect(own, findsNothing);
      await tester.enterText(editor, original.text);
      tester.widget<TextField>(editor).focusNode!.unfocus();
      await tester.pumpAndSettle();
      final written = (await store.load()).activePage!;
      final review = find.byKey(const ValueKey('cafe-review-original'));
      expect(review, findsOneWidget);
      await tester.tap(review);
      await tester.pumpAndSettle();
      expect(find.text(original.citation), findsNothing);
      expect(find.byKey(const ValueKey('cafe-desk-source')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect((await store.load()).activePageId, written.id);
      expect(tester.widget<TextField>(editor).controller!.text, original.text);
      expect(own, findsOneWidget);
      await tester.tap(own);
      await tester.pumpAndSettle();
      final ready = await store.load();
      expect(ready.activePage!.recordId, written.recordId);
      expect(ready.activePage!.id, isNot(written.id));
      expect(ready.activePage!.text, isEmpty);
      expect(ready.activePage!.passages, isEmpty);
      expect(
        ready.pages.firstWhere((p) => p.id == written.id).text,
        original.text,
      );
      expect(find.byType(TranscriptionReference), findsNothing);
      await tester.enterText(editor, '내가 고른 문장을 남겨 둔다.');
      await tester.pumpAndSettle();
      final dismiss = find.byTooltip('키보드 내리기');
      if (dismiss.evaluate().isNotEmpty) {
        await tester.tap(dismiss);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('쪽 목록'));
      await tester.pumpAndSettle();
      final firstPagePreview = find.descendant(
        of: find.byType(PagesSheet),
        matching: find.text(original.text),
      );
      expect(firstPagePreview.hitTestable(), findsOneWidget);
      await tester.tap(firstPagePreview);
      await tester.pumpAndSettle();
      expect(find.byKey(_deskKey), findsOneWidget);
      expect(tester.widget<TextField>(editor).controller!.text, original.text);
      expect(find.byType(TranscriptionSceneNote), findsNothing);
      await tester.tap(own);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(editor).controller!.text,
        '내가 고른 문장을 남겨 둔다.',
      );
      expect((await store.load()).activePageId, ready.activePageId);
      await tester.tap(find.byKey(_roomReturnKey));
      await tester.pumpAndSettle();
      final scene = tester.widget<CafeScene>(find.byType(CafeScene));
      expect(scene.deskWriting, '내가 고른 문장을 남겨 둔다.');
      expect(
        scene.controller.world.faces.any(
          (f) => f.objectId == 'desk.window.book' && f.part == 'ritual.print',
        ),
        isTrue,
      );
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-cafe')));
      await tester.pumpAndSettle();
      final resumed = tester.widget<CafeScene>(find.byType(CafeScene));
      expect(resumed.deskSource?.text, original.text);
      expect(resumed.deskWriting, '내가 고른 문장을 남겨 둔다.');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'a bundled book can be searched, previewed and opened on the desk',
    (tester) async {
      final store = DemoStore();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await _desk(tester);
      final editor = find.byKey(_editorKey);
      await tester.enterText(editor, '먼저 쓰던 문장은 남는다.');
      await tester.pumpAndSettle();
      final before = await store.load();
      final dismiss = find.byTooltip('키보드 내리기');
      if (dismiss.evaluate().isNotEmpty) {
        await tester.tap(dismiss);
        await tester.pumpAndSettle();
      }

      final findOriginal = find.byKey(_findOriginalKey);
      await tester.tap(findOriginal);
      await tester.pumpAndSettle();
      final query = find.byKey(const ValueKey('source-catalog-query'));
      await tester.enterText(query, '김소월');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('wikisource-work-1508')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(editor).controller!.text,
        '먼저 쓰던 문장은 남는다.',
      );
      expect((await store.load()).activePageId, before.activePageId);

      await tester.tap(findOriginal);
      await tester.pumpAndSettle();
      final poem = find.byKey(const ValueKey('wikisource-work-1515'));
      for (final terms in ['윤동주 서시', '서시 윤동주']) {
        await tester.enterText(query, terms);
        await tester.pumpAndSettle();
        expect(poem, findsOneWidget);
        expect(
          find.byKey(const ValueKey('wikisource-work-1508')),
          findsNothing,
        );
      }
      await tester.enterText(query, '윤동주 진달래꽃');
      await tester.pumpAndSettle();
      expect(find.text('다른 제목이나 작가로 찾아보세요.'), findsOneWidget);

      await tester.enterText(query, '앨리스 루이스 캐럴');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('translated-novel-23000')));
      await tester.pumpAndSettle();
      expect(find.textContaining('앨리스'), findsWidgets);
      expect(find.byKey(const ValueKey('catalog-passage-1')), findsOneWidget);
      final attribution = find.text('판본과 출처');
      final passages = find.byKey(const ValueKey('catalog-novel-passages'));
      await tester.scrollUntilVisible(
        attribution,
        180,
        scrollable: find
            .descendant(of: passages, matching: find.byType(Scrollable))
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('출처 링크 복사'), findsNothing);
      await tester.tap(attribution);
      await tester.pumpAndSettle();
      expect(find.text('출처 링크 복사'), findsOneWidget);
      final choose = find.descendant(
        of: find.byKey(const ValueKey('catalog-passage-1')),
        matching: find.text('책상에 펼치기'),
      );
      await tester.ensureVisible(choose);
      await tester.tap(choose);
      await tester.pumpAndSettle();
      expect(find.byKey(_deskKey), findsOneWidget);
      expect(tester.widget<TextField>(editor).controller!.text, isEmpty);
      final original = tester
          .widget<TranscriptionReference>(find.byType(TranscriptionReference))
          .original;
      expect(original.text, isNotEmpty);
      expect(original.citation, contains('앨리스'));
      expect((await store.load()).records.length, before.records.length);

      final reference = find.byType(TranscriptionReference);
      await tester.tap(reference);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('cafe-reading-original')),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      final paper = tester.getRect(find.byType(PageEditor));
      final blank = Offset(paper.center.dx, paper.top + paper.height * .75);
      expect(blank.dy, greaterThan(tester.getBottomLeft(reference).dy));
      expect(tester.widget<TextField>(editor).focusNode!.hasFocus, isFalse);
      await tester.tapAt(blank);
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(editor);
      expect(field.focusNode!.hasFocus, isTrue);
      expect(
        field.controller!.selection,
        const TextSelection.collapsed(offset: 0),
      );
      expect((await store.load()).records.length, before.records.length);
      tester.testTextInput.enterText('오늘 읽은 앨리스의 첫 구절');
      await tester.pumpAndSettle();
      final after = await store.load();
      expect(after.records.length, before.records.length + 1);
      expect(after.activePage!.passages.single.source, original.text);
      final written = tester.widget<TextField>(editor).controller!.value;
      await tester.tap(find.byType(TranscriptionReference));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('cafe-reading-original')),
        findsOneWidget,
      );
      expect(find.text(original.text), findsOneWidget);
      expect(find.text('루이스 캐럴'), findsOneWidget);
      expect(find.text(original.citation), findsNothing);
      expect(find.byKey(const ValueKey('cafe-reading-write')), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final returned = tester.widget<TextField>(editor);
      expect(returned.controller!.value, written);
      expect(returned.focusNode!.hasFocus, isFalse);
      expect(
        after.pages.firstWhere((page) => page.id == before.activePageId).text,
        before.activePage!.text,
      );
      await tester.tap(find.byKey(_roomReturnKey));
      await tester.pumpAndSettle();
      expect(
        tester.widget<CafeScene>(find.byType(CafeScene)).deskSource!.text,
        original.text,
      );
      await _begin(tester);
      expect(
        tester.widget<TextField>(editor).controller!.text,
        '오늘 읽은 앨리스의 첫 구절',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
