import 'dart:async';

import 'dart:ui' show BoxHeightStyle, BoxWidthStyle, PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:writing_human/ui/paper_swipe.dart';
import 'package:writing_human/ui/page_turn.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/ui/ink_mark.dart';
import 'package:writing_human/ui/pages_sheet.dart';
import 'widget_test.dart' show MemoryStore;
import 'package:writing_human/ui/writing_chrome.dart';

final field = find.byKey(const ValueKey('page-text'));
final reveal = find.byKey(const ValueKey('page-turn-reveal'));
final cover = find.byKey(const ValueKey('book-front-cover'));
final bookplate = find.byKey(const ValueKey('inside-bookplate'));
final overlay = find.byKey(const ValueKey('page-turn-overlay'));

class _PageSaveGate extends MemoryStore {
  Completer<void>? gate;

  @override
  Future<void> save(Library library) async {
    if (gate case final pending?) await pending.future;
    await super.save(library);
  }
}

Library twoPages({bool bound = false}) => Library(
  books: [if (bound) const Book(id: 'book', title: '한 권의 책')],
  records: [
    WritingRecord(id: 'r', title: '두 쪽 필사', bookId: bound ? 'book' : null),
  ],
  pages: [
    WritingPage(
      id: 'one',
      recordId: 'r',
      number: 1,
      text: List.filled(40, '첫 페이지에 남긴 문장').join('\n'),
      base: 2,
      extent: 6,
      scroll: 180,
    ),
    const WritingPage(id: 'two', recordId: 'r', number: 2, text: '둘째 페이지'),
  ],
  activePageId: 'one',
  writing: true,
);

Future<void> open(WidgetTester tester, MemoryStore store) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(WritingHumanApp(store: store));
  await tester.pumpAndSettle();
}

Future<void> nextSheet(WidgetTester tester) => tester.fling(
  find.byKey(const ValueKey('page-number')),
  const Offset(-140, 0),
  800,
);
Future<void> previousSheet(WidgetTester tester) => tester.fling(
  find.byKey(const ValueKey('page-number')),
  const Offset(140, 0),
  800,
);

Future<void> moveFirstPageToTrash(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('page-number')));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('1쪽 메뉴'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('휴지통으로 이동'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('이동'));
  await tester.pumpAndSettle();
  expect(find.byType(AlertDialog), findsNothing);
}

void expectBoard(
  WidgetTester tester,
  Finder face, {
  required bool back,
  required double edgeX,
  double leftX = 0,
}) {
  final material = find.descendant(
    of: face,
    matching: find.byKey(const ValueKey('full-cover-material')),
  );
  final box = tester.renderObject<RenderBox>(material);
  final spineX = back ? box.size.width : 0.0;
  final outerX = back ? 0.0 : box.size.width;
  final spine = box.localToGlobal(Offset(spineX, box.size.height / 2));
  final edge = box.localToGlobal(Offset(outerX, box.size.height / 2));
  expect(spine.dx, closeTo(leftX + spineX, .01));
  expect(edge.dx, closeTo(edgeX, .01));
  // The free edge lifts toward the reader, so it projects taller.
  final spineTop = box.localToGlobal(Offset(spineX, 0));
  final edgeTop = box.localToGlobal(Offset(outerX, 0));
  expect(edgeTop.dy, lessThan(spineTop.dy));
}

