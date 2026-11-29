import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_home.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/data/demo_store.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/ui/cafe_screen.dart';
import 'package:writing_human/ui/cafe_scene.dart';
import 'package:writing_human/ui/paper.dart';
import 'package:writing_human/ui/writing_pen.dart';
import 'package:writing_human/ui/transcription_reference.dart';

const _deskKey = ValueKey('cafe-desk-scene');
const _findOriginalKey = ValueKey('cafe-desk-find-original');
const _editorKey = ValueKey('page-text');
const _beginKey = ValueKey('cafe-begin-transcription');
const _roomReturnKey = ValueKey('cafe-return-to-room');

Future<void> _room(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('open-cafe')));
  await tester.pumpAndSettle();
  expect(find.byType(CafeScreen), findsOneWidget);
  expect(find.byKey(_beginKey).hitTestable(), findsOneWidget);
}

Future<void> _begin(WidgetTester tester) async {
  await tester.tap(find.byKey(_beginKey));
  await tester.pumpAndSettle();
  expect(find.byType(CafeScreen), findsNothing);
  expect(find.byKey(_deskKey), findsOneWidget);
}

Future<void> _desk(WidgetTester tester) async {
  await _room(tester);
  await _begin(tester);
}

void main() {
  setUp(() {
    final dispatcher =
        TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
  });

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

  testWidgets(
    'the cafe starts seated, can explore, and resumes the same notebook',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore();
      final initial = await store.load();
      await store.save(initial.copy(style: initial.style.copy(guides: true)));
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final today = CafeEditorial.daily(DateTime.now());
      final earlier = await store.load();
      await _room(tester);
      final scene = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      expect(scene.seat, CafeSeat.window);
      expect(scene.firstPerson, isTrue);
      expect(scene.viewCamera, same(scene.camera));
      expect(scene.travelling, isFalse);
      expect(find.byKey(_editorKey), findsNothing);
      expect((await store.load()).records.length, earlier.records.length);
      await tester.tap(find.byKey(const ValueKey('cafe-stand')));
      await tester.pumpAndSettle();
      expect(scene.seat, isNull);
      expect(scene.firstPerson, isFalse);
      expect(scene.viewCamera, isNot(same(scene.camera)));
      expect(find.byKey(_beginKey), findsNothing);
      Future<void> goTo(String name) async {
        await tester.tap(find.byTooltip('공간 안내'));
        await tester.pumpAndSettle();
        final target = find.byKey(ValueKey(name));
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await goTo('cafe-guide-courtyard');
      expect(scene.inCourtyard, isTrue);
      await goTo('cafe-seat-garden');
      expect(scene.seat, CafeSeat.garden);
      expect(scene.viewCamera, same(scene.camera));
      await goTo('cafe-guide-cafeReturn');
      expect(scene.inCourtyard, isFalse);
      await goTo('cafe-seat-shared');
      expect(scene.seat, CafeSeat.shared);
      expect(scene.viewCamera, same(scene.camera));
      await _begin(tester);
      expect(find.byKey(const ValueKey('cafe-focus-music')), findsOneWidget);
      expect((await store.load()).records.length, earlier.records.length);
      final reference = find.byType(TranscriptionReference);
      final editor = find.byKey(_editorKey);
      final notebook = find.byKey(const ValueKey('cafe-desk-notebook'));
      expect(reference, findsOneWidget);
      expect(notebook, findsOneWidget);
      expect(
        tester.getBottomLeft(reference).dy,
        lessThan(tester.getTopLeft(editor).dy),
      );
      final field = tester.widget<TextField>(editor);
      expect(field.focusNode!.hasFocus, isTrue);
      expect(field.showCursor, isFalse);
      expect(find.byType(WritingPen), findsNothing);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is CustomPaint && widget.painter is WritingGuides,
        ),
        findsNothing,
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
      expect(saved.passages.single.source, today.text);

      final dismiss = find.byTooltip('키보드 내리기');
      if (dismiss.evaluate().isNotEmpty) {
        await tester.tap(dismiss);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const ValueKey('cafe-focus-review')));
      await tester.pumpAndSettle();
      expect(find.text('첫 문장 다시 보기'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('paper-back')));
      await tester.pumpAndSettle();
      expect(notebook, findsOneWidget);

      await tester.tap(find.byKey(_roomReturnKey));
      await tester.pumpAndSettle();
      final returned = tester
          .widget<CafeScene>(find.byType(CafeScene))
          .controller;
      expect(returned.seat, CafeSeat.shared);
      expect(returned.viewCamera, same(returned.camera));
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(editor).controller!.text, saved.text);
      await _desk(tester);
      final reopened = await store.load();
      expect(reopened.activePageId, saved.id);
      expect(reopened.activePage!.text, saved.text);
      expect(reopened.records.length, earlier.records.length + 1);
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
      await tester.enterText(query, '앨리스');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('translated-novel-23000')));
      await tester.pumpAndSettle();
      expect(find.text('필사할 구절'), findsOneWidget);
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

      await tester.enterText(editor, '오늘 읽은 앨리스의 첫 구절');
      await tester.pumpAndSettle();
      final after = await store.load();
      expect(after.records.length, before.records.length + 1);
      expect(after.activePage!.passages.single.source, original.text);
      expect(
        after.pages.firstWhere((page) => page.id == before.activePageId).text,
        before.activePage!.text,
      );
      await _desk(tester);
      expect(
        tester.widget<TextField>(editor).controller!.text,
        '오늘 읽은 앨리스의 첫 구절',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
