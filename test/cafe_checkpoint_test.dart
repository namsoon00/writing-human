import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_checkpoint.dart';
import 'package:writing_human/cafe/cafe_home.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_yard.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/data/demo_store.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/ui/cafe_scene.dart';
import 'package:writing_human/ui/cafe_screen.dart';
import 'package:writing_human/ui/catalog_full_work_page.dart';

class _Room extends MemoryCafeSpaceStore implements CafeCheckpointStore {
  CafeCheckpoint? checkpoint;

  @override
  Future<CafeCheckpoint?> loadCheckpoint() async => checkpoint;

  @override
  Future<void> saveCheckpoint(CafeCheckpoint next) async {
    checkpoint = CafeCheckpoint.decode(next.encode());
  }
}

class _Library extends DemoStore implements CafeSpaceStoreProvider {
  final room = _Room();

  @override
  Future<CafeSpaceStore> openSpaceStore(String scope) async => room;
}

void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    view.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(view.clearAccessibilityFeaturesTestValue);
  });

  Future<void> enterCafe(WidgetTester tester, _Library library) async {
    await tester.pumpWidget(WritingHumanApp(store: library));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-cafe')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  for (final bookId in ['my-book', null]) {
    testWidgets(
      'Continues the saved writing shown at the desk after re-entry (book: ${bookId != null})',
      (tester) async {
        const writing = '창밖에는 나뭇잎이 흔들렸다.';
        const source = '$writing\n바람이 천천히 지나갔다.';
        const citation = '검수용 작품 · 검수용 작가';
        final library = _Library();
        await library.save(
          Library(
            books: [if (bookId != null) Book(id: bookId, title: '창가 노트')],
            records: [
              WritingRecord(
                id: 'cafe-desk-test',
                bookId: bookId,
                keepWithoutBook: bookId == null,
                title: '검수용 작품',
              ),
            ],
            pages: [
              WritingPage(
                id: 'written-page',
                recordId: 'cafe-desk-test',
                number: 1,
                text: writing,
                base: writing.length,
                extent: writing.length,
                passages: const [
                  PagePassage(
                    id: 'original-copy',
                    start: 0,
                    source: source,
                    citation: citation,
                    attached: true,
                  ),
                ],
              ),
            ],
            activePageId: 'written-page',
            writing: true,
          ),
        );
        if (bookId != null) {
          library.room.value = const CafeSpace().withNotebook(bookId);
        }
        library.room.checkpoint = CafeCheckpoint(
          camera: CafeCamera.seated(CafeSeat.window),
          bodyYaw: 0,
          courtyard: false,
          seat: CafeSeat.window,
          source: const CafeSentence(
            'desk-source',
            '검수용 작품',
            source,
            sourceCitation: citation,
          ),
        );

        await enterCafe(tester, library);
        await tester.pumpAndSettle();
        final button = find.byKey(const ValueKey('cafe-begin-transcription'));
        expect(
          tester.widget<CafeScene>(find.byType(CafeScene)).deskWriting,
          writing,
        );
        expect(
          find.descendant(of: button, matching: find.text('이어서 쓰기')),
          findsOneWidget,
        );
        await tester.tap(button);
        await tester.pumpAndSettle();
        final editor = find.byKey(const ValueKey('page-text'));
        final field = tester.widget<TextField>(editor);
        expect(field.controller!.text, writing);
        expect(field.controller!.selection.extentOffset, writing.length);
        const continued = '$writing\n바람이 천천히 지나갔다.';
        await tester.enterText(editor, continued);
        await tester.pumpAndSettle();
        final saved = await library.load();
        expect(saved.pages.single.id, 'written-page');
        expect(saved.pages.single.text, continued);
        expect(saved.records.single.bookId, bookId);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Reopens the saved notebook page and cursor without focusing it (book: ${bookId != null})',
      (tester) async {
        final library = _Library();
        await library.save(
          Library(
            books: [if (bookId != null) Book(id: bookId, title: '창가 노트')],
            records: [
              WritingRecord(
                id: 'cafe-desk-test',
                bookId: bookId,
                keepWithoutBook: bookId == null,
                title: '오늘의 필사',
              ),
            ],
            pages: const [
              WritingPage(
                id: 'first',
                recordId: 'cafe-desk-test',
                number: 1,
                text: '첫 쪽',
              ),
              WritingPage(
                id: 'second',
                recordId: 'cafe-desk-test',
                number: 2,
                text: '이어 쓰던 한 줄',
                base: 4,
                extent: 4,
              ),
            ],
            activePageId: 'first',
            writing: true,
          ),
        );
        if (bookId != null) {
          library.room.value = const CafeSpace().withNotebook(bookId);
        }
        library.room.checkpoint = CafeCheckpoint(
          camera: CafeCamera.seated(CafeSeat.window),
          bodyYaw: 0,
          courtyard: false,
          seat: CafeSeat.window,
          notebook: (bookId: bookId, pageId: 'second', source: null),
        );

        await enterCafe(tester, library);
        await tester.pumpAndSettle();
        final editor = find.byKey(const ValueKey('page-text'));
        final field = tester.widget<TextField>(editor);
        expect(field.controller!.text, '이어 쓰던 한 줄');
        expect(field.controller!.selection.extentOffset, 4);
        expect(field.focusNode!.hasFocus, isFalse);
        expect((await library.load()).activePageId, 'second');
        expect((await library.load()).records.single.bookId, bookId);
        expect(library.room.checkpoint?.notebook?.pageId, 'second');
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets(
    'Restores an open book and keeps a way back to it after closing',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final library = _Library();
      library.room.checkpoint = const CafeCheckpoint(
        camera: CafeCamera.entrance,
        bodyYaw: 0,
        courtyard: false,
        reading: (key: 'seo-si', original: false),
      );
      await enterCafe(tester, library);
      expect(find.byType(CatalogFullWorkPage), findsOneWidget);
      final reader = tester.widget<CatalogFullWorkPage>(
        find.byType(CatalogFullWorkPage),
      );
      expect(reader.title, '서시');
      await tester.tap(find.byTooltip('책상'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(library.room.checkpoint?.reading, isNull);
      expect(find.byType(CafeScreen), findsOneWidget);
      expect(library.room.checkpoint?.recentReading?.key, 'seo-si');
      expect(library.room.checkpoint?.seat, CafeSeat.window);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await enterCafe(tester, library);
      expect(find.byType(CatalogFullWorkPage), findsNothing);
      final scene = find.byType(CafeScene);
      final controller = tester.widget<CafeScene>(scene).controller;
      final size = tester.getSize(scene);
      final visibleSpine = controller.world
          .facesForObject(CafeWorld.sourceBookId)
          .where((face) => face.part == 'desk-book.spine-title')
          .map(
            (face) =>
                CafeRenderer.project(face.center, controller.viewCamera, size),
          )
          .nonNulls
          .firstWhere(
            (point) =>
                CafeRenderer.pick(
                  point,
                  controller.viewCamera,
                  size,
                  controller.world,
                )?.objectId ==
                CafeWorld.sourceBookId,
          );
      expect(
        controller.world.objects[CafeWorld.sourceBookId]?.label,
        '읽던 책 · 서시',
      );
      await tester.tapAt(tester.getTopLeft(scene) + visibleSpine);
      final reopened = find.byType(CatalogFullWorkPage);
      for (var i = 0; i < 10 && reopened.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(reopened, findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets('Restores a courtyard stroll at its saved position and waits', (
    tester,
  ) async {
    final room = _Room();
    const next = 18;
    final trail = CafeYard.trail[next - 1];
    room.checkpoint = CafeCheckpoint(
      camera: CafeCamera(position: CafePoint(trail.x, 1.62, trail.z), yaw: .85),
      bodyYaw: .85,
      courtyard: true,
      barefoot: true,
      trail: next,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScreen(
          books: const [],
          spaceStore: room,
          onWrite: (_, _) async => true,
          onLeave: () {},
          onRetry: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<CafeScene>(find.byType(CafeScene))
        .controller;
    expect(controller.inCourtyard, isTrue);
    expect(controller.barefoot, isTrue);
    expect(controller.travelling, isFalse);
    expect(controller.camera.position.x, closeTo(trail.x, .001));
    expect(controller.camera.position.z, closeTo(trail.z, .001));
    expect(controller.camera.yaw, closeTo(.85, .001));

    await tester.tap(find.byKey(const ValueKey('cafe-stroll-resume')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cafe-stroll-resume')), findsNothing);
    expect(controller.camera.position.z, closeTo(CafeYard.trail.last.z, .01));
    await tester.pump(const Duration(seconds: 1));
    expect(room.checkpoint!.trail, isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
