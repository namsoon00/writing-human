import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/ui/paper_word_text.dart';
import 'package:writing_human/ui/paper.dart';

void main() {
  testWidgets('Korean labels wrap at word boundaries and retain their name', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 85,
            child: PaperWordText(
              '크리스마스 캐럴',
              style: TextStyle(fontSize: 14, fontFamily: 'Ahem'),
            ),
          ),
        ),
      ),
    );
    final label = tester.widget<Text>(
      find.descendant(
        of: find.byType(PaperWordText),
        matching: find.byType(Text),
      ),
    );
    expect(label.semanticsLabel ?? label.data, '크리스마스 캐럴');
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byType(PaperWordText),
        matching: find.byType(RichText),
      ),
    );
    final text = label.data!;
    final word = text.indexOf('크리스마스');
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: word, extentOffset: word + '크리스마스'.length),
    );
    expect(boxes.map((box) => box.top).toSet(), hasLength(1));
  });

  testWidgets('A narrow recommended cover keeps 크리스마스 on one line', (
    tester,
  ) async {
    await (FontLoader(appFontFamily)..addFont(
          rootBundle.load('assets/fonts/WritingHumanDevelopment-Regular.ttf'),
        ))
        .load();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: appFontFamily),
        home: const Center(
          child: BookCover(
            title: '크리스마스 캐럴',
            width: 78,
            variant: 2,
            illustration: SizedBox(),
          ),
        ),
      ),
    );
    final coverTitle = find.byType(PaperWordText);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: coverTitle, matching: find.byType(RichText)),
    );
    final boxes = paragraph.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: 5),
    );
    expect(boxes.map((box) => box.top).toSet(), hasLength(1));
  });
}
