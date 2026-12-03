import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/source/daily_transcription.dart';
import 'package:writing_human/source/page_originals.dart';
import 'package:writing_human/source/representative_shelf.dart';
import 'package:writing_human/source/wikisource_preview.dart';

import 'widget_test.dart' show MemoryStore, blankBookLibrary;

const note = ValueKey('daily-transcription-note');
const tab = ValueKey('daily-transcription-tab');
const write = ValueKey('daily-transcription-write');
const options = ValueKey('daily-transcription-options');
const shelfCard = ValueKey('daily-transcription-shelf');
const openShelf = ValueKey('open-bookshelf');
const shelfPassage = ValueKey('daily-shelf-passage');
const body = ValueKey('page-text');

void main() {
  test('The daily recommendation cycles through complete bundled passages', () {
    final date = DateTime(2026, 12, 2);
    final catalog = {
      featuredSourceStanzas.join('\n\n'):
          WikisourceWork.reviewed[featuredSourcePageId]!.citation,
      for (final work in representativeWorldWorks.where(
        (work) => !work.readingNote,
      ))
        for (final passage in worldShelfPassages(work))
          passage.text: shelfPassageCitation(work.citation, passage),
    };
    final recommended = {
      for (var choice = 0; choice < 50; choice++)
        DailyTranscription.forDay(
          blankBookLibrary,
          date,
          choice,
        ).original.text: DailyTranscription.forDay(
          blankBookLibrary,
          date,
          choice,
        ).original.citation,
    };
    expect(
      recommended,
      containsPair(
        featuredSourceStanzas.join('\n\n'),
        WikisourceWork.reviewed[featuredSourcePageId]!.citation,
      ),
    );
    expect(recommended.length, greaterThan(10));
    for (final entry in recommended.entries) {
      expect(catalog[entry.key], entry.value);
    }
  });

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

  testWidgets(
    'Only the shelf shows today’s passage and resumes the same page',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore()..data = blankBookLibrary;
      final app = WritingHumanApp(store: store);
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      expect(find.text('오늘의 필사'), findsNothing);
      expect(find.byKey(note), findsNothing);
      expect(find.byKey(tab), findsNothing);
      await tester.tap(find.byKey(openShelf));
      await tester.pumpAndSettle();
      expect(find.byKey(shelfCard), findsOneWidget);
      final first = tester.widget<Text>(find.byKey(shelfPassage)).data;
      await tester.tap(find.byKey(options));
      await tester.pumpAndSettle();
      await tester.tap(find.text('다른 구절'));
      await tester.pumpAndSettle();
      final another = tester.widget<Text>(find.byKey(shelfPassage)).data;
      expect(another, isNot(first));
      expect(store.writes, 0);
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
      expect(find.text('오늘의 필사'), findsNothing);
      await tester.tap(find.byKey(openShelf));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.byKey(shelfPassage)).data, another);
      expect(find.text('이어서 쓰기').hitTestable(), findsOneWidget);
      await tester.tap(find.byKey(write).hitTestable());
      await tester.pumpAndSettle();

      expect(store.data.pages, hasLength(1));
      expect(store.data.activePage!.text, '오늘 적은 글');
      expect(store.data.activePageId, 'p');
    },
  );

  testWidgets(
    'Choosing a catalog passage changes the slip before starting a page',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore()..data = blankBookLibrary;
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(openShelf));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(options));
      await tester.pumpAndSettle();
      final browse = find.text('작품 둘러보기');
      await tester.ensureVisible(browse);
      await tester.tap(browse);
      await tester.pumpAndSettle();
      final query = find.byKey(const ValueKey('source-catalog-query'));
      expect(query, findsOneWidget);
      expect(find.text('웹 검색'), findsNothing);
      await tester.enterText(query, '진달래꽃');
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('wikisource-work-$featuredSourcePageId')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('이 구절 고르기'));
      await tester.pumpAndSettle();

      final stanzas = featuredSourceStanzas.join('\n\n');
      expect(find.byKey(shelfCard), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(shelfPassage)).data, stanzas);
      expect(find.text('진달래꽃 · 김소월'), findsOneWidget);
      expect(store.writes, 0);
      await tester.tap(find.byKey(write).hitTestable());
      await tester.pumpAndSettle();

      final original = passageOriginal(store.data.activePage!.passages.single)!;
      expect(original.text, stanzas);
      expect(
        original.citation,
        WikisourceWork.reviewed[featuredSourcePageId]!.citation,
      );
      expect(store.data.activePageId, 'p');
    },
  );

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
    expect(find.text('오늘의 필사'), findsNothing);
    await tester.tap(find.byKey(openShelf));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(write).hitTestable());
    await tester.pumpAndSettle();

    expect(store.data.pages, hasLength(2));
    expect(store.data.pages.first.text, '쓰던 글');
    expect(store.data.activePage!.text, isEmpty);
    expect(store.data.activePage!.id, isNot(originalPage.id));
    expect(store.data.activeRecord!.bookId, 'b');
    expect(store.data.activePage!.passages.single.original, isNotNull);
  });
}
