import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/source/originals.dart';
import 'package:writing_human/ui/catalog_passage_page.dart';
import 'package:writing_human/ui/paper.dart';
import 'package:writing_human/ui/source_reading.dart';

const poem = '한동안 조용하게 피아노를 두드리시네\n\n밤에도 마음으로 기도합니다';

void expectOriginalWords(RenderParagraph paragraph, String original) {
  final display = paragraph.text.toPlainText();
  expect(display.length, original.length);
  for (var i = 0; i < original.length; i++) {
    expect(display[i], original[i] == ' ' ? anyOf(' ', '\n') : original[i]);
  }
  for (final word in RegExp(r'\S+').allMatches(original)) {
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: word.start, extentOffset: word.end),
    );
    expect(
      boxes.map((box) => box.top).toSet(),
      hasLength(1),
      reason: word.group(0),
    );
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader(developmentSerif)..addFont(
          rootBundle.load('assets/fonts/WritingHumanDevelopment-Regular.ttf'),
        ))
        .load();
  });

  void configure(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 780);
    tester.platformDispatcher.textScaleFactorTestValue = 1.65;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  testWidgets('Catalogue poem preserves hard lines and complete words', (
    tester,
  ) async {
    configure(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: developmentSerif),
        home: const Scaffold(
          body: CatalogPassagePage(
            scrollKey: ValueKey('poem-scroll'),
            title: '밤',
            author: '합성 원문',
            text: poem,
            readingLines: ['한동안 조용하게 피아노를 두드리시네', '', '밤에도 마음으로 기도합니다'],
            attribution: SizedBox(),
          ),
        ),
      ),
    );
    final quote = find.byKey(const ValueKey('catalog-reading-quote'));
    final display = tester.widget<Text>(quote);
    expect(display.semanticsLabel, poem);
    expect(display.data, isNot(poem));
    expectOriginalWords(
      tester.renderObject<RenderParagraph>(
        find.descendant(of: quote, matching: find.byType(RichText)),
      ),
      poem,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Saved original wraps words and maps a tapped position to the source',
    (tester) async {
      configure(tester);
      const original = RegisteredOriginal('poem', poem);
      int? savedOffset;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: developmentSerif),
          home: Scaffold(
            body: SourceReading(
              originals: const [original],
              initialOriginalId: original.id,
              match: const OriginalMatch(original, 0, 1),
              transcribeLabel: '필사하기',
              onSetPosition: (source, offset) async {
                expect(source.text, poem);
                savedOffset = offset;
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final body = find.byKey(const ValueKey('source-reading-text'));
      final firstLine = poem.substring(0, poem.indexOf('\n') + 1);
      final reading = tester.renderObject<RenderParagraph>(
        find.descendant(of: body, matching: find.byType(RichText)),
      );
      expectOriginalWords(reading, firstLine);
      expect(reading.text.toPlainText(), isNot(firstLine));

      await tester.tap(find.byTooltip('원문 더 보기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('필사 위치 고르기'));
      await tester.pumpAndSettle();
      final choice = find.byKey(const ValueKey('source-reading-text'));
      final editable = find.descendant(
        of: choice,
        matching: find.byType(EditableText),
      );
      final render = tester.state<EditableTextState>(editable).renderEditable;
      final offset = poem.indexOf('피아노를');
      final rect = render.getLocalRectForCaret(TextPosition(offset: offset));
      await tester.tapAt(
        render.localToGlobal(rect.centerLeft + const Offset(1, 0)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('이 위치에서 이어 쓰기'));
      await tester.pumpAndSettle();
      expect(savedOffset, offset);
      expect(tester.takeException(), isNull);
    },
  );
}
