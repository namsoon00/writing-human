import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/cafe/cafe_checkpoint.dart';
import 'package:writing_human/cafe/cafe_home.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_space_migrations.dart';
import 'package:writing_human/data/backup_format.dart';
import 'package:writing_human/data/library_backup.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/original_photo_store.dart';
import 'package:writing_human/data/sqlite_schema.dart';
import 'package:writing_human/data/sqlite_store.dart';
import 'package:writing_human/data/versioned_json.dart';
import 'package:writing_human/source/catalog_bookmark.dart';

const _fixtureRoot = 'test/fixtures/storage';
const _text = '오래 남길 한 문장입니다.';
const _book = 'fixture-book';
const _record = 'fixture-record';
const _page = 'fixture-page';
const _edition = 'https://example.org/edition';

String _fixture(String path) => File('$_fixtureRoot/$path').readAsStringSync();

Future<void> _seedRow(
  Database db,
  String table,
  Map<String, Object?> values,
) async {
  final columns = (await db.rawQuery(
    'PRAGMA table_info($table)',
  )).map((column) => column['name']);
  await db.insert(
    table,
    Map.of(values)..removeWhere((key, _) => !columns.contains(key)),
  );
}

Future<Set<String>> _tables(Database db) async => (await db.rawQuery(
  "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
)).map((table) => table['name'] as String).toSet();

Future<Map<String, Map<String, Map<String, Object?>>>> _schema(
  Database db,
) async => {
  for (final table in await _tables(db))
    table: {
      for (final info in await db.rawQuery('PRAGMA table_info($table)'))
        info['name'] as String: Map.of(info)..remove('cid'),
    },
};

void _expectCore(Library library) {
  expect(library.books.single.id, _book);
  expect(library.books.single.title, '호환성 노트');
  expect(library.records.single.id, _record);
  expect(library.records.single.bookId, _book);
  expect(library.activePage!.id, _page);
  expect(library.activePage!.text, _text);
  expect(library.activePage!.base, 2);
  expect(library.activePage!.extent, 4);
  expect(library.activePage!.scroll, 12.5);
  expect(library.writing, isTrue);
}

void _expectReleaseLibrary(Library library, {required bool readingShelf}) {
  _expectCore(library);
  expect(library.books.single.owner, '가상 독자');
  expect(library.books.single.writingTools.fontSize, 23);
  expect(library.books.single.shelfPlacement, (
    row: 1,
    order: 0,
    display: ShelfDisplay.cover,
  ));
  expect(library.books.single.originals.single.text, '종이에서 만난 문장');
  expect(library.activePage!.pencilMarks.single.end, 2);
  expect(library.activePage!.inkRuns.single.ink.pen, WritingPenPreset.fountain);
  expect(library.activePage!.originalSlip!.photoRegion, [.1, .2, .9, .8]);
  expect(library.pages[1].notebookPhoto!.clips.single, [.1, .2, .9, .8]);
  expect(library.trashedPages.single.text, '휴지통 기록');
  expect(library.noteSchedules.single.yearly, isTrue);
  expect(library.noteSchedules.single.kind, NoteScheduleKind.birthday);
  expect(library.bookPositions[_book], _page);
  expect(library.style.fontSize, 23);
  if (readingShelf) {
    expect(library.sourceBooks.single.key, 'fixture-work');
    expect(library.worksShelfOrder, ['catalog:fixture-work', _book]);
  } else {
    expect(library.sourceBooks, isEmpty);
  }
}

