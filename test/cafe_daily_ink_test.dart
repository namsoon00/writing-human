import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_home.dart';
import 'package:writing_human/ui/cafe_ink_stroke.dart';
import 'package:writing_human/ui/ink_reveal.dart';
import 'package:writing_human/ui/paper.dart';

void main() {
  testWidgets(
    'the daily nib paints while the next Hangul syllable stays live',
    (tester) async {
      final paths = await tester.runAsync(CafeInkStroke.load);
      final glyphs = CafeEditorial.dailyLines.join().replaceAll(' ', '');
      expect(paths!.keys, unorderedEquals(glyphs.characters.toSet()));
      final text = TextEditingController();
      final focus = FocusNode();
      final paper = GlobalKey();
      final style = writingTextStyle(0, size: 28, color: Colors.black);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RepaintBoundary(
              key: paper,
              child: InkReveal(
                enabled: true,
                strokeStyle: style,
                controller: text,
                focus: focus,
                child: TextField(
                  controller: text,
                  focusNode: focus,
                  style: style,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.showKeyboard(find.byType(TextField));
      await tester.pump();

      const first = TextEditingValue(
        text: '한',
        selection: TextSelection.collapsed(offset: 1),
        composing: TextRange(start: 0, end: 1),
      );
      tester.testTextInput.updateEditingValue(first);
      await tester.pump();
      expect(text.value, first);
      const next = TextEditingValue(
        text: '한ㅈ',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 1, end: 2),
      );
      tester.testTextInput.updateEditingValue(next);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 85));
      expect(text.value, next);
      final boundary =
          paper.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final moving = await tester.runAsync(() => boundary.toImage());
      expect(moving, isNotNull);
      await tester.pump(const Duration(milliseconds: 250));
      expect(text.value, next);
      final still = await tester.runAsync(() => boundary.toImage());
      expect(still, isNotNull);
      final movingBytes = await tester.runAsync(() => moving!.toByteData());
      final stillBytes = await tester.runAsync(() => still!.toByteData());
      expect(
        movingBytes!.buffer.asUint8List(),
        isNot(stillBytes!.buffer.asUint8List()),
      );
      moving!.dispose();
      still!.dispose();

      await tester.pumpWidget(const SizedBox());
      text.dispose();
      focus.dispose();
    },
  );
}
