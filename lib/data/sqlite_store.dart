import 'dart:convert';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'model.dart';
import 'store.dart';
import '../cafe/cafe_space.dart';
import '../cafe/cafe_checkpoint.dart';

Future<LibraryStore> openStore() async => SqliteLibraryStore.open(
  path.join(await getDatabasesPath(), 'writing-human-v1.db'),
);

class SqliteLibraryStore implements LibraryStore, CafeSpaceStoreProvider {
  SqliteLibraryStore._(this.db);
  final Database db;
  @override
  Future<CafeSpaceStore> openSpaceStore(String scope) async {
    return SqliteCafeSpaceStore(db, scope);
  }

  static Future<SqliteLibraryStore> open(
    String file, {
    DatabaseFactory? factory,
  }) async {
    final db = await (factory ?? databaseFactory).openDatabase(
      file,
      options: OpenDatabaseOptions(
        version: 20,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute(
              "ALTER TABLE records ADD COLUMN source TEXT NOT NULL DEFAULT ''",
            );
            await db.execute(
              "ALTER TABLE app_state ADD COLUMN settings TEXT NOT NULL DEFAULT '{}'",
            );
          }
          if (oldVersion < 3) {
            await db.execute(
              "ALTER TABLE app_state ADD COLUMN sync_state TEXT NOT NULL DEFAULT '{}'",
            );
          }
          if (oldVersion < 4) {
            await db.execute(
              "ALTER TABLE books ADD COLUMN owner TEXT NOT NULL DEFAULT ''",
            );
            await db.execute('ALTER TABLE pages ADD COLUMN written_on TEXT');
            await db.execute(
              "ALTER TABLE pages ADD COLUMN pencil_marks TEXT NOT NULL DEFAULT '[]'",
            );
          }
          if (oldVersion < 5) {
            await db.execute(
              "ALTER TABLE books ADD COLUMN index_label TEXT NOT NULL DEFAULT ''",
            );
          }
          if (oldVersion < 6) {
            await db.execute(
              'ALTER TABLE books ADD COLUMN cover_index INTEGER CHECK(cover_index BETWEEN 0 AND 2)',
            );
            await db.execute(
              'ALTER TABLE books ADD COLUMN paper_index INTEGER CHECK(paper_index BETWEEN 0 AND 3)',
            );
          }
          if (oldVersion < 7) {
            await db.execute(
              'ALTER TABLE records ADD COLUMN source_paragraph INTEGER NOT NULL DEFAULT 0',
            );
          }
          if (oldVersion < 8) {
            await db.execute(
              "ALTER TABLE pages ADD COLUMN passages TEXT NOT NULL DEFAULT '[]'",
            );
          }
          if (oldVersion < 9) {
            for (final table in ['books', 'records']) {
              await db.execute(
                "ALTER TABLE $table ADD COLUMN originals TEXT NOT NULL DEFAULT '[]'",
              );
            }
          }
          if (oldVersion < 10) {
            await db.execute(
              "ALTER TABLE books ADD COLUMN detail_overrides TEXT NOT NULL DEFAULT '{}'",
            );
          }
          if (oldVersion < 11) {
            await db.execute(
              'ALTER TABLE pages ADD COLUMN guided_original_id TEXT',
            );
          }
          if (oldVersion < 12) {
            await db.execute(
              'ALTER TABLE pages ADD COLUMN reference_only INTEGER NOT NULL DEFAULT 0',
            );
            await db.execute(
              "ALTER TABLE pages ADD COLUMN original_citations TEXT NOT NULL DEFAULT '[]'",
            );
          }
          if (oldVersion < 13) {
            await db.execute('ALTER TABLE pages ADD COLUMN original_slip TEXT');
          }
          if (oldVersion < 14) {
            await db.execute(
              'ALTER TABLE records ADD COLUMN title_is_manual INTEGER NOT NULL DEFAULT 0',
            );
          }
          if (oldVersion < 15) {
            await db.execute(
              'ALTER TABLE books ADD COLUMN shelf_placement TEXT',
            );
          }
          if (oldVersion < 16) {
            await db.execute(
              "ALTER TABLE records ADD COLUMN thought TEXT NOT NULL DEFAULT ''",
            );
          }
          if (oldVersion < 17) {
            await db.execute(
              'ALTER TABLE records ADD COLUMN keep_without_book INTEGER NOT NULL DEFAULT 0',
            );
          }
          if (oldVersion < 18) {
            await db.execute(
              "ALTER TABLE pages ADD COLUMN ink_runs TEXT NOT NULL DEFAULT '[]'",
            );
          }
          if (oldVersion < 19) {
            await db.execute(
              "ALTER TABLE books ADD COLUMN writing_tools TEXT NOT NULL DEFAULT '{}'",
            );
          }
          if (oldVersion < 20) {
            await db.execute(
              'ALTER TABLE pages ADD COLUMN notebook_photo TEXT',
            );
          }
        },
        onCreate: (db, version) async {
          await db.execute(
            "CREATE TABLE books (id TEXT PRIMARY KEY, title TEXT NOT NULL, author TEXT NOT NULL, owner TEXT NOT NULL DEFAULT '', index_label TEXT NOT NULL DEFAULT '', cover_index INTEGER CHECK(cover_index BETWEEN 0 AND 2), paper_index INTEGER CHECK(paper_index BETWEEN 0 AND 3), detail_overrides TEXT NOT NULL DEFAULT '{}', shelf_placement TEXT, writing_tools TEXT NOT NULL DEFAULT '{}', originals TEXT NOT NULL DEFAULT '[]')",
          );
          await db.execute(
            "CREATE TABLE records (id TEXT PRIMARY KEY, book_id TEXT REFERENCES books(id), title TEXT NOT NULL, title_is_manual INTEGER NOT NULL DEFAULT 0, source TEXT NOT NULL DEFAULT '', source_paragraph INTEGER NOT NULL DEFAULT 0, thought TEXT NOT NULL DEFAULT '', originals TEXT NOT NULL DEFAULT '[]', keep_without_book INTEGER NOT NULL DEFAULT 0)",
          );
          await db.execute(
            "CREATE TABLE pages (id TEXT PRIMARY KEY, record_id TEXT NOT NULL REFERENCES records(id), number INTEGER NOT NULL, text TEXT NOT NULL, selection_base INTEGER NOT NULL, selection_extent INTEGER NOT NULL, scroll REAL NOT NULL, written_on TEXT, pencil_marks TEXT NOT NULL DEFAULT '[]', ink_runs TEXT NOT NULL DEFAULT '[]', passages TEXT NOT NULL DEFAULT '[]', guided_original_id TEXT, reference_only INTEGER NOT NULL DEFAULT 0, original_citations TEXT NOT NULL DEFAULT '[]', original_slip TEXT, notebook_photo TEXT, UNIQUE(record_id, number))",
          );
          await db.execute(
            "CREATE TABLE app_state (id INTEGER PRIMARY KEY CHECK(id = 1), active_page_id TEXT REFERENCES pages(id), writing INTEGER NOT NULL, settings TEXT NOT NULL DEFAULT '{}', sync_state TEXT NOT NULL DEFAULT '{}')",
          );
        },
      ),
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS cafe_space (scope TEXT PRIMARY KEY, payload TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS cafe_checkpoint (scope TEXT PRIMARY KEY, payload TEXT NOT NULL)',
    );
    return SqliteLibraryStore._(db);
  }

  @override
  Future<Library> load() async {
    final books = await db.query('books', orderBy: 'rowid');
    final records = await db.query('records', orderBy: 'rowid');
    final pages = await db.query('pages', orderBy: 'record_id, number');
    final state = (await db.query('app_state')).firstOrNull;
    final settings = jsonDecode(state?['settings'] as String? ?? '{}') as Json;
    final library = Library(
      sourceBooks: ShelfSourceBook.read(settings['sourceBooks']),
      noteSchedules: NoteSchedule.read(settings['noteSchedules']),
      worksShelfOrder: List<String>.from(
        settings['worksShelfOrder'] as List? ?? [],
      ),
      books: books
          .map(
            (j) => Book(
              id: j['id'] as String,
              title: j['title'] as String,
              author: j['author'] as String,
              owner: j['owner'] as String,
              coverIndex: j['cover_index'] as int?,
              paperIndex: j['paper_index'] as int?,
              shelfPlacement: readShelfPlacement(
                jsonDecode(j['shelf_placement'] as String? ?? 'null'),
              ),
              detailOverrides: Book.readDetailOverrides(
                jsonDecode(j['detail_overrides'] as String),
              ),
              writingTools: BookWritingTools.fromJson(
                jsonDecode(j['writing_tools'] as String) as Json,
              ),
              originals: RegisteredOriginal.read(
                jsonDecode(j['originals'] as String),
              ),
              trashedPageIds: switch ((settings['bookTrash']
                  as Map?)?[j['id']]) {
                final List ids => List<String>.from(ids),
                _ => null,
              },
              modifiedAt:
                  (settings['bookModifiedAt'] as Map?)?[j['id']] as int? ?? 0,
            ),
          )
          .toList(),
      records: records
          .map(
            (j) => WritingRecord(
              id: j['id'] as String,
              bookId: j['book_id'] as String?,
              title: j['title'] as String,
              titleIsManual: j['title_is_manual'] == 1,
              source: j['source'] as String,
              sourceParagraph: j['source_paragraph'] as int,
              thought: j['thought'] as String,
              keepWithoutBook: j['keep_without_book'] == 1,
              originals: RegisteredOriginal.read(
                jsonDecode(j['originals'] as String),
              ),
            ),
          )
          .toList(),
      pages: pages
          .map(
            (j) => WritingPage(
              id: j['id'] as String,
              recordId: j['record_id'] as String,
              number: j['number'] as int,
              text: j['text'] as String,
              base: j['selection_base'] as int,
              extent: j['selection_extent'] as int,
              scroll: (j['scroll'] as num).toDouble(),
              writtenOn: j['written_on'] as String?,
              guidedOriginalId: j['guided_original_id'] as String?,
              referenceOnly: j['reference_only'] == 1,
              notebookPhoto: j['notebook_photo'] == null
                  ? null
                  : NotebookPhoto.fromJson(
                      jsonDecode(j['notebook_photo'] as String) as Json,
                    ),
              originalSlip: j['original_slip'] == null
                  ? null
                  : RegisteredOriginal.fromJson(
                      jsonDecode(j['original_slip'] as String) as Json,
                    ),
              originalCitations: List<String>.from(
                jsonDecode(j['original_citations'] as String) as List,
              ),
              passages: (jsonDecode(j['passages'] as String) as List)
                  .map((entry) => PagePassage.fromJson(entry as Json))
                  .toList(),
              inkRuns: (jsonDecode(j['ink_runs'] as String) as List)
                  .map((entry) => WritingInkRun.fromJson(entry as Json))
                  .toList(),
              pencilMarks: (jsonDecode(j['pencil_marks'] as String) as List)
                  .map((m) => PencilMark.fromJson(m as Json))
                  .toList(),
            ),
          )
          .toList(),
      trashedPages: (settings['trashedPages'] as List? ?? [])
          .map((page) => WritingPage.fromJson(page as Json))
          .toList(),
      originalRemovals: readOriginalRemovals(settings['originalRemovals']),
      purgedPageIds: List<String>.from(
        settings['purgedPageIds'] as List? ?? [],
      ),
      sync: SyncMetadata.fromJson(
        jsonDecode(state?['sync_state'] as String? ?? '{}') as Json,
      ),
      activePageId: state?['active_page_id'] as String?,
      firstTranscriptionPageId: settings['firstTranscriptionPageId'] as String?,
      bookPositions: Map<String, String>.from(
        settings['bookPositions'] as Json? ?? {},
      ),
      writing: state?['writing'] == 1,
      style: WritingStyle.fromJson(settings),
      lastBackupAt: DateTime.tryParse(
        settings['lastBackupAt'] as String? ?? '',
      ),
    ).reconcileBookTrash();
    library.validate();
    return library;
  }

  @override
  Future<void> save(Library library) async {
    library.validate();
    await db.transaction((txn) async {
      // Update existing parents in place: REPLACE would delete referenced rows.
      Future<void> upsert(String table, Map<String, Object?> row) async {
        await txn.insert(
          table,
          row,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        await txn.update(table, row, where: 'id = ?', whereArgs: [row['id']]);
      }

      for (final b in library.books) {
        await upsert('books', {
          'id': b.id,
          'title': b.title,
          'author': b.author,
          'owner': b.owner,
          'cover_index': b.coverIndex,
          'paper_index': b.paperIndex,
          'shelf_placement': b.shelfPlacement == null
              ? null
              : jsonEncode(shelfPlacementJson(b.shelfPlacement!)),
          'detail_overrides': jsonEncode({
            for (final entry in b.detailOverrides.entries)
              entry.key.name: entry.value.toJson(),
          }),
          'writing_tools': jsonEncode(b.writingTools.toJson()),
          'originals': jsonEncode(b.originals.map((o) => o.toJson()).toList()),
        });
      }
      for (final r in library.records) {
        await upsert('records', {
          'id': r.id,
          'book_id': r.bookId,
          'title': r.title,
          'title_is_manual': r.titleIsManual ? 1 : 0,
          'source': r.source,
          'source_paragraph': r.sourceParagraph,
          'thought': r.thought,
          'keep_without_book': r.keepWithoutBook ? 1 : 0,
          'originals': jsonEncode(r.originals.map((o) => o.toJson()).toList()),
        });
      }
      // Free positive page numbers atomically before deterministic offline merges
      // reassign them. The transaction never exposes these temporary values.
      await txn.execute('UPDATE pages SET number = -number');
      for (final p in library.pages) {
        await upsert('pages', {
          'id': p.id,
          'record_id': p.recordId,
          'number': p.number,
          'text': p.text,
          'selection_base': p.base,
          'selection_extent': p.extent,
          'scroll': p.scroll,
          'written_on': p.writtenOn,
          'guided_original_id': p.guidedOriginalId,
          'reference_only': p.referenceOnly ? 1 : 0,
          'notebook_photo': p.notebookPhoto == null
              ? null
              : jsonEncode(p.notebookPhoto),
          'original_slip': p.originalSlip == null
              ? null
              : jsonEncode(p.originalSlip),
          'original_citations': jsonEncode(p.originalCitations),
          'passages': jsonEncode(
            p.passages.map((entry) => entry.toJson()).toList(),
          ),
          'ink_runs': jsonEncode(p.inkRuns),
          'pencil_marks': jsonEncode(
            p.pencilMarks.map((m) => m.toJson()).toList(),
          ),
        });
      }
      await upsert('app_state', {
        'id': 1,
        'active_page_id': library.activePageId,
        'writing': library.writing ? 1 : 0,
        'settings': jsonEncode({
          if (library.noteSchedules.isNotEmpty)
            'noteSchedules': library.noteSchedules
                .map((e) => e.toJson())
                .toList(),
          if (library.sourceBooks.isNotEmpty)
            'sourceBooks': library.sourceBooks
                .map((book) => book.toJson())
                .toList(),
          if (library.worksShelfOrder.isNotEmpty)
            'worksShelfOrder': library.worksShelfOrder,
          if (library.trashedBooks.isNotEmpty)
            'bookTrash': {
              for (final book in library.trashedBooks)
                book.id: book.trashedPageIds,
            },
          if (library.books.any((book) => book.modifiedAt != 0))
            'bookModifiedAt': {
              for (final book in library.books)
                if (book.modifiedAt != 0) book.id: book.modifiedAt,
            },
          ...library.style.toJson(),
          if (library.trashedPages.isNotEmpty)
            'trashedPages': library.trashedPages
                .map((page) => page.toJson())
                .toList(),
          if (library.originalRemovals.isNotEmpty)
            'originalRemovals': originalRemovalsJson(library.originalRemovals),
          if (library.purgedPageIds.isNotEmpty)
            'purgedPageIds': library.purgedPageIds,
          if (library.firstTranscriptionPageId != null)
            'firstTranscriptionPageId': library.firstTranscriptionPageId,
          if (library.bookPositions.isNotEmpty)
            'bookPositions': library.bookPositions,
          if (library.lastBackupAt != null)
            'lastBackupAt': library.lastBackupAt!.toIso8601String(),
        }),
        'sync_state': jsonEncode(library.sync.toJson()),
      });
      // Omitted pages still have their temporary negative number. Delete them
      // only after app_state points at a surviving page.
      await txn.delete('pages', where: 'number < 0');
    });
  }

  @override
  Future<void> close() => db.close();
}

