import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/ui/control_theme.dart';
import 'package:writing_human/ui/paper.dart';
import 'package:writing_human/ui/paper_tool.dart';
import 'package:writing_human/ui/pencil_marks.dart';
import 'package:writing_human/ui/tools_screen.dart';
import 'package:writing_human/ui/stationery_tool.dart';

import 'widget_test.dart' show MemoryStore;

const _library = Library(
  books: [
    Book(
      id: 'b',
      title: '내 책',
      paperIndex: 2,
      detailOverrides: {
        BookDetailKind.ribbon: BookDetailChoice(tone: 3),
        BookDetailKind.pencil: BookDetailChoice(tone: 2),
      },
    ),
    Book(id: 'other', title: '다른 책'),
  ],
  records: [WritingRecord(id: 'r', title: '내 글', bookId: 'b')],
  pages: [
    WritingPage(
      id: 'p',
      recordId: 'r',
      number: 1,
      text: '남겨 둔 문장',
      base: 2,
      extent: 5,
      scroll: 37,
      pencilMarks: [PencilMark(0, 3)],
    ),
  ],
  activePageId: 'p',
  writing: true,
);

void main() {
  Future<void> open(
    WidgetTester tester,
    LibraryController controller, {
    PaperTool tool = PaperTool.writing,
    String? bookId = 'b',
    ValueChanged<PaperTool>? onSelected,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: withPaperControls(ThemeData(fontFamily: appFontFamily)),
        home: Scaffold(
          body: ToolsScreen(
            controller: controller,
            bookId: bookId,
            paperTool: tool,
            onToolSelected: onSelected ?? (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Six pen choices update the same specimen and save independently',
    (tester) async {
      final store = MemoryStore()
        ..data = _library.copy(
          style: _library.style.copy(penIndex: 2, fontSize: 23),
        );
      final controller = LibraryController(store, store.data);
      addTearDown(controller.dispose);
      await open(tester, controller);
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpAndSettle();
      final rendered = <TextStyle>{};
      for (final pen in WritingPenPreset.values) {
        final choice = find.byKey(ValueKey('writing-pen-${pen.name}'));
        await tester.ensureVisible(choice);
        await tester.pumpAndSettle();
        expect(tester.getSize(choice).height, greaterThanOrEqualTo(48));
        await tester.tap(choice);
        await tester.pumpAndSettle();
        final preview = tester.widget<Text>(
          find.byKey(const ValueKey('tool-specimen-text')),
        );
        final style = preview.textSpan!.style!;
        expect(
          style,
          writingInkStyle(controller.styleFor(store.data.activeBook)),
        );
        rendered.add(style);
        expect(store.data.activeBook!.writingTools.pen, pen);
        expect(store.data.style.penPreset, WritingPenPreset.hexagonal);
        expect(store.data.books.last.writingTools.isEmpty, isTrue);
        expect(store.data.style.penIndex, 2);
        expect(store.data.style.fontSize, 23);
        expect(
          store.data.activePage!.toJson(),
          (pen == WritingPenPreset.hexagonal
                  ? _library.activePage!
                  : _library.activePage!.rememberInk(
                      _library.style.copy(penIndex: 2).ink,
                    ))
              .toJson(),
        );
        for (final candidate in WritingPenPreset.values) {
          final slide = tester.widget<AnimatedSlide>(
            find.byKey(ValueKey('pen-draw-${candidate.name}')),
          );
          expect(slide.offset.dx, candidate == pen ? -.22 : 0);
        }
        expect(
          tester
              .widgetList<StationeryTool>(find.byType(StationeryTool))
              .firstWhere((tool) => tool.tool == PaperTool.writing)
              .penPreset,
          pen,
        );
      }
      expect(rendered, hasLength(WritingPenPreset.values.length));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Pen is drawn out and returned without moving its tap target', (
    tester,
  ) async {
    final store = MemoryStore()..data = _library;
    final controller = LibraryController(store, _library);
    addTearDown(controller.dispose);
    await open(tester, controller);
    final oldPen = find.byKey(const ValueKey('writing-pen-hexagonal'));
    final newPen = find.byKey(const ValueKey('writing-pen-light'));
    Finder drawing(Finder choice) =>
        find.descendant(of: choice, matching: find.byType(StationeryTool));
    final oldBounds = tester.getRect(oldPen);
    final newBounds = tester.getRect(newPen);
    final oldX = tester.getCenter(drawing(oldPen)).dx;
    final newX = tester.getCenter(drawing(newPen)).dx;
    await tester.tap(newPen);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    final movingX = tester.getCenter(drawing(newPen)).dx;
    expect(movingX, lessThan(newX));
    expect(tester.getCenter(drawing(oldPen)).dx, greaterThan(oldX));
    await tester.pumpAndSettle();
    expect(tester.getCenter(drawing(newPen)).dx, lessThan(movingX));
    expect(tester.getRect(oldPen), oldBounds);
    expect(tester.getRect(newPen), newBounds);
    expect(store.data.activeBook!.writingTools.pen, WritingPenPreset.light);

    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpAndSettle();
    final pencil = find.byKey(const ValueKey('writing-pen-pencil'));
    await tester.scrollUntilVisible(pencil, 80);
    await tester.tap(pencil);
    await tester.pumpAndSettle();
    final animation = tester.widget<AnimatedSlide>(
      find.byKey(const ValueKey('pen-draw-pencil')),
    );
    expect(animation.duration, Duration.zero);
    expect(animation.offset.dx, -.22);
    expect(store.data.activeBook!.writingTools.pen, WritingPenPreset.pencil);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Tool choices precede a compact sample and all default pen settings fit safe areas',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
      addTearDown(tester.view.resetPadding);
      final controller = LibraryController(MemoryStore(), const Library());
      addTearDown(controller.dispose);
      await open(tester, controller, bookId: null);
      for (final size in [const Size(320, 640), const Size(390, 844)]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final buttons = [
          for (final tool in PaperTool.values)
            find.byKey(ValueKey('choose-paper-tool-${tool.name}')),
        ];
        final top = tester.getRect(buttons.first).top;
        for (final button in buttons) {
          expect(button.hitTestable(), findsOneWidget);
          expect(tester.getRect(button).top, top);
          expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
          expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        }
        for (final drawing in tester.widgetList(find.byType(StationeryTool))) {
          final illustration = tester.getSize(find.byWidget(drawing));
          if ((drawing as StationeryTool).horizontal) {
            expect(illustration.width, greaterThan(illustration.height));
          } else {
            expect(illustration.height, greaterThan(illustration.width));
          }
        }
        final fontRow = [
          for (final name in [developmentFontLabel, ...fontNames])
            tester
                .getCenter(
                  find.widgetWithText(TextButton, name, skipOffstage: false),
                )
                .dy,
        ];
        expect(fontRow.toSet(), hasLength(size.width == 320 ? 2 : 1));
      }
      final picker = find.byKey(const ValueKey('tool-picker'));
      final specimen = find.byKey(const ValueKey('tool-paper-specimen'));
      expect(
        tester.getRect(picker).bottom,
        lessThan(tester.getRect(specimen).top),
      );
      expect(tester.getSize(specimen).height, lessThanOrEqualTo(110));
      final guides = find.widgetWithText(SwitchListTile, '줄 가이드');
      await tester.scrollUntilVisible(guides, 100);
      await tester.pumpAndSettle();
      expect(guides.hitTestable(), findsOneWidget);
      expect(tester.getRect(guides).bottom, lessThanOrEqualTo(844 - 34));
      for (final name in ['쓰는 인간체', '나눔명조', '나눔명조 Bold', '나눔고딕']) {
        await tester.scrollUntilVisible(find.text(name), -100);
        expect(find.text(name).hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Compact sample stays visible while settings scroll and font size previews without saving',
    (tester) async {
      final store = MemoryStore()..data = _library;
      final controller = LibraryController(store, _library);
      addTearDown(controller.dispose);
      await open(tester, controller);
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpAndSettle();
      final specimen = find.byKey(const ValueKey('tool-paper-specimen'));
      final before = tester.getRect(specimen);
      final sliderFinder = find.byKey(const ValueKey('font-size-slider'));
      await tester.scrollUntilVisible(sliderFinder, 100);
      await tester.pumpAndSettle();
      final pinned = tester.getRect(specimen);
      expect(pinned.top, lessThanOrEqualTo(before.top));
      expect(specimen.hitTestable(), findsOneWidget);
      final sliderFrame = tester.getRect(sliderFinder);
      final gesture = await tester.startGesture(sliderFrame.center);
      await gesture.moveBy(const Offset(64, 0));
      await tester.pumpAndSettle();
      final selectedSize = tester.widget<Slider>(sliderFinder).value;
      expect(selectedSize, greaterThan(20));
      final preview = tester.widget<Text>(
        find.byKey(const ValueKey('tool-specimen-text')),
      );
      expect(preview.textSpan!.style!.fontSize, selectedSize);
      expect(tester.getRect(sliderFinder), sliderFrame);
      expect(controller.library.style.fontSize, 20);
      expect(store.writes, 0);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(store.data.style.fontSize, 20);
      expect(store.data.activeBook!.writingTools.fontSize, selectedSize);
      expect(store.data.pages.single.toJson(), _library.pages.single.toJson());
      expect(tester.getRect(specimen).top, pinned.top);
      await open(tester, controller, bookId: 'other');
      expect(tester.widget<Slider>(sliderFinder).value, 20);
      await open(tester, controller);
      expect(tester.widget<Slider>(sliderFinder).value, selectedSize);
      final reset = find.byKey(const ValueKey('reset-book-writing-tools'));
      await tester.scrollUntilVisible(reset, 100);
      await tester.tap(reset);
      await tester.pumpAndSettle();
      expect(store.data.activeBook!.writingTools.isEmpty, isTrue);
      expect(tester.widget<Slider>(sliderFinder).value, 20);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'All three tools are visible above the specimen and selection never writes user data',
    (tester) async {
      final store = MemoryStore()..data = _library;
      final controller = LibraryController(store, _library);
      addTearDown(controller.dispose);
      final before = controller.library.encode();
      final selected = <PaperTool>[];
      final semantics = tester.ensureSemantics();
      try {
        await open(tester, controller, onSelected: selected.add);
        void expectSelected(PaperTool selectedTool) {
          for (final tool in PaperTool.values) {
            final label = tool == PaperTool.writing ? '펜' : tool.label;
            final node = tester
                .getSemantics(
                  find.byWidgetPredicate(
                    (widget) =>
                        widget is Semantics && widget.properties.label == label,
                  ),
                )
                .getSemanticsData();
            expect(
              node.flagsCollection.isSelected,
              tool == selectedTool ? ui.Tristate.isTrue : ui.Tristate.isFalse,
            );
            expect(node.hasAction(ui.SemanticsAction.tap), isTrue);
            expect(
              find.descendant(
                of: find.byKey(ValueKey('choose-paper-tool-${tool.name}')),
                matching: find.byType(InkMark),
              ),
              tool == selectedTool ? findsOneWidget : findsNothing,
            );
          }
        }

        expectSelected(PaperTool.writing);
        expect(
          find.byKey(const ValueKey('tool-paper-specimen')).hitTestable(),
          findsOneWidget,
        );
        expect(find.text('지우개').hitTestable(), findsOneWidget);
        expect(find.text('밑칠 지우기'), findsNothing);
        await tester.tap(
          find.byKey(const ValueKey('choose-paper-tool-eraser')),
        );
        await tester.pumpAndSettle();
        expect(selected.last, PaperTool.eraser);
        expectSelected(PaperTool.eraser);
        expect(find.byKey(const ValueKey('tool-wash-density')), findsNothing);
        await tester.tap(
          find.byKey(const ValueKey('choose-paper-tool-highlighter')),
        );
        await tester.pumpAndSettle();
        expect(selected, [PaperTool.eraser, PaperTool.highlighter]);
        expectSelected(PaperTool.highlighter);
        expect(find.byType(ToolsScreen), findsOneWidget);
        expect(find.text('잉크'), findsNothing);
        final text = tester.widget<Text>(
          find.byKey(const ValueKey('tool-specimen-text')),
        );
        final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
        expect(
          spans.where((s) => s.style?.backgroundColor != null).single.text,
          '천천히 옮겨',
        );
        final erase = find.byKey(const ValueKey('choose-paper-tool-eraser'));
        await tester.ensureVisible(erase);
        await tester.tap(erase);
        await tester.pumpAndSettle();
        expect(selected.last, PaperTool.eraser);
        final erased = tester.widget<Text>(
          find.byKey(const ValueKey('tool-specimen-text')),
        );
        expect(
          (erased.textSpan! as TextSpan).children!.cast<TextSpan>().any(
            (s) => s.style?.backgroundColor != null,
          ),
          isFalse,
        );
        expect(find.byKey(const ValueKey('tool-wash-density')), findsNothing);
        await tester.tap(
          find.byKey(const ValueKey('choose-paper-tool-highlighter')),
        );
        await tester.pumpAndSettle();
        expect(selected.last, PaperTool.highlighter);
        expect(store.writes, 0);
        expect(controller.library.encode(), before);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'Wash settings update only this book and preserve marks, paper and position through save retry',
    (tester) async {
      final store = MemoryStore()..data = _library;
      final controller = LibraryController(store, _library);
      addTearDown(controller.dispose);
      await open(tester, controller, tool: PaperTool.highlighter);
      store.fail = true;
      await tester.tap(find.byKey(const ValueKey('tool-wash-tone-3')));
      await tester.pumpAndSettle();
      final density = tester.widget<Slider>(
        find.byKey(const ValueKey('tool-wash-density')),
      );
      density.onChanged!(2);
      await tester.pumpAndSettle();
      expect(controller.saveError, isNotNull);
      final retry = find.text('설정 저장 실패 · 다시 시도');
      await tester.ensureVisible(retry);
      expect(retry.hitTestable(), findsOneWidget);
      expect(store.data.encode(), _library.encode());
      final book = controller.library.books.first;
      expect(book.paperIndex, 2);
      expect(book.detailOverrides[BookDetailKind.ribbon]!.tone, 3);
      expect(controller.styleFor(book).bookDetails.pencil.tone, 3);
      expect(controller.styleFor(book).bookDetails.pencil.variant, 2);
      expect(
        controller
            .styleFor(controller.library.books.last)
            .bookDetails
            .pencil
            .tone,
        0,
      );
      expect(controller.library.style.toJson(), _library.style.toJson());
      expect(
        controller.library.pages.single.toJson(),
        _library.pages.single.toJson(),
      );
      store.fail = false;
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(controller.saveError, isNull);
      expect(store.data.encode(), controller.library.encode());
      final specimen = tester.widget<Text>(
        find.byKey(const ValueKey('tool-specimen-text')),
      );
      final span = specimen.textSpan! as TextSpan;
      expect(span.style!.fontSize, _library.style.fontSize);
      expect(
        span.children!
            .cast<TextSpan>()
            .firstWhere((s) => s.style?.backgroundColor != null)
            .style!
            .backgroundColor,
        passageWashStyle(
          controller.styleFor(book).bookDetails.pencil,
        ).backgroundColor,
      );
    },
  );

  testWidgets(
    'Disabled wash can be restored without changing saved annotations',
    (tester) async {
      final library = _library.copy(
        books: [
          _library.books.first.copy(
            detailOverrides: {
              BookDetailKind.pencil: const BookDetailChoice(
                enabled: false,
                tone: 2,
                variant: 1,
              ),
            },
          ),
        ],
      );
      final store = MemoryStore()..data = library;
      final controller = LibraryController(store, library);
      addTearDown(controller.dispose);
      await open(tester, controller);
      await tester.ensureVisible(find.text('밑칠 켜기'));
      await tester.tap(find.text('밑칠 켜기'));
      await tester.pumpAndSettle();
      final wash = controller
          .styleFor(controller.library.books.first)
          .bookDetails
          .pencil;
      expect(wash.enabled, isTrue);
      expect(wash.tone, 2);
      expect(wash.variant, 1);
      expect(store.data.pages.single.toJson(), library.pages.single.toJson());
      expect(find.byKey(const ValueKey('tool-wash-density')), findsOneWidget);
    },
  );

  testWidgets(
    'Bookless wash settings remain usable on narrow screens with large text',
    (tester) async {
      final store = MemoryStore();
      final controller = LibraryController(store, const Library());
      addTearDown(controller.dispose);
      await open(tester, controller, bookId: null, tool: PaperTool.highlighter);
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      final tone = find.byKey(const ValueKey('tool-wash-tone-1'));
      await tester.scrollUntilVisible(tone, 100);
      await tester.tap(tone);
      await tester.pumpAndSettle();
      expect(store.data.style.bookDetails.pencil.tone, 1);
      final erase = find.byKey(const ValueKey('choose-paper-tool-eraser'));
      await tester.scrollUntilVisible(erase, -100);
      await tester.tap(erase);
      await tester.pumpAndSettle();
      final help = find.text('밑칠한 곳을 문지르면 지워져요.\n글씨는 그대로 남아요.');
      await tester.scrollUntilVisible(help, 100);
      expect(help, findsOneWidget);
      expect(store.data.pages, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
