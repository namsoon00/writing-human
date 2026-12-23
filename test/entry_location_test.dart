import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/entry_location.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/ui/book_appearance.dart';
import 'package:writing_human/ui/book_details.dart';
import 'package:writing_human/ui/paper.dart';
import 'package:writing_human/ui/reading_details.dart';
import 'book_details_test.dart' show specimen;
import 'widget_test.dart' show MemoryStore;

void main() {
  test(
    'Legacy demo links become normal URLs without changing the record origin',
    () {
      for (final mode in ['reference', 'typeface']) {
        final old = Uri.parse(
          'https://namsoon00.github.io/writing-human/?demo=$mode',
        );
        final next = normalEntryLocation(old);
        expect(next.toString(), 'https://namsoon00.github.io/writing-human/');
        expect(next.origin, old.origin);
      }
      final old = Uri.parse(
        'https://namsoon00.github.io/writing-human/?tag=1&demo=reference&tag=2&paper=warm#page-2',
      );
      final next = normalEntryLocation(old);
      expect(next.queryParametersAll, {
        'tag': ['1', '2'],
        'paper': ['warm'],
      });
      expect(next.fragment, 'page-2');
      expect(next.path, old.path);
      expect(next.origin, old.origin);
      final normal = Uri.parse(
        'https://namsoon00.github.io/writing-human/?paper=warm',
      );
      expect(normalEntryLocation(normal), same(normal));
      expect(
        normalEntryLocation(
          Uri.parse('https://example.test/a%3Fb?demo=reference#note?tab'),
        ).toString(),
        'https://example.test/a%3Fb#note?tab',
      );
    },
  );

  testWidgets(
    'The first shelf offers a daily passage and only saves typed text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();

      expect(find.text('오늘의 필사'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
      await tester.pumpAndSettle();
      final passage = find.byKey(const ValueKey('daily-shelf-passage'));
      expect(passage.hitTestable(), findsOneWidget);
      final next = tester.widget<Text>(passage).data!;
      expect(next, isNotEmpty);
      expect(store.writes, 0);

      final field = find.byKey(const ValueKey('page-text'));
      expect(field, findsNothing);
      await tester.tap(find.byKey(const ValueKey('daily-transcription-write')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('daily-preview-write')));
      await tester.pumpAndSettle();
      final input = tester.widget<TextField>(field).controller!;
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      expect(find.byKey(const ValueKey('transcription-guide')), findsOneWidget);
      expect(input.text, isEmpty);
      expect(find.byType(TextFormField), findsNothing);
      expect(store.data.books, isEmpty);
      expect(store.data.records, isEmpty);

      const typed = '한 줄';
      await tester.enterText(field, typed);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller, same(input));
      expect(store.data.pages.single.text, typed);
      expect(store.data.activeRecord!.bookId, isNull);
      expect(store.data.activeRecord!.originals.single.text, next);
      expect(
        store.data.activePage!.guidedOriginalId,
        store.data.activeRecord!.originals.single.id,
      );
      expect(
        find.byKey(const ValueKey('daily-transcription-note')),
        findsNothing,
      );
    },
  );

  testWidgets('Start free writing by creating a book', (tester) async {
    final store = MemoryStore();
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();

    final editor = find.byKey(const ValueKey('page-text'));
    expect(editor, findsNothing);
    await tester.tap(find.text('책장'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 책'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(store.writes, 0);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('책장'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 책'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, '책 이름'), '첫 노트');
    await tester.tap(find.text('책 만들고 쓰기'));
    await tester.pumpAndSettle();
    await tester.enterText(editor, '내 첫 글');
    await tester.pumpAndSettle();
    expect(store.data.pages.single.text, '내 첫 글');
    expect(store.data.activeRecord?.bookId, store.data.books.single.id);
    expect(store.data.activeBook?.title, '첫 노트');
  });

  testWidgets('An empty shelf offers a new book and has no practice notebook', (
    tester,
  ) async {
    final store = MemoryStore();
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('책장'));
    await tester.pumpAndSettle();
    expect(find.text('새 책'), findsOneWidget);
    expect(find.text('연습장'), findsNothing);
    expect(find.text('새 글'), findsNothing);
    expect(store.writes, 0);
    expect(store.data.records, isEmpty);
  });

  testWidgets(
    'Existing writing opens with real details and a live customization preview, without a demo screen',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore()..data = specimen();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      expect(find.textContaining('예시'), findsNothing);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('page-text')))
            .controller!
            .text,
        specimen().activePage!.text,
      );
      await tester.tap(find.byTooltip('쓰기 도구'));
      await tester.pumpAndSettle();
      expect(find.text('이 책의 내지'), findsNothing);
      expect(find.text('크림지'), findsNothing);
      expect(
        find
            .byKey(const ValueKey('tools-book-appearance-header'))
            .hitTestable(),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('tools-book-appearance')),
        findsOneWidget,
      );
      expect(find.byType(BookAppearance), findsNothing);
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
      await tester.pumpAndSettle();
      expect(find.text('목차'), findsNothing);
      await tester.tap(
        find.byKey(ValueKey('shelf-book-${specimen().books.single.id}')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-book-contents')));
      await tester.pumpAndSettle();
      expect(find.text('책 낭독'), findsNothing);
      await tester.tap(find.text('책 꾸미기'));
      await tester.pumpAndSettle();
      expect(find.byType(BookAppearance), findsOneWidget);
      final preview = find.byKey(const ValueKey('book-preview-ribbon'));
      final shape = find.byKey(const ValueKey('detail-ribbon-variant-1'));
      final ribbon = find.byKey(const ValueKey('book-detail-ribbon'));
      expect(find.widgetWithText(TextButton, '책갈피'), findsNothing);
      await tester.tap(find.text('책 장식'));
      await tester.pumpAndSettle();
      expect(find.text('천 책갈피'), findsOneWidget);
      expect(shape, findsNothing);
      await tester.tap(ribbon);
      await tester.pumpAndSettle();
      expect(preview, findsOneWidget);
      await tester.ensureVisible(shape);
      await tester.pumpAndSettle();
      expect(find.text('완료'), findsNothing);
      store.fail = true;
      await tester.tap(shape);
      await tester.pumpAndSettle();
      expect(find.text('책 꾸밈을 저장하지 못했어요. 다시 저장'), findsOneWidget);
      expect(tester.widget<RibbonBookmark>(preview).choice.variant, 1);
      expect(store.data.books.single.detailOverrides, isEmpty);
      store.fail = false;
      await tester.tap(find.text('책 꾸밈을 저장하지 못했어요. 다시 저장'));
      await tester.pumpAndSettle();
      expect(find.byType(BookAppearance), findsOneWidget);
      expect(
        store.data.books.single.detailOverrides[BookDetailKind.ribbon]?.variant,
        1,
      );
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(BookAppearance), findsOneWidget);
      expect(ribbon, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(BookAppearance), findsNothing);
      await tester.tap(find.text('책 꾸미기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('책 장식'));
      await tester.pumpAndSettle();
      expect(tester.widget<RibbonBookmark>(preview).choice.variant, 1);
      expect(store.data.style.bookDetails.ribbon.variant, 0);
      await tester.tap(ribbon);
      await tester.pumpAndSettle();
      final defaultSetting = find.text('서재 기본값 사용');
      await tester.ensureVisible(defaultSetting);
      await tester.tap(defaultSetting);
      await tester.pumpAndSettle();
      expect(find.text('서재 기본값 사용 중'), findsOneWidget);
      expect(store.data.books.single.detailOverrides, isEmpty);
      expect(tester.widget<RibbonBookmark>(preview).choice.variant, 0);
      expect(store.data.activePage!.text, specimen().activePage!.text);
      expect(find.textContaining('예시'), findsNothing);
    },
  );
  testWidgets(
    'Book detail rows are discoverable and keep the live preview visible',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final fixture = specimen();
      final store = MemoryStore()..data = fixture;
      final controller = LibraryController(store, fixture);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: BookAppearance(
            controller: controller,
            book: fixture.books.single,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final preview = find.byKey(const ValueKey('book-appearance-preview'));
      final previewRect = tester.getRect(preview);
      final materialsTab = find.text('표지·내지');
      final materialsRect = tester.getRect(materialsTab);
      await tester.tap(find.text('책 장식'));
      await tester.pumpAndSettle();
      expect(tester.getRect(preview), previewRect);
      expect(tester.getRect(materialsTab), materialsRect);

      Finder row(BookDetailKind kind) =>
          find.byKey(ValueKey('book-detail-${kind.name}'));
      Finder options(BookDetailKind kind) =>
          find.byKey(ValueKey('book-options-${kind.name}'));
      expect(row(BookDetailKind.binding), findsNothing);
      expect(
        find.descendant(
          of: preview,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is BookBinding && !widget.cover && widget.choice.enabled,
          ),
        ),
        findsOneWidget,
      );
      const bookDecorations = [
        BookDetailKind.ribbon,
        BookDetailKind.bookplate,
        BookDetailKind.pressedFlower,
      ];
      const pageDecorations = [
        BookDetailKind.pencil,
        BookDetailKind.ornament,
        BookDetailKind.recordDivider,
        BookDetailKind.dateStamp,
      ];
      Future<void> expectRows(List<BookDetailKind> kinds) async {
        for (final kind in kinds) {
          await tester.scrollUntilVisible(row(kind), 90);
          await Scrollable.ensureVisible(
            tester.element(row(kind)),
            alignment: .5,
          );
          await tester.pumpAndSettle();
          expect(row(kind).hitTestable(), findsOneWidget);
          expect(options(kind), findsNothing);
        }
      }

      await expectRows(bookDecorations);
      for (final (kind, tone) in [
        (BookDetailKind.ribbon, '포도'),
        (BookDetailKind.pressedFlower, '올리브'),
      ]) {
        final colorLabel = find.descendant(
          of: row(kind),
          matching: find.text(tone),
        );
        expect(colorLabel, findsOneWidget);
        final paragraph = tester.renderObject<RenderParagraph>(colorLabel);
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: tone.length),
        );
        expect(boxes.map((box) => box.top).toSet(), hasLength(1));
      }
      expect(row(BookDetailKind.sourceSlip), findsNothing);
      await tester.tap(find.text('쪽 장식'));
      await tester.pumpAndSettle();
      expect(tester.getRect(preview), previewRect);
      expect(row(BookDetailKind.ribbon), findsNothing);
      expect(row(BookDetailKind.sourceSlip), findsNothing);
      await expectRows(pageDecorations);
      final dateStamp = row(BookDetailKind.dateStamp);
      final dateOffset = tester.getTopLeft(dateStamp);
      await tester.tap(dateStamp);
      await tester.pumpAndSettle();
      expect(options(BookDetailKind.dateStamp), findsOneWidget);
      expect(dateStamp, findsNothing);
      expect(tester.getRect(preview).top, previewRect.top);
      expect(
        tester.getRect(preview).height,
        lessThanOrEqualTo(previewRect.height),
      );
      await tester.tap(find.text('책 장식'));
      await tester.pumpAndSettle();
      expect(options(BookDetailKind.dateStamp), findsNothing);
      await tester.tap(find.text('쪽 장식'));
      await tester.pumpAndSettle();
      expect(options(BookDetailKind.dateStamp), findsOneWidget);
      await tester.tap(find.text('목록'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(dateStamp), dateOffset);
      await tester.tap(find.text('책 장식'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, 1300));
      await tester.pumpAndSettle();

      final bookplate = row(BookDetailKind.bookplate);
      await Scrollable.ensureVisible(tester.element(bookplate), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(bookplate);
      await tester.pumpAndSettle();
      expect(options(BookDetailKind.bookplate), findsOneWidget);
      expect(find.text('책의 주인 이름을 담는 작은 인쇄물'), findsOneWidget);
      expect(
        find.descendant(of: preview, matching: find.byType(Bookplate)),
        findsOneWidget,
      );
      expect(find.byType(BookCover), findsNothing);

      await tester.tap(find.text('목록'));
      await tester.pumpAndSettle();
      final flower = row(BookDetailKind.pressedFlower);
      await tester.scrollUntilVisible(flower, 100);
      await Scrollable.ensureVisible(tester.element(flower), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(flower);
      await tester.pumpAndSettle();
      expect(options(BookDetailKind.bookplate), findsNothing);
      expect(options(BookDetailKind.pressedFlower), findsOneWidget);
      expect(tester.getRect(preview).top, previewRect.top);
      expect(
        tester.getRect(preview).height,
        lessThanOrEqualTo(previewRect.height),
      );
      expect(find.byType(BookCover), findsOneWidget);

      final shade = find.byKey(const ValueKey('detail-pressedFlower-tone-1'));
      await Scrollable.ensureVisible(tester.element(shade), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(shade);
      await tester.pumpAndSettle();
      expect(find.text('포도'), findsOneWidget);
      final shapeCard = find.byKey(
        const ValueKey('detail-pressedFlower-variant-2'),
      );
      final flowerSpecimen = find.descendant(
        of: shapeCard,
        matching: find.byType(PressedFlower),
      );
      expect(
        tester.widget<PressedFlower>(flowerSpecimen).size,
        greaterThan(45),
      );
      expect(tester.widget<PressedFlower>(flowerSpecimen).choice.tone, 1);
      await tester.tap(shapeCard);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<BookCover>(find.byType(BookCover))
            .details
            .pressedFlower
            .tone,
        1,
      );
      expect(
        tester
            .widget<BookCover>(find.byType(BookCover))
            .details
            .pressedFlower
            .variant,
        2,
      );
      expect(
        store
            .data
            .books
            .single
            .detailOverrides[BookDetailKind.pressedFlower]
            ?.tone,
        1,
      );
      tester.view.physicalSize = const Size(320, 500);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      final placement = find.byKey(
        const ValueKey('detail-pressedFlower-placement-2'),
      );
      await tester.scrollUntilVisible(placement, 130);
      await tester.pumpAndSettle();
      expect(placement.hitTestable(), findsOneWidget);
      await tester.tap(placement);
      await tester.pumpAndSettle();
      expect(
        store
            .data
            .books
            .single
            .detailOverrides[BookDetailKind.pressedFlower]
            ?.placement,
        2,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Decoration controls fit below the preview on a short phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 620);
    tester.view.padding = const FakeViewPadding(bottom: 16);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    final fixture = specimen();
    final book = fixture.books.single.copy(
      detailOverrides: {
        for (final kind in BookDetailKind.values)
          kind: const BookDetailChoice(),
      },
    );
    final library = fixture.copy(books: [book]);
    final controller = LibraryController(
      MemoryStore()..data = library,
      library,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: BookAppearance(controller: controller, book: book),
      ),
    );
    await tester.pumpAndSettle();
    final preview = find.byKey(const ValueKey('book-appearance-preview'));
    final listHeight = tester.getSize(preview).height;
    for (final (tab, kinds) in [
      (
        '책 장식',
        [
          BookDetailKind.ribbon,
          BookDetailKind.bookplate,
          BookDetailKind.pressedFlower,
        ],
      ),
      (
        '쪽 장식',
        [
          BookDetailKind.pencil,
          BookDetailKind.ornament,
          BookDetailKind.recordDivider,
          BookDetailKind.dateStamp,
        ],
      ),
    ]) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      for (final kind in kinds) {
        final row = find.byKey(ValueKey('book-detail-${kind.name}'));
        await tester.scrollUntilVisible(row, 80);
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        await tester.tap(row);
        await tester.pumpAndSettle();
        final inherited = find.text('서재 기본값 사용');
        expect(inherited.hitTestable(), findsOneWidget, reason: kind.name);
        expect(tester.getRect(inherited).bottom, lessThanOrEqualTo(604));
        expect(
          tester.getSize(preview).height,
          inInclusiveRange(90, listHeight),
        );
        final tones = [
          for (var index = 0; index < 4; index++)
            tester.getRect(
              find.byKey(ValueKey('detail-${kind.name}-tone-$index')),
            ),
        ];
        expect(tones.map((rect) => rect.top).toSet(), hasLength(1));
        final lastShape = find.byKey(ValueKey('detail-${kind.name}-variant-2'));
        expect(tones.last.right, closeTo(tester.getRect(lastShape).right, 1));
        for (final rect in tones) {
          expect(rect.width, greaterThanOrEqualTo(48));
          expect(rect.height, greaterThanOrEqualTo(48));
        }
        expect(
          tester
              .state<ScrollableState>(find.byType(Scrollable))
              .position
              .maxScrollExtent,
          lessThan(1),
        );
        await tester.tap(find.text('목록'));
        await tester.pumpAndSettle();
        expect(row.hitTestable(), findsOneWidget, reason: kind.name);
        expect(tester.getSize(preview).height, listHeight);
      }
    }
    expect(tester.takeException(), isNull);
  });
}