class SqliteCafeSpaceStore implements CafeSpaceStore, CafeCheckpointStore {
  SqliteCafeSpaceStore(this.db, this.scope);
  final Database db;
  final String scope;
  @override
  Future<CafeSpace> load() async {
    final rows = await db.query(
      'cafe_space',
      where: 'scope = ?',
      whereArgs: [scope],
    );
    return rows.isEmpty
        ? const CafeSpace()
        : CafeSpace.decode(rows.single['payload'] as String);
  }

  @override
  Future<void> save(CafeSpace value) async {
    final payload = CafeSpace.decode(value.encode()).encode();
    await db.transaction(
      (tx) => tx.insert('cafe_space', {
        'scope': scope,
        'payload': payload,
      }, conflictAlgorithm: ConflictAlgorithm.replace),
    );
  }

  @override
  Future<CafeCheckpoint?> loadCheckpoint() async {
    final rows = await db.query(
      'cafe_checkpoint',
      where: 'scope = ?',
      whereArgs: [scope],
    );
    return rows.isEmpty
        ? null
        : CafeCheckpoint.decode(rows.single['payload'] as String);
  }

  @override
  Future<void> saveCheckpoint(CafeCheckpoint checkpoint) async {
    await db.insert('cafe_checkpoint', {
      'scope': scope,
      'payload': checkpoint.encode(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