void main() {
  testWidgets('Opening a long page list reveals the current page immediately', (
    tester,
  ) async {
    final fixture = twoPages(bound: true);
    final store = MemoryStore()
      ..data = fixture.copy(
        pages: [
          for (var i = 1; i <= 26; i++)
            WritingPage(id: 'page-$i', recordId: 'r', number: i, text: '쪽 $i'),
        ],
        activePageId: 'page-24',
      );
    await open(tester, store);
    await tester.tap(find.byKey(const ValueKey('page-number')));
    await tester.pumpAndSettle();
    expect(find.text('24쪽 현재').hitTestable(), findsOneWidget);
    expect(find.byTooltip('1쪽 메뉴').hitTestable(), findsNothing);
    await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'page-24');
  });

  testWidgets(
    'A page list opened at keyboard height settles at its full height',
    (tester) async {
      final store = MemoryStore()
        ..data = twoPages(bound: true).copy(activePageId: 'two');
      await open(tester, store);
      tester.view.physicalSize = const Size(402, 874);
      tester.view.viewInsets = const FakeViewPadding(bottom: 334);
      addTearDown(tester.view.resetViewInsets);
      await tester.tap(field);
      await tester.pumpAndSettle();
      final pageNumber = find.byKey(const ValueKey('page-number'));
      await tester.tap(pageNumber);
      await tester.pumpAndSettle();
      final grid = find.byKey(const PageStorageKey('page-overview'));
      expect(tester.widget<GridView>(grid).controller!.offset, greaterThan(0));

      for (final inset in [220.0, 100.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: inset);
        await tester.pumpAndSettle();
      }
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      final controller = tester.widget<GridView>(grid).controller!;
      expect(controller.offset, 0);
      final previousMenu = find.byTooltip('1쪽 메뉴');
      expect(previousMenu.hitTestable(), findsOneWidget);
      final afterKeyboard = tester.getRect(previousMenu);

      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(pageNumber);
      await tester.pumpAndSettle();
      expect(tester.getRect(previousMenu), afterKeyboard);
      expect(store.data.activePageId, 'two');
      expect(
        store.data.pages.map((page) => page.text),
        twoPages().pages.map((page) => page.text),
      );
    },
  );

  testWidgets('Resizing a long page list keeps a deliberate scroll position', (
    tester,
  ) async {
    final store = MemoryStore()
      ..data = twoPages(bound: true).copy(
        pages: [
          for (var i = 1; i <= 26; i++)
            WritingPage(id: 'page-$i', recordId: 'r', number: i, text: '쪽 $i'),
        ],
        activePageId: 'page-24',
      );
    await open(tester, store);
    tester.view.physicalSize = const Size(402, 540);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('page-number')));
    await tester.pumpAndSettle();
    expect(find.text('24쪽 현재').hitTestable(), findsOneWidget);
    final grid = find.byKey(const PageStorageKey('page-overview'));
    final controller = tester.widget<GridView>(grid).controller!;
    await tester.drag(grid, const Offset(0, 300));
    await tester.pumpAndSettle();
    final userOffset = controller.offset;
    tester.view.physicalSize = const Size(402, 874);
    await tester.pumpAndSettle();
    expect(
      controller.offset,
      userOffset.clamp(0, controller.position.maxScrollExtent),
    );
    expect(store.data.activePageId, 'page-24');
  });

  testWidgets('A page menu moves only that page and retries a failed save', (
    tester,
  ) async {
    const source = RegisteredOriginal('source', '옮겨 쓸 원문', citation: '원래 책');
    final fixture = twoPages(bound: true);
    final first = fixture.pages.first;
    final second = const WritingPage(
      id: 'two',
      recordId: 'r',
      number: 2,
      text: '둘째 페이지',
      base: 1,
      extent: 3,
      guidedOriginalId: 'source',
      pencilMarks: [PencilMark(0, 2)],
    );
    final store = MemoryStore()
      ..data = fixture.copy(
        books: [
          fixture.books.single.copy(originals: [source]),
          const Book(id: 'target', title: '다른 노트', modifiedAt: 100),
          const Book(id: 'recent', title: '최근 수정 노트', modifiedAt: 200),
        ],
        records: [
          fixture.records.single,
          const WritingRecord(id: 'existing', bookId: 'target', title: '기존 글'),
        ],
        pages: [
          first,
          second,
          const WritingPage(
            id: 'existing-page',
            recordId: 'existing',
            number: 1,
            text: '기존 글',
          ),
        ],
        bookPositions: {'book': first.id, 'target': 'existing-page'},
      );
    await open(tester, store);
    await tester.tap(find.byKey(const ValueKey('page-number')));
    await tester.pumpAndSettle();

    Future<void> pick() async {
      await tester.tap(find.byTooltip('2쪽 메뉴').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('이 쪽 옮기기'));
      await tester.pumpAndSettle();
      expect(find.text('이 쪽을 옮길 책'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('최근 수정 노트')).dy,
        lessThan(tester.getTopLeft(find.text('다른 노트')).dy),
      );
    }

    await pick();
    await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
    await tester.pumpAndSettle();
    expect(store.data.activePageId, first.id);

    await pick();
    store.fail = true;
    await tester.tap(find.text('다른 노트'));
    await tester.pumpAndSettle();
    expect(find.text('쪽을 옮기지 못했어요. 다시 선택해 주세요.'), findsOneWidget);
    expect(store.data.volumePages(bookId: 'book').map((p) => p.id), [
      'one',
      'two',
    ]);

    store.fail = false;
    await tester.tap(find.text('다른 노트'));
    await tester.pumpAndSettle();
    expect(find.byType(PagesSheet), findsNothing);
    expect(store.data.volumePages(bookId: 'book').map((p) => p.id), ['one']);
    expect(store.data.volumePages(bookId: 'target').map((p) => p.id), [
      'existing-page',
      'two',
    ]);
    final saved = store.data.activePage!;
    expect(saved.id, second.id);
    expect(saved.text, second.text);
    expect(saved.base, second.base);
    expect(saved.extent, second.extent);
    expect(
      saved.pencilMarks.single.toJson(),
      second.pencilMarks.single.toJson(),
    );
    expect(saved.passages.single.original?.text, source.text);
    expect(store.data.activeRecord?.originals.single.id, source.id);
    expect(store.data.bookPositions, {'book': 'one', 'target': 'two'});
    expect(tester.widget<TextField>(field).controller!.text, second.text);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A notebook can be deleted and restored from the trash', (
    tester,
  ) async {
    final store = MemoryStore()..data = twoPages(bound: true);
    await open(tester, store);
    final id = store.data.books.single.id;
    await tester.tap(find.byKey(const ValueKey('open-book-contents')));
    await tester.pumpAndSettle();
    Future<void> prompt() async {
      await tester.tap(find.byTooltip('책 더 보기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('책 삭제'));
      await tester.pumpAndSettle();
      expect(find.text('이 책을 삭제할까요?'), findsOneWidget);
    }

    await prompt();
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(store.data.visibleBooks.single.id, id);
    await prompt();
    store.fail = true;
    await tester.tap(find.text('휴지통으로 이동'));
    await tester.pumpAndSettle();
    expect(store.data.visibleBooks.single.id, id);
    expect(store.data.pages, hasLength(2));
    store.fail = false;
    await prompt();
    await tester.tap(find.text('휴지통으로 이동'));
    await tester.pumpAndSettle();
    expect(store.data.visibleBooks, isEmpty);
    expect(store.data.trashedBooks.single.id, id);
    expect(store.data.trashedPages, hasLength(2));
    await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('shelf-book-$id')), findsNothing);
    await tester.tap(find.byTooltip('설정'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('기록 관리'));
    await tester.tap(find.text('기록 관리'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('휴지통'));
    await tester.pumpAndSettle();
    final bookRow = find.byKey(ValueKey('trashed-book-$id'));
    expect(bookRow, findsOneWidget);
    await tester.tap(find.descendant(of: bookRow, matching: find.text('복원')));
    await tester.pumpAndSettle();
    expect(store.data.visibleBooks.single.id, id);
    expect(
      store.data.pages.map((page) => page.id),
      containsAll(['one', 'two']),
    );
    expect(store.data.trashedBooks, isEmpty);
  });

  testWidgets('The notebook plus saves a blank page in the current record', (
    tester,
  ) async {
    final fixture = twoPages();
    final store = MemoryStore()
      ..data = fixture.copy(
        books: const [Book(id: 'book', title: '나의 노트')],
        records: [fixture.records.single.copy(bookId: 'book')],
      );
    await open(tester, store);
    await tester.tap(find.byTooltip('한 쪽 더'));
    await tester.pumpAndSettle();

    final saved = store.data;
    expect(saved.records.length, 1);
    expect(saved.activeRecord!.bookId, 'book');
    expect(saved.activePage!.number, 3);
    expect(saved.activePage!.text, isEmpty);
    expect(saved.volumePages(bookId: 'book').map((page) => page.number), [
      1,
      2,
      3,
    ]);
    expect(saved.pages.first.text, fixture.pages.first.text);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('나의 노트'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(store.data.activePageId, saved.activePageId);
  });

  testWidgets('The notebook plus saves only the first page of an empty book', (
    tester,
  ) async {
    final store = MemoryStore()
      ..data = const Library(
        books: [Book(id: 'book', title: '빈 노트')],
      );
    await open(tester, store);
    await tester.tap(find.text('책장'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('빈 노트').last);
    await tester.pumpAndSettle();
    expect(store.data.pages, isEmpty);
    expect(find.text('이어서 쓰기'), findsNothing);
    expect(find.byKey(const ValueKey('book-contents-book')), findsNothing);
    expect(field, findsOneWidget);
    await tester.tap(find.byTooltip('한 쪽 더'));
    await tester.pumpAndSettle();
    expect(store.data.activeRecord!.bookId, 'book');
    expect(store.data.pages.single.number, 1);
    expect(store.data.pages.single.text, isEmpty);
  });

  testWidgets(
    'Mouse selection stays native while the page number accepts mouse swipes',
    (tester) async {
      final store = MemoryStore()..data = twoPages();
      await open(tester, store);
      final original = store.data.pages.first.text;
      final controller = tester.widget<TextField>(field).controller!;
      await tester.drag(
        field,
        const Offset(-140, 0),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'one');
      expect(tester.widget<TextField>(field).controller, same(controller));
      expect(controller.text, original);
      await tester.drag(
        find.byKey(const ValueKey('page-number')),
        const Offset(-140, 0),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'two');
    },
  );

  testWidgets(
    'The footer turns from its right margin while the keyboard is open',
    (tester) async {
      final store = MemoryStore()..data = twoPages();
      await open(tester, store);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.tap(field);
      await tester.pumpAndSettle();
      final controller = tester.widget<TextField>(field).controller!;
      final initial = controller.value;
      final footer = tester.getRect(find.byType(WritingFooter));
      final gesture = await tester.startGesture(
        Offset(footer.right - 80, footer.center.dy),
      );
      await gesture.moveBy(const Offset(-85, 0));
      await tester.pump();
      expect(reveal, findsOneWidget);
      expect(controller.value, initial);
      expect(store.data.activePageId, 'one');
      await gesture.moveBy(const Offset(-65, 0));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'two');
      expect(store.data.pages.first.text, initial.text);
    },
  );

  testWidgets(
    'A stationary hold in writing mode selects text on the current page',
    (tester) async {
      final store = MemoryStore()..data = twoPages();
      await open(tester, store);
      final controller = tester.widget<TextField>(field).controller!;
      final original = controller.value;
      await tester.longPressAt(tester.getTopLeft(field) + const Offset(90, 80));
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'one');
      expect(tester.widget<TextField>(field).controller, same(controller));
      expect(controller.text, original.text);
      expect(controller.value.composing, original.composing);
      expect(controller.selection.isCollapsed, isFalse);
      expect(store.data.pages.first.pencilMarks, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [const Size(390, 844), const Size(1440, 1000)]) {
    testWidgets('Held drag reveals exactly the distance moved at $size', (
      tester,
    ) async {
      final store = MemoryStore()..data = twoPages();
      await open(tester, store);
      tester.view.physicalSize = size;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
      addTearDown(tester.view.resetPadding);
      await tester.pumpAndSettle();
      final live = tester.widget<TextField>(field).controller!;
      final selection = live.selection;
      final writes = store.writes;
      final origin = tester.getCenter(field);
      final gesture = await tester.startGesture(origin);
      Rect exposed() {
        final clip = tester.widget<ClipRect>(reveal).clipper!;
        return clip.getClip(tester.getSize(reveal));
      }

      await gesture.moveBy(const Offset(-75, 0));
      await tester.pump();
      expect(exposed().width, closeTo(75, .01));
      await gesture.moveBy(const Offset(-130, 0));
      await tester.pump(const Duration(milliseconds: 500));
      expect(exposed().width, closeTo(205, .01));
      expect(exposed().height, size.height);
      expect(tester.getSize(reveal).width, size.width.clamp(0, 760));
      expect(
        find.descendant(of: reveal, matching: find.byType(WritingHeader)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: reveal, matching: find.byType(WritingFooter)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: reveal, matching: find.text('둘째 페이지')),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.widget<TextField>(field).controller, same(live));
      expect(live.selection, selection);
      expect(store.writes, writes);
      expect(store.data.activePageId, 'one');
      await gesture.moveBy(const Offset(145, 0));
      await tester.pump(const Duration(milliseconds: 300));
      expect(exposed().width, closeTo(60, .01));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(reveal, findsNothing);
      expect(store.writes, writes);
      expect(store.data.activePageId, 'one');
      expect(tester.widget<TextField>(field).controller, same(live));
      expect(live.selection, selection);
    });
  }

  testWidgets('Resizing cancels a held turn and retains the editor', (
    tester,
  ) async {
    final store = MemoryStore()..data = twoPages();
    await open(tester, store);
    final controller = tester.widget<TextField>(field).controller!;
    final gesture = await tester.startGesture(tester.getCenter(field));
    await gesture.moveBy(const Offset(-160, 0));
    await tester.pump();
    expect(reveal, findsOneWidget);
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    expect(reveal, findsNothing);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller, same(controller));
    expect(store.data.activePageId, 'one');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bottom corner exposes the neighbour from the bottom up', (
    tester,
  ) async {
    final store = MemoryStore()..data = twoPages();
    await open(tester, store);
    final paper = find.byKey(const ValueKey('paper-swipe'));
    final origin = tester.getBottomRight(paper) - const Offset(27, 105);
    final controller = tester.widget<TextField>(field).controller!;
    final initial = controller.value;
    final drag = await tester.startGesture(origin);
    await drag.moveBy(const Offset(-74, 0));
    await tester.pump();

    final corner = find.descendant(of: reveal, matching: find.byType(ClipPath));
    final clipper = tester.widget<ClipPath>(corner).clipper!;
    final size = tester.getSize(corner);
    final visible = clipper.getClip(size);
    expect(visible.contains(Offset(size.width - 35, 20)), isFalse);
    expect(visible.contains(Offset(size.width - 35, size.height - 20)), isTrue);
    expect(find.byType(TextField), findsOneWidget);

    await drag.cancel();
    await tester.pumpAndSettle();
    expect(reveal, findsNothing);
    expect(store.data.activePageId, 'one');
    expect(tester.widget<TextField>(field).controller, same(controller));
    expect(controller.value, initial);
  });

  testWidgets('Turning with motion disabled still opens the next page', (
    tester,
  ) async {
    final store = MemoryStore()
      ..data = twoPages().copy(style: const WritingStyle(pageMotion: false));
    await open(tester, store);
    final drag = await tester.startGesture(tester.getCenter(field));
    await drag.moveBy(const Offset(-160, 0));
    await tester.pump();
    expect(reveal, findsNothing);
    await drag.up();
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'two');
    expect(overlay, findsNothing);
  });

  testWidgets('The front cover and bookplate turn without creating pages', (
    tester,
  ) async {
    final store = MemoryStore()..data = twoPages(bound: true);
    await open(tester, store);
    final writes = store.writes;
    final live = tester.widget<TextField>(field).controller!;
    final gesture = await tester.startGesture(tester.getCenter(field));
    await gesture.moveBy(const Offset(165, 0));
    await tester.pump();
    expect(find.descendant(of: reveal, matching: bookplate), findsOneWidget);
    expect(store.writes, writes);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(reveal, findsNothing);
    expect(bookplate, findsOneWidget);
    expect(field, findsNothing);
    await tester.tap(find.text('앞표지'));
    await tester.pumpAndSettle();
    expect(cover, findsOneWidget);
    expect(store.data.activePageId, 'one');
    expect(store.data.pages.length, 2);
    expect(store.writes, writes);
    final reopen = await tester.startGesture(tester.getCenter(cover));
    await reopen.moveBy(const Offset(-170, 0));
    await tester.pump();
    expect(find.descendant(of: reveal, matching: bookplate), findsOneWidget);
    expectBoard(tester, cover, back: false, edgeX: 220);
    await reopen.up();
    await tester.pumpAndSettle();
    expect(cover, findsNothing);
    expect(bookplate, findsOneWidget);
    await tester.tap(find.text('첫 쪽 펼치기'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller, same(live));
    expect(live.selection, const TextSelection(baseOffset: 2, extentOffset: 6));
    expect(tester.widget<TextField>(field).scrollController!.offset, 0);
    expect(store.data.activePage!.scroll, 180);
    expect(store.writes, writes);

    await previousSheet(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('앞표지'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이어서 쓰기'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller, same(live));
    expect(tester.widget<TextField>(field).scrollController!.offset, 180);
    expect(store.writes, writes);
  });

  testWidgets('Book turns traverse its records and keep each record intact', (
    tester,
  ) async {
    final store = MemoryStore()
      ..data = Library(
        books: const [Book(id: 'book', title: '한 권의 책', author: '지은이')],
        records: const [
          WritingRecord(id: 'a', title: '앞 기록', bookId: 'book'),
          WritingRecord(id: 'b', title: '뒤 기록', bookId: 'book'),
          WritingRecord(id: 'loose', title: '따로 둔 기록'),
        ],
        pages: const [
          WritingPage(id: 'b1', recordId: 'b', number: 1, text: '뒤의 글'),
          WritingPage(id: 'a1', recordId: 'a', number: 1, text: '앞의 글'),
          WritingPage(id: 'loose1', recordId: 'loose', number: 1, text: '다른 글'),
        ],
        activePageId: 'b1',
        writing: true,
      );
    await open(tester, store);
    expect(find.text('2'), findsOneWidget);
    await previousSheet(tester);
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'a1');
    await previousSheet(tester);
    await tester.pumpAndSettle();
    expect(bookplate, findsOneWidget);
    await tester.tap(find.text('앞표지'));
    await tester.pumpAndSettle();
    expect(find.text('지은이'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('open-front-cover')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('첫 쪽 펼치기'));
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'a1');
    await nextSheet(tester);
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'b1');
    expect(store.data.pages.map((p) => p.number), everyElement(1));
    expect(store.data.records.length, 3);
  });

  testWidgets(
    'The back cover closes on its spine and reopens the same editor',
    (tester) async {
      final store = MemoryStore()
        ..data = twoPages(bound: true).copy(activePageId: 'two');
      await open(tester, store);
      final back = find.byKey(const ValueKey('book-back-cover'));
      final live = tester.widget<TextField>(field).controller!;
      final value = live.value;
      final writes = store.writes;
      final held = await tester.startGesture(tester.getCenter(field));
      await held.moveBy(const Offset(-100, 0));
      await tester.pump();
      expect(find.descendant(of: reveal, matching: back), findsOneWidget);
      expectBoard(tester, back, back: true, edgeX: 290);
      final hinge = tester.widget<CoverHinge>(
        find.byWidgetPredicate((w) => w is CoverHinge && w.enabled),
      );
      expect(find.text('마지막 장 펼치기'), findsNothing);
      expect(hinge.incoming, isTrue);
      expect(hinge.forward, isTrue);
      expect(find.byKey(const ValueKey('page-turn-fold')), findsNothing);
      expect(live.value, value);
      await held.cancel();
      await tester.pumpAndSettle();
      expect(back, findsNothing);
      expect(store.writes, writes);
      expect(tester.widget<TextField>(field).controller, same(live));

      await nextSheet(tester);
      await tester.pumpAndSettle();
      expect(back, findsOneWidget);
      expect(store.data.activePageId, 'two');
      expect(store.data.pages.length, 2);
      expect(store.writes, writes);
      await tester.fling(back, const Offset(-140, 0), 800);
      await tester.pumpAndSettle();
      expect(back, findsOneWidget);
      final opening = await tester.startGesture(tester.getCenter(back));
      await opening.moveBy(const Offset(100, 0));
      await tester.pump();
      expectBoard(tester, back, back: true, edgeX: 100);
      await opening.cancel();
      await tester.pumpAndSettle();
      await tester.tap(find.text('마지막 장 펼치기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byWidgetPredicate(
          (w) => w is CoverHinge && w.enabled && !w.incoming,
        ),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(back, findsNothing);
      expect(tester.widget<TextField>(field).controller, same(live));
      expect(live.value, value);
      expect(store.writes, writes);
    },
  );

  testWidgets(
    'Tapping the front cover turns the board with reduced motion support',
    (tester) async {
      final store = MemoryStore()..data = twoPages(bound: true);
      await open(tester, store);
      await previousSheet(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('앞표지'));
      await tester.pumpAndSettle();
      expect(cover, findsOneWidget);
      expect(find.text('책 펼치기'), findsOneWidget);
      await tester.tap(find.text('책장'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('shelf-book-book')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(cover, findsOneWidget);
      await tester.tapAt(tester.getCenter(cover) + const Offset(80, 120));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byWidgetPredicate(
          (w) => w is CoverHinge && w.enabled && !w.incoming,
        ),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(bookplate, findsOneWidget);
      await tester.tap(find.text('첫 쪽 펼치기'));
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'one');
      expect(store.data.pages.length, 2);

      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pumpAndSettle();
      await tester.tap(find.text('1'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('뒷표지'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('뒷표지'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('book-back-cover')), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is CoverHinge && w.enabled),
        findsNothing,
      );
      await tester.tap(find.text('한 쪽 더'));
      await tester.pumpAndSettle();
      expect(store.data.pages.length, 3);
      expect(store.data.activePage!.text, isEmpty);
      expect(field, findsOneWidget);
    },
  );

  testWidgets(
    'The rear cover closes over the centered editor on wide screens',
    (tester) async {
      final store = MemoryStore()..data = twoPages(bound: true);
      await open(tester, store);
      const viewport = Size(1440, 900);
      tester.view.physicalSize = viewport;
      tester.view.padding = const FakeViewPadding(top: 28, bottom: 24);
      addTearDown(tester.view.resetPadding);
      await tester.pumpAndSettle();
      final surface = find.byKey(const ValueKey('paper-swipe'));
      final material = find.byKey(const ValueKey('full-cover-material'));
      final editor = tester.widget<TextField>(field).controller;
      expect(tester.getSize(surface).width, 760);

      await previousSheet(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('앞표지'));
      await tester.pumpAndSettle();
      expect(tester.getRect(material), Offset.zero & viewport);
      expect(tester.getTopLeft(find.text('책장')).dy, greaterThan(28));
      await tester.tap(find.byKey(const ValueKey('open-front-cover')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('첫 쪽 펼치기'));
      await tester.pumpAndSettle();
      expect(tester.getSize(surface).width, 760);
      expect(tester.widget<TextField>(field).controller, same(editor));

      await nextSheet(tester);
      await tester.pumpAndSettle();
      final back = find.byKey(const ValueKey('book-back-cover'));
      final closing = await tester.startGesture(tester.getCenter(field));
      await closing.moveBy(const Offset(-130, 0));
      await tester.pump();
      final closedRect = Rect.fromLTWH(
        (viewport.width - 760) / 2,
        0,
        760,
        viewport.height,
      );
      expectBoard(
        tester,
        back,
        back: true,
        edgeX: closedRect.right - 130,
        leftX: closedRect.left,
      );
      await closing.cancel();
      await tester.pumpAndSettle();
      await nextSheet(tester);
      await tester.pumpAndSettle();
      expect(back, findsOneWidget);
      expect(tester.getRect(material), closedRect);
      expect(store.data.pages.length, 2);
    },
  );

  testWidgets('Paper swipes turn pages; editing gestures stay in the text', (
    tester,
  ) async {
    final store = MemoryStore()..data = twoPages();
    await open(tester, store);
    final original = store.data.pages.first.text;
    expect(find.byTooltip('페이지 추가'), findsNothing);
    expect(find.byTooltip('이전 페이지'), findsNothing);
    expect(find.byTooltip('다음 페이지'), findsNothing);
    expect(
      tester.getSize(find.byType(WritingFooter)).height,
      inInclusiveRange(64, 80),
    );
    await tester.fling(field, const Offset(-140, 0), 800);
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'two');
    await tester.fling(field, const Offset(140, 0), 800);
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'one');
    await tester.tap(field);
    await tester.pumpAndSettle();
    final controller = tester.widget<TextField>(field).controller!;
    await tester.fling(field, const Offset(-140, 0), 800);
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'one');
    expect(tester.widget<TextField>(field).controller, same(controller));
    expect(controller.text, original);
    await nextSheet(tester);
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'two');
    expect(store.data.pages.length, 2);
  });

  testWidgets(
    'Vertical scroll, small movements and the first edge do not add pages',
    (tester) async {
      final store = MemoryStore()..data = twoPages();
      await open(tester, store);
      await previousSheet(tester);
      await tester.pumpAndSettle();
      expect(cover, findsNothing);
      expect(store.data.activePageId, 'one');
      expect(store.data.pages.length, 2);
      await tester.drag(field, const Offset(0, -180));
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'one');
      expect(store.data.pages.length, 2);
      expect(
        tester.widget<TextField>(field).scrollController!.offset,
        greaterThan(180),
      );
      await tester.drag(
        find.byKey(const ValueKey('page-number')),
        const Offset(-32, 0),
      );
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'one');
      await tester.timedDrag(
        find.byKey(const ValueKey('page-number')),
        const Offset(-130, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'two');
      await tester.timedDrag(
        field,
        const Offset(-130, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('book-back-cover')), findsNothing);
      expect(store.data.pages.length, 3);
      expect(store.data.activePage!.text, isEmpty);
    },
  );
  testWidgets(
    'Explicit blank-page addition turns to a saved second page with one editor',
    (tester) async {
      final store = MemoryStore()
        ..data = const Library(
          books: [Book(id: 'book', title: '빈 노트')],
        );
      await open(tester, store);
      await tester.tap(find.text('책장'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shelf-book-book')));
      await tester.pumpAndSettle();
      expect(store.writes, 0);
      expect(find.text('1'), findsOneWidget);
      await nextSheet(tester);
      await tester.pumpAndSettle();
      expect(overlay, findsNothing);
      expect(find.byKey(const ValueKey('page-text')), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(store.data.pages.length, 2);
      expect(store.data.records.length, 1);
      expect(store.data.pages.every((p) => p.text.isEmpty), isTrue);
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(overlay, findsNothing);
      await tester.enterText(field, '새 페이지에 바로 입력');
      await tester.pumpAndSettle();
      expect(store.data.pages.first.text, '');
      expect(store.data.activePage!.text, '새 페이지에 바로 입력');
      final id = store.data.activePageId;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      expect(store.data.activePageId, id);
      expect(find.text('2'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, '새 페이지에 바로 입력');
    },
  );

  testWidgets(
    'A short paper drag leaves the editor closed and can be retried',
    (tester) async {
      final fixture = twoPages();
      final first = fixture.pages.first;
      final initial = fixture.copy(
        activePageId: 'two',
        pages: [
          first.edited(
            text: first.text,
            base: first.base,
            extent: first.extent,
            scroll: 0,
          ),
          const WritingPage(id: 'two', recordId: 'r', number: 2),
        ],
      );
      final store = MemoryStore()..data = initial;
      await open(tester, store);

      for (final distance in [14.0, 32.0]) {
        final start = tester.getCenter(field);
        final short = await tester.startGesture(start);
        for (var step = 0; step < 8; step++) {
          await tester.pump(const Duration(milliseconds: 40));
          await short.moveBy(Offset(distance / 8, 0));
        }
        await tester.pump();
        expect(reveal, findsOneWidget);
        await short.up();
        await tester.pump();
        expect(store.data.activePageId, 'two');
        expect(tester.widget<TextField>(field).focusNode!.hasFocus, isFalse);
        expect(tester.testTextInput.isVisible, isFalse);

        final retry = await tester.startGesture(start);
        await retry.moveBy(const Offset(160, 0));
        await retry.up();
        await tester.pumpAndSettle();
        expect(store.data.activePageId, 'one');
        expect(store.data.pages.length, 2);
        expect(store.data.activePage!.toJson(), initial.pages.first.toJson());
        await nextSheet(tester);
        await tester.pumpAndSettle();
      }

      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'Revealed letters stay in place when the next page opens',
    (tester) async {
      final fixture = twoPages(bound: true);
      const text =
          '쪽을 넘겨도 줄이 달라지지 않아요. ABC 123 — 문장의 높이와 폭을 그대로. '
          '너비가 꽉 차는 이 줄에서도 쓴 자리가 유지됩니다.\n마지막 한 줄';
      final target = fixture.pages.last.edited(
        text: text,
        base: 4,
        extent: 7,
        scroll: 0,
      );
      final store = MemoryStore()
        ..data = fixture.copy(
          books: [
            fixture.books.single.copy(
              writingTools: const BookWritingTools(fontSize: 27, typeface: 3),
            ),
          ],
          pages: [fixture.pages.first, target],
        );
      await open(tester, store);
      tester.view.physicalSize = const Size(328, 720);
      await tester.pumpAndSettle();
      final turn = await tester.startGesture(tester.getCenter(field));
      await turn.moveBy(const Offset(-150, 0));
      await tester.pump();
      expect(reveal, findsOneWidget);
      final preview = find.byKey(const ValueKey('page-preview-text:two'));
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: preview, matching: find.byType(RichText)),
      );
      final previewWidth = paragraph.size.width;
      final glyphs = <int, Offset>{
        for (var i = 0; i < text.length; i++)
          if (text[i].trim().isNotEmpty)
            i: paragraph.localToGlobal(
              paragraph
                  .getBoxesForSelection(
                    TextSelection(baseOffset: i, extentOffset: i + 1),
                    // Compare the same glyph bounds used by the live paper.
                    boxHeightStyle: BoxHeightStyle.tight,
                    boxWidthStyle: BoxWidthStyle.tight,
                  )
                  .map((box) => box.toRect())
                  .reduce((first, second) => first.expandToInclude(second))
                  .topLeft,
            ),
      };
      await turn.up();
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'two');
      final editable = tester
          .state<EditableTextState>(
            find.descendant(of: field, matching: find.byType(EditableText)),
          )
          .renderEditable;
      expect(tester.widget<TextField>(field).style!.fontSize, 27);
      expect(
        tester.widget<TextField>(field).controller!.selection,
        const TextSelection(baseOffset: 4, extentOffset: 7),
      );
      for (final entry in glyphs.entries) {
        final rect = editable.getRectForComposingRange(
          TextRange(start: entry.key, end: entry.key + 1),
        )!;
        final position = editable.localToGlobal(rect.topLeft);
        expect(
          position.dx,
          closeTo(entry.value.dx, .01),
          reason: 'glyph ${entry.key}',
        );
        expect(
          position.dy,
          closeTo(entry.value.dy, .01),
          reason: 'glyph ${entry.key}',
        );
      }
      expect(previewWidth, closeTo(editable.size.width - 2.2, .01));
    },
    variant: TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.macOS}),
  );

  testWidgets('A scrolled destination opens directly at its saved position', (
    tester,
  ) async {
    final store = MemoryStore()..data = twoPages().copy(activePageId: 'two');
    await open(tester, store);
    final gesture = await tester.startGesture(tester.getCenter(field));
    await gesture.moveBy(const Offset(162, 0));
    await tester.pump();
    expect(reveal, findsNothing);
    expect(tester.widget<TextField>(field).controller!.text, '둘째 페이지');
    await gesture.up();
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final editor = tester.widget<TextField>(field);
      if (editor.controller!.text == '둘째 페이지') continue;
      expect(editor.scrollController!.offset, 180);
      expect(overlay, findsNothing);
    }
    expect(store.data.activePageId, 'one');
    expect(store.data.activePage!.scroll, 180);
    expect(tester.takeException(), isNull);
  });

  for (final hasPassage in [false, true]) {
    testWidgets(
      'A scrolled page with an ${hasPassage ? 'attached' : 'older'} original turns and restores its editor',
      (tester) async {
        const original = RegisteredOriginal(
          'original',
          '밤이 저물면 창문 너머로 푸른 산이 드러났다.',
        );
        final saved = twoPages();
        final guided = saved.pages.first.withDetails(
          guidedOriginalId: hasPassage ? null : original.id,
          passages: hasPassage
              ? [
                  PagePassage(
                    id: 'passage',
                    start: 0,
                    source: original.text,
                    original: original,
                    attached: true,
                  ),
                ]
              : const [],
        );
        final plain = saved.pages.last.edited(
          text: List.filled(36, '원문 없이 이어 쓴 둘째 장').join('\n'),
          base: 0,
          extent: 0,
          scroll: 144,
        );
        final store = MemoryStore()
          ..data = saved.copy(
            records: [
              saved.records.single.copy(originals: [original]),
            ],
            pages: [guided, plain],
            activePageId: 'two',
          );
        await open(tester, store);
        final fold = find.byKey(const ValueKey('page-turn-fold'));
        final controller = tester.widget<TextField>(field).controller!;
        final start = tester.getCenter(field);

        final canceled = await tester.startGesture(start);
        await canceled.moveBy(const Offset(64, 0));
        await tester.pump();
        expect(reveal, findsOneWidget);
        expect(fold, findsOneWidget);
        expect(store.data.activePageId, 'two');
        expect(tester.widget<TextField>(field).controller, same(controller));
        await canceled.cancel();
        await tester.pumpAndSettle();
        expect(reveal, findsNothing);
        expect(store.data.activePageId, 'two');

        final turn = await tester.startGesture(start);
        await turn.moveBy(const Offset(163, 0));
        await tester.pump();
        expect(reveal, findsOneWidget);
        expect(fold, findsOneWidget);
        expect(find.byType(TextField), findsOneWidget);
        expect(store.data.activePageId, 'two');
        await turn.up();
        await tester.pumpAndSettle();

        final editor = tester.widget<TextField>(field);
        expect(reveal, findsNothing);
        expect(store.data.activePageId, 'one');
        expect(editor.controller!.text, guided.text);
        expect(
          editor.controller!.selection,
          const TextSelection(baseOffset: 2, extentOffset: 6),
        );
        expect(editor.scrollController!.offset, 180);
        expect(
          find.byKey(const ValueKey('transcription-guide')),
          findsOneWidget,
        );
        expect(store.data.pages.first.toJson(), guided.toJson());

        final reverse = await tester.startGesture(tester.getCenter(field));
        await reverse.moveBy(const Offset(-163, 0));
        await tester.pump();
        expect(reveal, findsOneWidget);
        expect(fold, findsOneWidget);
        expect(store.data.activePageId, 'one');
        await reverse.up();
        await tester.pumpAndSettle();
        expect(store.data.activePageId, 'two');
        expect(tester.widget<TextField>(field).scrollController!.offset, 144);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Previous and next restore each page selection and scroll', (
    tester,
  ) async {
    final store = MemoryStore()..data = twoPages();
    final firstText = store.data.pages.first.text;
    await open(tester, store);
    await nextSheet(tester);
    await tester.pumpAndSettle();
    expect(overlay, findsNothing);
    expect(tester.widget<TextField>(field).controller!.text, '둘째 페이지');
    await tester.enterText(field, '둘째 페이지 수정 🌿');
    await tester.pumpAndSettle();
    expect(overlay, findsNothing);
    await previousSheet(tester);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, firstText);
    expect(
      tester.widget<TextField>(field).controller!.selection,
      const TextSelection(baseOffset: 2, extentOffset: 6),
    );
    expect(tester.widget<TextField>(field).scrollController!.offset, 180);
    expect(store.data.pages.last.text, '둘째 페이지 수정 🌿');
    expect(find.text('1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Page preview opens separately from its menu on narrow screens', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = MemoryStore()
      ..data = twoPages(bound: true).copy(activePageId: 'two');
    final original = store.data.pages.first;
    await open(tester, store);
    await tester.tap(find.byKey(const ValueKey('page-number')));
    await tester.pumpAndSettle();

    final menu = find.byTooltip('1쪽 메뉴');
    final preview = find.descendant(
      of: find.byType(PagesSheet),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.textSpan?.toPlainText().startsWith('첫 페이지에 남긴 문장') ??
                false),
      ),
    );
    for (final size in [const Size(390, 844), const Size(320, 640)]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      final menuRect = tester.getRect(menu);
      expect(menuRect.width, greaterThanOrEqualTo(48));
      expect(menuRect.height, greaterThanOrEqualTo(48));
      expect(
        tester.getTopLeft(preview).dy,
        greaterThanOrEqualTo(menuRect.bottom),
      );
    }

    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('휴지통으로 이동'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();

    final previewRect = tester.getRect(preview);
    await tester.tapAt(Offset(previewRect.center.dx, previewRect.top + 6));
    await tester.pumpAndSettle();
    final controller = tester.widget<TextField>(field).controller!;
    expect(store.data.activePageId, original.id);
    expect(controller.text, original.text);
    expect(
      controller.selection,
      const TextSelection(baseOffset: 2, extentOffset: 6),
    );
    expect(store.data.pages.length, 2);
    expect(store.data.trashedPages, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Page menu confirms moving to trash and retries without losing the page',
    (tester) async {
      final store = MemoryStore()..data = twoPages();
      await open(tester, store);
      await tester.tap(find.byKey(const ValueKey('page-number')));
      await tester.pumpAndSettle();

      Future<void> prompt() async {
        await tester.tap(find.byTooltip('1쪽 메뉴'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('휴지통으로 이동'));
        await tester.pumpAndSettle();
        expect(find.text('1쪽을 휴지통으로 옮길까요?'), findsOneWidget);
      }

      await prompt();
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(store.data.pages.length, 2);
      await prompt();
      store.fail = true;
      await tester.tap(find.text('이동'));
      await tester.pumpAndSettle();
      expect(find.text('옮기지 못했어요. 쪽은 목록에 남아 있어요.'), findsOneWidget);
      expect(store.data.activePageId, 'one');
      expect(store.data.pages.length, 2);

      store.fail = false;
      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('1쪽 현재'), findsOneWidget);
      expect(find.byTooltip('1쪽 메뉴'), findsOneWidget);
      expect(store.data.trashedPages.single.id, 'one');
      expect(store.data.pages.single.id, 'two');
      expect(store.data.activePageId, 'two');
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, '둘째 페이지');
      await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('설정'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('기록 관리'));
      await tester.tap(find.text('기록 관리'));
      await tester.pumpAndSettle();
      final trash = find.text('휴지통');
      await tester.tap(trash);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('휴지통 쪽 메뉴'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('영구 삭제'));
      await tester.pumpAndSettle();
      expect(find.text('이 쪽을 영구 삭제할까요?'), findsOneWidget);
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(store.data.trashedPages.single.id, 'one');
      await tester.tap(find.byTooltip('휴지통 쪽 메뉴'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('복원'));
      await tester.pumpAndSettle();
      expect(store.data.trashedPages, isEmpty);
      expect(store.data.volumePages(recordId: 'r').map((page) => page.id), [
        'one',
        'two',
      ]);
    },
  );

  testWidgets(
    'Overview shows paper previews and prepares the destination before closing',
    (tester) async {
      final store = _PageSaveGate()
        ..data = twoPages().copy(activePageId: 'two');
      await open(tester, store);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(find.byType(PagesSheet), findsOneWidget);
      expect(find.text('표지'), findsNothing);
      expect(find.text('뒷표지'), findsNothing);
      expect(find.text('1쪽'), findsOneWidget);
      final currentPage = find.text('2쪽 현재');
      expect(currentPage, findsOneWidget);
      expect(
        tester
            .widget<InkMarkedLabel>(
              find.ancestor(
                of: currentPage,
                matching: find.byType(InkMarkedLabel),
              ),
            )
            .visible,
        isTrue,
      );
      final pending = store.gate = Completer<void>();
      await tester.tap(find.text('1쪽'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(PagesSheet), findsOneWidget);
      expect(store.data.activePageId, 'two');

      pending.complete();
      store.gate = null;
      await tester.pump();
      final behindPanel = find.byKey(
        const ValueKey('page-text'),
        skipOffstage: false,
      );
      expect(
        tester.widget<TextField>(behindPanel).controller!.text,
        startsWith('첫 페이지'),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        find.byKey(const ValueKey('page-turn-overlay'), skipOffstage: false),
        findsNothing,
      );
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'one');
      await tester.tap(find.text('1'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('한 쪽 더'),
        160,
        scrollable: find.descendant(
          of: find.byType(PagesSheet),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(find.text('한 쪽 더'));
      await tester.pumpAndSettle();
      expect(store.data.pages.length, 3);
      expect(find.text('3'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    },
  );

  testWidgets('A one-page first record can be trashed from a bound notebook', (
    tester,
  ) async {
    final fixture = twoPages(bound: true);
    final first = fixture.pages.first;
    final store = MemoryStore()
      ..data = fixture.copy(
        records: [
          fixture.records.single,
          const WritingRecord(id: 'other', title: '다른 글', bookId: 'book'),
        ],
        pages: [
          first,
          const WritingPage(
            id: 'two',
            recordId: 'other',
            number: 1,
            text: '둘째 글',
          ),
        ],
      );
    await open(tester, store);
    await moveFirstPageToTrash(tester);

    expect(store.data.activePageId, 'two');
    expect(store.data.bookPositions, {'book': 'two'});
    expect(store.data.trashedPages.single.id, first.id);
    expect(find.text('1쪽 현재'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, '둘째 글');
    await tester.tap(find.text('한 권의 책'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('contents-record-r')), findsNothing);
    expect(find.byKey(const ValueKey('contents-record-other')), findsOneWidget);
    expect(find.text('1편 · 1쪽'), findsOneWidget);
  });

  testWidgets(
    'Trashing the only page leaves a writable blank in the notebook',
    (tester) async {
      final fixture = twoPages(bound: true);
      final store = MemoryStore()
        ..data = fixture.copy(pages: [fixture.pages.first]);
      await open(tester, store);
      await moveFirstPageToTrash(tester);

      expect(store.data.pages, isEmpty);
      expect(store.data.activePageId, isNull);
      expect(store.data.trashedPages.single.id, 'one');
      expect(find.byTooltip('1쪽 메뉴'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('한 권의 책'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      await tester.enterText(field, '같은 책에서 새로 쓰는 글');
      await tester.pumpAndSettle();
      expect(store.data.activeRecord!.bookId, 'book');
      expect(store.data.activePage!.text, '같은 책에서 새로 쓰는 글');
      expect(store.data.trashedPages.single.id, 'one');
    },
  );

  testWidgets('A draft and the saved pages have their own removal actions', (
    tester,
  ) async {
    final fixture = twoPages(bound: true);
    final store = MemoryStore()..data = fixture;
    await open(tester, store);
    await tester.tap(find.text('한 권의 책'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 글'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);

    await tester.tap(find.byKey(const ValueKey('page-number')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('1쪽 메뉴'), findsOneWidget);
    expect(find.byTooltip('2쪽 메뉴'), findsOneWidget);
    final menu = find.byTooltip('새 쪽 메뉴');
    await tester.scrollUntilVisible(
      menu,
      180,
      scrollable: find.descendant(
        of: find.byType(PagesSheet),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('이 쪽 지우기'));
    await tester.pumpAndSettle();
    expect(find.text('새 쪽을 지울까요?'), findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(menu, findsOneWidget);
    expect(store.data.pages.map((page) => page.id), ['one', 'two']);

    final savedMenu = find.byTooltip('2쪽 메뉴');
    await tester.ensureVisible(savedMenu);
    await tester.pumpAndSettle();
    await tester.tap(savedMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('휴지통으로 이동'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이동'));
    await tester.pumpAndSettle();
    expect(find.text('새 쪽 현재'), findsOneWidget);
    expect(store.data.trashedPages.single.id, 'two');

    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('이 쪽 지우기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('지우기'));
    await tester.pumpAndSettle();

    expect(find.byType(PagesSheet), findsNothing);
    expect(
      tester.widget<TextField>(field).controller!.text,
      fixture.pages.first.text,
    );
    expect(store.data.pages.single.id, 'one');
    expect(store.data.trashedPages.single.id, 'two');
  });

  testWidgets(
    'Discarding the fresh paper in an empty book returns to its cover',
    (tester) async {
      final fixture = twoPages(bound: true);
      final store = MemoryStore()
        ..data = fixture.copy(pages: [fixture.pages.first]);
      await open(tester, store);
      await moveFirstPageToTrash(tester);
      final menu = find.byTooltip('새 쪽 메뉴');
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('이 쪽 지우기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('지우기'));
      await tester.pumpAndSettle();

      expect(find.byType(PagesSheet), findsNothing);
      expect(cover, findsOneWidget);
      expect(store.data.pages, isEmpty);
      expect(store.data.trashedPages.single.id, 'one');
    },
  );

  testWidgets(
    'Composing input disables page actions without changing its value',
    (tester) async {
      final store = MemoryStore()..data = twoPages();
      await open(tester, store);
      await tester.tap(field);
      await tester.pumpAndSettle();
      const value = TextEditingValue(
        text: '조합 중인 하ㄴ',
        selection: TextSelection.collapsed(offset: 8),
        composing: TextRange(start: 6, end: 8),
      );
      tester.testTextInput.updateEditingValue(value);
      await tester.pumpAndSettle();
      final controller = tester.widget<TextField>(field).controller!;
      expect(
        tester
            .widget<PaperSwipe>(find.byKey(const ValueKey('page-number-swipe')))
            .onNext,
        isNull,
      );
      await nextSheet(tester);
      await tester.pumpAndSettle();
      expect(controller.value, value);
      expect(store.data.activePageId, 'one');
      tester.testTextInput.updateEditingValue(
        value.copyWith(composing: TextRange.empty),
      );
      await tester.pumpAndSettle();
      await nextSheet(tester);
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'two');
      expect(store.data.pages.first.text, value.text);
    },
  );

  testWidgets(
    'Reduced motion changes the page immediately without an overlay',
    (tester) async {
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: true);
      final store = MemoryStore()..data = twoPages();
      await open(tester, store);
      await nextSheet(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(overlay, findsNothing);
      expect(find.text('2'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, '둘째 페이지');
      await tester.pumpAndSettle();
    },
  );

  testWidgets('A save failure retains the current page until retry succeeds', (
    tester,
  ) async {
    final store = MemoryStore()..data = twoPages();
    await open(tester, store);
    store.fail = true;
    await tester.enterText(field, '아직 디스크에 쓰지 못한 문장');
    await tester.pumpAndSettle();
    expect(find.text('저장 실패'), findsOneWidget);
    await nextSheet(tester);
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'one');
    expect(
      tester.widget<TextField>(field).controller!.text,
      '아직 디스크에 쓰지 못한 문장',
    );
    expect(overlay, findsNothing);
    store.fail = false;
    await tester.tap(find.text('다시 저장'));
    await tester.pumpAndSettle();
    await nextSheet(tester);
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'two');
    expect(store.data.pages.first.text, '아직 디스크에 쓰지 못한 문장');
  });
}
