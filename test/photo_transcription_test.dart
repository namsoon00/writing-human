import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/source/originals.dart';
import 'package:writing_human/ui/editor.dart';
import 'package:writing_human/ui/original_photo.dart';
import 'package:writing_human/ui/source_reading.dart';
import 'original_reading_layout_test.dart' show finishPhotoLoad;
import 'source_intake_test.dart' as h;
import 'widget_test.dart' show MemoryStore;

void main() {
  testWidgets(
    'Unwritten list omits started pages but keeps saved and referenced originals',
    (tester) async {
      const one = RegisteredOriginal('one', '쓴 문장');
      const two = RegisteredOriginal('two', '나중에 옮길 문장');
      const page = WritingPage(
        id: 'p',
        recordId: 'r',
        number: 1,
        passages: [
          PagePassage(id: 'a', start: 0, attached: true, original: one),
          PagePassage(
            id: 'b',
            start: 0,
            attached: true,
            referenceOnly: true,
            original: two,
          ),
        ],
      );
      final started = startedOriginalIds([page]);
      expect(started, {'one'});
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SourceReading(
              originals: const [one, two],
              startedIds: started,
              transcribeLabel: '필사하기',
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('unwritten-original-filter')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('one')), findsNothing);
      expect(find.byKey(const ValueKey('two')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('unwritten-original-filter')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('one')), findsOneWidget);
    },
  );

  testWidgets(
    'Photo import can cancel then write with no OCR text and no damage to the old page',
    (tester) async {
      await h.preparePhotoStorage(tester);
      final store = MemoryStore()..data = h.existing();
      final intake = h.FakeIntake()..blocks = [];
      await h.open(tester, store, intake);
      await h.openRegistration(tester);
      await tester.tap(find.text('사진 고르기'));
      await tester.pumpAndSettle();
      final choose = find.text('사진 보며 필사하기');
      Future<void> crop() async {
        await tester.ensureVisible(choose);
        await tester.tap(choose);
        await finishPhotoLoad(tester);
        expect(find.text('사진 범위'), findsOneWidget);
      }

      await crop();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(store.data.pages.length, 1);
      await crop();
      await h.saveWithPhoto(tester, action: find.text('사진 전체'));
      expect(store.data.pages.length, 2);
      final p = store.data.activePage!;
      expect(p.passages.single.original!.usesPhotoGuide, isTrue);
      expect(p.passages.single.original!.text, isEmpty);
      expect(store.data.pages.first.text, '기존에 적은 문장');
      expect(store.data.pages.first.extent, 5);
      expect(
        find.byKey(const ValueKey('writing-photo-reference')),
        findsOneWidget,
      );
      final restored = WritingPage.fromJson(p.toJson());
      for (final cafe in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PageEditor(
                page: restored,
                cafeFocus: cafe,
                keyboardActive: true,
                keyboardOverlap: 220,
                onChanged: (_, _, _, _, _) {},
              ),
            ),
          ),
        );
        await tester.pump();
        final ref = find.byKey(const ValueKey('writing-photo-reference'));
        expect(
          tester.widget<OriginalPhoto>(ref).id,
          p.passages.single.original!.photoId,
        );
        expect(tester.getSize(ref).height, greaterThan(20));
        expect(tester.getSize(h.bodyField).height, greaterThan(20));
      }
    },
  );
}
