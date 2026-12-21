import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_checkpoint.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/data/library_backup.dart';
import 'package:writing_human/data/original_photo_store.dart';
import 'package:writing_human/source/catalog_bookmark.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/sqlite_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Backup import keeps trashed pages outside the writing list', () {
    const backup = Library(
      records: [WritingRecord(id: 'r', title: '필사')],
      pages: [WritingPage(id: 'a', recordId: 'r', number: 1)],
      trashedPages: [
        WritingPage(id: 'b', recordId: 'r', number: 2, text: '휴지통에 남길 문장'),
      ],
    );
    const current = Library(
      records: [WritingRecord(id: 'r', title: '기존 필사')],
      pages: [WritingPage(id: 'a', recordId: 'r', number: 1)],
    );
    final imported = mergeBackup(current, Library.decode(backup.encode()));
    final trash = imported.trashedPages.single;
    expect(trash.text, '휴지통에 남길 문장');
    expect(
      imported.records.singleWhere((r) => r.id == trash.recordId).title,
      '필사',
    );
    expect(imported.pages.any((page) => page.id == trash.id), isFalse);
    expect(mergeBackup(imported, backup).trashedPages.single.id, trash.id);
  });

  sqfliteFfiInit();

  test(
    'Backup round trips through SQLite and keeps both versions on restore',
    () async {
      final dir = await Directory.systemTemp.createTemp('writing-backup-');
      addTearDown(() => dir.delete(recursive: true));
      final db = '${dir.path}/library.db';
      Future<SqliteLibraryStore> open() =>
          SqliteLibraryStore.open(db, factory: databaseFactoryFfi);
      final store = await open();
      final controller = LibraryController(store, await store.load());
      controller.createBook('문장집', '기록자');
      final record = controller.library.activeRecord!;
      final page = controller.library.activePage!;
      const source = '첫 문단\n\n둘째 문단';
      controller.setSource(record.id, source);
      controller.setSourceParagraph(record.id, source, 1);
      controller.editPage(page.id, '기록한 문장', 1, 4, 8);
      controller.togglePencilMark(page.id, 0, 3);
      final date = DateTime.utc(2026, 11, 11);
      controller.recordBackupExport(date);
      await controller.settled;
      expect(controller.saveError, isNull);
      final backup = LibraryBackup(
        controller.library.copy(
          sync: const SyncMetadata(accountId: 'test-account'),
        ),
        date,
      );
      final file = File('${dir.path}/backup.json');
      await file.writeAsString(backup.encode());
      final parsed = LibraryBackup.decode(await file.readAsString());
      expect(parsed.library.sync.accountId, isNull);
      expect(parsed.library.lastBackupAt, isNull);
      expect(parsed.createdAt, date);
      expect(parsed.library.bookPositions[record.bookId], page.id);

      controller.editPage(page.id, '이 기기에서 바꾼 문장', 2, 6, 4);
      controller.setSource(record.id, '새로 붙인 원문');
      expect(controller.library.activeRecord!.sourceParagraph, 0);
      expect(await controller.restoreBackup(parsed.library), isTrue);
      expect(await controller.restoreBackup(parsed.library), isTrue);
      controller.dispose();
      await store.close();

      final reopened = await open();
      addTearDown(reopened.close);
      final result = await reopened.load();
      expect(result.lastBackupAt, date);
      expect(result.books, hasLength(1));
      expect(result.records, hasLength(2));
      expect(result.pages, hasLength(2));
      expect(result.activePage!.text, '이 기기에서 바꾼 문장');
      expect(result.bookPositions[record.bookId], page.id);
      final restored = result.pages.singleWhere((p) => p.id != page.id);
      expect(restored.text, '기록한 문장');
      expect(restored.base, 1);
      expect(restored.extent, 4);
      expect(restored.scroll, 8);
      expect(restored.pencilMarks.single.end, 3);
      expect(
        result.records
            .singleWhere((r) => r.id == restored.recordId)
            .sourceParagraph,
        1,
      );
    },
  );

  test(
    'Full backup restores photos, reading shelf, positions and cafe into a fresh SQLite installation',
    () async {
      final dir = await Directory.systemTemp.createTemp('writing-full-backup-');
      final sourceDir = await Directory('${dir.path}/source').create();
      final destinationDir = await Directory(
        '${dir.path}/destination',
      ).create();
      var support = sourceDir.path;
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => support);
      addTearDown(() async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
        await dir.delete(recursive: true);
      });
      Future<SqliteLibraryStore> open(Directory folder) =>
          SqliteLibraryStore.open(
            '${folder.path}/library.db',
            factory: databaseFactoryFfi,
          );
      const bookmarks = CatalogBookmarkStore();
      final edition = Uri.parse('https://example.org/edition');
      const position = (chapter: 3, offset: 145, fontSize: 23.0);
      await bookmarks.save(edition, position);
      await bookmarks.saveRecentWork('work', edition);
      await bookmarks.saveHangulReading(edition, true);
      await bookmarks.saveCafeOriginalOffset('원문', '출처', 1);
      final photo = Uint8List.fromList([1, 2, 3, 4]);
      final photoId = await const OriginalPhotoStore().save(photo);
      final library = Library(
        books: const [Book(id: 'book', title: '내 책')],
        sourceBooks: [
          ShelfSourceBook(
            key: 'work',
            title: '읽는 책',
            author: '작가',
            edition: edition.toString(),
          ),
        ],
        worksShelfOrder: const ['catalog:work', 'book'],
        records: [
          WritingRecord(
            id: 'record',
            title: '필사',
            bookId: 'book',
            originals: [RegisteredOriginal('original', '', photoId: photoId)],
          ),
        ],
        pages: const [
          WritingPage(
            id: 'page',
            recordId: 'record',
            number: 1,
            text: '쓰던 문장',
            base: 2,
            extent: 3,
            scroll: 4,
          ),
        ],
        activePageId: 'page',
        bookPositions: const {'book': 'page'},
      );
      final sourceStore = await open(sourceDir);
      await sourceStore.save(library);
      final sourceRoom = await sourceStore.openSpaceStore('test-scope');
      final room = const CafeSpace(
        brightness: 1.2,
        warmth: .8,
      ).withNotebook('book');
      await sourceRoom.save(room);
      const checkpoint = CafeCheckpoint(
        camera: CafeCamera(position: CafePoint(1, 1.5, 2)),
        bodyYaw: 0,
        courtyard: false,
        notebook: (bookId: 'book', pageId: 'page', source: null),
      );
      await (sourceRoom as CafeCheckpointStore).saveCheckpoint(checkpoint);
      final original = await LibraryBackup.collect(
        await sourceStore.load(),
        DateTime.utc(2026, 12, 22),
        bookmarkStore: bookmarks,
        cafeStore: sourceRoom,
      );
      final backupFile = File('${dir.path}/backup.json');
      await backupFile.writeAsString(original.encode());
      await sourceStore.close();
      support = destinationDir.path;
      expect(await bookmarks.load(edition), isNull);
      expect(await const OriginalPhotoStore().load(photoId), isNull);
      final imported = LibraryBackup.decode(await backupFile.readAsString());
      final destStore = await open(destinationDir);
      final destRoom = await destStore.openSpaceStore('local');
      final controller = LibraryController(destStore, await destStore.load());
      await imported.restorePhotos();
      BackupRestoreIds? ids;
      expect(
        await controller.restoreBackup(
          imported.library,
          onRestoredIds: (value) => ids = value,
        ),
        isTrue,
      );
      expect(
        await imported.restoreAppState(
          bookmarkStore: bookmarks,
          cafeStore: destRoom,
          ids: ids!,
        ),
        isTrue,
      );
      controller.dispose();
      await destStore.close();
      final reopened = await open(destinationDir);
      addTearDown(reopened.close);
      final saved = await reopened.load();
      expect(saved.sourceBooks.single.key, 'work');
      expect(saved.worksShelfOrder, library.worksShelfOrder);
      expect(saved.activePage!.text, '쓰던 문장');
      expect(saved.activePage!.extent, 3);
      expect(saved.activePage!.scroll, 4);
      expect(await const OriginalPhotoStore().load(photoId), photo);
      expect(await bookmarks.load(edition), position);
      expect(await bookmarks.loadRecentWork(), (
        workKey: 'work',
        edition: edition.toString(),
      ));
      expect(await bookmarks.loadHangulReading(edition), isTrue);
      expect(await bookmarks.loadCafeOriginalOffset('원문', '출처'), 1);
      final restoredRoom = await reopened.openSpaceStore('local');
      expect((await restoredRoom.load()).encode(), room.encode());
      expect(
        (await (restoredRoom as CafeCheckpointStore).loadCheckpoint())!
            .notebook,
        checkpoint.notebook,
      );
      // Reimporting is safe when the destination already has newer preferences.
      await bookmarks.save(edition, (chapter: 5, offset: 8, fontSize: 20));
      await restoredRoom.save(const CafeSpace(warmth: .1));
      expect(
        await imported.restoreAppState(
          bookmarkStore: bookmarks,
          cafeStore: restoredRoom,
          ids: ids!,
        ),
        isFalse,
      );
      expect((await bookmarks.load(edition))!.chapter, 5);
      expect((await restoredRoom.load()).warmth, .1);
    },
  );

  test(
    'Colliding book and page IDs are mapped to the imported cafe notebook',
    () {
      const source = Library(
        books: [Book(id: 'b', title: '원래 책')],
        records: [WritingRecord(id: 'r', title: '필사', bookId: 'b')],
        pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: '백업한 글')],
      );
      const target = Library(
        books: [Book(id: 'b', title: '새 책')],
        records: [WritingRecord(id: 'r', title: '필사', bookId: 'b')],
        pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: '새로 쓴 글')],
      );
      BackupRestoreIds? ids;
      final merged = mergeBackup(
        target,
        source,
        onRestoredIds: (value) => ids = value,
      );
      final imported = merged.pages.singleWhere((page) => page.text == '백업한 글');
      expect(ids!.pages['p'], imported.id);
      expect(
        ids!.books['b'],
        merged.records.singleWhere((r) => r.id == imported.recordId).bookId,
      );
      expect(ids!.books['b'], isNot('b'));
      expect(ids!.pages['p'], isNot('p'));
    },
  );

  test(
    'Old backups remain readable and cannot clear an existing reading shelf',
    () {
      final legacy = LibraryBackup.decode(
        jsonEncode({
          'format': 'writing-human-backup',
          'version': 1,
          'createdAt': '2026-12-01',
          'library': const Library().toCloudJson(),
        }),
      );
      expect(legacy.hasAppState, isFalse);
      final current = Library(
        sourceBooks: const [
          ShelfSourceBook(key: 'work', title: '읽는 책', author: ''),
        ],
        worksShelfOrder: const ['catalog:work'],
      );
      expect(
        mergeBackup(current, legacy.library).sourceBooks.single.key,
        'work',
      );
      expect(
        mergeBackup(current, legacy.library).worksShelfOrder,
        current.worksShelfOrder,
      );
    },
  );

  test('Invalid bookmark keys and values are rejected before restore', () {
    final base = LibraryBackup(const Library(), DateTime.utc(2026, 12, 22));
    final json = jsonDecode(base.encode()) as Map<String, dynamic>;
    json['bookmarks'] = {'../library.db': 'true'};
    expect(() => LibraryBackup.decode(jsonEncode(json)), throwsFormatException);
    json['bookmarks'] = {'a' * 64: '{"chapter":-1,"offset":1,"fontSize":18}'};
    expect(() => LibraryBackup.decode(jsonEncode(json)), throwsFormatException);
  });

  test(
    'Photos that exceed the old 32MB total can be backed up and read back',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'writing-large-backup-',
      );
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => dir.path);
      addTearDown(() async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
        await dir.delete(recursive: true);
      });
      final photo = Uint8List(13 * 1024 * 1024);
      final first = await const OriginalPhotoStore().save(photo);
      photo[0] = 1;
      final second = await const OriginalPhotoStore().save(photo);
      final library = Library(
        books: [
          Book(
            id: 'b',
            title: '사진 노트',
            originals: [
              RegisteredOriginal('one', '', photoId: first),
              RegisteredOriginal('two', '', photoId: second),
            ],
          ),
        ],
      );
      final backup = await LibraryBackup.collect(
        library,
        DateTime.utc(2026, 12, 22),
      );
      final encoded = backup.encode();
      expect(encoded.length, greaterThan(32 * 1024 * 1024));
      expect(backup.omittedPhotoIds, isEmpty);
      expect(LibraryBackup.decode(encoded).photos.keys.toSet(), {
        first,
        second,
      });
    },
  );

  test('Malformed backup fails validation before it can be applied', () {
    const raw = '''
{"format":"writing-human-backup","version":1,"createdAt":"2026-11-11",
"library":{"version":1,"books":[],"records":[],"pages":[],
"activePageId":"missing","writing":true}}
''';
    expect(() => LibraryBackup.decode(raw), throwsFormatException);
  });
}
