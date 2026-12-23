import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/ui/paper.dart';
import 'package:writing_human/ui/collection_sheet.dart';
import 'package:writing_human/ui/tools_screen.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/store.dart';

class MemoryStore implements LibraryStore {
  Library data = const Library();
  bool fail = false;
  int writes = 0;
  @override
  Future<Library> load() async => Library.decode(data.encode());
  @override
  Future<void> save(Library library) async {
    writes++;
    if (fail) {
      throw StateError('disk full');
    }
    data = Library.decode(library.encode());
  }

  @override
  Future<void> close() async {}
}

class _PausedMemoryStore extends MemoryStore {
  final release = Completer<void>();

  @override
  Future<void> save(Library library) async {
    await release.future;
    await super.save(library);
  }
}

const blankBookLibrary = Library(
  books: [Book(id: 'b', title: '필사 노트')],
  records: [WritingRecord(id: 'r', bookId: 'b', title: '첫 기록')],
  pages: [WritingPage(id: 'p', recordId: 'r', number: 1)],
  activePageId: 'p',
  writing: true,
);

Future<void> addWritingFromContents(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('open-book-contents')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('새 글'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'First book cancellation and failed save preserve the selection',
    (tester) async {
      tester.view.physicalSize = const Size(320, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final start = find.byKey(const ValueKey('first-example-start'));
      final confirm = find.byKey(const ValueKey('first-book-confirm'));
      expect(start.hitTestable(), findsOneWidget);
      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(store.writes, 0);
      final editor = find.byKey(const ValueKey('page-text'));
      await tester.enterText(editor, '내 마음');
      await tester.pumpAndSettle();
      final pageId = store.data.activePageId;
      final originalPage = store.data.activePage!.toJson();
      final bind = find.byKey(const ValueKey('bind-written-paper'));
      await tester.tap(bind);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(bind.hitTestable(), findsOneWidget);
      expect(store.data.books, isEmpty);
      expect(store.data.activePage!.toJson(), originalPage);
      await tester.tap(bind);
      await tester.pumpAndSettle();
      final title = find.byKey(const ValueKey('first-book-title'));
      await tester.enterText(title, '오늘의 작은 책');
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      final cover = find.byKey(const ValueKey('first-book-cover-1'));
      await tester.ensureVisible(cover);
      await tester.tap(cover);
      await tester.pumpAndSettle();
      store.fail = true;
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.text('책을 저장하지 못했어요. 다시 시도해 주세요.'), findsOneWidget);
      expect(store.data.books, isEmpty);
      expect(store.data.activePage!.toJson(), originalPage);
      expect(tester.widget<TextFormField>(title).controller!.text, '오늘의 작은 책');
      store.fail = false;
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(store.data.books, hasLength(1));
      expect(store.data.activeBook!.title, '오늘의 작은 책');
      expect(store.data.activeBook!.coverIndex, 1);
      expect(store.data.activeRecord!.originals, hasLength(1));
      expect(store.data.pages, hasLength(1));
      expect(editor, findsOneWidget);
      expect(store.data.activePage!.toJson(), originalPage);
      expect(store.data.bookPositions[store.data.activeBook!.id], pageId);
      await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(store.data.activePageId, pageId);
      expect(tester.widget<TextField>(editor).controller!.text, '내 마음');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Free writing on the first paper preserves composition', (
    tester,
  ) async {
    final store = MemoryStore();
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('page-text'));
    final blank = find.byKey(const ValueKey('first-example-blank'));
    expect(field, findsNothing);
    expect(find.byKey(const ValueKey('writing-originals')), findsNothing);
    expect(find.byKey(const ValueKey('page-number')), findsNothing);
    expect(find.byTooltip('쓰기 도구'), findsNothing);
    expect(tester.getSize(blank).height, greaterThanOrEqualTo(48));
    await tester.tap(blank);
    await tester.pumpAndSettle();
    expect(store.data.pages, isEmpty);
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    expect(find.byKey(const ValueKey('writing-originals')), findsOneWidget);
    const composing = TextEditingValue(
      text: '하',
      selection: TextSelection.collapsed(offset: 1),
      composing: TextRange(start: 0, end: 1),
    );
    final controller = tester.widget<TextField>(field).controller!;
    tester.testTextInput.updateEditingValue(composing);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller, same(controller));
    expect(controller.value, composing);
    tester.testTextInput.updateEditingValue(
      composing.copyWith(composing: TextRange.empty),
    );
    await tester.pumpAndSettle();
    expect(store.data.pages.single.text, '하');
    expect(store.data.activeRecord!.bookId, isNull);
    expect(store.data.activeRecord!.keepWithoutBook, isTrue);
    expect(store.data.activeRecord!.originals, isEmpty);
    expect(store.data.firstTranscriptionPageId, isNull);
    final pageId = store.data.activePageId;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    expect(store.data.activePageId, pageId);
    expect(tester.widget<TextField>(field).controller!.text, '하');
    expect(store.data.books, isEmpty);
  });

  testWidgets(
    'Paper tools mark and erase a stroke without moving the caret or page',
    (tester) async {
      const sentence = '햇빛이 책장에\n\n다음 줄';
      final store = MemoryStore()
        ..data = const Library(
          records: [WritingRecord(id: 'r', title: '필사')],
          pages: [
            WritingPage(id: 'p', recordId: 'r', number: 1, text: sentence),
          ],
          activePageId: 'p',
          writing: true,
        );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('page-text'));
      final render = tester
          .state<EditableTextState>(find.byType(EditableText))
          .renderEditable;
      final controller = tester.widget<TextField>(field).controller!;
      Offset caret(int offset) => render.localToGlobal(
        render.getLocalRectForCaret(TextPosition(offset: offset)).center,
      );
      Offset glyph(int offset) => render.localToGlobal(
        render
            .getBoxesForSelection(
              TextSelection(baseOffset: offset, extentOffset: offset + 1),
            )
            .single
            .toRect()
            .center,
      );
      final selectionMenu = find.byKey(const ValueKey('paper-selection-menu'));
      final highlightPreview = find.byKey(
        const ValueKey('paper-highlight-preview'),
      );
      final erasePreview = find.byKey(const ValueKey('paper-eraser-preview'));
      final activeTool = find.byKey(const ValueKey('active-paper-tool'));
      Future<void> choose(String label) async {
        await tester.tap(
          activeTool.evaluate().isEmpty ? find.text('쓰기 도구') : activeTool,
        );
        await tester.pumpAndSettle();
        final choice = find.text(label);
        await tester.ensureVisible(choice);
        await tester.tap(choice);
        await tester.pumpAndSettle();
        expect(find.byType(ToolsScreen), findsOneWidget);
        await tester.tap(
          find.byKey(const ValueKey('paper-back')).hitTestable(),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ToolsScreen), findsNothing);
      }

      await tester.tapAt(caret(2));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      final composing = TextEditingValue(
        text: sentence,
        selection: TextSelection.collapsed(
          offset: 2,
          affinity: controller.selection.affinity,
        ),
        composing: TextRange(start: 0, end: 2),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      await tester.tap(find.text('쓰기 도구'));
      await tester.pumpAndSettle();
      expect(find.byType(ToolsScreen), findsNothing);
      expect(controller.value, composing);
      final committed = composing.copyWith(composing: TextRange.empty);
      tester.testTextInput.updateEditingValue(committed);
      await tester.pumpAndSettle();

      await choose('형광펜');
      expect(find.text('형광펜').hitTestable(), findsOneWidget);
      expect(find.text('글쓰기로').hitTestable(), findsOneWidget);
      final writes = store.writes;
      List<(int, int)> ranges() => store.data.pages.single.pencilMarks
          .map((m) => (m.start, m.end))
          .toList();
      await tester.tapAt(glyph(1));
      await tester.longPressAt(glyph(1));
      await tester.pumpAndSettle();
      expect(selectionMenu, findsNothing);
      expect(highlightPreview, findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(controller.value, committed);
      expect(store.writes, writes);

      final cancelled = await tester.startGesture(glyph(5));
      await cancelled.moveTo(glyph(1));
      await tester.pump();
      expect(highlightPreview, findsOneWidget);
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(highlightPreview, findsNothing);
      expect(store.writes, writes);

      final highlight = await tester.startGesture(glyph(1));
      await highlight.moveTo(glyph(5));
      await tester.pump();
      expect(highlightPreview, findsOneWidget);
      expect(store.writes, writes);
      await highlight.moveTo(glyph(3));
      await highlight.up();
      await tester.pumpAndSettle();
      expect(highlightPreview, findsNothing);
      expect(ranges(), [(1, 6)]);
      expect(controller.value, committed);

      final repeat = await tester.startGesture(glyph(5));
      await repeat.moveTo(glyph(1));
      await repeat.up();
      await tester.pumpAndSettle();
      expect(ranges(), [(1, 6)]);
      expect(store.writes, writes + 1);

      await choose('지우개');
      expect(find.text('지우개').hitTestable(), findsOneWidget);
      final erase = await tester.startGesture(glyph(2));
      await erase.moveTo(glyph(4));
      await tester.pump();
      expect(erasePreview, findsOneWidget);
      expect(ranges(), [(1, 6)]);
      await erase.up();
      await tester.pumpAndSettle();
      expect(erasePreview, findsNothing);
      expect(ranges(), [(1, 2), (5, 6)]);
      expect(store.data.activePageId, 'p');
      expect(controller.value, committed);
      expect(tester.testTextInput.isVisible, isFalse);

      await tester.tap(find.text('글쓰기로'));
      await tester.pumpAndSettle();
      await tester.tapAt(caret(1));
      await tester.pumpAndSettle();
      expect(controller.selection.isCollapsed, isTrue);
      expect(controller.selection.extentOffset, 1);
      expect(tester.testTextInput.isVisible, isTrue);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'iOS touch opens and reopens input at the existing caret',
    (tester) async {
      final store = MemoryStore()..data = blankBookLibrary;
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('page-text'));
      final render = tester
          .state<EditableTextState>(find.byType(EditableText))
          .renderEditable;
      final point = render.localToGlobal(
        render.getLocalRectForCaret(const TextPosition(offset: 0)).center,
      );
      final margin = tester.getTopLeft(field) + const Offset(-12, 100);
      await tester.tapAt(margin);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      final input = tester.widget<TextField>(field);
      expect(input.focusNode!.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(input.controller!.selection.extentOffset, 0);
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      expect(input.focusNode!.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      expect(input.controller!.selection.extentOffset, 0);
      final before = input.controller!.value;
      await tester.tapAt(margin);
      await tester.pumpAndSettle();
      expect(input.focusNode!.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(input.controller!.value, before);
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'Blank paper taps keep writing active and the title dismisses input',
    (tester) async {
      final store = MemoryStore()
        ..data = const Library(
          records: [WritingRecord(id: 'r', title: '필사')],
          pages: [
            WritingPage(id: 'p', recordId: 'r', number: 1, text: '한 줄의 글'),
          ],
          activePageId: 'p',
          writing: true,
        );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('page-text'));
      final render = tester
          .state<EditableTextState>(find.byType(EditableText))
          .renderEditable;
      final caret = render.localToGlobal(
        render.getLocalRectForCaret(const TextPosition(offset: 1)).center,
      );
      final blank = caret + const Offset(0, 100);
      await tester.tapAt(caret);
      await tester.pumpAndSettle();
      final input = tester.widget<TextField>(field);
      final before = input.controller!.value;
      expect(tester.testTextInput.isVisible, isTrue);

      final composing = before.copyWith(
        composing: const TextRange(start: 0, end: 1),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      await tester.tapAt(blank);
      await tester.pumpAndSettle();
      expect(input.controller!.value, composing);
      expect(tester.testTextInput.isVisible, isTrue);

      tester.testTextInput.updateEditingValue(before);
      await tester.pumpAndSettle();
      await tester.tapAt(blank);
      await tester.pumpAndSettle();
      expect(input.focusNode!.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(input.controller!.text, before.text);
      expect(input.controller!.selection.extentOffset, before.text.length);
      final afterBlank = input.controller!.value;

      await tester.tapAt(blank);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      expect(input.focusNode!.hasFocus, isTrue);
      expect(input.controller!.value, afterBlank);
      await tester.tap(find.byKey(const ValueKey('writing-title')));
      await tester.pumpAndSettle();
      expect(input.focusNode!.hasFocus, isFalse);
      expect(input.controller!.value, afterBlank);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('Paper and page number stay centered with uneven side insets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(left: 44, right: 12);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    final store = MemoryStore()..data = blankBookLibrary;
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    final paper = find.byKey(const ValueKey('page-turn-live'));
    final body = find.byKey(const ValueKey('page-text'));
    final number = find.byKey(const ValueKey('page-number'));
    expect(tester.getCenter(paper).dx, 422);
    expect(tester.getCenter(body).dx, 422);
    expect(tester.getCenter(number).dx, 422);
    expect(tester.getRect(body).left, greaterThanOrEqualTo(44));
  });

  testWidgets(
    'iOS can repeatedly select individual words using real double taps',
    (tester) async {
      const prose = '잊고 있던 문장이 평범한 날의 한가운데 떠올랐어';
      final store = _PausedMemoryStore()
        ..data = const Library(
          books: [Book(id: 'b', title: '메모장')],
          records: [WritingRecord(id: 'r', bookId: 'b', title: '필사')],
          pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: prose)],
          activePageId: 'p',
          writing: true,
        );
      addTearDown(() {
        if (!store.release.isCompleted) store.release.complete();
      });
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final messenger = tester.binding.defaultBinaryMessenger;
      String clipboard = '';
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.hasStrings') {
          return {'value': clipboard.isNotEmpty};
        }
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('page-text'));
      final state = tester.state<EditableTextState>(find.byType(EditableText));
      final controller = tester.widget<TextField>(field).controller!;
      final menu = find.byKey(const ValueKey('paper-selection-menu'));
      Offset wordPoint(String word) {
        final start = prose.indexOf(word);
        final render = state.renderEditable;
        final rect = render
            .getBoxesForSelection(
              TextSelection(baseOffset: start, extentOffset: start + 1),
            )
            .single
            .toRect();
        return render.localToGlobal(rect.center);
      }

      Future<void> selectWord(String word) async {
        final point = wordPoint(word);
        await tester.tapAt(point);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(point);
        await tester.pumpAndSettle();
        expect(controller.selection.textInside(prose), word);
        expect(menu, findsOneWidget);
      }

      await tester.tapAt(wordPoint('잊고'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 350));
      await selectWord('문장이');
      final initialSelection = controller.selection;
      final targetSelection = TextSelection(
        baseOffset: initialSelection.start,
        extentOffset: prose.indexOf('한가운데') + '한가운데'.length,
      );
      final render = state.renderEditable;
      Offset endHandle(TextSelection selection) => render.localToGlobal(
        render.getEndpointsForSelection(selection).last.point +
            const Offset(0, 6),
      );
      final startHandle = endHandle(initialSelection);
      final nextLineHandle = endHandle(targetSelection);
      // Flutter snaps iOS handles by the nominal line height, which can
      // differ slightly from the test font's actual glyph line spacing.
      final targetHandle = Offset(
        nextLineHandle.dx,
        startHandle.dy + render.preferredLineHeight + 2,
      );
      final drag = await tester.startGesture(startHandle);
      for (var step = 1; step <= 8; step++) {
        await drag.moveTo(Offset.lerp(startHandle, targetHandle, step / 8)!);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await drag.up();
      await tester.pumpAndSettle();
      expect(controller.selection.textInside(prose), '문장이 평범한 날의 한가운데');
      await tester.tap(find.descendant(of: menu, matching: find.text('복사')));
      await tester.pumpAndSettle();
      expect(clipboard, '문장이 평범한 날의 한가운데');
      await tester.pump(const Duration(milliseconds: 350));
      await selectWord('평범한');
      expect(controller.text, prose);
      await tester.tap(find.descendant(of: menu, matching: find.text('밑칠')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 350));
      await selectWord('떠올랐어');
      final selection = controller.selection;
      // Release a backlog of position and highlight writes while a new
      // selection is visible. Neither the controller nor its range may reset.
      store.release.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller, same(controller));
      expect(controller.selection, selection);
      expect(menu, findsOneWidget);
      await tester.tap(find.descendant(of: menu, matching: find.text('복사')));
      await tester.pumpAndSettle();
      expect(clipboard, '떠올랐어');
      expect(store.data.activePage!.text, prose);
      final mark = store.data.activePage!.pencilMarks.single;
      expect(prose.substring(mark.start, mark.end), '평범한');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'Selection wash hugs unequal lines and follows a scrolled editable',
    (tester) async {
      const first = '잊고 있던 문장이 평범한 날의';
      const second = '한가운데 떠올랐어';
      final prose =
          '$first\n$second\n${List.filled(18, '다른 문장을 이어 씁니다.').join('\n')}';
      final store = MemoryStore()
        ..data = Library(
          books: const [Book(id: 'b', title: '메모장')],
          records: const [WritingRecord(id: 'r', bookId: 'b', title: '메모')],
          pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: prose)],
          activePageId: 'p',
          writing: true,
        );
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('page-text'));
      final input = tester.widget<TextField>(field);
      expect(input.magnifierConfiguration, TextMagnifierConfiguration.disabled);
      final editable = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      final render = editable.renderEditable;
      final scroll = input.scrollController!;
      expect(render.selectionWidthStyle, ui.BoxWidthStyle.tight);
      expect(render.selectionHeightStyle, ui.BoxHeightStyle.tight);
      final selection = TextSelection(
        baseOffset: 0,
        extentOffset: first.length + 1 + second.length,
      );
      await tester.tapAt(
        render.localToGlobal(
          render.getLocalRectForCaret(const TextPosition(offset: 0)).center,
        ),
      );
      await tester.pumpAndSettle();
      tester.testTextInput.updateEditingValue(
        TextEditingValue(text: prose, selection: selection),
      );
      await tester.pumpAndSettle();
      final highlight = find.byKey(
        const ValueKey('writing-selection-highlight'),
      );
      final surface = tester.renderObject<RenderBox>(highlight);
      final color = const Color(0xffaa833c).withValues(alpha: .25);
      List<Rect> checkWash() {
        final transform = render.getTransformTo(surface);
        final viewport = MatrixUtils.transformRect(
          transform,
          Offset.zero & render.size,
        ).intersect(Offset.zero & surface.size);
        final visible = render
            .getBoxesForSelection(selection)
            .map(
              (box) => MatrixUtils.transformRect(
                transform,
                box.toRect(),
              ).intersect(viewport),
            )
            .where((rect) => !rect.isEmpty)
            .toList();
        final pattern = paints;
        for (final rect in visible) {
          pattern.rect(rect: rect, color: color);
        }
        expect(surface, pattern);
        expect(surface, paintsExactlyCountTimes(#drawRect, visible.length));
        expect(input.controller!.selection, selection);
        return visible;
      }

      final before = checkWash();
      expect(before.length, greaterThanOrEqualTo(2));
      expect(before.last.right, lessThan(before.first.right));
      // A drag in either direction must not leave a stale wash on the paper.
      scroll.jumpTo(24);
      await tester.pump();
      final moved = checkWash();
      expect(moved.last.bottom, closeTo(before.last.bottom - 24, 1));
      scroll.jumpTo(-48);
      await tester.pump();
      expect(scroll.offset, lessThan(0));
      final bounced = checkWash();
      expect(bounced.last.bottom, greaterThan(before.last.bottom));
      await tester.pumpAndSettle();
      checkWash();
      expect(store.data.activePage!.text, prose);
      expect(store.data.activePage!.base, selection.baseOffset);
      expect(store.data.activePage!.extent, selection.extentOffset);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'Leaving the notebook dismisses lingering input after focus has gone',
    (tester) async {
      final store = MemoryStore()..data = blankBookLibrary;
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('page-text'));
      await tester.enterText(field, '남겨 둘 문장');
      await tester.pumpAndSettle();
      final input = tester.widget<TextField>(field);
      expect(input.focusNode!.hasFocus, isTrue);
      input.focusNode!.unfocus();
      await tester.pumpAndSettle();
      expect(input.focusNode!.hasFocus, isFalse);
      tester.testTextInput.log.clear();
      await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
      await tester.pumpAndSettle();
      expect(
        tester.testTextInput.log.any((call) => call.method == 'TextInput.hide'),
        isTrue,
      );
      expect(tester.testTextInput.isVisible, isFalse);
      expect(store.data.activePage!.text, '남겨 둘 문장');
      expect(find.byType(CollectionSheet), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'Paper menu follows the selection and opens a unique original',
    (tester) async {
      const original = '아침이다. 책장에 새 빛이 닿았다. 아침이다.';
      const prose = '다시 보는 책장에 메모\n\n아침이다';
      final store = MemoryStore()
        ..data = const Library(
          books: [
            Book(
              id: 'b',
              title: '책',
              originals: [RegisteredOriginal('o', original)],
            ),
          ],
          records: [WritingRecord(id: 'r', bookId: 'b', title: '필사')],
          pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: prose)],
          activePageId: 'p',
          writing: true,
        );
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final messenger = tester.binding.defaultBinaryMessenger;
      String clipboard = '붙일 글';
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        switch (call.method) {
          case 'Clipboard.hasStrings':
            return {'value': clipboard.isNotEmpty};
          case 'Clipboard.getData':
            return {'text': clipboard};
          case 'Clipboard.setData':
            clipboard = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final editor = find.byKey(const ValueKey('page-text'));
      final menu = find.byKey(const ValueKey('paper-selection-menu'));
      Finder action(String label) => find.descendant(
        of: menu,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Text && (widget.semanticsLabel ?? widget.data) == label,
        ),
      );
      await tester.tap(editor);
      await tester.pumpAndSettle();
      final state = tester.state<EditableTextState>(find.byType(EditableText));
      final controller = tester.widget<TextField>(editor).controller!;
      Future<void> showMenu(TextSelection selection) async {
        state.hideToolbar();
        tester.testTextInput.updateEditingValue(
          TextEditingValue(text: prose, selection: selection),
        );
        await tester.pumpAndSettle();
        expect(state.showToolbar(), isTrue);
        await tester.pumpAndSettle();
      }

      final editorRect = tester.getRect(editor);
      final repeated = prose.indexOf('아침이다');
      await showMenu(
        TextSelection(baseOffset: repeated, extentOffset: prose.length),
      );
      expect(action('느낀 점'), findsNothing);
      for (final label in ['복사', '잘라내기', '밑칠하기']) {
        final target = find.ancestor(
          of: action(label),
          matching: find.byType(TextButton),
        );
        expect(target.hitTestable(), findsOneWidget);
        final size = tester.getSize(target);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
        expect(
          tester
              .widget<TextButton>(target)
              .style!
              .textStyle!
              .resolve({})!
              .fontSize,
          14,
        );
      }
      expect(tester.getRect(menu).bottom, lessThanOrEqualTo(350));
      final menuRect = tester.getRect(menu);
      final keyboardRect = tester.getRect(find.byTooltip('키보드 내리기'));
      final moreRect = tester.getRect(find.byTooltip('편집 메뉴 더 보기'));
      expect(find.byKey(const ValueKey('page-number-swipe')), findsNothing);
      expect(find.byTooltip('키보드 내리기'), findsOneWidget);
      await tester.tap(find.byTooltip('편집 메뉴 더 보기'));
      await tester.pumpAndSettle();
      expect(action('붙여넣기'), findsOneWidget);
      expect(action('전체 선택'), findsOneWidget);
      expect(action('복사'), findsNothing);
      expect(tester.getRect(find.byTooltip('키보드 내리기')), keyboardRect);
      expect(tester.getRect(find.byTooltip('편집 메뉴 접기')), moreRect);
      expect(tester.getRect(menu), menuRect);
      expect(
        controller.selection,
        TextSelection(baseOffset: repeated, extentOffset: prose.length),
      );
      await tester.tap(action('전체 선택'));
      await tester.pumpAndSettle();
      expect(
        controller.selection,
        TextSelection(baseOffset: 0, extentOffset: prose.length),
      );
      await showMenu(
        TextSelection(baseOffset: repeated, extentOffset: prose.length),
      );
      if (find.byTooltip('편집 메뉴 접기').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('편집 메뉴 접기'));
      }
      await tester.pumpAndSettle();
      await tester.tap(action('복사'));
      await tester.pumpAndSettle();
      expect(clipboard, '아침이다');

      await showMenu(TextSelection.collapsed(offset: prose.indexOf('\n') + 1));
      expect(action('붙여넣기'), findsOneWidget);
      expect(
        find.descendant(of: menu, matching: find.byType(TextButton)),
        findsOneWidget,
      );

      final unique = prose.indexOf('책장에');
      final selection = TextSelection(
        baseOffset: unique,
        extentOffset: unique + 3,
      );
      await showMenu(selection);
      expect(tester.getRect(editor), editorRect);
      expect(tester.getRect(menu).right, lessThanOrEqualTo(320));
      expect(action('느낀 점'), findsNothing);
      expect(action('밑칠하기'), findsOneWidget);
      expect(controller.text, prose);
      expect(controller.selection, selection);
      state.hideToolbar();
      await tester.pumpAndSettle();
      expect(menu, findsNothing);
      expect(find.byKey(const ValueKey('page-number-swipe')), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'Create book, compose Korean, reopen and restore text and selection',
    (tester) async {
      final store = MemoryStore();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('책장'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('새 책'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '오래 곁에 둘 문장들');
      await tester.tap(find.text('책 만들고 쓰기'));
      await tester.pumpAndSettle();
      final editor = find.byKey(const ValueKey('page-text'));
      await tester.tap(editor);
      await tester.pump();
      const composing = TextEditingValue(
        text: '한글을 쓰는 사ㄹ',
        selection: TextSelection.collapsed(offset: 9),
        composing: TextRange(start: 7, end: 9),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(editor).controller!.value, composing);
      const committed = TextEditingValue(
        text: '한글을 쓰는 사람.\n천천히, 나의 속도로.',
        selection: TextSelection(baseOffset: 2, extentOffset: 6),
      );
      tester.testTextInput.updateEditingValue(committed);
      await tester.pumpAndSettle();
      expect(store.data.activePage!.text, committed.text);
      expect(store.data.activePage!.base, 2);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final restored = tester.widget<TextField>(editor).controller!.value;
      expect(restored.text, committed.text);
      expect(restored.selection, committed.selection);
      expect(find.text('저장됨'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Save failure is visible; retry persists the latest draft', (
    tester,
  ) async {
    final store = MemoryStore()..data = blankBookLibrary;
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    final editor = find.byKey(const ValueKey('page-text'));
    final controller = tester.widget<TextField>(editor).controller!;
    await tester.tap(editor);
    await tester.pumpAndSettle();
    store.fail = true;
    const value = TextEditingValue(
      text: '지워지면 안 되는 문ㅈ',
      selection: TextSelection.collapsed(offset: 12),
      composing: TextRange(start: 10, end: 12),
    );
    tester.testTextInput.updateEditingValue(value);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(editor).controller, same(controller));
    expect(controller.value, value);
    expect(find.text('저장 실패'), findsOneWidget);
    expect(
      find.text('글을 저장하지 못했어요.\n앱을 닫기 전에 ‘다시 저장’을 눌러 주세요.'),
      findsOneWidget,
    );
    expect(find.text('저장됨'), findsNothing);
    store.fail = false;
    await tester.tap(find.text('다시 저장'));
    await tester.pumpAndSettle();
    expect(store.data.activePage!.text, value.text);
    expect(find.text('저장됨'), findsOneWidget);
  });

  testWidgets(
    'Narrow screen restores long-page scroll and fits an open keyboard',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final store = MemoryStore();
      store.data = Library(
        books: const [
          Book(
            id: 'b',
            title: '긴 문장',
            originals: [RegisteredOriginal('o', '따라 쓸 문장입니다.')],
          ),
        ],
        records: const [WritingRecord(id: 'r', bookId: 'b', title: '필사 1')],
        pages: [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            text: List.filled(70, '천천히 적는 긴 한글 문장입니다.').join('\n'),
            scroll: 340,
            base: 10,
            extent: 10,
          ),
        ],
        activePageId: 'p',
        writing: true,
      );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      for (final label in ['책장', '담은 원문', '쓰기 도구']) {
        final menu = find.text(label).hitTestable();
        expect(tester.widget<Text>(menu).style!.fontSize, 16);
      }
      final editor = find.byKey(const ValueKey('page-text'));
      expect(tester.widget<TextField>(editor).scrollController!.offset, 340);
      tester.widget<TextField>(editor).scrollController!.jumpTo(710);
      await tester.pumpAndSettle();
      expect(store.data.activePage!.scroll, 710);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(editor).scrollController!.offset, 710);
      await tester.tap(editor);
      await tester.pumpAndSettle();
      final editorTop = tester.getTopLeft(editor);
      final title = find.byKey(const ValueKey('writing-title'));
      final titlePosition = tester.getTopLeft(title);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(editor), editorTop);
      expect(tester.getTopLeft(title), titlePosition);
      expect(tester.getRect(editor).bottom, lessThanOrEqualTo(524));
      final dismiss = find.widgetWithIcon(
        IconButton,
        CupertinoIcons.keyboard_chevron_compact_down,
      );
      final tools = find.descendant(
        of: find.byTooltip('쓰기 도구'),
        matching: find.byType(TextButton),
      );
      expect(find.byTooltip('쓰기 도구'), findsOneWidget);
      expect(tools.hitTestable(), findsOneWidget);
      expect(
        find.descendant(
          of: tools,
          matching: find.byIcon(CupertinoIcons.slider_horizontal_3),
        ),
        findsNothing,
      );
      expect(
        tester.getCenter(find.byKey(const ValueKey('page-number'))).dx,
        195,
      );
      expect(tester.getRect(dismiss).bottom, lessThanOrEqualTo(524));
      expect(tester.getSize(dismiss).shortestSide, greaterThanOrEqualTo(48));
      final focused = tester.widget<TextField>(editor);
      final controller = focused.controller!;
      final before = controller.value;
      final composing = before.copyWith(
        composing: const TextRange(start: 0, end: 1),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(dismiss).onPressed, isNull);
      await tester.tap(tools);
      await tester.pumpAndSettle();
      expect(find.byType(ToolsScreen), findsNothing);
      final notice = find.text('입력을 마친 뒤 쓰기 도구를 열어 주세요.');
      expect(notice, findsOneWidget);
      expect(
        tester.getRect(notice).bottom,
        lessThan(tester.getRect(tools).top),
      );
      expect(controller.value, composing);
      expect(focused.focusNode!.hasFocus, isTrue);
      tester.testTextInput.updateEditingValue(before);
      await tester.pumpAndSettle();
      expect(notice, findsNothing);
      await tester.tap(dismiss);
      await tester.pumpAndSettle();
      expect(focused.focusNode!.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(controller.value, before);
      expect(tester.takeException(), isNull);
      tester.view.viewInsets = const FakeViewPadding();
      await tester.pumpAndSettle();
      expect(dismiss, findsNothing);
      expect(tools, findsOneWidget);
      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // The paper controls must leave the same live editor usable with
      // enlarged system text and a narrow viewport, including a keyboard.
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.view.physicalSize = const Size(320, 640);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(editor).controller, same(controller));
      expect(tester.getSize(editor).height, greaterThan(80));
      expect(tester.getRect(editor).bottom, lessThanOrEqualTo(360));
      final original = find.byKey(const ValueKey('writing-originals'));
      final pageNumber = find.byKey(const ValueKey('page-number'));
      expect(tools.hitTestable(), findsOneWidget);
      final controls = [original, pageNumber, tools, dismiss];
      for (final control in controls) {
        expect(control.hitTestable(), findsOneWidget);
        final rect = tester.getRect(control);
        expect(rect.size.shortestSide, greaterThanOrEqualTo(48));
        expect(rect.bottom, lessThanOrEqualTo(360));
      }
      for (var i = 1; i < controls.length; i++) {
        expect(
          tester.getRect(controls[i - 1]).right,
          lessThanOrEqualTo(tester.getRect(controls[i]).left),
        );
      }

      focused.focusNode!.requestFocus();
      await tester.pumpAndSettle();
      final beforeTools = controller.value;
      await tester.tap(tools);
      tester.view.viewInsets = const FakeViewPadding();
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      expect(find.byType(ToolsScreen), findsOneWidget);
      expect(
        tester.getRect(find.byKey(const ValueKey('paper-panel-page'))),
        const Rect.fromLTWH(0, 0, 320, 640),
      );
      await tester.dragFrom(const Offset(5, 350), const Offset(240, 0));
      await tester.pumpAndSettle();
      expect(find.byType(ToolsScreen), findsNothing);
      expect(tester.widget<TextField>(editor).controller, same(controller));
      expect(controller.value, beforeTools);
      expect(focused.focusNode!.hasFocus, isFalse);
      expect(store.data.activePageId, 'p');
      expect(store.data.pages, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Writing tools change independently without replacing text or selection',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore();
      store.data = const Library(
        records: [WritingRecord(id: 'r', title: '필사 1')],
        pages: [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            text: '끝까지 남아야 하는 문장',
            base: 2,
            extent: 5,
          ),
        ],
        activePageId: 'p',
        writing: true,
      );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final editor = find.byKey(const ValueKey('page-text'));
      final controller = tester.widget<TextField>(editor).controller!;
      expect(find.text('Aa'), findsNothing);
      final writingTools = find.byTooltip('쓰기 도구');
      expect(writingTools, findsOneWidget);
      await tester.tap(writingTools);
      await tester.pumpAndSettle();
      expect(find.text('잉크').hitTestable(), findsOneWidget);
      expect(find.text('책과 기록'), findsNothing);
      expect(find.text('기록 관리'), findsNothing);
      expect(find.text('쓰는 인간체'), findsOneWidget);
      await tester.ensureVisible(find.text('나눔고딕'));
      await tester.tap(find.text('나눔고딕'));
      await tester.pumpAndSettle();
      expect(find.text('글꼴'), findsOneWidget);
      expect(find.text('글씨 설정'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
      await tester.pumpAndSettle();
      final settings = find.byTooltip('설정');
      expect(
        find.descendant(
          of: settings,
          matching: find.byIcon(CupertinoIcons.gear),
        ),
        findsOneWidget,
      );
      expect(tester.getSize(settings).height, greaterThanOrEqualTo(48));
      await tester.tap(settings);
      await tester.pumpAndSettle();
      expect(find.text('책장 설정'), findsOneWidget);
      expect(find.text('서재 기본값'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.gear), findsNothing);
      for (final index in [3, 2]) {
        await tester.tap(find.text(paperNames[index]));
        await tester.pumpAndSettle();
        expect(store.data.style.paperIndex, index);
      }
      expect(store.data.style.fontIndex, 2);
      expect(store.data.style.penIndex, 1);
      expect(find.text('글씨 쓰는 소리'), findsNothing);
      final effects = find.text('소리와 효과');
      expect(effects.hitTestable(), findsOneWidget);
      await tester.tap(effects);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('잉크 반응'));
      await tester.tap(find.widgetWithText(SwitchListTile, '잉크 반응'));
      await tester.pumpAndSettle();
      expect(store.data.style.penMotion, isFalse);
      final writingSound = find.widgetWithText(SwitchListTile, '글씨 쓰는 소리');
      await tester.ensureVisible(writingSound);
      expect(tester.widget<SwitchListTile>(writingSound).value, isFalse);
      final volume = find.byKey(const ValueKey('writing-sound-volume'));
      expect(volume, findsNothing);
      await tester.tap(writingSound);
      await tester.pumpAndSettle();
      expect(store.data.style.writingSound, isTrue);
      await tester.ensureVisible(volume);
      expect(tester.widget<Slider>(volume).value, 40);
      final track = tester.getRect(volume);
      await tester.tapAt(Offset(track.right - 28, track.center.dy));
      await tester.pumpAndSettle();
      final chosenVolume = store.data.style.writingSoundVolume;
      expect(chosenVolume, greaterThan(40));
      expect(find.text('$chosenVolume%'), findsOneWidget);
      await tester.ensureVisible(writingSound);
      await tester.tap(writingSound);
      await tester.pumpAndSettle();
      expect(volume, findsNothing);
      expect(store.data.style.writingSoundVolume, chosenVolume);
      await tester.tap(writingSound);
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(volume).value, chosenVolume);
      expect(store.data.style.pageSound, isFalse);
      expect(store.data.style.penMotion, isFalse);
      await tester.ensureVisible(effects);
      await tester.tap(effects);
      await tester.pumpAndSettle();
      expect(writingSound, findsNothing);
      await tester.tap(effects);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(writingSound).value, isTrue);
      for (var screen = 0; screen < 2; screen++) {
        await tester.tap(
          find.byKey(const ValueKey('paper-back')).hitTestable(),
        );
        await tester.pumpAndSettle();
      }
      await tester.tap(writingTools);
      await tester.pumpAndSettle();
      expect(find.text('잉크').hitTestable(), findsOneWidget);
      final gothic = find.widgetWithText(TextButton, '나눔고딕');
      final toolPaper = find.descendant(
        of: find.byType(ToolsScreen),
        matching: find.byType(PaperBackdrop),
      );
      final panel = panelPaperColor(paperColors[2]);
      expect(tester.widget<PaperBackdrop>(toolPaper).color, panel);
      expect(
        find.ancestor(
          of: gothic,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.selected == true,
          ),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(editor).controller, same(controller));
      expect(controller.text, '끝까지 남아야 하는 문장');
      expect(
        controller.selection,
        const TextSelection(baseOffset: 2, extentOffset: 5),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'First guided Korean input persists without replacing the editor',
    (tester) async {
      final store = MemoryStore();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final editor = find.byKey(const ValueKey('page-text'));
      expect(editor, findsNothing);
      expect(find.text('오늘의 필사'), findsNothing);
      expect(find.text('김영랑 · 돌담에 속삭이는 햇발'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('first-example-start')));
      await tester.pumpAndSettle();
      expect(editor, findsOneWidget);
      expect(store.data.books, isEmpty);
      expect(store.data.records, isEmpty);
      final controller = tester.widget<TextField>(editor).controller!;
      await tester.tap(editor);
      await tester.pumpAndSettle();
      expect(store.data.records, isEmpty);
      const composing = TextEditingValue(
        text: 'ㅎ',
        selection: TextSelection.collapsed(offset: 1),
        composing: TextRange(start: 0, end: 1),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(editor).controller, same(controller));
      expect(controller.value, composing);
      expect(store.data.activeRecord?.bookId, isNull);
      expect(store.data.records.length, 1);
      expect(store.data.pages.single.text, 'ㅎ');
      expect(store.data.style.penIndex, 1);
      expect(store.data.pages.single.inkRuns.single.ink.color, 1);
      await tester.enterText(editor, '한 문장 🌿');
      await tester.pumpAndSettle();
      final id = store.data.activePageId;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(editor).controller!.text, '한 문장 🌿');
      expect(store.data.activePageId, id);
      expect(
        find.byKey(const ValueKey('notebook-passage-scene')),
        findsOneWidget,
      );
      expect(find.text('글의 상황'), findsOneWidget);
      final bind = find.byKey(const ValueKey('bind-written-paper'));
      await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
      await tester.pumpAndSettle();
      expect(store.data.books, isEmpty);
      expect(store.data.activeRecord!.bookId, isNull);
      expect(find.text('이전 필사'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(bind);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(store.data.books, isEmpty);
      await tester.tap(bind);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('first-book-title')),
        '나의 필사',
      );
      await tester.tap(find.text('책 만들고 담기'));
      await tester.pumpAndSettle();
      expect(store.data.activePageId, id);
      expect(store.data.activeBook?.title, '나의 필사');
      expect(
        store.data.activeRecord!.originals.single.citation,
        startsWith('돌담에 속삭이는 햇발 · 김영랑'),
      );
      expect(bind, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'New paper stays ephemeral until input, and does not disturb a saved page',
    (tester) async {
      final store = MemoryStore()..data = blankBookLibrary;
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final editor = find.byKey(const ValueKey('page-text'));
      await tester.enterText(editor, '먼저 남긴 글');
      await tester.pumpAndSettle();
      final firstId = store.data.activePageId;
      await addWritingFromContents(tester);
      expect(tester.widget<TextField>(editor).controller!.text, '');
      await addWritingFromContents(tester);
      expect(store.data.records.length, 1);
      expect(store.data.activePageId, firstId);
      await tester.enterText(editor, '새 종이에 남긴 글');
      await tester.pumpAndSettle();
      expect(store.data.records.length, 2);
      expect(store.data.pages.first.text, '먼저 남긴 글');
      expect(store.data.activePage!.text, '새 종이에 남긴 글');
    },
  );

  testWidgets('Move a legacy record into a new book', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final store = MemoryStore()
      ..data = const Library(
        records: [WritingRecord(id: 'r', title: '이전 기록')],
        pages: [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            text: '쓰고 나서 책으로 묶는 문장',
          ),
        ],
        activePageId: 'p',
        writing: true,
      ).copy(lastBackupAt: DateTime(2026, 12, 1, 11, 8));
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    final editor = find.byKey(const ValueKey('page-text'));
    final pageId = store.data.activePageId;
    final controller = tester.widget<TextField>(editor).controller!;
    final source = find.byKey(const ValueKey('writing-originals'));
    final pageNumber = find.byKey(const ValueKey('page-number'));
    final menu = find.byTooltip('쓰기 도구');
    expect(
      tester.getRect(source).right,
      lessThanOrEqualTo(tester.getRect(pageNumber).left),
    );
    expect(tester.getCenter(pageNumber).dx, 195);
    expect(
      tester.getRect(menu).left,
      greaterThanOrEqualTo(tester.getRect(pageNumber).right),
    );
    expect(tester.getSize(source).height, greaterThanOrEqualTo(48));

    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('tool-paper-specimen')).hitTestable(),
      findsOneWidget,
    );
    expect(find.text('쪽 목록'), findsNothing);
    expect(find.text('기기 동기화'), findsNothing);
    expect(find.text('책에 넣기'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(pageNumber);
    await tester.pumpAndSettle();
    expect(find.text('이 쪽 낭독'), findsNothing);
    final bind = find.text('책에 넣기');
    await tester.ensureVisible(bind);
    await tester.tap(bind);
    await tester.pumpAndSettle();
    await tester.tap(find.text('새 책 만들기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '나중에 지은 책 이름');
    await tester.tap(find.text('책 만들고 쓰기'));
    await tester.pumpAndSettle();
    expect(store.data.records.length, 1);
    expect(store.data.books.single.title, '나중에 지은 책 이름');
    expect(store.data.records.single.bookId, store.data.books.single.id);
    expect(store.data.activePageId, pageId);
    expect(tester.widget<TextField>(editor).controller, same(controller));
    expect(controller.text, '쓰고 나서 책으로 묶는 문장');

    await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('설정'));
    await tester.pumpAndSettle();
    expect(find.textContaining('11,172'), findsNothing);
    final archive = find.text('기록 관리');
    expect(archive.hitTestable(), findsOneWidget);
    addTearDown(tester.view.resetPadding);
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    await tester.pumpAndSettle();
    await tester.ensureVisible(archive);
    await tester.pumpAndSettle();
    await tester.tap(archive);
    await tester.pumpAndSettle();

    final panel = find.byKey(const ValueKey('paper-panel-page'));
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.getSize(panel), tester.view.physicalSize);
    final backdrop = find.descendant(
      of: panel,
      matching: find.byType(PaperBackdrop),
    );
    expect(tester.getRect(backdrop), tester.getRect(panel));
    final background = tester.widget<PaperBackdrop>(backdrop);
    expect(background.coverIndex, isNull);
    expect(background.binding.enabled, isFalse);
    expect(
      tester
          .getTopLeft(find.byKey(const ValueKey('paper-back')).hitTestable())
          .dy,
      greaterThanOrEqualTo(47),
    );
    expect(find.text('전체 백업 내보내기'), findsOneWidget);
    expect(find.textContaining('마지막 내보내기 12월 1일'), findsOneWidget);
    expect(find.text('오전 11:08'), findsOneWidget);
    expect(find.text('백업에서 가져오기'), findsOneWidget);
    expect(find.text('이 글을 텍스트로 내보내기'), findsOneWidget);
  });

  testWidgets('Saved originals stay available without a guide', (tester) async {
    const source = '먼저 골라 둔 원문\n\n다음에 골라 둔 원문';
    const written = '먼저 골라 둔 원문\n다음에 골라';
    final store = MemoryStore()
      ..data = const Library(
        books: [
          Book(
            id: 'b',
            title: '책',
            originals: [RegisteredOriginal('o', source)],
          ),
        ],
        records: [WritingRecord(id: 'r', bookId: 'b', title: '필사')],
        pages: [WritingPage(id: 'p', recordId: 'r', number: 1)],
        activePageId: 'p',
        writing: true,
      );
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    final editor = find.byKey(const ValueKey('page-text'));
    await tester.enterText(editor, written);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(editor);
    expect(field.controller!.text, written);
    expect(field.focusNode!.hasFocus, isFalse);
    expect(find.byKey(const ValueKey('transcription-reference')), findsNothing);
    expect(store.data.books.single.originals.single.text, source);
    await tester.tap(find.byKey(const ValueKey('writing-originals')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('o')));
    await tester.pumpAndSettle();
    final original = find.byKey(const ValueKey('source-reading-text'));
    expect(tester.widget<Text>(original).textSpan!.toPlainText(), source);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Unreadable data shows recovery screen without saving', (
    tester,
  ) async {
    final store = UnreadableStore();
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('기록을 불러오지 못했습니다.'), findsOneWidget);
    expect(store.writes, 0);
  });
}

class UnreadableStore implements LibraryStore {
  int writes = 0;
  @override
  Future<Library> load() async => throw const FormatException('broken');
  @override
  Future<void> save(Library library) async {
    writes++;
  }

  @override
  Future<void> close() async {}
}
