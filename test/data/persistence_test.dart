import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/data/sqlite_store.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/shelf_placements.dart';
import 'package:writing_human/data/library_backup.dart';
import 'package:writing_human/source/originals.dart';
import 'package:writing_human/sync/merge.dart';

void main() {
  sqfliteFfiInit();
  late Directory dir;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('writing-human-test-');
  });
  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test(
    'Imported notebook survives editing, page movement, backup and SQLite reopen',
    () async {
      final store = await SqliteLibraryStore.open(
        '${dir.path}/imported-note.db',
        factory: databaseFactoryFfi,
      );
      const initial = Library(
        books: [
          Book(id: 'a', title: '노트'),
          Book(id: 'b', title: '다른 노트'),
        ],
      );
      await store.save(initial);
      final controller = LibraryController(store, initial);
      const photo = NotebookPhoto(
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        clips: [
          [.2, .3, .7, .8],
          [.05, .05, .15, .2],
        ],
      );
      expect(
        await controller.saveImportedNotebook(
          draft: const WritingPage(id: 'p', recordId: 'r', number: 1),
          bookId: 'a',
          text: '내 글',
          photo: photo,
        ),
        isTrue,
      );
      controller.editPage('p', '고친 내 글', 4, 4, 0);
      await controller.settled;
      expect(
        await controller.movePageToBook(controller.library.activePage!, 'b'),
        isTrue,
      );
      final moved = controller.library.activePage!;
      expect(moved.notebookPhoto!.toJson(), photo.toJson());
      final backup = LibraryBackup.decode(
        LibraryBackup(controller.library, DateTime.utc(2026, 12, 20)).encode(),
      ).library;
      expect(LibraryBackup.photoIds(backup), {photo.photoId});
      expect(backup.pages.single.notebookPhoto!.toJson(), photo.toJson());
      expect(backup.books.expand((b) => b.originals), isEmpty);
      controller.dispose();
      await store.close();
      final reopened = await SqliteLibraryStore.open(
        '${dir.path}/imported-note.db',
        factory: databaseFactoryFfi,
      );
      final saved = await reopened.load();
      expect(saved.activePage!.text, '고친 내 글');
      expect(saved.activePage!.notebookPhoto!.toJson(), photo.toJson());
      expect(saved.activeRecord!.bookId, 'b');
      final merged = mergeLibraries(backup, backup, saved).library;
      expect(merged.activePage!.notebookPhoto!.toJson(), photo.toJson());
      await reopened.close();
    },
  );

  test('Book trash survives backup ID collisions and repeated imports', () {
    const source = Library(
      books: [Book(id: 'b', title: '삭제된 책')],
      records: [WritingRecord(id: 'r', bookId: 'b', title: '글')],
      pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: '보존할 글')],
    );
    final deleted = source
        .copy(books: [source.books.single.copy(trashedPageIds: const [])])
        .reconcileBookTrash();
    final backup = LibraryBackup.decode(
      LibraryBackup(deleted, DateTime.utc(2026, 12, 19)).encode(),
    ).library;
    const current = Library(
      books: [Book(id: 'b', title: '다른 책')],
      records: [WritingRecord(id: 'r', bookId: 'b', title: '다른 글')],
      pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: '다른 글')],
    );
    final merged = mergeBackup(current, backup);
    expect(merged.visibleBooks.single.title, '다른 책');
    final deletedBook = merged.trashedBooks.single;
    expect(deletedBook.trashedPageIds, [merged.trashedPages.single.id]);
    expect(merged.trashedPages.single.text, '보존할 글');
    expect(mergeBackup(merged, backup).books, hasLength(2));
  });

  test(
    'Recent book order records writing changes but not cursor movement',
    () async {
      final store = await SqliteLibraryStore.open(
        '${dir.path}/book-recency.db',
        factory: databaseFactoryFfi,
      );
      const before = Library(
        books: [
          Book(id: 'a', title: '첫 책', modifiedAt: 1),
          Book(id: 'b', title: '둘째 책', modifiedAt: 2),
        ],
        records: [WritingRecord(id: 'r', bookId: 'a', title: '글')],
        pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: '기존 글')],
      );
      await store.save(before);
      final controller = LibraryController(store, before);
      controller.openPage('p');
      controller.editPage('p', '기존 글', 1, 1, 0);
      expect(controller.library.recentlyModifiedBooks.first.id, 'b');
      controller.editPage('p', '새로 쓴 글', 1, 1, 0);
      await controller.settled;
      final saved = await store.load();
      expect(saved.recentlyModifiedBooks.first.id, 'a');
      expect(saved.books.first.modifiedAt, greaterThan(2));
      controller.dispose();
      await store.close();
    },
  );

  test('Moving a page to a new book survives SQLite reopen', () async {
    const original = RegisteredOriginal('source', '옮겨 쓰는 글', citation: '출처');
    const active = WritingPage(
      id: 'active',
      recordId: 'r',
      number: 2,
      text: '옮겨 쓰는',
      base: 1,
      extent: 3,
      scroll: 20,
      guidedOriginalId: 'source',
    );
    const initial = Library(
      books: [
        Book(id: 'a', title: '첫 책', originals: [original]),
      ],
      records: [WritingRecord(id: 'r', bookId: 'a', title: '필사')],
      pages: [active],
      trashedPages: [WritingPage(id: 'old', recordId: 'r', number: 1)],
      bookPositions: {'a': 'active'},
      activePageId: 'active',
      writing: true,
    );
    final path = '${dir.path}/move-page.db';
    final store = await SqliteLibraryStore.open(
      path,
      factory: databaseFactoryFfi,
    );
    await store.save(initial);
    final controller = LibraryController(store, initial);
    expect(await controller.movePageToNewBook(active, '옮긴 책', ''), isTrue);
    controller.dispose();
    await store.close();

    final reopened = await SqliteLibraryStore.open(
      path,
      factory: databaseFactoryFfi,
    );
    addTearDown(reopened.close);
    final saved = await reopened.load();
    final destination = saved.books.singleWhere((book) => book.title == '옮긴 책');
    expect(saved.volumePages(bookId: 'a'), isEmpty);
    final page = saved.volumePages(bookId: destination.id).single;
    expect(page.id, active.id);
    expect(page.text, active.text);
    expect(page.base, active.base);
    expect(page.extent, active.extent);
    expect(page.scroll, active.scroll);
    expect(page.passages.single.original?.text, original.text);
    expect(saved.trashedPages.single.recordId, 'r');
    expect(saved.activePageId, active.id);
    expect(saved.bookPositions, {destination.id: active.id});
  });

  test(
    'The first confirmed transcription survives reopen and restore',
    () async {
      const original = RegisteredOriginal('source', '아침에 책을 펼쳤다.');
      const initial = Library(
        records: [
          WritingRecord(id: 'record', title: '필사', originals: [original]),
        ],
        pages: [
          WritingPage(
            id: 'first',
            recordId: 'record',
            number: 1,
            guidedOriginalId: 'source',
          ),
          WritingPage(
            id: 'second',
            recordId: 'record',
            number: 2,
            guidedOriginalId: 'source',
          ),
        ],
      );
      final path = '${dir.path}/first-transcription.db';
      final store = await SqliteLibraryStore.open(
        path,
        factory: databaseFactoryFfi,
      );
      final controller = LibraryController(store, initial);
      controller.setEditorState(focused: true, isComposing: true);
      controller.editPage('first', '아', 1, 1, 0, fromEditor: true);
      await controller.settled;
      expect(controller.savedFirstTranscriptionPageId, isNull);
      controller.setEditorState(focused: true, isComposing: false);
      controller.editPage('first', '아', 1, 1, 0, fromEditor: true);
      await controller.settled;
      expect(controller.savedFirstTranscriptionPageId, 'first');
      controller.editPage('second', original.text, 10, 10, 0, fromEditor: true);
      await controller.settled;
      expect(controller.saveError, isNull);
      controller.dispose();
      await store.close();

      final reopened = await SqliteLibraryStore.open(
        path,
        factory: databaseFactoryFfi,
      );
      addTearDown(reopened.close);
      final saved = await reopened.load();
      expect(saved.firstTranscriptionPageId, 'first');
      expect(saved.pages.map((page) => page.text), ['아', original.text]);
      final decoded = LibraryBackup.decode(
        LibraryBackup(saved, DateTime.utc(2026, 12, 15)).encode(),
      ).library;
      expect(decoded.firstTranscriptionPageId, 'first');
      final restored = mergeBackup(initial, decoded);
      final historicPage = restored.pages.firstWhere(
        (page) => page.id == restored.firstTranscriptionPageId,
      );
      expect(historicPage.id, isNot('first'));
      expect(historicPage.text, '아');
      final merged = mergeLibraries(initial, saved, initial);
      expect(merged.library.firstTranscriptionPageId, 'first');
    },
  );

  test(
    'Pen preset keeps its own value when old files open and settings merge',
    () async {
      const old = Library(style: WritingStyle(penIndex: 2, fontSize: 24));
      final legacyStyle = old.style.toJson()..remove('penPreset');
      final decoded = Library.decode(
        jsonEncode({...old.toJson(), 'style': legacyStyle}),
      );
      expect(decoded.style.penPreset, WritingPenPreset.hexagonal);
      expect(decoded.style.penIndex, 2);
      final file = '${dir.path}/writing-pen.db';
      final store = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final controller = LibraryController(store, decoded);
      controller.setStyle(decoded.style.copy(penPreset: WritingPenPreset.gel));
      await controller.settled;
      controller.dispose();
      await store.close();

      final reopened = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final saved = await reopened.load();
      await reopened.close();
      expect(saved.style.penPreset, WritingPenPreset.gel);
      expect(saved.style.penIndex, 2);
      expect(saved.style.fontSize, 24);
      final anotherDevice = decoded.copy(
        style: decoded.style.copy(penIndex: 1),
      );
      final combined = mergeLibraries(decoded, saved, anotherDevice).library;
      expect(combined.style.penPreset, WritingPenPreset.gel);
      expect(combined.style.penIndex, 1);
    },
  );

  test(
    'Pen history survives legacy settings, editing, backup and sync',
    () async {
      const prior = (pen: WritingPenPreset.hexagonal, color: 2);
      const gel = (pen: WritingPenPreset.gel, color: 1);
      const base = Library(
        records: [WritingRecord(id: 'r', title: '글')],
        pages: [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            text: '가가🌿',
            base: 1,
            extent: 1,
          ),
        ],
        style: WritingStyle(penIndex: 2),
      );
      final store = await SqliteLibraryStore.open(
        '${dir.path}/letter-ink.db',
        factory: databaseFactoryFfi,
      );
      addTearDown(store.close);
      final controller = LibraryController(store, base);
      addTearDown(controller.dispose);
      controller.setStyle(
        base.style.copy(penPreset: gel.pen, penIndex: gel.color),
      );
      controller.editPage('p', '가가가🌿', 2, 2, 0);
      controller.editPage('p', '가가가🌿', 0, 0, 0);
      controller.editPage('p', '가가🌿', 0, 0, 0); // Delete the first, older '가'.
      controller.editPage('p', '가가🙂', 4, 4, 0); // Replace the final emoji.
      final library = controller.library;
      final page = library.pages.single;
      expect(page.inkRuns.map((run) => (run.start, run.end, run.ink)), [
        (0, 1, gel),
        (1, 2, prior),
        (2, 4, gel),
      ]);
      await controller.settled;
      expect(controller.saveError, isNull);
      expect((await store.load()).pages.single.toJson(), page.toJson());
      final backup = LibraryBackup.decode(
        LibraryBackup(library, DateTime.utc(2026, 12, 13)).encode(),
      );
      expect(backup.library.pages.single.toJson(), page.toJson());
      final remote = base.copy(style: base.style.copy(fontSize: 26));
      final result = mergeLibraries(base, library, remote);
      expect(result.library.style.fontSize, 26);
      expect(result.library.pages.single.toJson(), page.toJson());
      expect(
        mergeLibraries(library, remote, library).library.pages.single.inkRuns,
        isNotEmpty,
      );
    },
  );

  test(
    'Old automatic placements and new source books appear newest first',
    () async {
      const first = ShelfSourceBook(key: 'first', title: '첫 원문', author: '');
      const second = ShelfSourceBook(key: 'second', title: '둘째 원문', author: '');
      const moved = ShelfSourceBook(key: 'moved', title: '옮긴 원문', author: '');
      const third = ShelfSourceBook(key: 'third', title: '셋째 원문', author: '');
      final legacy = Library.decode(
        jsonEncode({
          'version': 1,
          'writing': false,
          'records': [],
          'pages': [],
          'books': [
            const Book(
              id: 'note',
              title: '노트',
              shelfPlacement: (row: 1, order: 0, display: ShelfDisplay.spine),
            ).toJson(),
          ],
          'sourceBooks': [
            for (final (book, row, order, display) in [
              (first, 1, 1, ShelfDisplay.spine),
              (second, 1, 2, ShelfDisplay.spine),
              (moved, 4, 0, ShelfDisplay.stack),
            ])
              book.toJson()
                ..remove('shelfOrderVersion')
                ..['placement'] = shelfPlacementJson((
                  row: row,
                  order: order,
                  display: display,
                )),
          ],
        }),
      );
      final positions = resolveShelfPlacements(legacy);
      expect(positions[second.id], (
        row: 1,
        order: 0,
        display: ShelfDisplay.cover,
      ));
      expect(positions[first.id], (
        row: 1,
        order: 1,
        display: ShelfDisplay.cover,
      ));
      expect(positions[moved.id], legacy.sourceBooks.last.placement);
      expect(positions['note']?.order, 2);

      final store = await SqliteLibraryStore.open(
        '${dir.path}/source-book-order.db',
        factory: databaseFactoryFfi,
      );
      final controller = LibraryController(store, legacy);
      expect(await controller.setShelfSourceBook(third, saved: true), isTrue);
      final saved = await store.load();
      final updated = resolveShelfPlacements(saved);
      expect(updated[third.id]?.order, 0);
      expect(updated[second.id]?.order, 1);
      expect(updated[first.id]?.order, 2);
      expect(updated[moved.id], legacy.sourceBooks.last.placement);
      expect(
        saved.sourceBooks.every((book) => !book.usesLegacyShelfOrder),
        isTrue,
      );
      controller.dispose();
      await store.close();
    },
  );

  test(
    'Pinned works persist on disk and stay independent of writing',
    () async {
      const original = RegisteredOriginal('o', '담아 둔 구절');
      const before = Library(
        books: [
          Book(id: 'notebook', title: '노트', originals: [original]),
        ],
        records: [WritingRecord(id: 'r', bookId: 'notebook', title: '내 글')],
        pages: [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            text: '본문',
            base: 1,
            extent: 1,
          ),
        ],
        activePageId: 'p',
        writing: true,
      );
      const source = ShelfSourceBook(
        key: 'world-last-leaf',
        title: '마지막 잎새',
        author: '오 헨리',
        edition: 'https://example.com/edition',
      );
      final path = '${dir.path}/source-books.db';
      final store = await SqliteLibraryStore.open(
        path,
        factory: databaseFactoryFfi,
      );
      await store.save(before);
      final controller = LibraryController(store, before);
      expect(await controller.setShelfSourceBook(source, saved: true), isTrue);
      expect(await controller.setShelfSourceBook(source, saved: true), isTrue);
      expect(controller.library.sourceBooks, hasLength(1));
      controller.rememberShelfSourceEdition(
        source.key,
        'https://example.com/other',
      );
      await controller.settled;
      controller.dispose();
      await store.close();

      final reopened = await SqliteLibraryStore.open(
        path,
        factory: databaseFactoryFfi,
      );
      final loaded = await reopened.load();
      final pinned = loaded.sourceBooks.single;
      expect(pinned.placement?.display, ShelfDisplay.cover);
      expect(pinned.edition, 'https://example.com/other');
      expect(mergeBackup(before, loaded).sourceBooks.single.key, source.key);
      expect(
        mergeLibraries(before, loaded, before).library.sourceBooks.single.key,
        source.key,
      );
      expect(loaded.toCloudJson(), isNot(contains('sourceBooks')));
      final removal = LibraryController(reopened, loaded);
      expect(await removal.setShelfSourceBook(pinned, saved: false), isTrue);
      final after = await reopened.load();
      expect(after.sourceBooks, isEmpty);
      expect(after.books.single.originals.single.toJson(), original.toJson());
      expect(after.activePage?.toJson(), before.activePage?.toJson());
      removal.dispose();
      await reopened.close();
    },
  );

  test(
    'A clipped excerpt survives SQLite and merges independently of writing',
    () async {
      const original = RegisteredOriginal(
        'source',
        '제목\n옮겨 둔 구절',
        citation: '출처',
        photoId:
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        isFullPage: true,
        writingRange: PencilMark(3, 10),
      );
      const page = WritingPage(
        id: 'p',
        recordId: 'r',
        number: 1,
        text: '먼저 쓴 글',
      );
      const before = Library(
        records: [
          WritingRecord(id: 'r', title: '필사', originals: [original]),
        ],
        pages: [page],
        activePageId: 'p',
        writing: true,
      );
      final file = '${dir.path}/original-slip.db';
      final store = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      await store.save(before);
      final controller = LibraryController(store, before);
      expect(controller.setOriginalSlip(page.id, original), isTrue);
      await controller.settled;
      controller.dispose();
      await store.close();

      final reopened = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final attached = await reopened.load();
      await reopened.close();
      final slip = attached.pages.single.originalSlip!;
      expect(slip.text, '옮겨 둔 구절');
      expect(slip.citation, '출처');
      expect(slip.photoId, original.photoId);
      expect(slip.writingRange, isNull);
      expect(
        LibraryBackup.photoIds(
          attached.copy(records: [before.records.single.copy(originals: [])]),
        ),
        contains(original.photoId),
      );

      final written = before.copy(
        pages: [page.edited(text: '더 쓴 글', base: 5, extent: 5, scroll: 0)],
      );
      final merged = mergeLibraries(before, written, attached).library;
      expect(merged.pages.single.text, '더 쓴 글');
      expect(merged.pages.single.originalSlip?.toJson(), slip.toJson());
      final removed = attached.copy(
        pages: [attached.pages.single.withDetails(clearOriginalSlip: true)],
      );
      final edited = merged.copy(
        pages: [
          merged.pages.single.edited(
            text: '조금 더 쓴 글',
            base: 7,
            extent: 7,
            scroll: 1,
          ),
        ],
      );
      final synced = mergeLibraries(attached, edited, removed).library;
      expect(synced.pages.single.originalSlip, isNull);
      expect(synced.pages.single.text, '조금 더 쓴 글');
    },
  );

  test(
    'Font size survives SQLite and merges independently of the font',
    () async {
      final file = '${dir.path}/font-size.db';
      final store = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      const before = Library();
      final sized = before.copy(style: before.style.copy(fontSize: 26));
      await store.save(sized);
      await store.close();
      final reopened = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      expect((await reopened.load()).style.fontSize, 26);
      await reopened.close();
      final other = before.copy(
        style: before.style.copy(fontIndex: 2, useDevelopmentTypeface: false),
      );
      final merged = mergeLibraries(before, other, sized).library;
      expect(merged.style.fontSize, 26);
      expect(merged.style.fontIndex, 2);
      expect(merged.style.useDevelopmentTypeface, isFalse);
      final old = before.toJson();
      (old['style'] as Map).remove('fontSize');
      expect(Library.decode(jsonEncode(old)).style.fontSize, 20);
    },
  );

  test(
    'Original editing keeps guides, valid photo lines and sync changes',
    () async {
      final original = RegisteredOriginal(
        'source',
        '첫 줄\n두번째 줄',
        citation: '초판',
        photoId: List.filled(64, 'a').join(),
        isFullPage: true,
        reflection: const OriginalReflection('느낀 점', mark: PencilMark(4, 9)),
        writingRange: const PencilMark(4, 9),
        photoLines: const [
          OriginalPhotoLine(PencilMark(0, 3), 0, 0, 100, 100),
          OriginalPhotoLine(PencilMark(4, 9), 0, 200, 100, 300),
        ],
        exerciseParts: const [
          OriginalExercisePart(
            1,
            '1번',
            ExercisePartKind.problem,
            PencilMark(0, 3),
          ),
          OriginalExercisePart(
            1,
            '1번',
            ExercisePartKind.personalSolution,
            PencilMark(4, 9),
          ),
        ],
      );
      final before = Library(
        books: [
          Book(id: 'b', title: '책', originals: [original]),
        ],
        records: const [WritingRecord(id: 'r', bookId: 'b', title: '필사')],
        pages: const [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            text: '필사 그대로',
            guidedOriginalId: 'source',
          ),
        ],
        activePageId: 'p',
        writing: true,
      );
      final file = '${dir.path}/original-edit.db';
      final store = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      await store.save(before);
      final controller = LibraryController(store, await store.load());
      final updated = await controller.saveOriginalEdit(
        bookId: 'b',
        recordId: 'r',
        original: original,
        text: '고친 첫 줄\n두번째 줄',
        citation: '개정판',
      );
      expect(updated?.id, original.id);
      expect(
        await controller.saveOriginalEdit(
          bookId: 'b',
          recordId: 'r',
          original: original,
          text: '오래된 초안',
          citation: '',
        ),
        isNull,
      );
      controller.dispose();
      await store.close();

      final reopened = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final after = await reopened.load();
      await reopened.close();
      for (final library in [
        after,
        mergeLibraries(before, before, after).library,
        mergeLibraries(before, after, before).library,
      ]) {
        final saved = library.books.single.originals.single;
        expect(saved.text, '고친 첫 줄\n두번째 줄');
        expect(saved.citation, '개정판');
        expect(saved.photoId, original.photoId);
        expect(saved.reflection?.text, '느낀 점');
        expect(saved.reflection?.mark?.start, 7);
        expect(saved.writingRange?.toJson(), {'start': 7, 'end': 12});
        expect(saved.photoLines.map((line) => line.range.start), [3, 7]);
        expect(saved.exerciseParts.map((part) => part.range.start), [3, 7]);
        expect(saved.exerciseParts.map((part) => part.kind), [
          ExercisePartKind.problem,
          ExercisePartKind.personalSolution,
        ]);
        expect(saved.exerciseParts.map((part) => part.question), [1, 1]);
        expect(library.activePage!.guidedOriginalId, 'source');
        expect(library.activePage!.text, '필사 그대로');
      }
    },
  );

  test(
    'An edited legacy original replaces its old copies in the same scope',
    () {
      const library = Library(
        books: [Book(id: 'b', title: '책')],
        records: [
          WritingRecord(id: 'r', bookId: 'b', title: '필사', source: '예전 원문'),
        ],
        pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: '내가 쓴 글')],
      );
      final legacy = originalsFor(library, bookId: 'b').single;
      final before = library.copy(
        pages: [library.pages.single.withDetails(guidedOriginalId: legacy.id)],
      );
      final after = editOriginalInScope(
        before,
        bookId: 'b',
        recordId: 'r',
        original: legacy,
        text: '교정한 원문',
        citation: '개정판',
        newId: () => 'saved-original',
      );
      final merged = mergeLibraries(before, before, after).library;
      expect(originalsFor(merged, bookId: 'b').single.text, '교정한 원문');
      expect(merged.records.single.source, isEmpty);
      expect(merged.pages.single.guidedOriginalId, 'saved-original');
      expect(merged.pages.single.text, '내가 쓴 글');
    },
  );

  test(
    'An original deletion survives SQLite, sync and an older backup',
    () async {
      const source = RegisteredOriginal('original', '지울 원문');
      const before = Library(
        books: [
          Book(id: 'b', title: '삭제한 책', originals: [source]),
          Book(id: 'other', title: '별도 책', originals: [source]),
        ],
        records: [
          WritingRecord(id: 'r', bookId: 'b', title: '필사', source: '지울 원문'),
        ],
        pages: [
          WritingPage(
            id: 'p',
            recordId: 'r',
            number: 1,
            text: '직접 쓴 필사',
            base: 2,
            extent: 4,
            pencilMarks: [PencilMark(0, 2)],
            guidedOriginalId: 'original',
            passages: [
              PagePassage(id: 'old', start: 0, source: '지울 원문'),
              PagePassage(id: 'keep', start: 2, source: '남긴 출처'),
            ],
          ),
        ],
        activePageId: 'p',
        writing: true,
      );
      final file = '${dir.path}/original-deletion.db';
      final store = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      await store.save(before);
      final controller = LibraryController(store, await store.load());
      expect(
        await controller.deleteOriginal(
          bookId: 'b',
          recordId: 'r',
          original: source,
        ),
        isTrue,
      );
      controller.dispose();
      await store.close();

      final reopened = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final after = await reopened.load();
      await reopened.close();
      for (final library in [
        after,
        mergeLibraries(before, before, after).library,
        mergeLibraries(before, after, before).library,
        mergeBackup(after, before),
      ]) {
        expect(originalsFor(library, bookId: 'b').single.text, '남긴 출처');
        expect(originalsFor(library, bookId: 'other').single.id, 'original');
        expect(library.records.single.source, isEmpty);
        expect(library.activePage!.text, '직접 쓴 필사');
        expect(library.activePage!.base, 2);
        expect(library.activePage!.extent, 4);
        expect(library.activePage!.guidedOriginalId, isNull);
        expect(library.activePage!.pencilMarks.single.end, 2);
        expect(library.originalRemovals.length, 2);
      }
    },
  );

  test(
    'SQLite close/reopen preserves hierarchy, text, page, selection and scroll',
    () async {
      final file = '${dir.path}/library.db';
      final store = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final c = LibraryController(store, await store.load());
      c.createBook('나의 문장들', '쓰는 사람');
      final bookId = c.library.books.single.id;
      final first = c.library.activePage!.id;
      c.editPage(first, '첫 번째 문장', 2, 4, 0);
      final original = c.registerOriginal(
        bookId: bookId,
        text: '한글 문장과 emoji 🌿',
        citation: '',
      )!;
      c.addPage(guidedOriginalId: original.id);
      final last = c.library.activePage!.id;
      c.editPage(
        last,
        List.filled(80, '한글 문장과 emoji 🌿').join('\n'),
        3,
        8,
        326.5,
      );
      c.editPage(first, '중간 수정', 2, 2, 0);
      c.editPage(first, '', 0, 0, 0);
      const placement = (row: 2, order: 0, display: ShelfDisplay.spine);
      c.saveShelfPlacements({bookId: placement});
      await c.settled;
      const worksOrder = ['world-the-little-prince', 'wikisource-1515'];
      expect(await c.saveWorksShelfOrder(worksOrder), isTrue);
      expect(c.saveError, isNull);
      await store.close();
      c.dispose();
      expect(await File(file).length(), greaterThan(0));
      final reopened = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final data = await reopened.load();
      expect(data.books.single.id, bookId);
      expect(data.books.single.shelfPlacement, placement);
      expect(data.worksShelfOrder, worksOrder);
      expect(Library.decode(data.encode()).worksShelfOrder, worksOrder);
      expect(mergeBackup(const Library(), data).worksShelfOrder, worksOrder);
      expect(
        mergeLibraries(
          const Library(),
          data,
          const Library(),
        ).library.worksShelfOrder,
        worksOrder,
      );
      expect(data.toCloudJson(), isNot(contains('worksShelfOrder')));
      expect(data.records.single.bookId, bookId);
      expect(data.pages.length, 2);
      expect(data.pages.first.text, '');
      expect(data.activePageId, last);
      expect(data.activePage!.text, contains('🌿'));
      expect(data.activePage!.guidedOriginalId, original.id);
      expect(data.activePage!.base, 3);
      expect(data.activePage!.extent, 8);
      expect(data.activePage!.scroll, 326.5);
      expect(data.writing, isTrue);
      await reopened.close();
    },
  );

  test(
    'A deleted book and its pages restore together after SQLite reopening',
    () async {
      final file = '${dir.path}/delete-book.db';
      final store = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final controller = LibraryController(store, await store.load());
      controller.createBook('지울 책', '');
      final bookId = controller.library.activeBook!.id;
      final first = controller.library.activePage!;
      controller.editPage(first.id, '보존할 글', 1, 3, 0);
      controller.addPage();
      final alreadyTrashed = controller.library.activePage!;
      controller.editPage(alreadyTrashed.id, '먼저 지운 쪽', 0, 0, 0);
      expect(
        await controller.trashPage(controller.library.activePage!),
        isTrue,
      );
      controller.createBook('남길 책', '');
      final other = controller.library.activePage!;
      controller.openPage(first.id);
      expect(await controller.trashBook(bookId), isTrue);
      controller.dispose();
      await store.close();

      final reopened = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      try {
        final saved = await reopened.load();
        expect(saved.visibleBooks.single.title, '남길 책');
        expect(saved.trashedBooks.single.trashedPageIds, [first.id]);
        expect(saved.pages.single.id, other.id);
        expect(saved.activePageId, isNull);
        expect(
          saved.trashedPages.map((page) => page.id),
          containsAll([first.id, alreadyTrashed.id]),
        );
        final restored = LibraryController(reopened, saved);
        expect(await restored.restoreBook(bookId), isTrue);
        expect(
          await restored.trashBook(restored.addBook('빈 책', '').id),
          isTrue,
        );
        expect(
          await restored.restoreBook(restored.library.trashedBooks.single.id),
          isTrue,
        );
        final result = await reopened.load();
        expect(
          result.visibleBooks.map((book) => book.title),
          containsAll(['지울 책', '남길 책', '빈 책']),
        );
        expect(
          result.pages.singleWhere((page) => page.id == first.id).text,
          '보존할 글',
        );
        expect(
          result.pages.singleWhere((page) => page.id == first.id).extent,
          3,
        );
        expect(result.trashedPages.single.id, alreadyTrashed.id);
        restored.dispose();
      } finally {
        await reopened.close();
      }
    },
  );

  test('Trash and restored page survive SQLite close and reopen', () async {
    final file = '${dir.path}/delete-page.db';
    final store = await SqliteLibraryStore.open(
      file,
      factory: databaseFactoryFfi,
    );
    final controller = LibraryController(store, await store.load());
    controller.createBook('책', '');
    final first = controller.library.activePage!;
    controller.editPage(first.id, '남길 글', 1, 3, 0);
    controller.addPage();
    final last = controller.library.activePage!;
    controller.editPage(last.id, '지울 글', 0, 0, 0);
    expect(await controller.trashPage(last), isFalse);
    expect(await controller.trashPage(controller.library.activePage!), isTrue);
    controller.dispose();
    await store.close();

    final reopened = await SqliteLibraryStore.open(
      file,
      factory: databaseFactoryFfi,
    );
    try {
      final saved = await reopened.load();
      expect(saved.activePageId, first.id);
      expect(saved.bookPositions.values.single, first.id);
      expect(saved.pages.single.text, '남길 글');
      expect(saved.pages.single.extent, 3);
      expect(saved.trashedPages.single.text, '지울 글');
      final restored = LibraryController(reopened, saved);
      expect(await restored.changeTrashedPage(last.id, restore: true), isTrue);
      final withRestoredPage = await reopened.load();
      expect(
        withRestoredPage
            .volumePages(bookId: saved.books.single.id)
            .map((page) => page.id),
        [first.id, last.id],
      );
      expect(await restored.trashPage(withRestoredPage.pages.last), isTrue);
      expect(await restored.changeTrashedPage(last.id, restore: false), isTrue);
      final purged = await reopened.load();
      expect(purged.trashedPages, isEmpty);
      expect(purged.purgedPageIds, [last.id]);
      restored.dispose();
    } finally {
      await reopened.close();
    }
  });

  test(
    'The only page can be trashed and restored after reopening SQLite',
    () async {
      final file = '${dir.path}/only-page.db';
      final store = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final controller = LibraryController(store, await store.load());
      controller.createBook('책', '');
      final bookId = controller.library.activeBook!.id;
      final page = controller.library.activePage!;
      controller.editPage(page.id, '첫 쪽의 글', 1, 3, 0);
      controller.editThought(page.recordId, '첫 쪽에 대한 생각');
      expect(
        await controller.trashPage(controller.library.activePage!),
        isTrue,
      );
      controller.dispose();
      await store.close();

      final reopened = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      try {
        final saved = await reopened.load();
        expect(saved.books.single.id, bookId);
        expect(saved.pages, isEmpty);
        expect(saved.activePageId, isNull);
        expect(saved.writing, isFalse);
        expect(saved.bookPositions, isEmpty);
        expect(saved.trashedPages.single.text, '첫 쪽의 글');
        final restored = LibraryController(reopened, saved);
        try {
          expect(
            await restored.changeTrashedPage(page.id, restore: true),
            isTrue,
          );
        } finally {
          restored.dispose();
        }
        final restoredLibrary = await reopened.load();
        expect(restoredLibrary.volumePages(bookId: bookId).single.id, page.id);
        expect(restoredLibrary.pages.single.extent, 3);
        expect(restoredLibrary.records.single.thought, '첫 쪽에 대한 생각');
        expect(restoredLibrary.trashedPages, isEmpty);
      } finally {
        await reopened.close();
      }
    },
  );

  test('Each book position survives a real SQLite close and reopen', () async {
    final file = '${dir.path}/book-positions.db';
    final store = await SqliteLibraryStore.open(
      file,
      factory: databaseFactoryFfi,
    );
    final controller = LibraryController(store, await store.load());
    controller.createBook('첫 책', '');
    final firstBook = controller.library.activeBook!.id;
    final firstPage = controller.library.activePageId!;
    controller.addPage();
    controller.openPage(firstPage);
    controller.createBook('둘째 책', '');
    final secondBook = controller.library.activeBook!.id;
    final secondPage = controller.library.activePageId!;
    await controller.settled;
    expect(controller.saveError, isNull);
    controller.dispose();
    await store.close();

    final reopened = await SqliteLibraryStore.open(
      file,
      factory: databaseFactoryFfi,
    );
    final loaded = LibraryController(reopened, await reopened.load());
    expect(loaded.library.activePageId, secondPage);
    expect(loaded.resumePageForBook(firstBook)?.id, firstPage);
    expect(loaded.resumePageForBook(secondBook)?.id, secondPage);
    loaded.dispose();
    await reopened.close();
  });

  test('Unbound record attaches to book without losing its page', () async {
    final store = await SqliteLibraryStore.open(
      '${dir.path}/library.db',
      factory: databaseFactoryFfi,
    );
    final c = LibraryController(store, await store.load());
    c.createRecord();
    final pageId = c.library.activePage!.id;
    final recordId = c.library.activeRecord!.id;
    c.editPage(pageId, '먼저 쓴 문장', 4, 4, 0);
    c.createBook('나중에 묶은 책', '');
    c.bindRecord(recordId, c.library.books.single.id);
    await c.settled;
    final data = await store.load();
    expect(data.records.first.bookId, data.books.single.id);
    expect(data.pages.firstWhere((p) => p.id == pageId).id, pageId);
    expect(data.pages.firstWhere((p) => p.id == pageId).text, '먼저 쓴 문장');
    await store.close();
    c.dispose();
  });

  test(
    'An untouched sheet stores no record; first draft survives disk reopen and later book binding',
    () async {
      final path = '${dir.path}/first-sheet.db';
      final store = await SqliteLibraryStore.open(
        path,
        factory: databaseFactoryFfi,
      );
      final c = LibraryController(store, await store.load());
      const draft = WritingPage(
        id: 'first-page',
        recordId: 'first-record',
        number: 1,
      );
      c.saveDraft(draft);
      await c.settled;
      expect((await store.load()).records, isEmpty);
      c.saveDraft(
        draft.edited(text: '바로 쓴 한글 🌿', base: 2, extent: 4, scroll: 0),
      );
      await c.settled;
      final book = c.addBook('나중에 묶은 문장', '');
      c.bindRecord(draft.recordId, book.id);
      await c.settled;
      await store.close();
      c.dispose();
      final reopened = await SqliteLibraryStore.open(
        path,
        factory: databaseFactoryFfi,
      );
      final data = await reopened.load();
      expect(data.records.single.id, draft.recordId);
      expect(data.records.single.bookId, book.id);
      expect(data.activePage!.id, draft.id);
      expect(data.activePage!.text, '바로 쓴 한글 🌿');
      expect(data.activePage!.base, 2);
      expect(data.activePage!.extent, 4);
      await reopened.close();
    },
  );

  test(
    'Version 1 SQLite migrates without losing text or last position; independent tools persist',
    () async {
      final file = '${dir.path}/legacy.db';
      final old = await databaseFactoryFfi.openDatabase(
        file,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute(
              'CREATE TABLE books (id TEXT PRIMARY KEY, title TEXT NOT NULL, author TEXT NOT NULL)',
            );
            await db.execute(
              'CREATE TABLE records (id TEXT PRIMARY KEY, book_id TEXT REFERENCES books(id), title TEXT NOT NULL)',
            );
            await db.execute(
              'CREATE TABLE pages (id TEXT PRIMARY KEY, record_id TEXT NOT NULL REFERENCES records(id), number INTEGER NOT NULL, text TEXT NOT NULL, selection_base INTEGER NOT NULL, selection_extent INTEGER NOT NULL, scroll REAL NOT NULL, UNIQUE(record_id, number))',
            );
            await db.execute(
              'CREATE TABLE app_state (id INTEGER PRIMARY KEY CHECK(id = 1), active_page_id TEXT REFERENCES pages(id), writing INTEGER NOT NULL)',
            );
            await db.insert('books', {
              'id': 'b',
              'title': '기존 책',
              'author': '나',
            });
            await db.insert('records', {
              'id': 'r',
              'book_id': 'b',
              'title': '필사 1',
            });
            await db.insert('pages', {
              'id': 'p',
              'record_id': 'r',
              'number': 1,
              'text': '기존 한글 기록',
              'selection_base': 2,
              'selection_extent': 4,
              'scroll': 80.0,
            });
            await db.insert('app_state', {
              'id': 1,
              'active_page_id': 'p',
              'writing': 1,
            });
          },
        ),
      );
      await old.close();
      final upgraded = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final c = LibraryController(upgraded, await upgraded.load());
      expect(c.library.activePage!.text, '기존 한글 기록');
      expect(c.library.activePage!.extent, 4);
      expect(c.library.activePage!.scroll, 80);
      c.setStyle(c.library.style.copy(paperIndex: 2));
      c.setStyle(c.library.style.copy(penIndex: 1));
      c.setStyle(
        c.library.style.copy(fontIndex: 2, useDevelopmentTypeface: true),
      );
      c.setStyle(c.library.style.copy(penMotion: false));
      c.setSource('r', '함께 읽을 원문');
      c.toggleFavorite('b');
      await c.settled;
      expect(c.saveError, isNull);
      await upgraded.close();
      c.dispose();
      final reopened = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final data = await reopened.load();
      expect(data.style.paperIndex, 2);
      expect(data.style.penIndex, 1);
      expect(data.style.fontIndex, 2);
      expect(data.style.useDevelopmentTypeface, isTrue);
      expect(data.style.penMotion, isFalse);
      expect(data.style.favoriteBookIds, ['b']);
      expect(data.records.single.source, '함께 읽을 원문');
      expect(data.activePage!.text, '기존 한글 기록');
      expect(data.activePage!.base, 2);
      await reopened.close();
    },
  );

  test(
    'Existing version 2 files migrate sync metadata without replacing original writing',
    () async {
      final file = '${dir.path}/version-two.db';
      final old = await databaseFactoryFfi.openDatabase(
        file,
        options: OpenDatabaseOptions(
          version: 2,
          onCreate: (db, _) async {
            await db.execute(
              'CREATE TABLE books (id TEXT PRIMARY KEY, title TEXT NOT NULL, author TEXT NOT NULL)',
            );
            await db.execute(
              "CREATE TABLE records (id TEXT PRIMARY KEY, book_id TEXT REFERENCES books(id), title TEXT NOT NULL, source TEXT NOT NULL DEFAULT '')",
            );
            await db.execute(
              'CREATE TABLE pages (id TEXT PRIMARY KEY, record_id TEXT NOT NULL REFERENCES records(id), number INTEGER NOT NULL, text TEXT NOT NULL, selection_base INTEGER NOT NULL, selection_extent INTEGER NOT NULL, scroll REAL NOT NULL, UNIQUE(record_id, number))',
            );
            await db.execute(
              "CREATE TABLE app_state (id INTEGER PRIMARY KEY CHECK(id = 1), active_page_id TEXT REFERENCES pages(id), writing INTEGER NOT NULL, settings TEXT NOT NULL DEFAULT '{}')",
            );
            await db.insert('books', {
              'id': 'b',
              'title': '보존할 책',
              'author': '나',
            });
            await db.insert('records', {
              'id': 'r',
              'book_id': 'b',
              'title': '필사 1',
              'source': '보존할 원문',
            });
            await db.insert('pages', {
              'id': 'p',
              'record_id': 'r',
              'number': 1,
              'text': '기존 본문 그대로',
              'selection_base': 2,
              'selection_extent': 4,
              'scroll': 12.0,
            });
            await db.insert('app_state', {
              'id': 1,
              'active_page_id': 'p',
              'writing': 1,
              'settings':
                  '{"paperIndex":2,"penIndex":1,"fontIndex":2,"guides":true,"favoriteBookIds":["b"]}',
            });
          },
        ),
      );
      await old.close();
      final next = await SqliteLibraryStore.open(
        file,
        factory: databaseFactoryFfi,
      );
      final data = await next.load();
      expect(data.activePage!.text, '기존 본문 그대로');
      expect(data.activePage!.extent, 4);
      expect(data.records.single.source, '보존할 원문');
      expect(data.style.paperIndex, 2);
      expect(data.sync.baseline, isNull);
      expect(data.sync.positionDirty, isTrue);
      await next.close();
    },
  );

  test('Legacy web snapshot defaults tools without changing the draft', () {
    final json = const Library(
      books: [Book(id: 'b', title: '기존 책')],
    ).toJson()..remove('style');
    final data = Library.decode(jsonEncode(json));
    expect(data.books.single.title, '기존 책');
    expect(data.style.paperIndex, 0);
    expect(data.style.fontIndex, 1);
    expect(data.style.useDevelopmentTypeface, isTrue);
    expect(data.style.penMotion, isTrue);
  });

  test('Unsupported/corrupt snapshots fail explicitly', () {
    expect(() => Library.decode('{"version":2}'), throwsFormatException);
    expect(() => Library.decode('broken'), throwsFormatException);
    expect(
      () => Library.decode(const Library(activePageId: 'missing').encode()),
      throwsFormatException,
    );
  });
}
