import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/source/wikisource_preview.dart';
import 'package:writing_human/ui/work_illustration.dart';

import 'source_intake_test.dart'
    show
        FakeIntake,
        bodyField,
        open,
        place,
        transcriptionGuide,
        transcriptionReference;
import 'widget_test.dart' show MemoryStore;

void main() {
  testWidgets('Notebook context yields to three complete lines while typing', (
    tester,
  ) async {
    const written = '배가 좀 아파서유';
    const quote =
        '“배가 좀 아파서유!”하고 풀 위에 슬며시 쓰러지니까 장인님은 약이 올랐다.\n'
        '저도 논에서 철벙철벙 둑으로 올라왔다.\n'
        '둑에서 내 멱살을 움켜잡았다.\n'
        '뺨을 치는 것이 아닌가……';
    final work = WikisourceWork.reviewed[2036]!;
    final store = MemoryStore()
      ..data = Library(
        records: [
          WritingRecord(
            id: 'r',
            title: '필사',
            originals: [
              RegisteredOriginal(
                'o',
                quote,
                citation: '${work.citation} · 발췌 · 논에서 벌어진 일',
              ),
            ],
          ),
        ],
        pages: const [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            text: written,
            base: 9,
            extent: 9,
            guidedOriginalId: 'o',
          ),
        ],
        activePageId: 'p',
        writing: true,
      );
    await open(tester, store, FakeIntake());
    final field = tester.widget<TextField>(bodyField);
    final value = field.controller!.value;
    final writes = store.writes;
    final scene = find.byKey(const ValueKey('notebook-passage-scene'));
    expect(transcriptionGuide, findsOneWidget);
    expect(scene, findsOneWidget);
    final heading = find.descendant(of: scene, matching: find.text('글의 상황'));
    final description = find.text('일하던 논에서 배가 아프다고 드러눕자 장인님이 달려와요.');
    expect(heading, findsOneWidget);
    expect(
      tester.getTopLeft(heading).dy,
      lessThan(tester.getTopLeft(description).dy),
    );
    expect(
      tester.getBottomLeft(scene).dy,
      lessThan(tester.getBottomLeft(place).dy),
    );
    expect(tester.getTopLeft(scene).dy, greaterThan(422));
    expect(description, findsOneWidget);
    expect(
      tester
          .widget<WorkIllustration>(
            find.descendant(of: scene, matching: find.byType(WorkIllustration)),
          )
          .asset,
      endsWith('source-spring-farm.webp'),
    );

    tester.view.physicalSize = const Size(320, 640);
    tester.view.viewInsets = const FakeViewPadding(bottom: 290);
    await tester.showKeyboard(bodyField);
    await tester.pumpAndSettle();
    expect(scene, findsNothing);
    expect(transcriptionGuide, findsNothing);
    final viewport = find.descendant(
      of: transcriptionReference,
      matching: find.byType(SingleChildScrollView),
    );
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: viewport, matching: find.byType(RichText)),
    );
    final sourceLine = paragraph.getFullHeightForCaret(
      const TextPosition(offset: 0),
    );
    expect(tester.getSize(viewport).height, closeTo(sourceLine * 3, 2));
    expect(
      tester.getSize(bodyField).height,
      greaterThanOrEqualTo(field.style!.fontSize! * field.style!.height!),
    );
    expect(field.controller!.value, value);

    field.focusNode!.unfocus();
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(scene, findsOneWidget);
    expect(transcriptionGuide, findsOneWidget);
    expect(field.controller!.value, value);
    expect(store.data.activePage!.text, written);
    expect(store.writes, writes);
    expect(tester.takeException(), isNull);
  });
}
