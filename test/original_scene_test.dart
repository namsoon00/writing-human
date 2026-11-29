import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/source/original_scene.dart';
import 'package:writing_human/source/shorts_excerpts.dart';
import 'package:writing_human/ui/editor.dart';
import 'package:writing_human/ui/transcription_scene_note.dart';

void main() {
  testWidgets('each Shorts excerpt uses its own bundled picture', (
    tester,
  ) async {
    for (final excerpt in shortsExcerpts) {
      final original = RegisteredOriginal(
        excerpt.id,
        excerpt.text,
        citation: '${excerpt.citation} · ${excerpt.label}',
      );
      final restored = RegisteredOriginal.fromJson(original.toJson());
      final scene = OriginalScene.forOriginal(restored)!;
      expect(scene.description, excerpt.scene);
      expect(scene.illustration, excerpt.illustration);
      await tester.runAsync(() => rootBundle.load(scene.illustration));
      expect(
        OriginalScene.forOriginal(
          original.edited('다른 글', original.citation),
        )?.description,
        isNot(excerpt.scene),
      );
    }
  });

  test('saved text supplies clues without inventing context for a photo', () {
    expect(
      OriginalScene.forOriginal(
        const RegisteredOriginal('photo', '', photoId: '1'),
      ),
      isNull,
    );
    final scene = OriginalScene.forOriginal(
      const RegisteredOriginal('ocr', '빗소리가 들려온다.', photoId: '1'),
    );
    expect(scene?.description, contains('비가 내리는 날'));
    const prior = '오랜만에 문을 두드렸다.';
    final source = RegisteredOriginal(
      'selected',
      '$prior\n누구세요?',
      writingRange: PencilMark(prior.length + 1, prior.length + 6),
    );
    expect(OriginalScene.forOriginal(source)?.description, prior);
    expect(
      OriginalScene.forOriginal(
        const RegisteredOriginal('unplaced', '가나다'),
      )?.description,
      contains('알기 어려워요'),
    );
  });

  testWidgets('the scene follows the reference in both writing layouts', (
    tester,
  ) async {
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
      expect(find.text(excerpt.scene), findsOneWidget);
      expect(
        tester.getBottomLeft(scene).dy,
        lessThanOrEqualTo(tester.getTopLeft(quote).dy),
      );
      if (cafe) {
        expect(
          tester.getBottomLeft(quote).dy,
          lessThan(tester.getTopLeft(body).dy),
        );
      } else {
        expect(
          tester.getBottomLeft(body).dy,
          lessThanOrEqualTo(tester.getTopLeft(scene).dy),
        );
      }
      await tester.enterText(body, '지난 일');
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(body).controller!.text, '지난 일');
      expect(tester.takeException(), isNull);
    }
  });
}
