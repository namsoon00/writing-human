import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/shelf_placements.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/source/catalog_full_work.dart';
import 'package:writing_human/source/catalog_bookmark.dart';
import 'package:writing_human/source/shelf_source_catalog.dart';
import 'package:writing_human/ui/book_details.dart';
import 'package:writing_human/ui/bookshelf.dart' show Bookshelf, WalnutShelf;
import 'package:writing_human/ui/catalog_bookshelf.dart';
import 'package:writing_human/ui/paper.dart' show BookCover;

import 'source_intake_test.dart' show preparePhotoStorage;
import 'widget_test.dart' show MemoryStore, blankBookLibrary;

void main() {
  final collection = find.byKey(const ValueKey('open-bookshelf'));
  final editor = find.byKey(const ValueKey('page-text'));
  final contentsEntry = find.byKey(const ValueKey('open-book-contents'));
  final openWorks = find.byKey(const ValueKey('bookshelf-open-works'));
  final artwork = find.byWidgetPredicate(
    (widget) => widget is Image && widget.excludeFromSemantics,
  );
  Finder cover(String id) => find.byKey(ValueKey('shelf-book-$id'));
  final scroll = find.descendant(
    of: find.byKey(const ValueKey('bookshelf-scroll')),
    matching: find.byType(Scrollable),
  );

  Future<void> shelf(WidgetTester tester) async {
    await tester.tap(collection);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Dark linen covers outline the original artwork without a paper panel',
    (tester) async {
      const outlineKey = ValueKey('cover-illustration-outline');
      Widget book(int variant, {bool artwork = true, String title = ''}) =>
          BookCover(
            key: ValueKey('cover-$variant-$title-$artwork'),
            title: title,
            width: 44,
            variant: variant,
            materialPreview: true,
            illustration: artwork
                ? Image.asset(
                    'assets/images/catalog-work-465103.webp',
                    key: ValueKey('artwork-$variant-$title'),
                    fit: BoxFit.contain,
                  )
                : null,
          );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                book(0),
                book(1),
                book(2),
                book(0, title: '동백꽃'),
                book(0, artwork: false),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(outlineKey), findsNWidgets(3));
      expect(
        find.byKey(const ValueKey('cover-illustration-paper')),
        findsNothing,
      );
      for (final variant in [0, 2]) {
        final cover = find.byKey(ValueKey('cover-$variant--true'));
        final outline = find.descendant(
          of: cover,
          matching: find.byKey(outlineKey),
        );
        final art = find.byKey(ValueKey('artwork-$variant-'));
        expect(
          tester.getCenter(art).dy,
          closeTo(tester.getCenter(cover).dy, 2),
        );
        final original = tester.widget<Image>(art);
        final underlay = tester.widget<Image>(outline);
        expect(underlay.image, original.image);
        expect(original.color, isNull);
        expect(underlay.colorBlendMode, BlendMode.srcIn);
        expect(underlay.color!.computeLuminance(), greaterThan(.55));
        expect(tester.getSize(art).width, greaterThan(26));
      }
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('cover-1--true')),
          matching: find.byKey(outlineKey),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('cover-0--false')),
          matching: find.byKey(outlineKey),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'The first book cover invites creation and the calendar is centered',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final store = MemoryStore();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await shelf(tester);
      final invitation = find.byKey(const ValueKey('shelf-first-book'));
      expect(invitation.hitTestable(), findsOneWidget);
      expect(find.text('아직 책이 없어요.'), findsNothing);
      expect(
        tester.getCenter(find.byKey(const ValueKey('open-note-calendar'))).dx,
        closeTo(195, 1),
      );
      expect(store.writes, 0);
      await tester.tap(invitation);
      await tester.pumpAndSettle();
      expect(find.text('새 책 만들기'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(invitation.hitTestable(), findsOneWidget);
      expect(store.data.books, isEmpty);
    },
  );

  testWidgets('New books fill an earlier physical shelf before adding one', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1100);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final initial = Library(
      books: [
        const Book(
          id: 'working',
          title: '쓰던 책',
          shelfPlacement: (row: 0, order: 0, display: ShelfDisplay.cover),
        ),
        const Book(
          id: 'gap',
          title: '빈자리 옆 책',
          shelfPlacement: (row: 1, order: 0, display: ShelfDisplay.cover),
        ),
        for (var index = 0; index < 3; index++)
          Book(
            id: 'full-$index',
            title: '아래 책 $index',
            shelfPlacement: (row: 2, order: index, display: ShelfDisplay.cover),
          ),
      ],
    );
    final store = MemoryStore()..data = initial;
    final controller = LibraryController(store, initial);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: controller,
            builder: (_, _) => Bookshelf(
              controller: controller,
              query: '',
              onOpen: (_) {},
              onOpenSourceBook: (_) {},
              dailySlip: const SizedBox(height: 95, child: Text('오늘의 필사')),
            ),
          ),
        ),
      ),
    );
    final before = tester.getBottomLeft(cover('gap')).dy;
    final lower = tester.getBottomLeft(cover('full-0')).dy;
    const source = ShelfSourceBook(
      key: 'new-work',
      title: '새 작품',
      author: '작가',
    );
    expect(await controller.setShelfSourceBook(source, saved: true), isTrue);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(cover(source.id)).dy, before);
    expect(tester.getBottomLeft(cover('full-0')).dy, lower);
    final note = controller.addBook('새 노트', '');
    await controller.settled;
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(cover(note.id)).dy, before);
    expect(tester.getBottomLeft(cover('full-0')).dy, lower);
    final second = controller.addBook('남은 빈자리', '');
    await controller.settled;
    await tester.pumpAndSettle();
    final nextShelf = controller.addBook('빈자리가 없을 때', '');
    await controller.settled;
    await tester.pumpAndSettle();
    final saved = resolveShelfPlacements(Library.decode(store.data.encode()));
    expect(saved[source.id]!.row, 1);
    expect(saved[note.id]!.row, 1);
    expect(saved[second.id]!.row, 1);
    expect(saved[nextShelf.id]!.row, 3);
    expect(saved['full-0'], initial.books[2].shelfPlacement);
  });

  test(
    'Narrow shelves use actual slots, including wrapped legacy rows',
    () async {
      final initial = Library(
        books: [
          const Book(
            id: 'working',
            title: '쓰던 책',
            shelfPlacement: (row: 0, order: 0, display: ShelfDisplay.cover),
          ),
          for (var index = 0; index < 6; index++)
            Book(
              id: 'wrapped-$index',
              title: '책 $index',
              shelfPlacement: (
                row: 1,
                order: index,
                display: ShelfDisplay.spine,
              ),
            ),
          for (var index = 0; index < 3; index++)
            Book(
              id: 'full-$index',
              title: '책 $index',
              shelfPlacement: (
                row: 2,
                order: index,
                display: ShelfDisplay.cover,
              ),
            ),
        ],
      );
      final store = MemoryStore()..data = initial;
      final controller = LibraryController(store, initial)
        ..shelfViewportWidth = 320;
      addTearDown(controller.dispose);
      controller.createBook('새 노트', '');
      await controller.settled;
      final created = store.data.activeBook!.id;
      final saved = resolveShelfPlacements(store.data);
      expect(saved[created]!.row, 1);
      expect(saved[created]!.order, 6);
      final metrics = ShelfMetrics(320);
      final rows = metrics.wrap(
        shelfBooksInOrder(saved, 1),
        (id) => saved[id]!.display,
      );
      expect(rows.map((row) => row.length), [4, 3]);
      expect(saved['full-0'], initial.books[7].shelfPlacement);
    },
  );

  Future<void> openEdition(
    WidgetTester tester,
    Finder button,
    String firstLine,
  ) async {
    final paragraph = find.textContaining(firstLine);
    await tester.runAsync(() async {
      await tester.tap(button);
      for (
        var frame = 0;
        frame < 150 && paragraph.evaluate().isEmpty;
        frame++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 30));
      }
    });
    await tester.pumpAndSettle();
    expect(paragraph, findsOneWidget);
  }

  Future<void> revealReaderControls(WidgetTester tester) async {
    if (find.byTooltip('읽기 도구').hitTestable().evaluate().isEmpty) {
      await tester.tap(find.byKey(const ValueKey('full-work-page')));
      await tester.pumpAndSettle();
    }
  }

  Future<void> openReaderTools(WidgetTester tester) async {
    await tester.tap(find.byTooltip('읽기 도구').hitTestable());
    await tester.pumpAndSettle();
  }

  testWidgets('A saved work stays beside notebooks and reopens its edition', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final store = MemoryStore()
      ..data = const Library(
        books: [
          Book(
            id: 'b',
            title: '필사 노트',
            originals: [RegisteredOriginal('o', '먼저 담은 구절')],
            shelfPlacement: (row: 1, order: 0, display: ShelfDisplay.spine),
          ),
        ],
        records: [WritingRecord(id: 'r', bookId: 'b', title: '내 글')],
        pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: '쓰던 글')],
        activePageId: 'p',
        writing: true,
        style: WritingStyle(pageMotion: false),
      );
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await shelf(tester);
    await tester.tap(openWorks);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('source-catalog-query')),
      '행복한 왕자',
    );
    await tester.pumpAndSettle();
    await openEdition(
      tester,
      find.byKey(const ValueKey('world-happy-prince')),
      '도시 높은 곳',
    );
    await revealReaderControls(tester);
    final pin = find.byKey(const ValueKey('catalog-shelf-pin'));
    final page = find.byKey(const ValueKey('full-work-page'));
    final text = find.textContaining('도시 높은 곳');
    final bounds = tester.getRect(text);
    expect(pin.hitTestable(), findsOneWidget);
    await tester.tap(page);
    await tester.pumpAndSettle();
    expect(pin.hitTestable(), findsNothing);
    expect(find.byTooltip('목차').hitTestable(), findsOneWidget);
    expect(tester.getRect(text), bounds);
    await revealReaderControls(tester);
    await tester.tap(pin.hitTestable());
    await tester.pumpAndSettle();
    expect(page, findsOneWidget);
    expect(find.text('책장에 꽂았어요.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('catalog-shelf-pinned')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.getRect(text), bounds);
    expect(store.data.sourceBooks.single.key, 'world-happy-prince');
    expect(store.data.books.single.id, 'b');

    await openReaderTools(tester);
    await openEdition(
      tester,
      find.byKey(const ValueKey('full-work-edition')),
      'High above the city',
    );
    await revealReaderControls(tester);
    await tester.tap(find.byTooltip('작품').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('책장').hitTestable());
    await tester.pumpAndSettle();

    final source = cover('catalog:world-happy-prince');
    expect(
      tester.getBottomLeft(source).dy,
      tester.getBottomLeft(cover('b')).dy,
    );
    expect(
      tester.getCenter(source).dx,
      lessThan(tester.getCenter(cover('b')).dx),
    );

    final princeCover = find.descendant(
      of: source,
      matching: find.byType(BookCover),
    );
    expect(tester.widget<BookCover>(princeCover).illustration, isA<Image>());
    expect(
      (tester.widget<BookCover>(princeCover).illustration as Image).image,
      const AssetImage('assets/images/world-shelf-happy-prince.webp'),
    );

    await tester.tap(find.byTooltip('책장 정리'));
    await tester.pumpAndSettle();
    await tester.tap(source.hitTestable());
    await tester.pumpAndSettle();
    final moveLater = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == '뒤로 옮기기',
    );
    await tester.ensureVisible(moveLater);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(moveLater).onPressed, isNotNull);
    await tester.runAsync(() async {
      await tester.tap(moveLater.hitTestable());
      for (
        var frame = 0;
        frame < 100 && store.data.sourceBooks.single.placement?.order != 1;
        frame++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 20));
      }
    });
    await tester.pumpAndSettle();
    expect(store.data.sourceBooks.single.placement?.order, 1);
    expect(store.data.books.single.shelfPlacement?.order, 0);
    await tester.tap(find.byTooltip('책장').hitTestable());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('책장 검색'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('쓰는 책'));
    await tester.pumpAndSettle();
    expect(source, findsNothing);
    expect(cover('b'), findsOneWidget);
    await tester.tap(find.text('읽는 책'));
    await tester.pumpAndSettle();
    expect(cover('b'), findsNothing);
    expect(source, findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('shelf-title-search')),
      '오스카 와일드',
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('shelf-title-search')),
      'ㅇㅅㅋㅇㅇㄷ',
    );
    await tester.pumpAndSettle();
    expect(source, findsOneWidget);
    expect(cover('b'), findsNothing);
    await openEdition(tester, source, 'High above the city');
    await revealReaderControls(tester);
    await openReaderTools(tester);
    await tester.runAsync(() async {
      await tester.tap(find.text('책장에서 빼기'));
      for (
        var frame = 0;
        frame < 100 && store.data.sourceBooks.isNotEmpty;
        frame++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 20));
      }
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('full-work-page')), findsOneWidget);
    await tester.tap(find.byTooltip('책장').hitTestable());
    await tester.pumpAndSettle();
    expect(source, findsNothing);
    expect(store.data.sourceBooks, isEmpty);
    expect(store.data.activeBook!.originals.single.text, '먼저 담은 구절');
    expect(store.data.activePage!.text, '쓰던 글');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Android book selection preserves automatic shelf positions',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final initial = Library(
        books: [for (var i = 0; i < 7; i++) Book(id: 'b$i', title: '책 $i')],
        records: [
          for (var i = 0; i < 7; i++)
            WritingRecord(id: 'r$i', bookId: 'b$i', title: '글 $i'),
        ],
        pages: [
          for (var i = 0; i < 7; i++)
            WritingPage(id: 'p$i', recordId: 'r$i', number: 1),
        ],
        activePageId: 'p2',
      );
      final store = MemoryStore()..data = initial;
      final controller = LibraryController(store, initial);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListenableBuilder(
              listenable: controller,
              builder: (context, child) => Bookshelf(
                controller: controller,
                query: '',
                animateOpening: false,
                dailySlip: const SizedBox(height: 120, child: Text('오늘의 필사')),
                onOpen: (book) => controller.openBook(book.id),
              ),
            ),
          ),
        ),
      );
      final before = resolveShelfPlacements(initial);
      final bounds = {
        for (final id in ['b0', 'b1', 'b2', 'b3'])
          id: tester.getRect(cover(id)),
      };
      await tester.tap(cover('b0'));
      await tester.pumpAndSettle();
      expect(controller.library.activePageId, 'p0');
      expect(resolveShelfPlacements(controller.library), before);
      for (final entry in bounds.entries) {
        expect(tester.getRect(cover(entry.key)), entry.value);
      }
      expect(resolveShelfPlacements(store.data), before);
      await tester.tap(cover('b3'));
      await tester.pumpAndSettle();
      expect(controller.library.activePageId, 'p3');
      expect(resolveShelfPlacements(store.data), before);
      final restored = Library.decode(store.data.encode());
      expect(resolveShelfPlacements(restored), before);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets('A full shelf keeps a working book beside the daily slip', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final library = Library(
      books: [
        for (var index = 0; index < 6; index++)
          Book(
            id: 'book-$index',
            title: '필사 책 $index',
            shelfPlacement: (row: 1, order: index, display: ShelfDisplay.spine),
          ),
      ],
      records: const [
        WritingRecord(id: 'current', bookId: 'book-0', title: '쓰던 글'),
        WritingRecord(id: 'other', bookId: 'book-1', title: '읽던 글'),
        WritingRecord(id: 'loose', title: '책에 담기 전', keepWithoutBook: true),
      ],
      pages: const [
        WritingPage(id: 'page', recordId: 'current', number: 1),
        WritingPage(id: 'other-page', recordId: 'other', number: 1),
        WritingPage(id: 'loose-page', recordId: 'loose', number: 1),
      ],
      activePageId: 'page',
    );
    final controller = LibraryController(MemoryStore(), library);
    addTearDown(controller.dispose);
    String? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: controller,
            builder: (context, child) => Bookshelf(
              controller: controller,
              query: '',
              dailySlip: const SizedBox(height: 120, child: Text('오늘의 필사')),
              onOpen: (book) => opened = book.id,
            ),
          ),
        ),
      ),
    );
    final featured = find.byKey(const ValueKey('shelf-featured-book-0'));
    final writingLabel = find.text('쓰던 책');
    expect(featured, findsOneWidget);
    expect(writingLabel, findsOneWidget);
    expect(tester.getCenter(writingLabel).dx, tester.getCenter(featured).dx);
    expect(
      tester.getBottomLeft(writingLabel).dy,
      lessThan(tester.getTopLeft(featured).dy),
    );
    expect(
      tester.getTopLeft(featured).dy,
      lessThan(tester.getTopLeft(cover('book-0')).dy),
    );
    expect(
      tester.getCenter(featured).dx,
      lessThan(tester.getCenter(find.text('오늘의 필사')).dx),
    );
    await tester.tap(featured);
    expect(opened, 'book-0');
    expect(
      controller.library.books.first.shelfPlacement,
      library.books.first.shelfPlacement,
    );

    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    controller.openPage('other-page');
    await tester.pumpAndSettle();
    final next = find.byKey(const ValueKey('shelf-featured-book-1'));
    expect(next, findsOneWidget);
    expect(writingLabel, findsOneWidget);
    expect(tester.getCenter(writingLabel).dx, tester.getCenter(next).dx);

    controller.openPage('loose-page');
    await tester.pumpAndSettle();
    final fallback = find.byKey(const ValueKey('shelf-featured-book-5'));
    final myBook = find.text('내 책');
    expect(fallback, findsOneWidget);
    expect(writingLabel, findsNothing);
    expect(myBook, findsOneWidget);
    expect(tester.getCenter(myBook).dx, tester.getCenter(fallback).dx);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A cover already on the daily shelf gets one caption', (
    tester,
  ) async {
    const library = Library(
      books: [
        Book(
          id: 'book',
          title: '필사 노트',
          shelfPlacement: (row: 0, order: 0, display: ShelfDisplay.cover),
        ),
      ],
      records: [WritingRecord(id: 'record', bookId: 'book', title: '쓰던 글')],
      pages: [WritingPage(id: 'page', recordId: 'record', number: 1)],
      activePageId: 'page',
    );
    final controller = LibraryController(MemoryStore(), library);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Bookshelf(
            controller: controller,
            query: '',
            dailySlip: const SizedBox(height: 120, child: Text('오늘의 필사')),
            onOpen: (_) {},
          ),
        ),
      ),
    );
    expect(cover('book'), findsOneWidget);
    expect(find.byKey(const ValueKey('shelf-featured-book')), findsNothing);
    expect(find.text('쓰던 책'), findsOneWidget);
  });

  void expectWorksWordsOnWholeLines(WidgetTester tester) {
    for (final word in ['작품', '둘러보기']) {
      final label = find.descendant(of: openWorks, matching: find.text(word));
      final paragraph = tester.renderObject<RenderParagraph>(label);
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: word.length),
      );
      expect(boxes.map((box) => box.top).toSet(), hasLength(1));
    }
  }

  testWidgets('The works footer keeps words readable during shelf search', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 690);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final semantics = tester.ensureSemantics();
    final store = MemoryStore()
      ..data = const Library(
        books: [Book(id: 'b', title: '필사 노트')],
        records: [WritingRecord(id: 'r', bookId: 'b', title: '내 글')],
        pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: '창가의 책')],
        activePageId: 'p',
        writing: true,
      );
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await shelf(tester);
    expectWorksWordsOnWholeLines(tester);
    expect(find.bySemanticsLabel('작품 둘러보기'), findsOneWidget);

    await tester.tap(find.byTooltip('책장 검색'));
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('shelf-title-search'));
    for (final query in ['zzzz', '창가']) {
      await tester.enterText(search, query);
      await tester.pumpAndSettle();
      expectWorksWordsOnWholeLines(tester);
      expect(tester.getSize(openWorks).height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('작품 둘러보기'), findsOneWidget);
      expect(
        tester
            .getCenter(
              find.descendant(of: openWorks, matching: find.text('작품')),
            )
            .dy,
        closeTo(
          tester
              .getCenter(
                find.descendant(of: openWorks, matching: find.text('둘러보기')),
              )
              .dy,
          1,
        ),
      );
    }
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expectWorksWordsOnWholeLines(tester);
    await tester.tap(openWorks);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('source-catalog-query')), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('The footer chevron follows the shelf and shares the works row', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = MemoryStore()
      ..data = Library(
        books: [
          for (var row = 1; row <= 8; row++)
            Book(
              id: 'b$row',
              title: '노트 $row',
              shelfPlacement: (row: row, order: 0, display: ShelfDisplay.spine),
            ),
        ],
        records: const [WritingRecord(id: 'r', bookId: 'b1', title: '내 글')],
        pages: const [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            text: '쓰던 문장',
            base: 2,
            extent: 2,
          ),
        ],
        writing: true,
        activePageId: 'p',
      );
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await shelf(tester);

    const chevronKey = ValueKey('bookshelf-scroll-more');
    final chevron = find.byKey(chevronKey);
    final works = tester.getRect(openWorks);
    final arrow = tester.getRect(chevron);
    expectWorksWordsOnWholeLines(tester);
    expect(find.byTooltip('아래 책 더 보기'), findsOneWidget);
    expect(arrow.center.dx, closeTo(160, 1));
    expect(arrow.center.dy, closeTo(works.center.dy, 1));
    expect(arrow.width, greaterThanOrEqualTo(48));
    expect(arrow.height, greaterThanOrEqualTo(48));
    expect(arrow.right, lessThanOrEqualTo(works.left));

    final position = tester.state<ScrollableState>(scroll).position;
    final initial = position.pixels;
    await tester.tap(chevron);
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(initial));
    expect(store.data.activePageId, 'p');
    expect(store.data.activePage!.extent, 2);

    while (chevron.evaluate().isNotEmpty) {
      final previous = position.pixels;
      await tester.tap(chevron);
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(previous));
    }
    expect(position.extentAfter, lessThanOrEqualTo(25));
    expect(tester.getRect(openWorks), works);
    await tester.drag(scroll, const Offset(0, 280));
    await tester.pumpAndSettle();
    expect(chevron, findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('책장 검색'));
    await tester.pumpAndSettle();
    expect(chevron, findsNothing);
    await tester.tap(find.byTooltip('책장 검색 닫기'));
    await tester.pumpAndSettle();
    expect(chevron, findsOneWidget);

    tester.view.physicalSize = const Size(550, 2600);
    await tester.pumpAndSettle();
    expect(chevron, findsNothing);
  });

  testWidgets('Works opens from the footer and restores both shelves', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final store = MemoryStore()
      ..data = Library(
        books: [
          const Book(id: 'my-book', title: '내 기록'),
          for (var row = 1; row <= 12; row++)
            Book(
              id: 'book-$row',
              title: '기록 $row',
              shelfPlacement: (row: row, order: 0, display: ShelfDisplay.spine),
            ),
        ],
        records: const [
          WritingRecord(id: 'r', bookId: 'my-book', title: '쓰던 글'),
        ],
        pages: const [
          WritingPage(id: 'p', recordId: 'r', number: 1, text: '쓰던 글'),
        ],
        activePageId: 'p',
        writing: true,
      );
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await shelf(tester);
    final writes = store.writes;
    final route = ModalRoute.of(tester.element(openWorks));
    final footer = tester.getRect(openWorks);
    expect(footer.right, closeTo(370, 1));
    expect(footer.bottom, closeTo(832, 1));
    expect(footer.height, greaterThanOrEqualTo(48));
    expect(footer.top, greaterThanOrEqualTo(tester.getRect(scroll).bottom));
    await tester.drag(scroll, const Offset(0, -500));
    await tester.pumpAndSettle();
    final personalScroll = tester.state<ScrollableState>(scroll).position;
    final personalOffset = personalScroll.pixels;
    expect(personalOffset, greaterThan(0));
    expect(tester.getRect(openWorks), footer);
    await tester.tap(openWorks);
    await tester.pumpAndSettle();

    final query = find.byKey(const ValueKey('source-catalog-query'));
    final searchRect = tester.getRect(query);
    expect(searchRect.left, closeTo(16, 1));
    expect(searchRect.right, closeTo(374, 1));
    expect(searchRect.height, greaterThanOrEqualTo(48));
    expect(
      tester.getCenter(find.widgetWithText(ChoiceChip, '전체')).dy,
      closeTo(tester.getCenter(find.widgetWithText(ChoiceChip, '세계문학')).dy, 1),
    );
    expect(find.byTooltip('책장'), findsOneWidget);
    expect(ModalRoute.of(tester.element(query)), isNot(same(route)));
    final recommended = find.byKey(const ValueKey('recommended-works-shelf'));
    expect(tester.widget(recommended), isA<WalnutShelf>());
    expect(
      find.descendant(of: recommended, matching: find.byType(CatalogCover)),
      findsNWidgets(3),
    );
    expect(find.text('이번 주 추천 작품'), findsOneWidget);
    expect(find.text('모든 작품'), findsOneWidget);
    expect(find.byTooltip('책장 정리'), findsNothing);
    final catalog = find.byKey(const PageStorageKey('source-catalog-list'));
    await tester.drag(catalog, const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(tester.getRect(query), searchRect);
    final position = tester.widget<CustomScrollView>(catalog).controller!;
    final priorScroll = position.offset;
    expect(priorScroll, greaterThan(0));
    await tester.tap(find.byTooltip('책장'));
    await tester.pumpAndSettle();
    expect(ModalRoute.of(tester.element(openWorks)), same(route));
    expect(personalScroll.pixels, personalOffset);
    expect(tester.getRect(openWorks), footer);
    await tester.tap(openWorks);
    await tester.pumpAndSettle();
    final restoredPosition = tester
        .widget<CustomScrollView>(catalog)
        .controller!;
    expect(restoredPosition.offset, priorScroll);
    restoredPosition.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '세계문학'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('wikisource-work-1515')), findsNothing);
    await tester.enterText(query, '행복한 왕자');
    await tester.pumpAndSettle();
    await openEdition(
      tester,
      find.byKey(const ValueKey('world-happy-prince')),
      '도시 높은 곳',
    );
    await revealReaderControls(tester);
    await tester.tap(find.text('구절 긋기'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('원문 담기'));
    await tester.pumpAndSettle();
    final original = store.data.activeBook!.originals.single;
    expect(original.text, startsWith('도시 높은 곳'));
    expect(original.citation, contains('행복한 왕자'));
    expect(find.text('원문을 담았어요.'), findsOneWidget);
    expect(find.textContaining('도시 높은 곳'), findsOneWidget);
    await openReaderTools(tester);
    await openEdition(
      tester,
      find.byKey(const ValueKey('full-work-edition')),
      'High above the city',
    );

    await revealReaderControls(tester);
    await tester.tap(find.byTooltip('작품'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(query).controller?.text, '행복한 왕자');
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '세계문학'))
          .selected,
      isTrue,
    );
    await tester.enterText(query, '어린 왕자');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('world-the-little-prince')));
    await tester.pumpAndSettle();
    expect(find.text('한국어판 소장 정보'), findsOneWidget);
    expect(openWorks, findsNothing);
    await tester.tap(find.byTooltip('작품'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(query).controller!.text, '어린 왕자');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(personalScroll.pixels, personalOffset);
    expect(openWorks, findsOneWidget);
    await tester.tap(openWorks);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(query).controller!.text, '어린 왕자');
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '세계문학'))
          .selected,
      isTrue,
    );
    await tester.tap(find.byTooltip('책장'));
    await tester.pumpAndSettle();
    expect(store.data.activePageId, 'p');
    expect(store.writes, writes + 1);
  });

  testWidgets(
    'Works search releases the keyboard outside input and returns without refocusing',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        WritingHumanApp(store: MemoryStore()..data = blankBookLibrary),
      );
      await tester.pumpAndSettle();
      await tester.tap(editor);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      await shelf(tester);
      await tester.tap(openWorks);
      await tester.pumpAndSettle();
      final query = find.byKey(const ValueKey('source-catalog-query'));
      final input = tester.widget<TextField>(query);
      expect(input.focusNode!.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.enterText(query, '감자');
      await tester.pumpAndSettle();
      expect(input.focusNode!.hasFocus, isTrue);
      const composing = TextEditingValue(
        text: '감ㅈ',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 1, end: 2),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      await tester.tap(find.text('작품').first);
      await tester.pumpAndSettle();
      expect(input.focusNode!.hasFocus, isTrue);
      expect(input.controller!.value, composing);
      await tester.enterText(query, '감자');
      await tester.pumpAndSettle();
      await tester.tap(find.text('작품').first);
      await tester.pumpAndSettle();
      expect(input.focusNode!.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(input.controller!.text, '감자');
      await tester.enterText(query, '감자');
      await tester.pumpAndSettle();
      final work = find
          .byKey(const ValueKey('wikisource-work-1884'))
          .hitTestable();
      expect(work, findsOneWidget);
      await tester.tap(work);
      await tester.pumpAndSettle();
      expect(query, findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.tap(find.byTooltip('작품'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(query).focusNode!.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(tester.widget<TextField>(query).controller!.text, '감자');
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('Demian opens external edition links from its title and author', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final store = MemoryStore();
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await shelf(tester);
    await tester.tap(openWorks);
    await tester.pumpAndSettle();

    final query = find.byKey(const ValueKey('source-catalog-query'));
    final entry = find.byKey(const ValueKey('world-demian'));
    for (final text in ['데미안', '헤르만 헤세']) {
      await tester.enterText(query, text);
      await tester.pumpAndSettle();
      expect(entry.hitTestable(), findsOneWidget);
    }
    final before = store.data.encode();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.text('한국어판 소개').hitTestable(), findsOneWidget);
    expect(find.text('민음사 · 전영애 옮김'), findsOneWidget);
    expect(find.text('독일어 원문 읽기').hitTestable(), findsOneWidget);
    expect(find.byKey(const ValueKey('full-work-page')), findsNothing);
    await tester.tap(find.byTooltip('작품'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(query).controller!.text, '헤르만 헤세');
    expect(entry.hitTestable(), findsOneWidget);
    expect(store.data.encode(), before);
  });

  if (const bool.fromEnvironment('WRITING_HUMAN_KOREAN_DEMIAN') && !kIsWeb) {
    testWidgets(
      'The private Demian bundle opens the complete Korean edition',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        final edition = CatalogFullWork.translation('world-demian')!;
        final chapters = (await tester.runAsync(edition.load))!;
        expect(chapters, hasLength(9));
        expect(chapters.first.title, contains('머리말'));
        expect(chapters.last.paragraphs, isNotEmpty);
        expect(
          chapters.expand((chapter) => chapter.illustrations.values),
          hasLength(5),
        );

        final store = MemoryStore();
        await tester.pumpWidget(WritingHumanApp(store: store));
        await tester.pumpAndSettle();
        await shelf(tester);
        await tester.tap(openWorks);
        await tester.pumpAndSettle();
        final query = find.byKey(const ValueKey('source-catalog-query'));
        await tester.enterText(query, '데미안');
        await tester.pumpAndSettle();
        final entry = find.byKey(const ValueKey('world-demian'));
        final firstLine = chapters.first.paragraphs.first.split(' ').first;
        await openEdition(tester, entry.hitTestable(), firstLine);
        expect(find.byKey(const ValueKey('full-work-page')), findsOneWidget);

        await tester.tap(find.byTooltip('목차').hitTestable());
        await tester.pumpAndSettle();
        expect(find.text(chapters.last.title).hitTestable(), findsOneWidget);
        await tester.tap(find.text(chapters.last.title).hitTestable());
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('full-work-page')), findsOneWidget);

        final back = find.byTooltip('작품').hitTestable();
        if (back.evaluate().isEmpty) await revealReaderControls(tester);
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(query).controller!.text, '데미안');
      },
      variant: TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );
  }

  testWidgets(
    'Recent reading from disk opens the same edition without starting a new writing',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await preparePhotoStorage(tester);
      final book = shelfSourceEditions('wikisource-1508')!.initial;
      await tester.runAsync(() async {
        const bookmarks = CatalogBookmarkStore();
        await bookmarks.save(book.bookmarkKey, (
          chapter: 0,
          offset: 0,
          fontSize: 20,
        ));
        await bookmarks.saveRecentWork('wikisource-1508', book.bookmarkKey);
        expect((await bookmarks.loadRecentWork())?.workKey, 'wikisource-1508');
      });
      final store = MemoryStore();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await shelf(tester);
      final pages = store.data.pages.length;
      final resume = find.byKey(const ValueKey('resume-catalog-work'));
      await tester.runAsync(() async {
        await tester.tap(openWorks);
        for (var frame = 0; frame < 100 && resume.evaluate().isEmpty; frame++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump(const Duration(milliseconds: 30));
        }
      });
      await tester.pumpAndSettle();
      expect(resume, findsOneWidget);
      expect(
        find.descendant(of: resume, matching: find.text('진달래꽃')),
        findsOneWidget,
      );
      await openEdition(tester, resume, '나 보기가 역겨워');
      expect(find.byTooltip('읽기 도구').hitTestable(), findsNothing);
      expect(store.data.pages.length, pages);
      await revealReaderControls(tester);
      await openReaderTools(tester);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('full-work-font-size')))
            .data,
        '20',
      );
    },
    skip: kIsWeb,
  );

  testWidgets('The works shelf opens with its saved favorite at the front', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final store = MemoryStore();
    final first = find.byKey(const ValueKey('wikisource-work-1515'));
    final favorite = find.byKey(const ValueKey('wikisource-work-1866'));
    Future<void> openShelf() async {
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await shelf(tester);
      await tester.tap(openWorks);
      await tester.pumpAndSettle();
    }

    await openShelf();
    expect(
      tester.getCenter(favorite).dy,
      greaterThan(tester.getCenter(first).dy),
    );
    await tester.tap(find.byTooltip('작품 순서 바꾸기'));
    await tester.pumpAndSettle();
    expect(find.text('작품 순서'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('works-order-wikisource-1866')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('맨 앞으로'));
    await tester.pumpAndSettle();
    expect(store.data.worksShelfOrder, isEmpty);

    store.fail = true;
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();
    expect(store.data.worksShelfOrder, isEmpty);
    expect(find.text('다시 저장'), findsOneWidget);

    store.fail = false;
    await tester.tap(find.text('다시 저장'));
    await tester.pumpAndSettle();
    expect(store.data.worksShelfOrder.first, 'wikisource-1866');
    expect(store.data.sourceBooks, isEmpty);
    expect(tester.getCenter(favorite).dy, lessThan(tester.getCenter(first).dy));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await openShelf();
    expect(tester.getCenter(favorite).dy, lessThan(tester.getCenter(first).dy));
    await tester.tap(find.byTooltip('작품 순서 바꾸기'));
    await tester.pumpAndSettle();
    expect(find.text('작품 순서'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('works-order-wikisource-1866')),
      findsOneWidget,
    );

    final list = find.descendant(
      of: find.byType(ReorderableListView),
      matching: find.byType(Scrollable),
    );
    final distant = find.byKey(const ValueKey('works-order-world-don-quixote'));
    await tester.scrollUntilVisible(distant, 360, scrollable: list);
    await tester.pumpAndSettle();
    await tester.tap(distant);
    await tester.pumpAndSettle();
    final position = tester.state<ScrollableState>(list).position;
    final before = position.pixels;
    expect(before, greaterThan(500));
    await tester.tap(find.text('맨 앞으로'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 275));
    expect(position.pixels, inExclusiveRange(0, before));
    await tester.pumpAndSettle();
    expect(position.pixels, 0);
    expect(distant.hitTestable(), findsOneWidget);
    expect(store.data.worksShelfOrder.first, 'wikisource-1866');
  });

  testWidgets('Works move between shelves and undo expires', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final store = MemoryStore();
    final first = find.byKey(const ValueKey('wikisource-work-1515'));
    final favorite = find.byKey(const ValueKey('wikisource-work-1866'));
    final marker = find.byKey(const ValueKey('shelf-insertion-marker'));
    final undo = find.text('되돌리기');
    Future<void> openShelf() async {
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await shelf(tester);
      await tester.tap(openWorks);
      await tester.pumpAndSettle();
    }

    Future<void> moveToFront() async {
      final destination = tester.getRect(first);
      expect(tester.getCenter(favorite).dy, greaterThan(destination.center.dy));
      final drag = await tester.startGesture(tester.getCenter(favorite));
      await tester.pump(const Duration(milliseconds: 600));
      await drag.moveTo(Offset(destination.center.dx, destination.top + 6));
      await tester.pump();
      expect(marker, findsOneWidget);
      expect(store.data.worksShelfOrder, isEmpty);
      await drag.up();
      await tester.pumpAndSettle();
    }

    await openShelf();
    await moveToFront();
    expect(store.data.worksShelfOrder.first, 'wikisource-1866');
    expect(find.text('작품을 옮겼어요'), findsOneWidget);
    expect(tester.widget<SnackBar>(find.byType(SnackBar)).persist, isFalse);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(store.data.worksShelfOrder, isEmpty);

    await moveToFront();
    expect(undo, findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(undo, findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await openShelf();
    expect(store.data.worksShelfOrder.first, 'wikisource-1866');
    expect(tester.getCenter(favorite).dy, lessThan(tester.getCenter(first).dy));
  });

  testWidgets('The narrow works shelf reads poems and saves to a first book', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = MemoryStore();
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await shelf(tester);
    expect(tester.getSize(openWorks).shortestSide, greaterThanOrEqualTo(48));
    await tester.tap(openWorks);
    await tester.pumpAndSettle();
    final query = find.byKey(const ValueKey('source-catalog-query'));
    expect(find.byTooltip('책장'), findsOneWidget);
    expect(tester.getSize(query).width, closeTo(288, 1));
    expect(tester.getSize(query).height, greaterThanOrEqualTo(48));
    final firstShelf = find.byKey(const ValueKey('recommended-works-shelf'));
    expect(
      find.descendant(of: firstShelf, matching: find.byType(CatalogCover)),
      findsNWidgets(3),
    );
    await tester.enterText(query, '빼앗긴 들에도 봄은 오는가');
    await tester.pumpAndSettle();
    final longerTitle = find.byKey(const ValueKey('wikisource-work-3044'));
    final titleText = find.descendant(
      of: longerTitle,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.semanticsLabel ?? widget.data) == '빼앗긴 들에도 봄은 오는가',
      ),
    );
    expect(titleText, findsOneWidget);
    expect(
      tester
          .renderObject<RenderParagraph>(
            find.descendant(of: titleText, matching: find.byType(RichText)),
          )
          .didExceedMaxLines,
      isFalse,
    );
    final longTitleArtwork = find.descendant(
      of: longerTitle,
      matching: artwork,
    );
    expect(longTitleArtwork, findsOneWidget);
    expect(
      tester.widget<Image>(longTitleArtwork).image,
      const AssetImage('assets/images/catalog-work-430592.webp'),
    );
    await tester.enterText(query, '진달래꽃');
    await tester.pumpAndSettle();
    await openEdition(
      tester,
      find.byKey(const ValueKey('wikisource-work-1508')),
      '나 보기가 역겨워',
    );
    await revealReaderControls(tester);
    await openReaderTools(tester);
    final size = find.byKey(const ValueKey('full-work-font-size'));
    final before = int.parse(tester.widget<Text>(size).data!);
    final bigger = find.byTooltip('글자 크게');
    expect(tester.getSize(bigger), const Size(48, 48));
    await tester.tap(bigger);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(size).data, '${before + 2}');
    await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
    await tester.pumpAndSettle();
    expect(find.textContaining('나 보기가 역겨워'), findsOneWidget);
    await tester.tap(find.text('구절 긋기'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    final save = find.widgetWithText(TextButton, '원문 담기');
    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(save, findsOneWidget);
    expect(store.data.books, isEmpty);

    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.enterText(find.byType(TextFormField).first, '모은 구절');
    await tester.tap(find.text('책 만들고 담기'));
    await tester.pumpAndSettle();
    expect(store.data.books.single.title, '모은 구절');
    expect(
      store.data.books.single.originals.single.text,
      startsWith('나 보기가 역겨워'),
    );
    expect(store.data.records, isEmpty);
    expect(find.textContaining('나 보기가 역겨워'), findsOneWidget);
    await tester.tap(find.text('구절 긋기'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('필사하기'));
      for (var frame = 0; frame < 50 && editor.evaluate().isEmpty; frame++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 30));
      }
    });
    await tester.pumpAndSettle();
    expect(editor, findsOneWidget);
    expect(openWorks, findsNothing);
    expect(store.data.records, isEmpty);
    await tester.enterText(editor, '나 보기가 역겨워');
    await tester.pumpAndSettle();
    final source = store.data.activeRecord!.originals.single;
    expect(source.text, startsWith('나 보기가 역겨워'));
    expect(source.citation, contains('김소월'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('A book leaves its shelf before returning to its paper', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    if (kIsWeb) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    final store = MemoryStore()
      ..data = const Library(
        books: [
          Book(
            id: 'face',
            title: '표지 노트',
            shelfPlacement: (row: 1, order: 0, display: ShelfDisplay.cover),
          ),
          Book(
            id: 'spine',
            title: '책등 노트',
            shelfPlacement: (row: 1, order: 1, display: ShelfDisplay.spine),
          ),
          Book(
            id: 'stack',
            title: '눕힌 노트',
            shelfPlacement: (row: 1, order: 2, display: ShelfDisplay.stack),
          ),
        ],
        records: [WritingRecord(id: 'r', bookId: 'face', title: '쓰던 글')],
        pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: '전에 쓴 글')],
        activePageId: 'p',
        writing: true,
      );
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await shelf(tester);
    final writes = store.writes;
    for (final id in ['face', 'spine', 'stack']) {
      final contents = find.byKey(ValueKey('book-contents-$id'));
      final lifted = find.byKey(ValueKey('shelf-lifted-$id'));
      final neighbor = cover(id == 'face' ? 'spine' : 'face');
      await tester.ensureVisible(cover(id));
      await tester.pumpAndSettle();
      final origin = tester.getRect(cover(id));
      final neighborOrigin = tester.getTopLeft(neighbor);
      if (kIsWeb && id == 'spine') {
        final semantics = tester.ensureSemantics();
        try {
          await tester.pump();
          final node = tester.getSemantics(cover(id));
          node.owner!.performAction(node.id, SemanticsAction.tap);
        } finally {
          semantics.dispose();
        }
      } else {
        await tester.tap(cover(id));
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      expect(lifted, findsOneWidget);
      final midway = tester.getRect(lifted);
      expect(midway.center.dy, lessThan(origin.center.dy));
      expect(midway.center.dx, closeTo(origin.center.dx, .001));
      expect(midway.width, greaterThan(origin.width));
      expect(
        find.descendant(of: lifted, matching: find.byType(ClipRect)),
        findsWidgets,
      );
      expect(
        midway.width / midway.height,
        closeTo(origin.width / origin.height, .001),
      );
      expect(tester.getTopLeft(neighbor), neighborOrigin);
      expect(contents, findsNothing);
      await tester.pump(const Duration(milliseconds: 110));
      final pulled = tester.getRect(lifted);
      expect(pulled.width, lessThanOrEqualTo(origin.width + 4.01));
      await tester.pump(const Duration(milliseconds: 24));
      expect(tester.getRect(lifted), pulled);
      expect(contents, findsNothing);
      await tester.pumpAndSettle();
      expect(contents, findsNothing);
      expect(lifted, findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('writing-title'))).data,
        {'face': '표지 노트', 'spine': '책등 노트', 'stack': '눕힌 노트'}[id],
      );
      await shelf(tester);
    }
    expect(store.data.activePageId, 'p');
    expect(store.writes, writes);

    await tester.tap(cover('face'));
    await tester.pump();
    await tester.tap(find.byTooltip('책장 검색'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('shelf-title-search')), findsOneWidget);
    expect(find.byKey(const ValueKey('book-contents-face')), findsNothing);
  });

  testWidgets('Reduced motion resumes the paper without a shelf transition', (
    tester,
  ) async {
    final store = MemoryStore()
      ..data = const Library(
        books: [Book(id: 'a', title: '한 권')],
        records: [WritingRecord(id: 'r', bookId: 'a', title: '필사')],
        pages: [WritingPage(id: 'p', recordId: 'r', number: 1)],
        activePageId: 'p',
        writing: true,
      );
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await shelf(tester);
    await tester.tap(cover('a'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('shelf-lifted-a')), findsNothing);
    expect(find.byKey(const ValueKey('book-contents-a')), findsNothing);
    expect(editor, findsOneWidget);
  });

  testWidgets(
    'Opening covers preserves the last writing position of each book',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final store = MemoryStore()
        ..data = const Library(
          books: [
            Book(id: 'a', title: '첫 노트'),
            Book(id: 'b', title: '다른 노트'),
          ],
          records: [
            WritingRecord(id: 'a1', bookId: 'a', title: '필사'),
            WritingRecord(id: 'b1', bookId: 'b', title: '필사'),
          ],
          pages: [
            WritingPage(id: 'one', recordId: 'a1', number: 1, text: '첫 쪽'),
            WritingPage(
              id: 'two',
              recordId: 'a1',
              number: 2,
              text: '둘째 쪽',
              base: 1,
              extent: 3,
            ),
            WritingPage(id: 'other', recordId: 'b1', number: 1, text: '다른 글'),
          ],
          activePageId: 'two',
          writing: true,
          style: WritingStyle(pageMotion: false),
        );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();

      await shelf(tester);
      final writes = store.writes;
      await tester.tap(cover('a'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('book-contents-a')), findsNothing);
      expect(store.data.activePageId, 'two');
      expect(store.writes, writes);
      final title = tester.getSemantics(contentsEntry).getSemanticsData();
      semantics.dispose();
      expect(title.flagsCollection.isButton, isTrue);
      expect(title.label, '첫 노트 목차');

      await shelf(tester);
      await tester.scrollUntilVisible(cover('b'), 200, scrollable: scroll);
      await Scrollable.ensureVisible(tester.element(cover('b')), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(cover('b'));
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'other');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      store.data = Library.decode(store.data.encode());
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();

      await shelf(tester);
      await tester.scrollUntilVisible(cover('a'), 200, scrollable: scroll);
      await Scrollable.ensureVisible(tester.element(cover('a')), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(cover('a'));
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'two');
      final input = tester.widget<TextField>(editor).controller!;
      expect(input.text, '둘째 쪽');
      expect(
        input.selection,
        const TextSelection(baseOffset: 1, extentOffset: 3),
      );
      expect(store.data.pages.length, 3);
    },
  );

  testWidgets(
    'Contents show volume page numbers and open each record at its start',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore()
        ..data = const Library(
          books: [Book(id: 'book', title: '한 권')],
          records: [
            WritingRecord(id: 'a', bookId: 'book', title: '첫 기록'),
            WritingRecord(id: 'b', bookId: 'book', title: '둘째 기록'),
            WritingRecord(id: 'other', title: '책 밖의 기록'),
          ],
          pages: [
            WritingPage(id: 'a2', recordId: 'a', number: 2),
            WritingPage(id: 'b2', recordId: 'b', number: 2),
            WritingPage(id: 'a1', recordId: 'a', number: 1),
            WritingPage(id: 'outside', recordId: 'other', number: 1),
            WritingPage(id: 'b1', recordId: 'b', number: 1, text: '둘째 기록 첫 쪽'),
          ],
          activePageId: 'b2',
          writing: true,
          style: WritingStyle(pageMotion: false),
        );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await shelf(tester);
      expect(find.text('목차'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('shelf-book-book')));
      await tester.pumpAndSettle();
      await tester.tap(contentsEntry);
      await tester.pumpAndSettle();
      expect(find.text('2편 · 4쪽'), findsOneWidget);
      expect(find.text('이어서 쓰기 · 4쪽'), findsOneWidget);
      await tester.tap(find.text('이어서 쓰기 · 4쪽'));
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'b2');
      expect(store.data.pages, hasLength(5));

      await shelf(tester);
      expect(find.text('목차'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('shelf-book-book')));
      await tester.pumpAndSettle();
      await tester.tap(contentsEntry);
      await tester.pumpAndSettle();
      final firstNumber = find.byKey(const ValueKey('contents-page-a'));
      final secondNumber = find.byKey(const ValueKey('contents-page-b'));
      expect(tester.widget<Text>(firstNumber).data, '1');
      expect(tester.widget<Text>(secondNumber).data, '3');
      expect(
        tester.getTopRight(firstNumber).dx,
        tester.getTopRight(secondNumber).dx,
      );
      expect(
        tester.getTopLeft(firstNumber).dy,
        lessThan(tester.getTopLeft(secondNumber).dy),
      );
      expect(find.text('책 밖의 기록'), findsNothing);

      final bookmark = find.descendant(
        of: find.byKey(const ValueKey('contents-record-b')),
        matching: find.byType(RibbonBookmark),
      );
      expect(bookmark, findsOneWidget);
      expect(tester.getSize(bookmark), const Size(13, 32));
      expect(tester.widget<RibbonBookmark>(bookmark).choice.variant, 1);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('contents-record-a')),
          matching: find.byType(RibbonBookmark),
        ),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey('contents-record-b')));
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'b1');
      expect(tester.widget<TextField>(editor).controller!.text, '둘째 기록 첫 쪽');
      final pageNumber = find.byKey(const ValueKey('page-number'));
      expect(
        find.descendant(of: pageNumber, matching: find.text('3')),
        findsOneWidget,
      );
      expect(tester.getCenter(pageNumber).dx, closeTo(195, .5));

      await shelf(tester);
      expect(find.text('목차'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('shelf-book-book')));
      await tester.pumpAndSettle();
      await tester.tap(contentsEntry);
      await tester.pumpAndSettle();
      await tester.tap(find.text('새 글'));
      await tester.pumpAndSettle();
      expect(store.data.records, hasLength(3));
      await tester.enterText(editor, '목차에서 시작한 새 글');
      await tester.pumpAndSettle();
      expect(store.data.records, hasLength(4));
      expect(store.data.activeRecord!.bookId, 'book');
      expect(store.data.activePage!.number, 1);
      expect(
        store.data.pages.firstWhere((page) => page.id == 'b1').text,
        '둘째 기록 첫 쪽',
      );
    },
  );

  testWidgets(
    'Legacy writing opens in an ordinary book and keeps the same record',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final store = MemoryStore()
        ..data = const Library(
          books: [
            Book(id: 'book', title: '책에 묶인 글'),
            Book(
              id: LibraryController.legacyNotebookId,
              title: '연습장',
              paperIndex: 2,
              originals: [RegisteredOriginal('source', '담아 둔 원문')],
            ),
          ],
          records: [
            WritingRecord(id: 'a', title: '첫 낱장'),
            WritingRecord(id: 'b', title: '둘째 낱장'),
            WritingRecord(id: 'bound', bookId: 'book', title: '묶인 기록'),
          ],
          pages: [
            WritingPage(id: 'a1', recordId: 'a', number: 1, text: '첫 문장\n둘째 줄'),
            WritingPage(id: 'a2', recordId: 'a', number: 2),
            WritingPage(id: 'b1', recordId: 'b', number: 1),
            WritingPage(id: 'inside', recordId: 'bound', number: 1),
          ],
          activePageId: 'inside',
          writing: true,
          style: WritingStyle(pageMotion: false),
        );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await shelf(tester);
      final id = LibraryController.legacyNotebookId;
      final practiceCover = find.byKey(ValueKey('shelf-book-$id'));
      expect(practiceCover, findsOneWidget);
      expect(
        find.descendant(of: practiceCover, matching: find.byType(BookCover)),
        findsOneWidget,
      );
      expect(store.writes, 2);
      await tester.tap(practiceCover);
      await tester.pumpAndSettle();

      expect(find.text('이전 필사'), findsOneWidget);
      expect(find.text('목차'), findsNothing);
      await tester.tap(contentsEntry);
      await tester.pumpAndSettle();
      expect(find.text('새 글'), findsOneWidget);
      expect(find.byKey(const ValueKey('contents-record-b')), findsOneWidget);
      expect(find.byKey(const ValueKey('contents-record-bound')), findsNothing);
      expect(store.data.books.map((book) => book.id), ['book', id]);
      expect(store.data.records.map((record) => record.bookId), [
        id,
        id,
        'book',
      ]);
      expect(store.data.pages.first.text, '첫 문장\n둘째 줄');
      expect(store.data.books.last.paperIndex, 2);
      expect(store.data.books.last.originals.single.text, '담아 둔 원문');
      await tester.tap(find.byKey(const ValueKey('contents-record-a')));
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'a1');
      expect(store.data.activeRecord!.bookId, id);

      final heading = find.byKey(const ValueKey('writing-title'));
      expect(tester.widget<Text>(heading).data, '이전 필사');
      await tester.tap(find.byKey(const ValueKey('page-number')));
      await tester.pumpAndSettle();
      final move = find.text('다른 책으로 옮기기');
      await tester.ensureVisible(move);
      await tester.tap(move);
      await tester.pumpAndSettle();
      await tester.tap(find.text('책에 묶인 글').last);
      await tester.pumpAndSettle();
      expect(store.data.activeRecord!.bookId, 'book');

      await shelf(tester);
      await tester.tap(practiceCover);
      await tester.pumpAndSettle();
      await tester.tap(contentsEntry);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('contents-record-a')), findsNothing);
      expect(find.text('새 글'), findsOneWidget);
      expect(store.data.records, hasLength(3));
      expect(store.data.books.map((book) => book.id), ['book', id]);
      expect(store.data.activeRecord!.bookId, id);
    },
  );

  testWidgets(
    'A deliberate hold moves a book between shelves and can be undone',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      const source = (row: 1, order: 1, display: ShelfDisplay.cover);
      const page = WritingPage(
        id: 'p',
        recordId: 'r',
        number: 1,
        text: '계속 쓰던 문장',
        base: 3,
        extent: 3,
      );
      final store = MemoryStore()
        ..data = Library(
          books: [
            Book(
              id: 'a',
              title: '연습장',
              shelfPlacement: (row: 1, order: 0, display: ShelfDisplay.cover),
            ),
            Book(id: 'b', title: '옮길 책', shelfPlacement: source),
            Book(
              id: 'c',
              title: '먼저 읽는 책',
              shelfPlacement: (row: 2, order: 0, display: ShelfDisplay.cover),
            ),
            Book(
              id: 'd',
              title: '나의 노트',
              shelfPlacement: (row: 2, order: 1, display: ShelfDisplay.cover),
            ),
            Book(
              id: 'e',
              title: '아래쪽 책',
              shelfPlacement: (row: 6, order: 0, display: ShelfDisplay.cover),
            ),
            for (final row in [3, 4, 5, 7, 8, 9, 10, 11, 12])
              Book(
                id: 'shelf-$row',
                title: '선반 $row',
                shelfPlacement: (
                  row: row,
                  order: 0,
                  display: ShelfDisplay.cover,
                ),
              ),
            Book(
              id: 'f',
              title: '마지막 선반',
              shelfPlacement: const (
                row: 13,
                order: 0,
                display: ShelfDisplay.cover,
              ),
            ),
          ],
          records: [WritingRecord(id: 'r', bookId: 'a', title: '필사')],
          pages: [page],
          activePageId: 'p',
          writing: true,
          style: WritingStyle(pageMotion: false),
        );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await shelf(tester);

      ShelfPlacement? placement(String id) =>
          store.data.books.singleWhere((book) => book.id == id).shelfPlacement;
      final marker = find.byKey(const ValueKey('shelf-insertion-marker'));
      final scrollPosition = tester.state<ScrollableState>(scroll).position;
      await tester.drag(cover('b'), const Offset(0, -145));
      await tester.pumpAndSettle();
      expect(scrollPosition.pixels, greaterThan(0));
      expect(marker, findsNothing);
      expect(placement('b'), source);
      scrollPosition.jumpTo(0);
      await tester.pumpAndSettle();

      final stationary = await tester.startGesture(
        tester.getCenter(cover('b')),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await stationary.up();
      await tester.pumpAndSettle();
      expect(placement('b'), source);

      final attempted = await tester.startGesture(tester.getCenter(cover('b')));
      await tester.pump(const Duration(milliseconds: 600));
      final shelfViewport = tester.getRect(
        find.byKey(const ValueKey('bookshelf-scroll')),
      );
      await attempted.moveTo(
        Offset(shelfViewport.center.dx, shelfViewport.bottom - 3),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(scrollPosition.pixels, greaterThan(0));
      await attempted.cancel();
      await tester.pumpAndSettle();
      expect(marker, findsNothing);
      expect(placement('b'), source);
      scrollPosition.jumpTo(0);
      await tester.pumpAndSettle();

      final destination = tester.getRect(cover('d'));
      final gesture = await tester.startGesture(tester.getCenter(cover('b')));
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.moveTo(
        Offset(destination.left + 10, destination.center.dy),
      );
      await tester.pump();
      expect(marker, findsOneWidget);
      expect(placement('b'), source);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(placement('b'), (row: 2, order: 1, display: ShelfDisplay.cover));
      expect(placement('d'), (row: 2, order: 2, display: ShelfDisplay.cover));
      expect(store.data.activePage!.toJson(), page.toJson());
      expect(find.text('책을 옮겼어요'), findsOneWidget);
      await tester.tap(find.text('되돌리기'));
      await tester.pumpAndSettle();
      expect(placement('b'), source);
      expect(placement('d')!.order, 1);

      await tester.scrollUntilVisible(cover('f'), 400, scrollable: scroll);
      await tester.pumpAndSettle();
      final dragFromBottom = await tester.startGesture(
        tester.getCenter(cover('f')),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await dragFromBottom.moveTo(
        Offset(shelfViewport.center.dx, shelfViewport.top - 40),
      );
      await tester.pump();
      final bottomOffset = scrollPosition.pixels;
      expect(bottomOffset, greaterThan(shelfViewport.height));
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        scrollPosition.pixels,
        inExclusiveRange(bottomOffset - 20, bottomOffset),
      );
      for (var frame = 0; frame < 240 && scrollPosition.pixels > 0; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(scrollPosition.pixels, 0);
      expect(placement('f')!.row, 13);
      final first = tester.getRect(cover('a').hitTestable().last);
      await dragFromBottom.moveTo(Offset(first.left + 8, first.center.dy));
      await tester.pump();
      expect(marker, findsOneWidget);
      await dragFromBottom.up();
      await tester.pumpAndSettle();
      expect(placement('f'), (row: 1, order: 0, display: ShelfDisplay.cover));
      await tester.tap(find.text('되돌리기'));
      await tester.pumpAndSettle();
      expect(placement('f')!.row, 13);
      expect(store.data.activePage!.toJson(), page.toJson());

      await tester.tap(find.byTooltip('책장 정리'));
      await tester.pumpAndSettle();
      await tester.tap(cover('b').hitTestable());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('놓을 자리 고르기'));
      await tester.tap(find.text('놓을 자리 고르기').hitTestable());
      await tester.pumpAndSettle();
      final target = tester.getRect(cover('c').hitTestable());
      await tester.tapAt(Offset(target.left + 10, target.center.dy));
      await tester.pumpAndSettle();
      expect(placement('b'), (row: 2, order: 0, display: ShelfDisplay.cover));
      expect(find.text('책 사이 또는 선반 끝을 눌러 주세요.'), findsNothing);
      expect(find.text('되돌리기'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text('되돌리기'), findsNothing);
      expect(store.data.activePage!.toJson(), page.toJson());
    },
  );

  testWidgets(
    'Book arrangement saves the shelf and display and retries a failed save',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final store = MemoryStore()
        ..data = const Library(
          books: [
            Book(id: 'a', title: '두고 읽는 책'),
            Book(id: 'b', title: '옮길 책'),
          ],
          records: [WritingRecord(id: 'r', bookId: 'a', title: '필사')],
          pages: [
            WritingPage(id: 'p', recordId: 'r', number: 1, text: '쓰던 문장'),
          ],
          activePageId: 'p',
          writing: true,
        );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await shelf(tester);
      await tester.tap(find.byTooltip('책장 정리'));
      await tester.pumpAndSettle();
      await tester.tap(cover('b'));
      await tester.pumpAndSettle();

      store.fail = true;
      await tester.tap(find.text('눕혀 놓기').hitTestable());
      await tester.pumpAndSettle();
      expect(store.data.books.last.shelfPlacement, isNull);
      expect(find.text('책장 배치를 저장하지 못했어요.'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('책장 정리'), findsOneWidget);

      store.fail = false;
      await tester.tap(find.text('다시 저장').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shelf-destination')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('새 선반').hitTestable());
      await tester.pumpAndSettle();
      final saved = store.data.books.singleWhere((book) => book.id == 'b');
      expect(saved.shelfPlacement, (
        row: 2,
        order: 0,
        display: ShelfDisplay.stack,
      ));
      expect(store.data.activePage!.text, '쓰던 문장');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('책장 정리'), findsNothing);
      await tester.scrollUntilVisible(cover('b'), 175, scrollable: scroll);
      await Scrollable.ensureVisible(tester.element(cover('b')), alignment: .5);
      await tester.pumpAndSettle();
      expect(tester.getSize(cover('b')).height, 48);
      await tester.tap(cover('b'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('book-contents-b')), findsNothing);
      expect(find.widgetWithText(TextButton, '옮길 책'), findsOneWidget);
      expect(editor, findsOneWidget);
      expect(store.data.activePageId, 'p');
    },
  );

  testWidgets('A full shelf scrolls in rows and searches book titles', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final store = MemoryStore()
      ..data = Library(
        books: [for (var i = 1; i <= 16; i++) Book(id: 'b$i', title: '노트 $i')],
        records: const [WritingRecord(id: 'r', bookId: 'b1', title: '필사')],
        pages: const [WritingPage(id: 'p', recordId: 'r', number: 1)],
        activePageId: 'p',
        writing: true,
      );
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await shelf(tester);
    expect(find.text('이어 쓰기'), findsNothing);
    await tester.tap(cover('b1'));
    await tester.pumpAndSettle();
    expect(cover('b1'), findsNothing);
    expect(store.data.activePageId, 'p');
    expect(find.byKey(const ValueKey('book-contents-b1')), findsNothing);
    expect(editor, findsOneWidget);
    await shelf(tester);
    expect(find.text('최근 책'), findsNothing);
    expect(find.text('다른 책'), findsNothing);
    expect(
      tester.getTopLeft(cover('b2')).dy,
      greaterThan(tester.getTopLeft(cover('b1')).dy),
    );
    expect(
      tester.getTopLeft(cover('b3')).dy,
      tester.getTopLeft(cover('b2')).dy,
    );
    expect(tester.getSize(cover('b2')).width, greaterThanOrEqualTo(48));
    await tester.scrollUntilVisible(cover('b16'), 235, scrollable: scroll);
    expect(cover('b16'), findsOneWidget);
    await tester.tap(find.byTooltip('책장 검색'));
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('shelf-title-search'));
    expect(find.bySemanticsIdentifier('writing-page-body'), findsNothing);
    final editable = find.descendant(
      of: search,
      matching: find.byType(EditableText),
    );
    final input = tester.widget<EditableText>(editable);
    final searchTop = tester.getTopLeft(search).dy;
    final composing = TextEditingValue(
      text: '노',
      selection: const TextSelection.collapsed(offset: 1),
      composing: const TextRange(start: 0, end: 1),
    );
    tester.testTextInput.updateEditingValue(composing);
    await tester.pumpAndSettle();
    addTearDown(tester.view.resetViewInsets);
    for (final inset in [280.0, 0.0, 280.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(editable).focusNode, input.focusNode);
      expect(input.focusNode.hasFocus, isTrue);
      expect(input.controller.value, composing);
      expect(tester.getTopLeft(search).dy, closeTo(searchTop, 1));
    }
    tester.view.resetViewInsets();
    await tester.enterText(search, ' 노트 16 ');
    await tester.pumpAndSettle();
    expect(cover('b1'), findsNothing);
    expect(cover('b16'), findsOneWidget);
    await tester.tap(find.byTooltip('책장 검색 닫기'));
    await tester.pumpAndSettle();
    expect(cover('b16'), findsOneWidget);
    expect(find.text('검색 결과'), findsNothing);
    expect(store.writes, 0);
    await tester.tap(find.byTooltip('책장 검색'));
    await tester.pumpAndSettle();
    await tester.enterText(search, '노트 1');
    await tester.pumpAndSettle();
    final candidates = find.byKey(const ValueKey('search-completions'));
    final title = find.descendant(of: candidates, matching: find.text('10'));
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, '노트 10');
    expect(candidates, findsNothing);
    expect(cover('b10'), findsOneWidget);
    await tester.enterText(search, '노트 16');
    await tester.pumpAndSettle();
    await tester.tap(cover('b16'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bookshelf-scroll')), findsNothing);
    expect(find.byKey(const ValueKey('book-contents-b16')), findsNothing);
    expect(find.widgetWithText(TextButton, '노트 16'), findsOneWidget);
    expect(editor, findsOneWidget);
    expect(store.data.books.length, 16);
    expect(store.data.pages.length, 1);
  });
}
