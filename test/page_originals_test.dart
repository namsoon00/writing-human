import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/library_backup.dart';
import 'package:writing_human/data/sqlite_store.dart';
import 'package:writing_human/data/store.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/source/page_originals.dart';
import 'package:writing_human/source/originals.dart';
import 'package:writing_human/source/transcription_comparison.dart';
import 'package:writing_human/sync/merge.dart';
import 'package:writing_human/ui/original_list_item.dart';
import 'package:writing_human/ui/paper.dart';
import 'package:writing_human/ui/paper_panel.dart';
import 'package:writing_human/ui/transcription_reference.dart';

const first = RegisteredOriginal('a', '첫 원문을 씁니다.', citation: '첫 책');
const second = RegisteredOriginal('b', '다음 원문입니다.', citation: '둘째 책');
Library fixture({String text = '내 생각\n'}) => Library(
  records: const [
    WritingRecord(id: 'r', title: '함께 쓰는 글', originals: [first, second]),
  ],
  pages: [
    WritingPage(
      id: 'p',
      recordId: 'r',
      number: 1,
      text: text,
      base: text.length,
      extent: text.length,
    ),
  ],
  activePageId: 'p',
  writing: true,
);

class TestStore implements LibraryStore {
  TestStore(this.data);
  Library data;
  bool fail = false;
  @override
  Future<Library> load() async => data;
  @override
  Future<void> save(Library value) async {
    if (fail) throw StateError('disk failure');
    data = value;
  }

  @override
  Future<void> close() async {}
}

// Construct an archived multi-source record explicitly; normal attachment now
// rejects an additional source. These regressions keep old records readable.
void attachArchivedSource(
  LibraryController c,
  String pageId,
  RegisteredOriginal original,
) {
  final page = c.library.pages.firstWhere((p) => p.id == pageId);
  final links = pageOriginals(
    page,
    originalsFor(c.library, recordId: page.recordId),
  );
  final snapshot = originalSnapshot(original);
  final start = page.extent.clamp(0, page.text.length);
  final archived =
      [
        ...links,
        PagePassage(
          id: 'archived-${original.id}',
          start: start,
          source: snapshot.text,
          citation: snapshot.citation,
          original: snapshot,
          attached: true,
        ),
        if (start < page.text.length)
          resumeAfterInsertion(
            page,
            links,
            'archived-following-${original.id}',
          ),
      ]..sort((a, b) {
        final order = a.start.compareTo(b.start);
        return order != 0
            ? order
            : a.following == b.following
            ? 0
            : a.following
            ? 1
            : -1;
      });
  c.library = c.library.copy(
    pages: [
      for (final p in c.library.pages)
        if (p.id == pageId)
          p
              .rememberOriginalCitation(original.citation)
              .withDetails(
                passages: archived,
                guidedOriginalId: original.id,
                referenceOnly: p.text.isNotEmpty,
              )
        else
          p,
    ],
  );
  c.retrySave();
}

