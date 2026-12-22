import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/ui/editor.dart';
import 'package:writing_human/ui/paper.dart';
import 'package:writing_human/ui/paper_word_text.dart';

import 'widget_test.dart' show MemoryStore;

void main() {
  setUpAll(() async {
    await (FontLoader(appFontFamily)..addFont(
          rootBundle.load('assets/fonts/WritingHumanDevelopment-Regular.ttf'),
        ))
        .load();
  });

  testWidgets('First paper keeps the poem in two lines at phone widths', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = MemoryStore();
    tester.view.physicalSize = const Size(320, 690);
    await tester.pumpWidget(WritingHumanApp(store: store));
    final passage = find.byKey(const ValueKey('first-example-passage'));
    final start = find.byKey(const ValueKey('first-example-start'));
    for (final size in [const Size(320, 690), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      final render = tester.renderObject<RenderParagraph>(
        find.descendant(of: passage, matching: find.byType(RichText)),
      );
      final text = render.text.toPlainText();
      expect(text, '내 마음 고요히 고운 봄길 위에\n오늘 하루 하늘을 우러르고 싶다.');
      final lines = render.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: text.length),
      );
      expect(lines.map((box) => box.top).toSet(), hasLength(2));
      expect(start.hitTestable(), findsOneWidget);
      expect(tester.getSize(start).height, greaterThanOrEqualTo(48));
      final label = tester.renderObject<RenderParagraph>(
        find.descendant(of: start, matching: find.text('필사하기')),
      );
      expect(label.text.style!.fontFamily, appFontFamily);
      expect(
        find.byKey(const ValueKey('first-example-own-original')).hitTestable(),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('first-example-blank')).hitTestable(),
        findsOneWidget,
      );
    }
    tester.view.physicalSize = const Size(320, 600);
    tester.platformDispatcher.textScaleFactorTestValue = 1.8;
    await tester.pumpAndSettle();
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    expect(start.hitTestable(), findsOneWidget);
    expect(
      find.byKey(const ValueKey('first-example-blank')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    expect(store.writes, 0);
  });

  testWidgets(
    'Narrow cafe paper wraps the last word and retains edit offsets',
    (tester) async {
      tester.view.physicalSize = const Size(320, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const sentence = '고요한 순간에 마음이 머무른다.';
      String? saved;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: appFontFamily),
          home: Scaffold(
            body: PageEditor(
              page: const WritingPage(
                id: 'p',
                recordId: 'r',
                number: 1,
                text: sentence,
              ),
              cafeFocus: true,
              onChanged: (_, value, _, _, _) => saved = value,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('page-text'));
      final controller = tester.widget<TextField>(field).controller!;
      final editable = tester
          .state<EditableTextState>(find.byType(EditableText))
          .renderEditable;
      final start = sentence.indexOf('머무른다.');
      final positions = [
        for (var i = start; i < sentence.length; i++)
          editable
              .getRectForComposingRange(TextRange(start: i, end: i + 1))!
              .top,
      ];
      expect(positions.toSet(), hasLength(1));
      expect(editable.text!.toPlainText(), sentence);
      expect(controller.text, sentence);
      await tester.showKeyboard(field);
      final composing = TextEditingValue(
        text: '$sentence 한ㄱ',
        selection: TextSelection.collapsed(offset: sentence.length + 3),
        composing: TextRange(
          start: sentence.length + 1,
          end: sentence.length + 3,
        ),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      expect(controller.value, composing);
      final committed = composing.copyWith(
        text: '$sentence 한글',
        composing: TextRange.empty,
      );
      tester.testTextInput.updateEditingValue(committed);
      await tester.pumpAndSettle();
      expect(controller.value, committed);
      expect(saved, committed.text);
      expect(tester.takeException(), isNull);
    },
  );

  test('Guide wrap takes account of the already occupied part of a line', () {
    const text = ' 머무른다. 다음 문장';
    const style = TextStyle(fontFamily: 'Ahem', fontSize: 20);
    final display = wrapPaperWords(
      text,
      style: style,
      direction: TextDirection.ltr,
      scaler: TextScaler.noScaling,
      width: 180,
      firstLineOccupied: 140,
    );
    expect(display.startsWith('\n머무른다.'), isTrue);
    expect(display.length, text.length);
    expect(display.replaceAll('\n', ' '), text);
  });
}
