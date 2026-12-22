import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/main.dart';
import 'widget_test.dart' show MemoryStore;

const note = WritingPage(
  id: 'p',
  recordId: 'r',
  number: 1,
  writtenOn: '2026-12-20',
  text: '오늘은 창가에서 글을 썼다.\n내일 오전 10시 치과 예약.\n23일 오후 2시 친구와 약속.',
);
const library = Library(
  books: [Book(id: 'b', title: '하루의 기록')],
  records: [WritingRecord(id: 'r', bookId: 'b', title: '오늘')],
  pages: [note],
  activePageId: 'p',
  writing: true,
);

void main() {
  testWidgets(
    'An ordinary note discovers typed and spaced numeric dates',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final blank = note
          .edited(text: '', base: 0, extent: 0, scroll: 0)
          .withDetails(writtenOn: '2026-12-22');
      final store = MemoryStore()..data = library.copy(pages: [blank]);
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('page-text'));
      final action = find.byKey(const ValueKey('review-note-schedules'));
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      await tester.enterText(field, '원주율 3.14');
      await tester.pumpAndSettle();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(action, findsNothing);
      expect(store.data.noteSchedules, isEmpty);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      await tester.enterText(field, '내 생일 ');
      for (final text in ['내 생일 1', '내 생일 1.', '내 생일 1.2', '내 생일 1.21']) {
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          ),
        );
        await tester.pumpAndSettle();
      }
      expect(action, findsNothing);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(action, findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      await tester.enterText(field, '내 생일 1. 21');
      await tester.pumpAndSettle();
      expect(action, findsNothing);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(action, findsOneWidget);
      expect(find.text('일정 1개 발견'), findsOneWidget);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('내 생일'), findsOneWidget);
      await tester.tap(find.text('달력에 담기'));
      await tester.pumpAndSettle();
      expect(store.data.noteSchedules.single.date, '2027-01-21');
      expect(store.data.noteSchedules.single.title, '내 생일');
      expect(store.data.pages.single.text, '내 생일 1. 21');
      expect(store.data.noteSchedules.single.yearly, isTrue);
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'Closing the mobile keyboard reveals the written birthday while the cursor retains focus',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final blank = note
          .edited(text: '', base: 0, extent: 0, scroll: 0)
          .withDetails(
            writtenOn: '2026-12-21',
            passages: const [
              PagePassage(id: 'link-free', start: 0, attached: true),
            ],
          );
      final store = MemoryStore()
        ..data = library.copy(
          records: [library.records.single.copy(source: '이전 원문')],
          pages: [blank],
        );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('page-text'));
      final action = find.byKey(const ValueKey('review-note-schedules'));
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      await tester.enterText(field, '내 생일 1월 21일');
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      expect(action, findsNothing);
      if (kIsWeb) {
        // Safari can resize the visual viewport instead of reporting an inset.
        tester.view.physicalSize = const Size(390, 564);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(action, findsNothing);
        tester.view.physicalSize = const Size(390, 844);
      }
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      expect(action, findsOneWidget);
      expect(find.text('일정 1개 발견'), findsOneWidget);
      expect(store.data.noteSchedules, isEmpty);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('내 생일'), findsOneWidget);
      expect(find.textContaining('시간 미정'), findsOneWidget);
      expect(store.data.noteSchedules, isEmpty);
      await tester.tap(find.text('달력에 담기'));
      await tester.pumpAndSettle();
      expect(find.text('달력'), findsOneWidget);
      expect(store.data.noteSchedules.single.title, '내 생일');
      expect(store.data.noteSchedules.single.date, '2027-01-21');
      expect(store.data.noteSchedules.single.minute, isNull);
      expect(store.data.noteSchedules.single.yearly, isTrue);
      expect(store.data.pages.single.text, '내 생일 1월 21일');
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );
}