void main() {
  test('Completion follows only continuations of the same source copy', () {
    const start = '바람이 창을 두드렸다.';
    const ending = '잠시 밖을 바라보았다.';
    const source = RegisteredOriginal('original', '$start\n$ending');
    const firstLink = PagePassage(
      id: 'first',
      start: 0,
      original: source,
      attached: true,
    );
    final nextLink = PagePassage(
      id: 'next',
      start: 0,
      original: source,
      sourceOffset: start.length + 1,
      continued: true,
      attached: true,
    );
    const before = WritingPage(
      id: 'before',
      recordId: 'record',
      number: 1,
      text: start,
      passages: [firstLink],
    );
    final after = WritingPage(
      id: 'after',
      recordId: 'record',
      number: 2,
      text: '$ending\n\n내 문장을 이어 썼다.',
      passages: [nextLink],
    );
    expect(
      transcriptionCompleteAt(before, firstLink, [before, after], [source]),
      isTrue,
    );
    expect(
      transcriptionCompleteAt(after, nextLink, [before, after], [source]),
      isTrue,
    );
    final separate = nextLink.copy(sourceOffset: 0, continued: false);
    expect(
      transcriptionCompleteAt(
        after.withDetails(passages: [separate]),
        separate,
        [before, after],
        [source],
      ),
      isFalse,
    );
    final incomplete = after.edited(text: '잠시', base: 0, extent: 0, scroll: 0);
    expect(
      transcriptionCompleteAt(
        before,
        firstLink,
        [before, incomplete],
        [source],
      ),
      isFalse,
    );
  });

  test(
    'the reviewed edition accepts the Korean reading and exact Han text',
    () {
      const original = RegisteredOriginal(
        'starry-night',
        '季節이 지나가는 하늘에는\n來日 밤이 남은 까닭이오',
        citation:
            '별 헤는 밤 · 윤동주 · 위키문헌 · '
            'https://ko.wikisource.org/w/index.php?oldid=387769',
      );
      final comparison = TranscriptionComparison(original);
      expect(comparison.sourceOffsetFor('계절이'), '季節이'.length);
      expect(comparison.remainderFor('계절이'), startsWith(' 지나가는'));
      expect(
        comparison.progressFor('계절이 지나가는 하늘에는\n내일 밤이 남은 까닭이오').complete,
        isTrue,
      );
      expect(comparison.isComplete(original.text), isTrue);
      expect(original.text, startsWith('季節'));
      final unrelated = TranscriptionComparison(
        const RegisteredOriginal('other', '季節이 지나가는 하늘에는'),
      );
      expect(unrelated.isComplete('계절이 지나가는 하늘에는'), isFalse);
    },
  );

  sqfliteFfiInit();
  test(
    'New pages use the whole original and old guides keep their range',
    () async {
      const old = RegisteredOriginal(
        'legacy',
        '첫 줄\n쓰던 줄\n마지막 줄',
        isFullPage: true,
        writingRange: PencilMark(4, 8),
      );
      const earlier = WritingPage(
        id: 'earlier',
        recordId: 'r',
        number: 1,
        guidedOriginalId: 'legacy',
        text: '쓰던',
        base: 2,
        extent: 2,
      );
      final data = fixture(text: '').copy(
        records: const [
          WritingRecord(id: 'r', title: '필사', originals: [old]),
        ],
        pages: const [
          earlier,
          WritingPage(id: 'p', recordId: 'r', number: 2),
        ],
      );
      final c = LibraryController(TestStore(data), data);

      expect(pageOriginals(earlier, [old]).single.source, '쓰던 줄');
      expect(pageUsesOriginal(earlier, [old], old), isTrue);
      c.guidePage('p', old);
      expect(c.library.activePage!.passages.single.source, old.text);
      expect(pageUsesOriginal(c.library.activePage!, [old], old), isTrue);
      c.addPage(guidedOriginalId: old.id, originalCitation: old.citation);
      expect(c.library.activePage!.passages.single.source, old.text);
      expect(c.library.pages.first, same(earlier));
      expect(
        c.library.records.single.originals.single.writingRange,
        old.writingRange,
      );
      await c.settled;
      c.dispose();
    },
  );

  test(
    'Multiple sources retain boundaries, selected copies and unlinked writing',
    () async {
      final c = LibraryController(TestStore(fixture()), fixture());
      attachArchivedSource(c, 'p', first);
      final a = c.library.activePage!.passages.single;
      expect(a.start, '내 생각\n'.length);
      final text = '내 생각\n첫 원문을 씁니다.\n';
      c.editPage('p', text, text.length, text.length, 0);
      attachArchivedSource(c, 'p', second);
      final b = c.library.activePage!.passages.last;
      c.editPage('p', '$text다음 원문', text.length + 5, text.length + 5, 0);
      final before = c.library.activePage!;
      expect(passageAt(before.passages, a.start)?.original?.id, 'a');
      expect(passageAt(before.passages, b.start)?.original?.id, 'b');
      expect(passageAt(before.passages, 0), isNull);
      c.writeWithoutOriginal('p');
      expect(
        passageOriginal(
          passageAt(c.library.activePage!.passages, before.extent)!,
        ),
        isNull,
      );
      c.editPage('p', '앞글\n${before.text}', 0, 0, 0);
      expect(c.library.activePage!.passages.first.start, a.start + 3);
      c.detachOriginal('p', b.id);
      final page = c.library.activePage!;
      expect(page.text, '앞글\n${before.text}');
      expect(passageOriginal(passageAt(page.passages, b.start + 3)!), isNull);
      expect(page.passages.first.original?.text, first.text);
      c.library.validate();
      await c.settled;
      c.dispose();
    },
  );
  for (final (label, page) in [
    (
      'unfinished source',
      WritingPage(
        id: 'p',
        recordId: 'r',
        number: 1,
        text: '첫 원문',
        base: 4,
        extent: 4,
        passages: [
          PagePassage(
            id: 'source',
            start: 0,
            source: first.text,
            citation: first.citation,
            original: first,
            attached: true,
          ),
        ],
      ),
    ),
    (
      'caret before completed text',
      WritingPage(
        id: 'p',
        recordId: 'r',
        number: 1,
        text: first.text,
        base: 0,
        extent: 0,
        guidedOriginalId: first.id,
      ),
    ),
    (
      'legacy guide',
      WritingPage(
        id: 'p',
        recordId: 'r',
        number: 1,
        guidedOriginalId: first.id,
      ),
    ),
    (
      'reference only',
      WritingPage(
        id: 'p',
        recordId: 'r',
        number: 1,
        originalSlip: first,
        referenceOnly: true,
      ),
    ),
    (
      'saved continuation',
      WritingPage(
        id: 'p',
        recordId: 'r',
        number: 1,
        text: '을',
        base: 1,
        extent: 1,
        passages: [
          PagePassage(
            id: 'continued',
            start: 0,
            source: first.text,
            citation: first.citation,
            original: first,
            attached: true,
            sourceOffset: 4,
            continued: true,
          ),
        ],
      ),
    ),
  ]) {
    test('A new page is blank and preserves the $label on its page', () async {
      final data = fixture().copy(pages: [page]);
      final store = TestStore(data);
      final c = LibraryController(store, data);
      addTearDown(c.dispose);
      final before = page.toJson();
      c.addPage();
      final next = c.library.activePage!;
      expect(next.recordId, page.recordId);
      expect(next.number, 2);
      expect(next.text, isEmpty);
      expect(next.passages, isEmpty);
      expect(next.guidedOriginalId, isNull);
      expect(next.originalSlip, isNull);
      expect(pageOriginals(next, const [first, second]), isEmpty);
      c.openPage(page.id);
      expect(c.library.activePage!.toJson(), before);
      expect(
        pageOriginals(c.library.activePage!, const [first, second]),
        isNotEmpty,
      );
      await c.settled;
      final restored = Library.decode(store.data.encode());
      expect(restored.pages.last.toJson(), next.toJson());
      expect(restored.pages.first.toJson(), before);
    });
  }
  test('Legacy guide and slip survive attaching another source', () async {
    final initial = fixture().copy(
      pages: [
        fixture().activePage!.withDetails(
          guidedOriginalId: first.id,
          originalSlip: second,
        ),
      ],
    );
    final c = LibraryController(TestStore(initial), initial);
    attachArchivedSource(c, 'p', const RegisteredOriginal('c', '세 번째'));
    final links = pageOriginals(c.library.activePage!, const [first, second]);
    expect(
      links.map((p) => passageOriginal(p)?.text),
      containsAll([first.text, second.text, '세 번째']),
    );
    expect(c.library.activePage!.text, initial.activePage!.text);
    await c.settled;
    c.dispose();
  });
  test(
    'Anchored sources survive real SQLite reopen, backup and independent sync edits',
    () async {
      final dir = await Directory.systemTemp.createTemp('anchored-originals-');
      final file = '${dir.path}/library.db';
      final store = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final initial = fixture();
      final c = LibraryController(store, initial);
      attachArchivedSource(c, 'p', first);
      c.editPage('p', '${initial.activePage!.text}${first.text}', 7, 7, 0);
      attachArchivedSource(c, 'p', second);
      await c.settled;
      final expected = c.library;
      c.dispose();
      await store.close();
      final reopened = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      try {
        final actual = await reopened.load();
        expect(actual.activePage!.toJson(), expected.activePage!.toJson());
        final backup = LibraryBackup.decode(
          LibraryBackup(actual, DateTime.utc(2026, 11, 21)).encode(),
        );
        expect(
          mergeBackup(const Library(), backup.library).activePage!.toJson(),
          actual.activePage!.toJson(),
        );
        final changed = actual.copy(
          pages: [
            actual.activePage!.edited(
              text: '앞\n${actual.activePage!.text}',
              base: 0,
              extent: 0,
              scroll: 0,
            ),
          ],
        );
        final detached = LibraryController(TestStore(actual), actual);
        detached.detachOriginal('p', actual.activePage!.passages.last.id);
        final merged = mergeLibraries(
          actual,
          changed,
          detached.library,
        ).library;
        final reverse = mergeLibraries(
          actual,
          detached.library,
          changed,
        ).library;
        for (final result in [merged, reverse]) {
          result.validate();
          expect(result.activePage!.passages.first.original?.id, first.id);
          expect(result.activePage!.passages.last.original, isNull);
          expect(
            result.activePage!.passages.last.start,
            actual.activePage!.passages.last.start + 2,
          );
        }
        await detached.settled;
        detached.dispose();
      } finally {
        await reopened.close();
        await dir.delete(recursive: true);
      }
    },
  );
  testWidgets(
    'Writing opens its original directly and resume prefers the current page',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = TestStore(
        fixture().copy(
          books: [
            Book(
              id: 'collected',
              title: '모은 책',
              originals: [
                RegisteredOriginal(
                  'other-copy',
                  first.text,
                  citation: first.citation,
                ),
              ],
            ),
          ],
          records: const [
            WritingRecord(
              id: 'r',
              bookId: 'collected',
              title: '함께 쓰는 글',
              originals: [first, second],
            ),
          ],
          pages: [
            WritingPage(
              id: 'p',
              recordId: 'r',
              number: 1,
              text: first.text,
              base: 2,
              extent: 2,
              guidedOriginalId: first.id,
            ),
            WritingPage(
              id: 'later',
              recordId: 'r',
              number: 2,
              text: first.text,
              base: 4,
              extent: 4,
              guidedOriginalId: first.id,
            ),
          ],
        ),
      );
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('page-text'));
      final input = tester.widget<TextField>(field).controller!;
      final before = input.value;
      await tester.tap(find.byKey(const ValueKey('writing-originals')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('source-reading-text')), findsNothing);
      await tester.tap(find.widgetWithText(OriginalListItem, first.text));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('source-reading-text')), findsOneWidget);
      final resume = find.byKey(const ValueKey('source-open-writing'));
      final start = find.byKey(const ValueKey('source-start-transcription'));
      expect(tester.widget(resume), isA<FilledButton>());
      expect(
        find.descendant(of: resume, matching: find.text('이어서 쓰기')),
        findsOneWidget,
      );
      expect(tester.widget(start), isA<TextButton>());
      expect(find.text('새로 필사하기'), findsOneWidget);
      expect(
        tester.getTopLeft(resume).dy,
        lessThan(tester.getTopLeft(start).dy),
      );
      await tester.tap(resume);
      await tester.pumpAndSettle();
      expect(store.data.activePageId, 'p');
      expect(store.data.pages, hasLength(2));
      expect(tester.widget<TextField>(field).controller, same(input));
      expect(input.value, before);

      await tester.tap(find.byKey(const ValueKey('writing-originals')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OriginalListItem, second.text));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('source-open-writing')), findsNothing);
      expect(tester.widget(start), isA<FilledButton>());
      expect(find.text('필사하기'), findsOneWidget);
    },
  );
  testWidgets(
    'Transcription starts a new page while opening prior writing preserves its input',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = TestStore(fixture(text: ''));
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('page-text'));
      Future<void> readOriginal(String id) async {
        await tester.tap(find.byKey(const ValueKey('writing-originals')));
        await tester.pumpAndSettle();
        final list = find.byTooltip('담은 원문');
        if (list.evaluate().isNotEmpty) {
          await tester.tap(list);
          await tester.pumpAndSettle();
        }
        await tester.tap(
          find.widgetWithText(
            OriginalListItem,
            id == 'a' ? first.text : second.text,
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> transcribe(String id, {bool doubleTap = false}) async {
        await readOriginal(id);
        final button = find.byKey(const ValueKey('source-start-transcription'));
        await tester.tap(button);
        if (doubleTap) await tester.tap(button, warnIfMissed: false);
        await tester.pumpAndSettle();
      }

      final blankBefore = store.data.activePage!.toJson();
      await transcribe('a');
      expect(store.data.activePageId, isNot('p'));
      expect(store.data.pages.first.toJson(), blankBefore);
      expect(store.data.pages, hasLength(2));
      expect(store.data.records, hasLength(2));
      final aRecord = store.data.activeRecord!;
      expect(aRecord.id, isNot('r'));
      expect(aRecord.title, first.citation);
      expect(store.data.activePage!.number, 1);
      final aPage = store.data.activePageId;
      final aInput = tester.widget<TextField>(field).controller!;
      await tester.enterText(field, '첫 원문');
      await tester.pumpAndSettle();
      final value = aInput.value;
      await readOriginal('a');
      final openWriting = find.byKey(const ValueKey('source-open-writing'));
      await tester.ensureVisible(openWriting);
      await tester.tap(openWriting);
      await tester.pumpAndSettle();
      expect(store.data.activePageId, aPage);
      expect(tester.widget<TextField>(field).controller, same(aInput));
      expect(aInput.value, value);
      final writtenBefore = store.data.activePage!.toJson();
      await transcribe('a', doubleTap: true);
      expect(store.data.records, hasLength(3));
      expect(store.data.activeRecord!.id, isNot(aRecord.id));
      final repeatPage = store.data.activePage!;
      expect(repeatPage.id, isNot(aPage));
      expect(repeatPage.text, isEmpty);
      expect(repeatPage.passages.single.original!.id, 'a');
      expect(repeatPage.passages.single.source, first.text);
      expect(repeatPage.passages.single.sourceOffset, 0);
      expect(repeatPage.passages.single.continued, isFalse);
      expect(store.data.pages, hasLength(3));
      expect(
        store.data.pages.firstWhere((p) => p.id == aPage).toJson(),
        writtenBefore,
      );
      await transcribe('b');
      expect(store.data.activePageId, isNot(aPage));
      expect(store.data.pages.firstWhere((p) => p.id == aPage).text, '첫 원문');
      expect(
        store.data.pages
            .firstWhere((p) => p.id == aPage)
            .passages
            .single
            .original!
            .id,
        'a',
      );
      expect(store.data.pages, hasLength(4));
      expect(store.data.records, hasLength(4));
      expect(store.data.activePage!.number, 1);
      expect(store.data.activePage!.passages.single.original!.id, 'b');
      expect(store.data.activePage!.text, isEmpty);
      expect(find.byKey(const ValueKey('page-original-markers')), findsNothing);
      expect(find.textContaining('1/2'), findsNothing);
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 325);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.showKeyboard(field);
      await tester.pumpAndSettle();
      final reference = find.byType(TranscriptionReference);
      expect(reference, findsOneWidget);
      expect(find.text(second.citation), findsNothing);
      expect(find.byKey(const ValueKey('page-originals-button')), findsNothing);
      final referenceBounds = tester.getRect(reference);
      expect(referenceBounds.height, greaterThanOrEqualTo(48));
      await tester.tapAt(referenceBounds.bottomCenter - const Offset(0, 2));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('필사 원문'), findsOneWidget);
      expect(find.text(second.citation), findsOneWidget);
      expect(find.text(second.text), findsOneWidget);
      expect(find.text('이전 원문 기록'), findsNothing);
      expect(find.text('다른 원문으로 필사하기'), findsNothing);
      expect(find.byType(OriginalListItem), findsNothing);
      expect(
        tester.widget<PaperPanel>(find.byType(PaperPanel)).color,
        originalPanelColor,
      );
    },
  );

  test('Attaching a second source cannot overwrite an existing page', () async {
    final data = fixture(text: '');
    final c = LibraryController(TestStore(data), data);
    expect(c.attachOriginal('p', first), isTrue);
    c.editPage('p', '첫 원문', 3, 3, 0);
    final before = c.library.activePage!.toJson();
    expect(c.attachOriginal('p', second), isFalse);
    expect(c.library.activePage!.toJson(), before);
    expect(c.attachOriginal('p', first), isTrue);
    expect(c.library.activePage!.toJson(), before);
    await c.settled;
    c.dispose();
  });
  test(
    'Inserting an original before existing writing keeps the old text outside its range',
    () async {
      final initial = fixture(text: '앞글 뒤에 남겨 둔 글');
      final page = initial.activePage!.edited(
        text: initial.activePage!.text,
        base: 3,
        extent: 3,
        scroll: 0,
      );
      final c = LibraryController(
        TestStore(initial),
        initial.copy(pages: [page]),
      );
      attachArchivedSource(c, 'p', first);
      final old = c.library.activePage!;
      expect(old.passages, hasLength(2));
      expect(passageAt(old.passages, 3)?.original?.id, 'a');
      final text = '${page.text.substring(0, 3)}첫 원문${page.text.substring(3)}';
      c.editPage('p', text, 7, 7, 0);
      final updated = c.library.activePage!;
      expect(updated.passages.last.start, 7);
      expect(passageAt(updated.passages, 7)?.original?.id, 'a');
      expect(passageOriginal(passageAt(updated.passages, 8)!), isNull);
      expect(
        updated.text.substring(updated.passages.last.start),
        page.text.substring(3),
      );
      expect(
        TranscriptionComparison(
          first,
        ).remainderFor(updated.text.substring(3, 7)),
        '을 씁니다.',
      );
      await c.settled;
      c.dispose();
    },
  );
  testWidgets(
    'Enter before an existing line break keeps the attached original and old writing',
    (tester) async {
      tester.view.physicalSize = const Size(390, 650);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      const prefix = '먼저 쓴 글';
      const suffix = '\n이미 쓴 문장';
      final initial = fixture(text: '$prefix$suffix');
      final page = initial.activePage!.edited(
        text: initial.activePage!.text,
        base: prefix.length,
        extent: prefix.length,
        scroll: 0,
      );
      final data = initial.copy(pages: [page]);
      final store = TestStore(data);
      final library = LibraryController(store, data);
      attachArchivedSource(library, 'p', first);
      await library.settled;
      library.dispose();

      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('page-text'));
      final reference = find.byType(TranscriptionReference);
      final controller = tester.widget<TextField>(field).controller!;
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await tester.showKeyboard(field);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TranscriptionReference>(reference).original.id,
        first.id,
      );

      const lineBreaks = ['\n', '\n\n'];
      for (final inserted in lineBreaks) {
        final caret = prefix.length + inserted.length;
        final value = TextEditingValue(
          text: '$prefix$inserted$suffix',
          selection: TextSelection.collapsed(offset: caret),
        );
        tester.testTextInput.updateEditingValue(value);
        await tester.pumpAndSettle();
        expect(controller.value, value);
        final saved = store.data.activePage!;
        expect(saved.text, value.text);
        expect(saved.passages.last.start, caret);
        expect(saved.text.substring(caret), suffix);
        final visible = tester.widget<TranscriptionReference>(reference);
        expect(visible.original.id, first.id);
        expect(visible.comparison!.remainderFor(inserted), first.text);
      }
      expect(tester.takeException(), isNull);
    },
  );

  test('Extra line breaks leave the next original characters available', () {
    final comparison = TranscriptionComparison(
      const RegisteredOriginal('a', '가나\r\n다'),
    );
    expect(comparison.remainderFor('가\n'), '나\r\n다');
    expect(comparison.remainderFor('가\n나\n'), '다');
    expect(comparison.remainderFor('가\n나\n다\n'), isEmpty);
  });

  test(
    'Deleting a catalog original clears only its linked segments and retains the writing',
    () async {
      final initial = fixture();
      final c = LibraryController(TestStore(initial), initial);
      attachArchivedSource(c, 'p', first);
      const text = '내 생각\n첫 원문을 씁니다.\n';
      c.editPage('p', text, text.length, text.length, 0);
      attachArchivedSource(c, 'p', second);
      final edited = await c.saveOriginalEdit(
        bookId: null,
        recordId: 'r',
        original: first,
        text: '고친 원문',
        citation: '고친 출처',
      );
      expect(edited, isNotNull);
      expect(c.library.activePage!.passages.first.original?.text, first.text);
      expect(
        await c.deleteOriginal(bookId: null, recordId: 'r', original: second),
        isTrue,
      );
      expect(c.library.activePage!.passages.first.original?.id, 'a');
      expect(c.library.activePage!.passages.last.original, isNull);
      expect(c.library.activePage!.text, text);
      expect(originalsFor(c.library, recordId: 'r').map((p) => p.id), ['a']);
      c.dispose();
    },
  );
  testWidgets(
    'The desk guide brings the next line into view after a line ends',
    (tester) async {
      const written = '첫 줄을 쓴다\n둘째 줄도 쓴다.';
      const source = '$written\n셋째 줄을 쓴다.\n넷째 줄.\n다섯째 줄.\n마지막 줄.';
      const original = RegisteredOriginal('lines', source);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 78,
              child: TranscriptionReference(
                onDesk: true,
                original: original,
                comparison: TranscriptionComparison(original),
                controller: controller,
                style: const TextStyle(fontSize: 20, height: 1),
              ),
            ),
          ),
        ),
      );

      final guide = find.byType(TranscriptionReference);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: guide, matching: find.byType(RichText)),
      );
      final viewport = find.descendant(
        of: guide,
        matching: find.byType(SingleChildScrollView),
      );
      double topOfNextLine() => paragraph
          .localToGlobal(
            paragraph.getOffsetForCaret(
              const TextPosition(offset: written.length + 1),
              Rect.zero,
            ),
          )
          .dy;

      for (final text in [written, '$written\n']) {
        controller.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
        await tester.pumpAndSettle();
        expect(topOfNextLine(), closeTo(tester.getTopLeft(viewport).dy, 1));
        expect(controller.text, text);
      }
    },
  );

  testWidgets(
    'Older source offsets remain readable after leading whitespace is trimmed',
    (tester) async {
      const original = RegisteredOriginal('legacy', '   가');
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 100,
              child: TranscriptionReference(
                original: original,
                comparison: TranscriptionComparison(original, sourceOffset: 4),
                sourceOffset: 4,
                controller: controller,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('가', findRichText: true), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  test('Failed saves keep attached sources available for retry', () async {
    final initial = fixture();
    final store = TestStore(initial)..fail = true;
    final c = LibraryController(store, initial);
    attachArchivedSource(c, 'p', first);
    await c.settled;
    expect(c.saveError, isNotNull);
    expect(c.library.activePage!.passages.single.original?.id, 'a');
    expect(store.data.activePage!.passages, isEmpty);
    store.fail = false;
    c.retrySave();
    await c.settled;
    expect(c.saveError, isNull);
    expect(store.data.activePage!.passages.single.original?.id, 'a');
    c.dispose();
  });
}
