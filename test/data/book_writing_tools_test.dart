import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/data/library_backup.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/sqlite_store.dart';
import 'package:writing_human/sync/merge.dart';

const bookA = Book(id: 'a', title: '한 권');
const bookB = Book(id: 'b', title: '다른 책');
const oldInk = (pen: WritingPenPreset.hexagonal, color: 0);
const newInk = (pen: WritingPenPreset.fountain, color: 2);
const fixture = Library(
  style: WritingStyle(penIndex: 0),
  books: [bookA, bookB],
  records: [
    WritingRecord(id: 'ra', title: '한 권의 글', bookId: 'a'),
    WritingRecord(id: 'rb', title: '다른 책의 글', bookId: 'b'),
  ],
  pages: [
    WritingPage(id: 'pa', recordId: 'ra', number: 1, text: '첫 문장'),
    WritingPage(id: 'pb', recordId: 'rb', number: 1, text: '다른 문장'),
  ],
  trashedPages: [
    WritingPage(id: 'trash', recordId: 'ra', number: 2, text: '이전 문장'),
  ],
);

void main() {
  sqfliteFfiInit();

  test(
    'A new database starts with brown ink and reopening keeps the selected ink',
    () async {
      final dir = await Directory.systemTemp.createTemp('writing-default-ink-');
      addTearDown(() => dir.delete(recursive: true));
      final file = '${dir.path}/library.db';
      Future<SqliteLibraryStore> open() =>
          SqliteLibraryStore.open(file, factory: databaseFactoryFfi);
      final initial = await open();
      expect((await initial.load()).style.penIndex, 1);
      await initial.save(const Library(style: WritingStyle(penIndex: 0)));
      await initial.close();
      final reopened = await open();
      addTearDown(reopened.close);
      expect((await reopened.load()).style.penIndex, 0);
    },
  );

  test(
    'A v18 library keeps its ink and persists book tools through SQLite and backup',
    () async {
      final dir = await Directory.systemTemp.createTemp('writing-book-tools-');
      addTearDown(() => dir.delete(recursive: true));
      final file = '${dir.path}/library.db';
      Future<SqliteLibraryStore> open() =>
          SqliteLibraryStore.open(file, factory: databaseFactoryFfi);
      final previous = await open();
      await previous.save(fixture);
      await previous.db.execute('ALTER TABLE books DROP COLUMN writing_tools');
      await previous.db.execute('ALTER TABLE pages DROP COLUMN notebook_photo');
      await previous.db.execute('ALTER TABLE pages DROP COLUMN handwriting');
      await previous.db.setVersion(18);
      await previous.close();

      final store = await open();
      final controller = LibraryController(store, await store.load());
      expect(
        controller.library.books.every((book) => book.writingTools.isEmpty),
        isTrue,
      );
      const tools = BookWritingTools(
        pen: WritingPenPreset.fountain,
        color: 2,
        typeface: 3,
        fontSize: 27,
        guides: true,
      );
      controller.setWritingTools('a', tools);
      expect(controller.library.pages.first.inkRuns.single.ink, oldInk);
      expect(controller.library.pages.last.inkRuns, isEmpty);
      expect(controller.library.trashedPages.single.inkRuns.single.ink, oldInk);
      controller.editPage('pa', '첫 문장 뒤', 6, 6, 0);
      expect(controller.library.pages.first.inkRuns.map((run) => run.ink), [
        oldInk,
        newInk,
      ]);
      controller.setWritingTools(
        null,
        const BookWritingTools(color: 1, fontSize: 18),
      );
      expect(controller.styleFor(controller.library.books.first).fontSize, 27);
      expect(controller.styleFor(controller.library.books.last).fontSize, 18);
      expect(controller.library.pages.last.inkRuns.single.ink, oldInk);
      await controller.settled;
      expect(controller.saveError, isNull);
      controller.dispose();
      await store.close();

      final reopened = await open();
      addTearDown(reopened.close);
      final loaded = await reopened.load();
      final backup = LibraryBackup(loaded, DateTime.utc(2026, 12, 17));
      final decoded = LibraryBackup.decode(backup.encode()).library;
      expect(decoded.books.first.writingTools.toJson(), tools.toJson());
      expect(decoded.books.last.writingTools.isEmpty, isTrue);
      final reset = LibraryController(reopened, decoded);
      addTearDown(reset.dispose);
      reset.resetBookWritingTools('a');
      expect(reset.library.books.first.writingTools.isEmpty, isTrue);
      expect(reset.styleFor(reset.library.books.first).fontSize, 18);
      expect(reset.library.pages.first.inkRuns.map((run) => run.ink), [
        oldInk,
        newInk,
      ]);
      await reset.settled;
      expect(reset.saveError, isNull);
    },
  );

  test('Sync merges independent tool selections on the same book', () {
    final local = fixture.copy(
      books: [
        bookA.copy(writingTools: const BookWritingTools(fontSize: 26)),
        bookB,
      ],
    );
    final remote = fixture.copy(
      books: [
        bookA.copy(writingTools: const BookWritingTools(guides: true)),
        bookB,
      ],
    );
    final merged = mergeLibraries(fixture, local, remote).library;
    expect(merged.books.first.writingTools.toJson(), {
      'fontSize': 26,
      'guides': true,
    });
    expect(merged.books.last.writingTools.isEmpty, isTrue);
  });
}
