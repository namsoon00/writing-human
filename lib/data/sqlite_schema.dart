import 'package:sqflite/sqflite.dart';

const currentSqliteSchemaVersion = 21;

// The earliest database is immutable. New databases and upgrades share the
// same ordered migrations, so their schema cannot drift apart.
const _initialSchema = [
  "CREATE TABLE books (id TEXT PRIMARY KEY, title TEXT NOT NULL, author TEXT NOT NULL)",
  "CREATE TABLE records (id TEXT PRIMARY KEY, book_id TEXT REFERENCES books(id), title TEXT NOT NULL)",
  "CREATE TABLE pages (id TEXT PRIMARY KEY, record_id TEXT NOT NULL REFERENCES records(id), number INTEGER NOT NULL, text TEXT NOT NULL, selection_base INTEGER NOT NULL, selection_extent INTEGER NOT NULL, scroll REAL NOT NULL, UNIQUE(record_id, number))",
  "CREATE TABLE app_state (id INTEGER PRIMARY KEY CHECK(id = 1), active_page_id TEXT REFERENCES pages(id), writing INTEGER NOT NULL)",
];

// Each key is the schema version reached by that migration. Never edit a
// released step; append the next one and capture its historical fixture.
const _schemaMigrations = <int, List<String>>{
  2: [
    "ALTER TABLE records ADD COLUMN source TEXT NOT NULL DEFAULT ''",
    "ALTER TABLE app_state ADD COLUMN settings TEXT NOT NULL DEFAULT '{}'",
  ],
  3: ["ALTER TABLE app_state ADD COLUMN sync_state TEXT NOT NULL DEFAULT '{}'"],
  4: [
    "ALTER TABLE books ADD COLUMN owner TEXT NOT NULL DEFAULT ''",
    "ALTER TABLE pages ADD COLUMN written_on TEXT",
    "ALTER TABLE pages ADD COLUMN pencil_marks TEXT NOT NULL DEFAULT '[]'",
  ],
  5: ["ALTER TABLE books ADD COLUMN index_label TEXT NOT NULL DEFAULT ''"],
  6: [
    "ALTER TABLE books ADD COLUMN cover_index INTEGER CHECK(cover_index BETWEEN 0 AND 2)",
    "ALTER TABLE books ADD COLUMN paper_index INTEGER CHECK(paper_index BETWEEN 0 AND 3)",
  ],
  7: [
    "ALTER TABLE records ADD COLUMN source_paragraph INTEGER NOT NULL DEFAULT 0",
  ],
  8: ["ALTER TABLE pages ADD COLUMN passages TEXT NOT NULL DEFAULT '[]'"],
  9: [
    "ALTER TABLE books ADD COLUMN originals TEXT NOT NULL DEFAULT '[]'",
    "ALTER TABLE records ADD COLUMN originals TEXT NOT NULL DEFAULT '[]'",
  ],
  10: [
    "ALTER TABLE books ADD COLUMN detail_overrides TEXT NOT NULL DEFAULT '{}'",
  ],
  11: ["ALTER TABLE pages ADD COLUMN guided_original_id TEXT"],
  12: [
    "ALTER TABLE pages ADD COLUMN reference_only INTEGER NOT NULL DEFAULT 0",
    "ALTER TABLE pages ADD COLUMN original_citations TEXT NOT NULL DEFAULT '[]'",
  ],
  13: ["ALTER TABLE pages ADD COLUMN original_slip TEXT"],
  14: [
    "ALTER TABLE records ADD COLUMN title_is_manual INTEGER NOT NULL DEFAULT 0",
  ],
  15: ["ALTER TABLE books ADD COLUMN shelf_placement TEXT"],
  16: ["ALTER TABLE records ADD COLUMN thought TEXT NOT NULL DEFAULT ''"],
  17: [
    "ALTER TABLE records ADD COLUMN keep_without_book INTEGER NOT NULL DEFAULT 0",
  ],
  18: ["ALTER TABLE pages ADD COLUMN ink_runs TEXT NOT NULL DEFAULT '[]'"],
  19: ["ALTER TABLE books ADD COLUMN writing_tools TEXT NOT NULL DEFAULT '{}'"],
  20: ["ALTER TABLE pages ADD COLUMN notebook_photo TEXT"],
  21: ["ALTER TABLE pages ADD COLUMN handwriting TEXT NOT NULL DEFAULT '[]'"],
};

Future<void> createSqliteSchema(Database db, int version) async {
  for (final statement in _initialSchema) {
    await db.execute(statement);
  }
  await upgradeSqliteSchema(db, 1, version);
}

// Sqflite runs onCreate and onUpgrade in its version-change transaction.
Future<void> upgradeSqliteSchema(
  Database db,
  int oldVersion,
  int newVersion,
) async {
  if (oldVersion < 1 ||
      newVersion > currentSqliteSchemaVersion ||
      newVersion < oldVersion) {
    throw const FormatException('지원하지 않는 데이터베이스 버전입니다.');
  }
  for (var target = oldVersion + 1; target <= newVersion; target++) {
    final statements = _schemaMigrations[target];
    if (statements == null) {
      throw FormatException('Missing SQLite migration to $target');
    }
    for (final statement in statements) {
      await db.execute(statement);
    }
  }
}

Future<void> rejectSqliteDowngrade(
  Database db,
  int oldVersion,
  int newVersion,
) async {
  throw const FormatException('더 최신 앱의 데이터베이스입니다.');
}

// These scoped stores were introduced independently of the core schema version.
// Older databases at the same core version can be missing either table.
Future<void> ensureSqliteAuxiliaryTables(Database db) async {
  await db.execute(
    'CREATE TABLE IF NOT EXISTS cafe_space (scope TEXT PRIMARY KEY, payload TEXT NOT NULL)',
  );
  await db.execute(
    'CREATE TABLE IF NOT EXISTS cafe_checkpoint (scope TEXT PRIMARY KEY, payload TEXT NOT NULL)',
  );
}
