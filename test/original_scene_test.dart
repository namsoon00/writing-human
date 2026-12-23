import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/source/original_scene.dart';
import 'package:writing_human/source/first_transcription.dart';
import 'package:writing_human/source/novel_passages.dart';
import 'package:writing_human/source/representative_shelf.dart';
import 'package:writing_human/source/transcription_comparison.dart';
import 'package:writing_human/source/shorts_excerpts.dart';
import 'package:writing_human/ui/editor.dart';
import 'package:writing_human/ui/source_reading.dart';
import 'package:writing_human/ui/transcription_scene_note.dart';

void main() {
  test('The first poem has its own scene and illustration', () {
    final scene = OriginalScene.forOriginal(firstExampleOriginal);
    expect(scene?.hasContext, isTrue);
    expect(scene?.illustration, firstExampleIllustration);
  });
  test('The market road passage has its own matching illustration', () {
    final passage = recommendedKoreanDailyPassages.singleWhere(
      (p) => p.citation.endsWith('장터가 가까워질 때'),
    );
    final scene = OriginalScene.forOriginal(
      RegisteredOriginal('market', passage.text, citation: passage.citation),
    );
    expect(
      scene?.illustration,
      'assets/images/passage-buckwheat-market-road.webp',
    );
  });
  test(
    'progress counts matched graphemes and leaves skipped source uncovered',
    () {
      const original = RegisteredOriginal('guide', '봄빛이다. 바다를 보는 오후다.');
      final comparison = TranscriptionComparison(original);
      final skipped = comparison.progressFor('바다를 보는 오후다.');
      expect(skipped.matched, greaterThan(0));
      expect(skipped.matched, lessThan(skipped.total));
      expect(skipped.complete, isFalse);
      final complete = comparison.progressFor('봄빛이다\n바다를 보는 오후다.');
      expect(complete.matched, complete.total);
      expect(complete.complete, isTrue);
      final resumed = TranscriptionComparison(
        original,
        sourceOffset: '봄빛이다. '.length,
      ).progressFor('바다를 보는 오후다.');
      expect(resumed.matched, skipped.matched);
      expect(resumed.total, skipped.total);
      expect(resumed.complete, isFalse);
    },
  );
  test(
    'A typo still completes the transcription when the ending is written',
    () {
      const source = '지난 일은 떠올렸을 때 마음이 즐거워지는 것만 생각해요.';
      final comparison = TranscriptionComparison(
        const RegisteredOriginal('guide', source),
      );

      final typed = comparison.progressFor(source.replaceFirst('마음', '미음'));
      expect(typed.total, 23);
      expect(typed.matched, 22);
      expect(typed.complete, isTrue);
      expect(
        comparison.progressFor(source.replaceFirst('마음', '음')).complete,
        isFalse,
      );
      expect(comparison.progressFor(source).matched, typed.total);
    },
  );
  test('Hangul can be copied with or without its parenthetical Hanja', () {
    const source = '영변(寧邊)에 약산（藥山）\n진달래꽃을 뿌리오리다.';
    const withoutHanja = '영변에 약산\n진달래꽃을 뿌리오리다.';
    const original = RegisteredOriginal('poem', source);
    final comparison = TranscriptionComparison(original);

    for (final written in [withoutHanja, source]) {
      final progress = comparison.progressFor('$written\n\n내 생각');
      expect(progress.complete, isTrue);
      expect(progress.matched, progress.total);
      expect(progress.writingEnd, written.length);
      expect(comparison.isComplete(written), isTrue);
      expect(comparison.sourceOffsetFor(written), source.length);
    }
    expect(comparison.progressFor('영변에 약산\n진달래꽃을').complete, isFalse);
    expect(comparison.remainderFor('영변에'), ' 약산（藥山）\n진달래꽃을 뿌리오리다.');
    expect(
      TranscriptionComparison(
        original,
        sourceOffset: source.indexOf('邊'),
      ).remainderFor('에 '),
      '약산（藥山）\n진달래꽃을 뿌리오리다.',
    );
    const actualWords = RegisteredOriginal('other', '한글(설명)과 山이 나온다.');
    final required = TranscriptionComparison(actualWords);
    expect(required.progressFor('한글과 山이 나온다.').complete, isFalse);
    expect(required.isComplete('한글(설명)과 이 나온다.'), isFalse);
  });

  test('A final typo completes only after the last syllable is attempted', () {
    const source = '지난 일은 떠올렸을 때 마음이 즐거워지는 것만 생각해요.';
    const partial = '지난 일은 떠올렸을 때 마음이 즐거워지는 것만 생각해';
    final comparison = TranscriptionComparison(
      const RegisteredOriginal('guide', source),
    );

    expect(comparison.progressFor(partial).complete, isFalse);
    expect(comparison.progressFor('$partial\n\n내 생각').complete, isFalse);
    const finished = '$partial유.';
    final completed = comparison.progressFor('$finished\n\n내 생각');
    expect(completed.complete, isTrue);
    expect(completed.writingEnd, finished.length);
  });
  test('Every representative excerpt has an editorial note', () {
    for (final work in representativeWorldWorks) {
      for (final passage in worldShelfPassages(work)) {
        final original = RegisteredOriginal(
          work.key,
          passage.text,
          citation: shelfPassageCitation(work.citation, passage),
        );
        expect(passage.scene, isNotNull, reason: passage.label);
        final current = curatedWorldShelfPassages(work)
            .where(
              (entry) =>
                  entry.label == passage.label && entry.text == passage.text,
            )
            .firstOrNull;
        expect(
          OriginalScene.forOriginal(original)?.description,
          current?.scene ?? passage.scene,
          reason: passage.label,
        );
      }
    }
    for (final work in representativeKoreanWorks.where((work) => !work.prose)) {
      final note = representativeKoreanScene('', work.citation);
      expect(note?.description, isNotEmpty, reason: work.title);
    }
    for (final novel in translatedNovels) {
      for (final passage in novel.passages) {
        expect(passage.scene, isNotEmpty, reason: passage.label);
      }
    }
  });

  test(
    'An existing Blue Carbuncle excerpt gets its scene and illustration',
    () {
      final holmes = representativeWorldWorks.singleWhere(
        (work) => work.key == 'translated-novel-23022',
      );
      final passage = holmes.passage;
      final original = RegisteredOriginal.fromJson(
        RegisteredOriginal(
          'saved-holmes',
          passage.text,
          citation: shelfPassageCitation(holmes.citation, passage),
        ).toJson(),
      );
      final scene = OriginalScene.forOriginal(original);
      expect(scene?.description, contains('낡은 모자'));
      expect(scene?.illustration, isNotNull);
      expect(OriginalScene.forOriginal(original.edited('내 글', '')), isNull);
    },
  );

  test('each Shorts excerpt resolves to its own scene and picture', () {
    for (final excerpt in shortsExcerpts) {
      final original = RegisteredOriginal(
        excerpt.id,
        excerpt.text,
        citation: '${excerpt.citation} · ${excerpt.label}',
      );
      final restored = RegisteredOriginal.fromJson(original.toJson());
      final scene = OriginalScene.forOriginal(restored)!;
      expect(scene.description, excerpt.scene);
      expect(scene.preview, excerpt.scenePreview);
      expect(scene.illustration, excerpt.illustration);
      expect(
        OriginalScene.forOriginal(
          original.edited('다른 글', original.citation),
        )?.description,
        isNot(excerpt.scene),
      );
    }
  });

  test('Only prepared scenes accompany a passage, including after OCR', () {
    for (final original in [
      const RegisteredOriginal('mixed', '빗소리를 들으니 고향이 그리웠다.'),
      const RegisteredOriginal('unplaced', '가나다', citation: '여름 · 첫 장'),
      const RegisteredOriginal('photo', '', photoId: '1'),
      const RegisteredOriginal('ocr', '빗소리가 들려온다.', photoId: '1'),
      RegisteredOriginal(
        'saved-photo',
        shortsExcerpts.first.text,
        citation: shortsExcerpts.first.citation,
        photoId: '1',
      ),
    ]) {
      expect(OriginalScene.forOriginal(original), isNull);
    }
  });

  testWidgets(
    'A full source is available from the menu without obscuring the passage',
    (tester) async {
      const citation =
          '은하철도의 밤 · 미야자와 겐지 · 1. 오후 수업 · 발췌 · https://example.com/book';
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SourceReading(
              originals: [
                RegisteredOriginal(
                  'saved',
                  '캄파넬라가 손을 들었습니다',
                  citation: citation,
                ),
              ],
              initialOriginalId: 'saved',
              transcribeLabel: '필사하기',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('은하철도의 밤 · 미야자와 겐지'), findsOneWidget);
      expect(find.text(citation), findsNothing);
      expect(find.byType(TranscriptionSceneNote), findsNothing);
      await tester.tap(find.byTooltip('원문 더 보기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('출처 정보'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SelectableText>(find.byType(SelectableText)).data,
        citation,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('은하철도의 밤 · 미야자와 겐지'), findsOneWidget);
    },
  );

  testWidgets(
    'both writing layouts show the passage and keep context in reading',
    (tester) async {
      final excerpt = shortsExcerpts[3];
      final original = RegisteredOriginal(
        excerpt.id,
        excerpt.text,
        citation: '${excerpt.citation} · ${excerpt.label}',
      );
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);

      final body = find.byKey(const ValueKey('page-text'));
      final quote = find.byKey(const ValueKey('transcription-reference'));
      final scene = find.byType(TranscriptionSceneNote);
      for (final cafe in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              resizeToAvoidBottomInset: false,
              body: Padding(
                padding: const EdgeInsets.only(bottom: 290),
                child: PageEditor(
                  key: ValueKey(cafe),
                  page: WritingPage(
                    id: 'p',
                    recordId: 'r',
                    number: 1,
                    guidedOriginalId: original.id,
                  ),
                  originals: [original],
                  cafeFocus: cafe,
                  onChanged: (_, _, _, _, _) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(scene, findsNothing);
        expect(quote, findsOneWidget);
        expect(
          tester.getTopLeft(quote).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(body).dy),
        );
        await tester.enterText(body, '지난 일');
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(body).controller!.text, '지난 일');
        expect(scene, findsNothing);
        expect(tester.takeException(), isNull);
        if (cafe) {
          await tester.tap(quote);
          await tester.pumpAndSettle();
          expect(find.text(excerpt.scene), findsOneWidget);
          final workTitle = find.text(excerpt.title);
          expect(workTitle, findsOneWidget);
          expect(find.text(excerpt.author), findsOneWidget);
          expect(find.text(original.citation), findsNothing);
          Navigator.of(tester.element(workTitle)).pop();
          await tester.pumpAndSettle();
        }
      }

      tester.view.resetViewInsets();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SourceReading(
              originals: [original],
              initialOriginalId: original.id,
              transcribeLabel: '필사하기',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(excerpt.scene), findsOneWidget);
      expect(
        find.descendant(of: scene, matching: find.byType(Image)),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a small writing surface keeps the original and preserves composing text',
    (tester) async {
      final excerpt = shortsExcerpts.first;
      final original = RegisteredOriginal(
        excerpt.id,
        excerpt.text,
        citation: '${excerpt.citation} · ${excerpt.label}',
      );
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 352);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            resizeToAvoidBottomInset: false,
            body: Padding(
              padding: const EdgeInsets.only(top: 84, bottom: 360),
              child: PageEditor(
                page: WritingPage(
                  id: 'p',
                  recordId: 'r',
                  number: 1,
                  guidedOriginalId: original.id,
                ),
                originals: [original],
                onChanged: (_, _, _, _, _) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final body = find.byKey(const ValueKey('page-text'));
      final quote = find.byKey(const ValueKey('transcription-reference'));
      final scene = find.byType(TranscriptionSceneNote);
      expect(scene, findsNothing);
      expect(quote, findsOneWidget);
      expect(
        tester.getBottomLeft(body).dy,
        lessThanOrEqualTo(tester.getTopLeft(quote).dy),
      );
      await tester.showKeyboard(body);
      const composing = TextEditingValue(
        text: '봄',
        selection: TextSelection.collapsed(offset: 1),
        composing: TextRange(start: 0, end: 1),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pumpAndSettle();
      expect(scene, findsNothing);
      expect(quote, findsOneWidget);
      expect(tester.widget<TextField>(body).controller!.value, composing);
      expect(tester.takeException(), isNull);
    },
  );
}
