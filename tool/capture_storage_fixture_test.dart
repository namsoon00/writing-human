import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_checkpoint.dart';
import 'package:writing_human/cafe/cafe_home.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/data/library_backup.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/sqlite_schema.dart';
import 'package:writing_human/data/sqlite_store.dart';

/// Capture a synthetic fixture using the serializers of the checked-out release.
/// Write to a new directory, so previously released fixtures cannot be replaced.
void main() {
  test('Capture portable storage format from this checkout', () async {
    final label = Platform.environment['WRITING_HUMAN_STORAGE_FIXTURE_LABEL'];
    if (label == null ||
        !RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9._-]{0,79}$').hasMatch(label)) {
      fail('Set WRITING_HUMAN_STORAGE_FIXTURE_LABEL to a new release label.');
    }
    final root =
        Platform.environment['WRITING_HUMAN_STORAGE_FIXTURE_ROOT'] ??
        'test/fixtures/storage';
    final relative = 'releases/$label';
    final directory = Directory('$root/$relative');
    expect(
      await directory.exists(),
      isFalse,
      reason: 'Keep old fixtures immutable.',
    );
    final source = await Process.run('git', ['rev-parse', 'HEAD']);
    expect(source.exitCode, 0);
    final sourceCommit = (source.stdout as String).trim();
    final status = await Process.run('git', [
      'status',
      '--porcelain',
      '--',
      'lib',
      'pubspec.yaml',
      'pubspec.lock',
    ]);
    expect(status.exitCode, 0);
    expect(
      (status.stdout as String).trim(),
      isEmpty,
      reason: 'Capture from the exact committed release source.',
    );
    final manifestFile = File('$root/manifest.json');
    final manifest =
        jsonDecode(await manifestFile.readAsString()) as Map<String, dynamic>;
    final schemaEntry = manifest['sqliteSchemas'] as Map<String, dynamic>;
    final schemaFile = File('$root/${schemaEntry['path']}');
    final schemaBytes = await schemaFile.readAsBytes();
    expect(sha256.convert(schemaBytes).toString(), schemaEntry['sha256']);
    final schemas = jsonDecode(utf8.decode(schemaBytes)) as List;
    final lastSchemaVersion = (schemas.last as Map)['version'] as int;
    expect(
      lastSchemaVersion,
      inInclusiveRange(
        currentSqliteSchemaVersion - 1,
        currentSqliteSchemaVersion,
      ),
      reason: 'Capture each new SQLite schema version in order.',
    );
    if (lastSchemaVersion < currentSqliteSchemaVersion) {
      sqfliteFfiInit();
      final temp = await Directory.systemTemp.createTemp(
        'writing-schema-fixture-',
      );
      try {
        final store = await SqliteLibraryStore.open(
          '${temp.path}/schema.db',
          factory: databaseFactoryFfi,
        );
        try {
          final tables = await store.db.rawQuery(
            "SELECT sql FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY rowid",
          );
          schemas.add({
            'version': currentSqliteSchemaVersion,
            'source': sourceCommit,
            'statements': tables.map((table) => table['sql']).toList(),
          });
        } finally {
          await store.close();
        }
      } finally {
        await temp.delete(recursive: true);
      }
    }
    const photo =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aKcQAAAAASUVORK5CYII=';
    final photoId = sha256.convert(base64Decode(photo)).toString();
    const text = '오래 남길 한 문장입니다.';
    final original = RegisteredOriginal(
      'fixture-original',
      '종이에서 만난 문장',
      citation: '검수용 원문 · 가상 작가',
      photoId: photoId,
      photoRegion: const [.1, .2, .9, .8],
    );
    final library = Library(
      books: [
        Book(
          id: 'fixture-book',
          title: '호환성 노트',
          author: '가상 작가',
          owner: '가상 독자',
          paperIndex: 2,
          coverIndex: 1,
          shelfPlacement: (row: 1, order: 0, display: ShelfDisplay.cover),
          writingTools: const BookWritingTools(
            pen: WritingPenPreset.fountain,
            color: 1,
            fontSize: 23,
          ),
          originals: [original],
        ),
      ],
      sourceBooks: const [
        ShelfSourceBook(
          key: 'fixture-work',
          title: '읽는 책',
          author: '가상 작가',
          edition: 'https://example.org/edition',
        ),
      ],
      worksShelfOrder: const ['catalog:fixture-work', 'fixture-book'],
      records: const [
        WritingRecord(
          id: 'fixture-record',
          bookId: 'fixture-book',
          title: '오래 남길 글',
          titleIsManual: true,
          source: '종이에서 만난 문장',
        ),
      ],
      pages: [
        WritingPage(
          id: 'fixture-page',
          recordId: 'fixture-record',
          number: 1,
          text: text,
          base: 2,
          extent: 4,
          scroll: 12.5,
          writtenOn: '2026-12-21',
          pencilMarks: const [PencilMark(0, 2)],
          inkRuns: [
            WritingInkRun(0, text.length, (
              pen: WritingPenPreset.fountain,
              color: 1,
            )),
          ],
          originalSlip: original,
          handwriting: const [
            HandwritingSample(
              id: 'fixture-ink',
              text: '오래 남길',
              color: 1,
              strokes: [
                [HandwritingPoint(10, 20, 0), HandwritingPoint(30, 40, 50)],
              ],
            ),
          ],
        ),
        WritingPage(
          id: 'fixture-photo-page',
          recordId: 'fixture-record',
          number: 2,
          notebookPhoto: NotebookPhoto(
            photoId,
            clips: const [
              [.1, .2, .9, .8],
            ],
          ),
        ),
      ],
      trashedPages: const [
        WritingPage(
          id: 'fixture-trash',
          recordId: 'fixture-record',
          number: 3,
          text: '휴지통 기록',
        ),
      ],
      noteSchedules: const [
        NoteSchedule(
          id: 'fixture-page:birthday',
          pageId: 'fixture-page',
          title: '내 생일',
          date: '2027-01-21',
          kind: NoteScheduleKind.birthday,
          yearly: true,
        ),
      ],
      bookPositions: const {'fixture-book': 'fixture-page'},
      activePageId: 'fixture-page',
      writing: true,
      style: const WritingStyle(
        paperIndex: 2,
        penIndex: 1,
        fontSize: 23,
        guides: true,
        favoriteBookIds: ['fixture-book'],
      ),
    );
    library.validate();
    const edition = 'https://example.org/edition';
    final editionKey = sha256.convert(utf8.encode(edition)).toString();
    final bookmarks = {
      editionKey: jsonEncode({'chapter': 2, 'offset': 42, 'fontSize': 23}),
      'recent-work': jsonEncode({
        'workKey': 'fixture-work',
        'edition': edition,
      }),
      'hangul-$editionKey': 'true',
    };
    final room = CafeSpace(
      home: const CafeHome(pinned: '마음에 남은 한 줄'),
      warmth: .72,
      brightness: 1.1,
      poses: const {'shared.pen': CafePose(x: .12)},
    ).withNotebook('fixture-book');
    const checkpoint = CafeCheckpoint(
      camera: CafeCamera(position: CafePoint(1, 1.5, 2)),
      bodyYaw: 0,
      courtyard: false,
      notebook: (bookId: 'fixture-book', pageId: 'fixture-page', source: null),
    );
    final backup = LibraryBackup(
      library,
      DateTime.utc(2026, 12, 22),
      photos: {photoId: photo},
      bookmarks: bookmarks,
      cafeSpace: room,
      cafeCheckpoint: checkpoint,
    );
    final snapshots = manifest['snapshots'] as List;
    await directory.create(recursive: true);
    for (final entry in {
      'backup': backup.encode(),
      'library': library.encode(),
      'cafe': room.encode(),
      'checkpoint': checkpoint.encode(),
    }.entries) {
      final data = jsonDecode(entry.value) as Map;
      final path = '$relative/${entry.key}.json';
      final file = File('$root/$path');
      await file.writeAsString(
        '${const JsonEncoder.withIndent('  ').convert(data)}\n',
      );
      snapshots.add({
        'path': path,
        'kind': entry.key,
        'version': data['version'],
        'source': sourceCommit,
        'sha256': sha256.convert(await file.readAsBytes()).toString(),
        'release': label,
      });
    }
    if (lastSchemaVersion < currentSqliteSchemaVersion) {
      await schemaFile.writeAsString(
        '${const JsonEncoder.withIndent('  ').convert(schemas)}\n',
      );
      schemaEntry['sha256'] = sha256
          .convert(await schemaFile.readAsBytes())
          .toString();
    }
    await manifestFile.writeAsString(
      '${const JsonEncoder.withIndent('  ').convert(manifest)}\n',
    );
  });
}
