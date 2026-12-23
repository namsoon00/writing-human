import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/source/daily_transcription.dart';
import 'package:writing_human/source/original_readings.dart';
import 'package:writing_human/source/page_originals.dart';
import 'package:writing_human/source/representative_shelf.dart';
import 'package:writing_human/source/wikisource_preview.dart';

import 'widget_test.dart' show MemoryStore, blankBookLibrary;

const note = ValueKey('daily-transcription-note');
const tab = ValueKey('daily-transcription-tab');
const write = ValueKey('daily-transcription-write');
const previewWrite = ValueKey('daily-preview-write');
const previewAnother = ValueKey('daily-preview-another');
const previewPassage = ValueKey('daily-preview-passage');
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
        for (final passage in recommendedWorldPassages(work))
          if (passage.text.length <= 200)
            passage.text: shelfPassageCitation(work.citation, passage),
      for (final passage in recommendedKoreanDailyPassages)
        passage.text: passage.citation,
    };
    final recommended = {
      for (var choice = 0; choice < catalog.length; choice++)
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
    expect(recommended.length, catalog.length);
    for (final entry in recommended.entries) {
      expect(catalog[entry.key], entry.value);
    }
  });

  test('Revised and alternate excerpts respect past writing history', () {
    final date = DateTime(2026, 12, 22);
    final holmes = representativeWorldWorks.singleWhere(
      (work) => work.key == 'translated-novel-23022',
    );
    final quixote = representativeWorldWorks.singleWhere(
      (work) => work.key == 'world-don-quixote',
    );
    final originalHolmes = worldShelfPassages(
      holmes,
    ).singleWhere((p) => p.label.endsWith('가설과 사실'));
    final originalQuixote = worldShelfPassages(
      quixote,
    ).singleWhere((p) => p.label == '바다에 숨은 보물');
    final old = [
      RegisteredOriginal(
        'old-holmes',
        originalHolmes.text,
        citation: shelfPassageCitation(holmes.citation, originalHolmes),
      ),
      RegisteredOriginal(
        'old-quixote',
        originalQuixote.text,
        citation: shelfPassageCitation(quixote.citation, originalQuixote),
      ),
    ];
    final library = blankBookLibrary.copy(
      pages: [
        for (final (index, source) in old.indexed)
          WritingPage(
            id: 'old-$index',
            recordId: 'r',
            number: index + 1,
            text: '한 글자',
            passages: [
              PagePassage(
                id: 'old-link-$index',
                start: 0,
                original: source,
                attached: true,
              ),
            ],
          ),
      ],
    );
    final used = old
        .map((source) => editorialPassageCitation(source.citation))
        .toSet();
    for (var choice = 0; choice < 200; choice++) {
      final candidate = DailyTranscription.forDay(
        library,
        date,
        choice,
      ).original;
      expect(
        used,
        isNot(contains(editorialPassageCitation(candidate.citation))),
      );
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

  test(
    'A completed daily passage advances even when it was picked manually',
    () {
      final date = DateTime(2026, 12, 3);
      final id = DailyTranscription.idFor(date);
      final original = RegisteredOriginal(
        id,
        '지난 일은 떠올렸을 때 마음이 즐거워지는 것만 생각해요.',
      );
      final unfinished = WritingPage(
        id: 'p',
        recordId: 'r',
        number: 1,
        text: '지난 일은 떠올렸을 때 미음이',
        passages: [
          PagePassage(
            id: 'original',
            start: 0,
            original: original,
            attached: true,
          ),
        ],
      );
      final library = blankBookLibrary.copy(pages: [unfinished]);
      expect(DailyTranscription.forDay(library, date, 0).pageId, 'p');
      final completed = unfinished.edited(
        text: original.text.replaceFirst('마음', '미음'),
        base: 0,
        extent: 0,
        scroll: 0,
      );
      final saved = library.copy(pages: [completed]);
      final next = DailyTranscription.forDay(saved, date, 0, picked: original);
      expect(next.pageId, isNull);
      expect(next.original.text, isNot(original.text));
      expect(next.original.id, '$id-2');
      expect(DailyTranscription.isForDay(next.original.id, date), isTrue);

      final restored = Library.decode(saved.encode());
      expect(DailyTranscription.forDay(restored, date, 0).original.id, '$id-2');
      expect(restored.pages.single.text, completed.text);
    },
  );

  for (final bookless in [false, true]) {
    testWidgets(
      'Shelf identifies the daily destination across books (bookless: $bookless)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final source = RegisteredOriginal(
          DailyTranscription.idFor(DateTime.now()),
          '정원에 작은 꽃이 피었다. 천천히 오늘의 문장을 옮겨 쓴다.',
          citation: '검수 원문',
        );
        final originalPage = WritingPage(
          id: 'daily',
          recordId: 'daily-record',
          number: 1,
          text: '정원',
          base: 1,
          extent: 1,
          guidedOriginalId: source.id,
          passages: [
            PagePassage(
              id: 'daily-link',
              start: 0,
              source: source.text,
              attached: true,
              original: source,
            ),
          ],
        );
        final store = MemoryStore()
          ..data = Library(
            books: const [
              Book(id: 'a', title: '저녁 노트'),
              Book(id: 'c', title: '정원 노트'),
            ],
            records: [
              const WritingRecord(
                id: 'active-record',
                bookId: 'a',
                title: '기존 글',
              ),
              WritingRecord(
                id: 'daily-record',
                bookId: bookless ? null : 'c',
                keepWithoutBook: bookless,
                title: '오늘의 필사',
                originals: [source],
              ),
            ],
            pages: [
              const WritingPage(
                id: 'active',
                recordId: 'active-record',
                number: 1,
                text: '이 글은 그대로',
              ),
              originalPage,
            ],
            activePageId: 'active',
            writing: true,
          );
        await tester.pumpWidget(WritingHumanApp(store: store));
        await tester.pumpAndSettle();
        final before = store.data.pages
            .map((p) => p.toJson())
            .toList()
            .toString();
        await tester.tap(find.byKey(openShelf));
        await tester.pumpAndSettle();
        final destination = find.byKey(
          const ValueKey('daily-shelf-destination'),
        );
        await tester.ensureVisible(destination);
        expect(
          tester.widget<Text>(destination).data,
          bookless ? '책에 담기 전의 글' : '정원 노트',
        );
        expect(store.data.activePageId, 'active');
        expect(
          store.data.pages.map((p) => p.toJson()).toList().toString(),
          before,
        );
        await tester.ensureVisible(find.byKey(write));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(write));
        await tester.pumpAndSettle();
        expect(store.data.activePageId, 'daily');
        expect(store.data.pages.length, 2);
        expect(store.data.activePage!.text, originalPage.text);
        expect(store.data.activePage!.base, 1);
        expect(store.data.activePage!.extent, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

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
      expect(find.byKey(previewWrite), findsOneWidget);
      await tester.tap(find.byKey(previewWrite));
      await tester.pumpAndSettle();
      expect(find.byKey(shelfPassage), findsNothing);
      expect(
        tester.widget<TextField>(find.byKey(body)).controller!.text,
        isEmpty,
      );
      expect(store.data.activePageId, 'p');
      expect(store.data.activePage!.passages, isEmpty);
      expect(store.writes, 0);
      await tester.enterText(find.byKey(body), '오늘 적은 글');
      await tester.pumpAndSettle();
      expect(
        passageOriginal(store.data.activePage!.passages.single)!.text,
        another,
      );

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

      final original = passageOriginal(store.data.activePage!.passages.single)!;
      final full = originalHangulReading(original.text, original.citation);
      await tester.enterText(find.byKey(body), full);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(openShelf));
      await tester.pumpAndSettle();
      final next = tester.widget<Text>(find.byKey(shelfPassage)).data;
      expect(next, isNot(another));
      expect(find.text('살펴보기').hitTestable(), findsOneWidget);
      expect(store.data.pages, hasLength(1));
      expect(store.data.activePage!.text, full);
      await tester.tap(find.byKey(write).hitTestable());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(previewWrite));
      await tester.pumpAndSettle();
      expect(store.data.pages, hasLength(1));
      expect(
        tester.widget<TextField>(find.byKey(body)).controller!.text,
        isEmpty,
      );
      await tester.enterText(find.byKey(body), '다음 구절');
      await tester.pumpAndSettle();
      expect(store.data.pages, hasLength(2));
      expect(store.data.pages.first.id, 'p');
      expect(store.data.pages.first.text, full);
      expect(store.data.activePage!.text, '다음 구절');
      final nextOriginal = passageOriginal(
        store.data.activePage!.passages.single,
      )!;
      expect(nextOriginal.text, next);
      expect(nextOriginal.id, isNot(original.id));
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
      final browse = find.text('작품 둘러보기').hitTestable();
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

      await tester.tap(find.byKey(previewWrite));
      await tester.pumpAndSettle();
      expect(store.writes, 0);
      await tester.enterText(find.byKey(body), '나 보기가');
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

    final original = tester
        .widget<Text>(find.byKey(shelfPassage, skipOffstage: false))
        .data;
    expect(find.byKey(previewPassage), findsOneWidget);
    await tester.tap(find.byKey(previewAnother));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(shelfPassage)).data, original);
    expect(store.writes, 0);
    expect(store.data.activePage!.text, '쓰던 글');
    await tester.tap(find.byKey(write).hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(previewWrite));
    await tester.pumpAndSettle();
    expect(store.data.pages, hasLength(1));
    expect(store.writes, 0);
    await tester.enterText(find.byKey(body), '새 필사');
    await tester.pumpAndSettle();
    expect(store.data.pages, hasLength(2));
    expect(store.data.pages.first.text, '쓰던 글');
    expect(store.data.activePage!.text, '새 필사');
    expect(store.data.activePage!.id, isNot(originalPage.id));
    expect(store.data.activeRecord!.bookId, 'b');
    expect(store.data.activePage!.passages.single.original, isNotNull);
  });
}
