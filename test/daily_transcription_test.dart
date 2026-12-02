import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/source/daily_transcription.dart';
import 'package:writing_human/source/page_originals.dart';

import 'widget_test.dart' show MemoryStore, blankBookLibrary;

const note = ValueKey('daily-transcription-note');
const tab = ValueKey('daily-transcription-tab');
const write = ValueKey('daily-transcription-write');
const notePassage = ValueKey('daily-note-passage');
const shelfPassage = ValueKey('daily-shelf-passage');
const body = ValueKey('page-text');

void main() {
  test('The next day recommends passages the writer has not used', () {
    final first = DateTime(2026, 11, 27);
    final next = DateTime(2026, 11, 28);
    final upcoming = DailyTranscription.forDay(blankBookLibrary, next, 0);
    final source = RegisteredOriginal(
      DailyTranscription.idFor(first),
      upcoming.original.text,
      citation: upcoming.original.citation,
    );
    final page = WritingPage(
      id: 'p',
      recordId: 'r',
      number: 1,
      text: '한 글자',
      passages: [
        PagePassage(id: 'link', start: 0, original: source, attached: true),
      ],
    );
    final saved = blankBookLibrary.copy(pages: [page]);

    expect(DailyTranscription.forDay(saved, first, 0).pageId, page.id);
    expect(
      DailyTranscription.forDay(saved, first, 0).original.text,
      source.text,
    );
    final recommended = DailyTranscription.forDay(saved, next, 0);
    expect(recommended.original.text, isNot(source.text));
    expect(recommended.pageId, isNull);
    expect(
      DailyTranscription.forDay(saved, next, 1).original.text,
      isNot(recommended.original.text),
    );
  });

  testWidgets('The note and shelf share new choices and resume the same page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = MemoryStore()..data = blankBookLibrary;
    final app = WritingHumanApp(store: store);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    expect(find.byKey(note), findsOneWidget);
    final first = tester.widget<Text>(find.byKey(notePassage)).data;
    await tester.tap(find.text('다른 구절'));
    await tester.pumpAndSettle();
    final another = tester.widget<Text>(find.byKey(notePassage)).data;
    expect(another, isNot(first));
    expect(store.writes, 0);

    await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(shelfPassage)).data, another);
    await tester.tap(find.byKey(write).hitTestable());
    await tester.pumpAndSettle();
    expect(find.byKey(shelfPassage), findsNothing);
    expect(
      tester.widget<TextField>(find.byKey(body)).controller!.text,
      isEmpty,
    );
    expect(store.data.activePageId, 'p');
    expect(
      passageOriginal(store.data.activePage!.passages.single)!.text,
      another,
    );
    await tester.enterText(find.byKey(body), '오늘 적은 글');
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    expect(find.byKey(tab), findsOneWidget);
    await tester.tap(find.byKey(tab));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(notePassage)).data, another);
    await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
    await tester.pumpAndSettle();
    expect(find.text('이어서 쓰기').hitTestable(), findsOneWidget);
    await tester.tap(find.byKey(write).hitTestable());
    await tester.pumpAndSettle();

    expect(store.data.pages, hasLength(1));
    expect(store.data.activePage!.text, '오늘 적은 글');
    expect(store.data.activePageId, 'p');
  });

  testWidgets('An occupied page stays intact while starting today’s passage', (
    tester,
  ) async {
    final originalPage = blankBookLibrary.activePage!.edited(
      text: '쓰던 글',
      base: 0,
      extent: 0,
      scroll: 0,
    );
    final store = MemoryStore()
      ..data = blankBookLibrary.copy(pages: [originalPage]);
    await tester.pumpWidget(WritingHumanApp(store: store));
    await tester.pumpAndSettle();
    expect(find.byKey(note), findsNothing);
    await tester.tap(find.byKey(tab));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(write));
    await tester.pumpAndSettle();

    expect(store.data.pages, hasLength(2));
    expect(store.data.pages.first.text, '쓰던 글');
    expect(store.data.activePage!.text, isEmpty);
    expect(store.data.activePage!.id, isNot(originalPage.id));
    expect(store.data.activeRecord!.bookId, 'b');
    expect(store.data.activePage!.passages.single.original, isNotNull);
  });
}