void _expectReleasedHandwriting(Library library, String release) {
  if (release != '1.0.0-7') return;
  final original = library.activePage!.handwriting.single;
  expect(original.id, 'fixture-ink');
  expect(original.text, '오래 남길');
  expect(original.color, 1);
  expect(original.strokes.single.map((p) => (p.x, p.y, p.time)), [
    (10.0, 20.0, 0),
    (30.0, 40.0, 50),
  ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  final manifest = jsonDecode(_fixture('manifest.json')) as Map;
  final snapshots = (manifest['snapshots'] as List).cast<Map>();
  final schemas = (jsonDecode(_fixture('sqlite-schemas.json')) as List)
      .cast<Map>();
  late Directory dir;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('writing-compatibility-');
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => dir.path);
  });
  tearDown(() async {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await dir.delete(recursive: true);
  });

  test('Every supported storage format has a frozen fixture and checksum', () {
    final schemaEntry = manifest['sqliteSchemas'] as Map;
    final schemaBytes = File(
      '$_fixtureRoot/${schemaEntry['path']}',
    ).readAsBytesSync();
    expect(sha256.convert(schemaBytes).toString(), schemaEntry['sha256']);
    expect(
      schemas.map((schema) => schema['version']),
      List.generate(currentSqliteSchemaVersion, (index) => index + 1),
    );
    for (final fixture in snapshots) {
      final bytes = File('$_fixtureRoot/${fixture['path']}').readAsBytesSync();
      expect(
        sha256.convert(bytes).toString(),
        fixture['sha256'],
        reason: fixture['path'] as String,
      );
      expect(
        (jsonDecode(utf8.decode(bytes)) as Map)['version'],
        fixture['version'],
      );
    }
    for (final entry in {
      'backup': currentBackupFormatVersion,
      'library': Library.storageVersion,
      'cafe': currentCafeSpaceVersion,
      'checkpoint': CafeCheckpoint.storageVersion,
    }.entries) {
      expect(
        snapshots
            .where((fixture) => fixture['kind'] == entry.key)
            .map((fixture) => fixture['version'])
            .toSet(),
        {for (var version = 1; version <= entry.value; version++) version},
      );
    }
  });

  for (final fixture in schemas) {
    final version = fixture['version'] as int;
    test(
      'SQLite V$version upgrades historical schema and preserves saved fields',
      () async {
        final file = '${dir.path}/historical.db';
        final old = await databaseFactoryFfi.openDatabase(
          file,
          options: OpenDatabaseOptions(
            version: version,
            onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
            onCreate: (db, _) async {
              for (final statement
                  in (fixture['statements'] as List).cast<String>()) {
                await db.execute(statement);
              }
              await _seedRow(db, 'books', {
                'id': _book,
                'title': '호환성 노트',
                'author': '가상 작가',
                'owner': '가상 독자',
                'index_label': '기존 색인',
                'cover_index': 1,
                'paper_index': 2,
                'originals':
                    '[{"id":"fixture-original","text":"종이에서 만난 문장","citation":"가상 출처"}]',
                'detail_overrides':
                    '{"ribbon":{"enabled":false,"variant":0,"tone":0}}',
                'shelf_placement': '{"row":1,"order":0,"display":"cover"}',
                'writing_tools': '{"pen":"fountain","color":1,"fontSize":23}',
              });
              await _seedRow(db, 'records', {
                'id': _record,
                'book_id': _book,
                'title': '오래 남길 글',
                'source': '종이에서 만난 문장\n\n두 번째 문단',
                'source_paragraph': 1,
                'title_is_manual': 1,
                'thought': '기존의 생각',
              });
              await _seedRow(db, 'pages', {
                'id': _page,
                'record_id': _record,
                'number': 1,
                'text': _text,
                'selection_base': 2,
                'selection_extent': 4,
                'scroll': 12.5,
                'written_on': '2026-12-21',
                'pencil_marks': '[{"start":0,"end":2}]',
                'passages':
                    '[{"id":"segment","start":0,"source":"보존할 원문","citation":"가상 출처","paragraph":0,"sourceOffset":0}]',
                'guided_original_id': 'fixture-original',
                'original_citations': '["가상 출처"]',
                'original_slip':
                    '{"id":"slip","text":"끼워 둔 문장","citation":"가상 출처"}',
                'ink_runs': jsonEncode([
                  {
                    'start': 0,
                    'end': _text.length,
                    'pen': 'fountain',
                    'color': 1,
                  },
                ]),
                'handwriting': jsonEncode([
                  const HandwritingSample(
                    id: 'fixture-ink',
                    text: '오래 남길',
                    color: 1,
                    strokes: [
                      [
                        HandwritingPoint(10, 20, 0),
                        HandwritingPoint(30, 40, 50),
                      ],
                    ],
                  ),
                ]),
                'notebook_photo': jsonEncode({
                  'photoId': 'a' * 64,
                  'clips': [
                    [.1, .2, .9, .8],
                  ],
                }),
              });
              await _seedRow(db, 'app_state', {
                'id': 1,
                'active_page_id': _page,
                'writing': 1,
                'settings':
                    '{"paperIndex":2,"penIndex":1,"fontIndex":1,"guides":true,"favoriteBookIds":["fixture-book"]}',
              });
              final tables = await _tables(db);
              if (tables.contains('cafe_space')) {
                await db.insert('cafe_space', {
                  'scope': 'local',
                  'payload': _fixture('cafe-v7.json'),
                });
              }
              if (tables.contains('cafe_checkpoint')) {
                await db.insert('cafe_checkpoint', {
                  'scope': 'local',
                  'payload': _fixture('releases/1.0.0-1/checkpoint.json'),
                });
              }
            },
          ),
        );
        final oldTables = await _tables(old);
        await old.close();
        final migrated = await SqliteLibraryStore.open(
          file,
          factory: databaseFactoryFfi,
        );
        final fresh = await SqliteLibraryStore.open(
          '${dir.path}/fresh.db',
          factory: databaseFactoryFfi,
        );
        try {
          expect(await migrated.db.getVersion(), currentSqliteSchemaVersion);
          expect(await _schema(migrated.db), await _schema(fresh.db));
          expect(
            await migrated.db.rawQuery('PRAGMA foreign_key_check'),
            isEmpty,
          );
          final data = await migrated.load();
          _expectCore(data);
          expect(
            data.records.single.source,
            version >= 2 ? '종이에서 만난 문장\n\n두 번째 문단' : '',
          );
          expect(data.style.paperIndex, version >= 2 ? 2 : 0);
          expect(data.books.single.owner, version >= 4 ? '가상 독자' : '');
          expect(data.activePage!.pencilMarks.length, version >= 4 ? 1 : 0);
          expect(data.books.single.coverIndex, version >= 6 ? 1 : null);
          expect(data.records.single.sourceParagraph, version >= 7 ? 1 : 0);
          expect(data.activePage!.passages.length, version >= 8 ? 1 : 0);
          expect(data.books.single.originals.length, version >= 9 ? 1 : 0);
          expect(
            data.activePage!.guidedOriginalId,
            version >= 11 ? 'fixture-original' : null,
          );
          expect(
            data.activePage!.originalCitations,
            version >= 12 ? ['가상 출처'] : [],
          );
          expect(
            data.activePage!.originalSlip?.text,
            version >= 13 ? '끼워 둔 문장' : null,
          );
          expect(data.records.single.titleIsManual, version >= 14);
          expect(
            data.books.single.shelfPlacement?.row,
            version >= 15 ? 1 : null,
          );
          expect(data.records.single.thought, version >= 16 ? '기존의 생각' : '');
          expect(data.activePage!.inkRuns.length, version >= 18 ? 1 : 0);
          expect(
            data.books.single.writingTools.fontSize,
            version >= 19 ? 23 : null,
          );
          expect(
            data.activePage!.notebookPhoto?.photoId,
            version >= 20 ? 'a' * 64 : null,
          );
          expect(
            data.activePage!.handwriting.firstOrNull?.id,
            version >= 21 ? 'fixture-ink' : null,
          );
          expect(
            data.activePage!.handwriting.firstOrNull?.strokes.single.last.time,
            version >= 21 ? 50 : null,
          );
          final room = await migrated.openSpaceStore('local');
          expect(
            (await room.load()).warmth,
            oldTables.contains('cafe_space') ? .72 : .5,
          );
          expect(
            (await (room as CafeCheckpointStore).loadCheckpoint())
                ?.notebook
                ?.pageId,
            oldTables.contains('cafe_checkpoint') ? _page : null,
          );
          await migrated.save(data);
          expect((await migrated.load()).encode(), data.encode());
        } finally {
          await migrated.close();
          await fresh.close();
        }
        final reopened = await SqliteLibraryStore.open(
          file,
          factory: databaseFactoryFfi,
        );
        try {
          _expectCore(await reopened.load());
        } finally {
          await reopened.close();
        }
      },
    );
  }

  for (final fixture in snapshots) {
    final file = fixture['path'] as String;
    final release = fixture['release'] as String? ?? '';
    final version = fixture['version'] as int;
    switch (fixture['kind']) {
      case 'library':
        test('Read and re-encode $file', () {
          final library = Library.decode(_fixture(file));
          if (file.contains('initial')) {
            _expectCore(library);
          } else {
            _expectReleaseLibrary(library, readingShelf: true);
            _expectReleasedHandwriting(library, release);
          }
          expect(Library.decode(library.encode()).encode(), library.encode());
        });
      case 'cafe':
        test('Read and re-encode $file', () {
          final room = CafeSpace.decode(_fixture(file));
          expect(room.warmth, .72);
          expect(room.brightness, 1.1);
          expect(room.pose('shared.pen').x, .12);
          expect(room.selectedBookId, _book);
          expect(room.home.pinned, version >= 4 ? '마음에 남은 한 줄' : null);
          if (file.startsWith('cafe-v') && version >= 3) {
            expect(room.amount('shared.cup'), 1);
          }
          expect(CafeSpace.decode(room.encode()).encode(), room.encode());
        });
      case 'checkpoint':
        test('Read and re-encode $file', () {
          final visit = CafeCheckpoint.decode(_fixture(file));
          expect(visit.notebook?.bookId, _book);
          expect(visit.notebook?.pageId, _page);
          expect(
            CafeCheckpoint.decode(visit.encode()).encode(),
            visit.encode(),
          );
        });
      case 'backup':
        test('Restore released $file into fresh storage and retry', () async {
          final backup = LibraryBackup.decode(_fixture(file));
          _expectReleaseLibrary(backup.library, readingShelf: version >= 2);
          _expectReleasedHandwriting(backup.library, release);
          expect(backup.hasAppState, version >= 2);
          expect(backup.omittedPhotoIds, isEmpty);
          await backup.restorePhotos();
          for (final entry in backup.photos.entries) {
            expect(
              await const OriginalPhotoStore().load(entry.key),
              base64Decode(entry.value),
            );
          }
          final dbPath = '${dir.path}/restored.db';
          final store = await SqliteLibraryStore.open(
            dbPath,
            factory: databaseFactoryFfi,
          );
          final controller = LibraryController(store, await store.load());
          final room = await store.openSpaceStore('local');
          const bookmarks = CatalogBookmarkStore();
          try {
            for (var attempt = 0; attempt < 2; attempt++) {
              BackupRestoreIds? ids;
              expect(
                await controller.restoreBackup(
                  backup.library,
                  onRestoredIds: (value) => ids = value,
                ),
                isTrue,
              );
              expect(
                await backup.restoreAppState(
                  bookmarkStore: bookmarks,
                  cafeStore: room,
                  ids: ids!,
                ),
                isTrue,
              );
            }
          } finally {
            controller.dispose();
            await store.close();
          }
          final reopened = await SqliteLibraryStore.open(
            dbPath,
            factory: databaseFactoryFfi,
          );
          try {
            final restored = await reopened.load();
            _expectReleaseLibrary(restored, readingShelf: version >= 2);
            _expectReleasedHandwriting(restored, release);
            final savedRoom = await reopened.openSpaceStore('local');
            expect((await savedRoom.load()).warmth, version >= 2 ? .72 : .5);
            final position = await bookmarks.load(Uri.parse(_edition));
            expect(position?.offset, version >= 2 ? 42 : null);
            expect(
              (await (savedRoom as CafeCheckpointStore).loadCheckpoint())
                  ?.notebook
                  ?.pageId,
              version >= 2 ? _page : null,
            );
          } finally {
            await reopened.close();
          }
        });
    }
  }

  test(
    'A cafe-only bookmarked photo is included in a portable backup',
    () async {
      final photo = Uint8List.fromList([1, 2, 3]);
      final photoId = await const OriginalPhotoStore().save(photo);
      final room = MemoryCafeSpaceStore();
      await room.save(
        CafeSpace(
          home: CafeHome(
            lineBookmark: CafeLineBookmark(
              RegisteredOriginal('cafe-photo', '마음에 남은 문장', photoId: photoId),
              const PencilMark(0, 2),
            ),
          ),
        ),
      );
      final backup = LibraryBackup.decode(
        (await LibraryBackup.collect(
          const Library(),
          DateTime.utc(2026, 12, 22),
          cafeStore: room,
        )).encode(),
      );
      expect(backup.photos.keys, [photoId]);
      expect(backup.omittedPhotoIds, isEmpty);
    },
  );

  test(
    'Ordered JSON conversion rejects missing and future versions without writing',
    () {
      final original = <String, dynamic>{'version': 1, 'text': '원래 글'};
      final migrated = migrateVersionedJson(
        original,
        currentVersion: 3,
        migrations: {
          1: (data) => data['added'] = 2,
          2: (data) => data['added'] = data['added'] + 1,
        },
        error: 'unsupported',
      );
      expect(migrated, {'version': 3, 'text': '원래 글', 'added': 3});
      expect(original, {'version': 1, 'text': '원래 글'});
      expect(
        () => migrateVersionedJson(
          original,
          currentVersion: 2,
          error: 'unsupported',
        ),
        throwsFormatException,
      );
      expect(
        () => migrateVersionedJson(
          {'version': 4},
          currentVersion: 3,
          error: 'unsupported',
        ),
        throwsFormatException,
      );
      for (final kind in ['backup', 'library', 'cafe', 'checkpoint']) {
        final fixture = snapshots.lastWhere((f) => f['kind'] == kind);
        final data = jsonDecode(_fixture(fixture['path'] as String)) as Map;
        data['version'] = (fixture['version'] as int) + 100;
        final raw = jsonEncode(data);
        expect(
          () => switch (kind) {
            'backup' => LibraryBackup.decode(raw),
            'library' => Library.decode(raw),
            'cafe' => CafeSpace.decode(raw),
            _ => CafeCheckpoint.decode(raw),
          },
          throwsFormatException,
        );
      }
    },
  );

  test(
    'A failed SQLite migration rolls back earlier statements and leaves writing intact',
    () async {
      final path = '${dir.path}/interrupted.db';
      final old = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            for (final statement
                in (schemas.first['statements'] as List).cast<String>()) {
              await db.execute(statement);
            }
            await db.insert('books', {
              'id': _book,
              'title': '호환성 노트',
              'author': '가상 작가',
            });
            await db.insert('records', {
              'id': _record,
              'book_id': _book,
              'title': '오래 남길 글',
            });
            await db.insert('pages', {
              'id': _page,
              'record_id': _record,
              'number': 1,
              'text': _text,
              'selection_base': 2,
              'selection_extent': 4,
              'scroll': 12.5,
            });
            // The first V2 ALTER succeeds but the second conflicts. The version-change
            // transaction must undo the first ALTER as well as retain the writing.
            await db.execute(
              "ALTER TABLE app_state ADD COLUMN settings TEXT NOT NULL DEFAULT '{}'",
            );
          },
        ),
      );
      await old.close();
      await expectLater(
        SqliteLibraryStore.open(path, factory: databaseFactoryFfi),
        throwsA(anything),
      );
      final reopened = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(version: 1),
      );
      try {
        expect(await reopened.getVersion(), 1);
        expect((await reopened.query('pages')).single['text'], _text);
        expect(
          (await reopened.rawQuery(
            'PRAGMA table_info(records)',
          )).map((column) => column['name']),
          isNot(contains('source')),
        );
      } finally {
        await reopened.close();
      }
    },
  );

  test(
    'A database from a future version is rejected and its data remains intact',
    () async {
      final path = '${dir.path}/future.db';
      final version = currentSqliteSchemaVersion + 1;
      final future = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: version,
          onCreate: (db, _) async {
            await db.execute('CREATE TABLE sentinel (text TEXT NOT NULL)');
            await db.insert('sentinel', {'text': '지워지면 안 되는 기록'});
          },
        ),
      );
      await future.close();
      await expectLater(
        SqliteLibraryStore.open(path, factory: databaseFactoryFfi),
        throwsA(anything),
      );
      final reopened = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(version: version),
      );
      try {
        expect(await reopened.getVersion(), version);
        expect(
          (await reopened.query('sentinel')).single['text'],
          '지워지면 안 되는 기록',
        );
      } finally {
        await reopened.close();
      }
    },
  );
}
