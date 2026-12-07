import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/original_photo_store.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/source/originals.dart';
import 'package:writing_human/ui/editor.dart';
import 'package:writing_human/ui/original_photo.dart';
import 'package:writing_human/ui/source_reading.dart';
import 'original_reading_layout_test.dart' show finishPhotoLoad;
import 'source_intake_test.dart' as h;
import 'widget_test.dart' show MemoryStore;

void main() {
  for (final crop in [false, true]) {
    testWidgets(
      'Writing opens its ${crop ? 'cropped' : 'whole'} photo directly',
      (tester) async {
        await h.preparePhotoStorage(tester);
        final intake = h.FakeIntake();
        final id = (await tester.runAsync(
          () => const OriginalPhotoStore().save(intake.photo.bytes),
        ))!;
        final region = crop ? [.1, .2, .8, .9] : null;
        final original = RegisteredOriginal(
          'photo',
          '',
          photoId: id,
          photoGuide: true,
          photoRegion: region,
        );
        final library = h.existing();
        final previous = library.activePage!;
        final store = MemoryStore()
          ..data = library.copy(
            pages: [
              previous.withDetails(
                passages: [
                  PagePassage(
                    id: 'link',
                    start: 0,
                    attached: true,
                    original: original,
                  ),
                ],
              ),
            ],
          );
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetViewInsets);
        addTearDown(intake.dispose);
        tester.view.physicalSize = crop
            ? const Size(320, 640)
            : const Size(390, 844);
        await tester.pumpWidget(
          WritingHumanApp(store: store, sourceIntake: intake),
        );
        await finishPhotoLoad(tester);

        final shortcut = find.bySemanticsLabel('사진 크게 보기');
        final field = tester.widget<TextField>(h.bodyField);
        final before = field.controller!.value;
        if (crop) {
          await tester.showKeyboard(h.bodyField);
          tester.view.viewInsets = const FakeViewPadding(bottom: 280);
          final composing = before.copyWith(
            composing: const TextRange(start: 2, end: 5),
          );
          tester.testTextInput.updateEditingValue(composing);
          await tester.pump();
          await tester.tap(find.byKey(const ValueKey('writing-photo-open')));
          await tester.pumpAndSettle();
          expect(find.byType(InteractiveViewer), findsNothing);
          expect(field.controller!.value, composing);
          expect(tester.testTextInput.isVisible, isTrue);
          tester.testTextInput.updateEditingValue(before);
          await tester.pumpAndSettle();
        }
        await tester.tap(shortcut);
        await finishPhotoLoad(tester);
        expect(find.text(crop ? '고른 사진 범위' : '원본 사진'), findsOneWidget);
        final viewer = find.byType(InteractiveViewer);
        final displayed = tester.widget<OriginalPhoto>(
          find.descendant(of: viewer, matching: find.byType(OriginalPhoto)),
        );
        expect(displayed.id, id);
        expect(displayed.region, region);
        expect(
          find.byKey(const ValueKey('saved-original-photo')),
          findsOneWidget,
        );
        expect(tester.testTextInput.isVisible, isFalse);
        expect(find.byTooltip('쓰던 쪽'), findsOneWidget);

        if (crop) {
          final edge = tester.getCenter(
            find.byKey(const ValueKey('paper-back-edge')),
          );
          await tester.dragFrom(edge, const Offset(150, 0));
        } else {
          await tester.tap(find.byTooltip('쓰던 쪽'));
        }
        await tester.pumpAndSettle();
        expect(viewer, findsNothing);
        expect(field.controller!.value, before);
        expect(tester.testTextInput.isVisible, crop);
        expect(store.data.activePageId, previous.id);
        expect(
          store.data.activePage!.passages.single.original!.photoRegion,
          region,
        );
        if (crop) {
          final next = before.copyWith(
            text:
                '${before.selection.textBefore(before.text)}한글${before.selection.textAfter(before.text)}',
            selection: const TextSelection.collapsed(offset: 4),
          );
          tester.testTextInput.updateEditingValue(next);
          await tester.pumpAndSettle();
          expect(store.data.activePage!.text, next.text);
          expect(store.data.activePage!.extent, 4);
        }
      },
      semanticsEnabled: true,
    );
  }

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
      await tester.tap(find.byKey(const ValueKey('all-originals-filter')));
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
