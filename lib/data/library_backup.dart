import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

import 'model.dart';
import 'original_removals.dart';
import 'original_photo_store.dart';

const maxBackupBytes = 32 * 1024 * 1024;

class LibraryBackup {
  const LibraryBackup(this.library, this.createdAt, {this.photos = const {}});

  final Library library;
  final DateTime createdAt;
  final Map<String, String> photos;

  Set<String> get omittedPhotoIds =>
      photoIds(library).difference(photos.keys.toSet());

  Future<Set<String>> unavailablePhotoIds() async {
    final missing = <String>{};
    for (final id in omittedPhotoIds) {
      final bytes = await const OriginalPhotoStore().load(id);
      if (bytes == null || sha256.convert(bytes).toString() != id) {
        missing.add(id);
      }
    }
    return missing;
  }

  static Set<String> photoIds(Library library) => {
    for (final book in library.books)
      for (final original in book.originals) ?original.photoId,
    for (final record in library.records)
      for (final original in record.originals) ?original.photoId,
    for (final page in [...library.pages, ...library.trashedPages]) ...{
      ?page.originalSlip?.photoId,
      ?page.notebookPhoto?.photoId,
      for (final passage in page.passages) ?passage.original?.photoId,
    },
  };

  static Future<LibraryBackup> collect(
    Library library,
    DateTime createdAt,
  ) async {
    final photos = <String, String>{};
    var encodedBytes = 0;
    for (final id in photoIds(library)) {
      final bytes = await const OriginalPhotoStore().load(id);
      if (bytes == null) continue;
      final encoded = base64Encode(bytes);
      encodedBytes += encoded.length;
      if (encodedBytes > maxBackupBytes) {
        throw const FormatException('사진을 포함한 백업 파일이 32MB를 넘습니다.');
      }
      photos[id] = encoded;
    }
    return LibraryBackup(library, createdAt, photos: photos);
  }

  Future<void> restorePhotos() async {
    for (final entry in photos.entries) {
      await const OriginalPhotoStore().save(base64Decode(entry.value));
    }
  }

  String encode() => jsonEncode({
    'format': 'writing-human-backup',
    'version': 1,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'library': library.toCloudJson(),
    if (photos.isNotEmpty) 'photos': photos,
  });

  factory LibraryBackup.decode(String raw) {
    try {
      final json = jsonDecode(raw) as Json;
      if (json['format'] != 'writing-human-backup' || json['version'] != 1) {
        throw const FormatException();
      }
      final payload = Map<String, dynamic>.of(json['library'] as Json)
        ..remove('sync')
        ..remove('lastBackupAt');
      final library = Library.decode(jsonEncode(payload));
      final photos = Map<String, String>.from(json['photos'] as Map? ?? {});
      final references = photoIds(library);
      for (final entry in photos.entries) {
        if (!references.contains(entry.key)) throw const FormatException();
        final bytes = base64Decode(entry.value);
        if (bytes.isEmpty ||
            bytes.length > originalPhotoLimit ||
            sha256.convert(bytes).toString() != entry.key) {
          throw const FormatException();
        }
      }
      return LibraryBackup(
        library,
        DateTime.parse(json['createdAt'] as String),
        photos: photos,
      );
    } on TypeError {
      throw const FormatException('백업 파일의 형식이 올바르지 않습니다.');
    } on FormatException {
      throw const FormatException('이 백업 파일을 읽을 수 없습니다.');
    }
  }
}

String _copyId(String kind, Object content, int attempt) => const Uuid().v5(
  Namespace.url.value,
  jsonEncode(['writing-human-backup', kind, content, attempt]),
);

Map<String, List<WritingPage>> _groupPages(List<WritingPage> pages) {
  final groups = <String, List<WritingPage>>{};
  for (final page in pages) {
    (groups[page.recordId] ??= []).add(page);
  }
  for (final group in groups.values) {
    group.sort((a, b) => a.number.compareTo(b.number));
  }
  return groups;
}

Json _recordContent(WritingRecord record) =>
    record.toJson()..remove('sourceParagraph');

List<Json> _pageContent(List<WritingPage> pages) => [
  for (final page in pages)
    page.toJson()
      ..remove('base')
      ..remove('extent')
      ..remove('scroll'),
];

/// Add the backup to the current library. Matching copies are reused, while
/// collisions receive new IDs so existing records and their pages stay intact.
Library mergeBackup(Library current, Library backup) {
  backup.validate();
  backup = applyOriginalRemovals(backup, [
    ...current.originalRemovals,
    ...backup.originalRemovals,
  ]);
  if (current.books.isEmpty && current.records.isEmpty) {
    return backup.copy(sync: current.sync, lastBackupAt: current.lastBackupAt);
  }
  if (backup.style.ink != current.style.ink) {
    backup = backup.rememberPageInk(
      (book) =>
          book == null ||
          book.writingTools.applyTo(current.style).ink !=
              book.writingTools.applyTo(backup.style).ink,
    );
  }
  final books = {for (final book in current.books) book.id: book};
  final bookIds = <String, String>{};
  for (final book in backup.books) {
    final json = book.toJson();
    final content = Map<String, dynamic>.of(json)
      ..remove('trashedPageIds')
      ..remove('modifiedAt');
    for (var attempt = 0; ; attempt++) {
      final id = attempt == 0 ? book.id : _copyId('book', content, attempt);
      final candidate = Book.fromJson({...json, 'id': id});
      final existing = books[id];
      if (existing == null ||
          jsonEncode(
                existing.toJson()
                  ..remove('trashedPageIds')
                  ..remove('modifiedAt'),
              ) ==
              jsonEncode(
                candidate.toJson()
                  ..remove('trashedPageIds')
                  ..remove('modifiedAt'),
              )) {
        books[id] = existing == null
            ? candidate
            : existing.copy(
                modifiedAt: existing.modifiedAt > candidate.modifiedAt
                    ? existing.modifiedAt
                    : candidate.modifiedAt,
              );
        bookIds[book.id] = id;
        break;
      }
    }
  }

  final records = {for (final record in current.records) record.id: record};
  final pages = {for (final page in current.pages) page.id: page};
  final trash = {for (final page in current.trashedPages) page.id: page};
  final backupTrashIds = backup.trashedPages.map((page) => page.id).toSet();
  final purged = current.purgedPageIds.toSet();
  final currentGroups = _groupPages([
    ...current.pages,
    ...current.trashedPages,
  ]);
  final backupGroups = _groupPages([...backup.pages, ...backup.trashedPages]);
  final restoredPageIds = <String, String>{};
  final remappedPageIds = <String, String>{};
  String? restoredFirstTranscription;
  final recordIds = <String, String>{};
  for (final record in backup.records) {
    final json = {..._recordContent(record), 'bookId': bookIds[record.bookId]};
    final group = backupGroups[record.id] ?? [];
    final identity = [json, _pageContent(group)];
    for (var attempt = 0; ; attempt++) {
      final id = attempt == 0
          ? record.id
          : _copyId('record', identity, attempt);
      final candidate = WritingRecord.fromJson({
        ...json,
        'id': id,
        'sourceParagraph': record.sourceParagraph,
      });
      final candidatePages = [
        for (final page in group)
          WritingPage.fromJson({
            ...page.toJson(),
            'id': attempt == 0 ? page.id : _copyId('page', [id, page.id], 0),
            'recordId': id,
          }),
      ];
      final existing = records[id];
      if (existing != null) {
        if (jsonEncode(_recordContent(existing)) !=
                jsonEncode(_recordContent(candidate)) ||
            jsonEncode(_pageContent(currentGroups[id] ?? [])) !=
                jsonEncode(_pageContent(candidatePages))) {
          continue;
        }
      } else {
        if (candidatePages.any(
          (page) =>
              pages.containsKey(page.id) ||
              trash.containsKey(page.id) ||
              purged.contains(page.id),
        )) {
          continue;
        }
        records[id] = candidate;
        currentGroups[id] = candidatePages;
        for (var i = 0; i < group.length; i++) {
          final page = candidatePages[i];
          if (backupTrashIds.contains(group[i].id)) {
            trash[page.id] = page;
          } else {
            pages[page.id] = page;
          }
        }
      }
      recordIds[record.id] = id;
      for (var i = 0; i < group.length; i++) {
        remappedPageIds[group[i].id] = candidatePages[i].id;
        if (group[i].id == backup.firstTranscriptionPageId) {
          restoredFirstTranscription = candidatePages[i].id;
        }
        if (pages.containsKey(candidatePages[i].id)) {
          restoredPageIds[group[i].id] = candidatePages[i].id;
        }
      }
      break;
    }
  }

  for (final book in backup.trashedBooks) {
    final id = bookIds[book.id]!;
    final existing = current.books.where((item) => item.id == id).firstOrNull;
    if (existing != null && !existing.isTrashed) continue;
    books[id] = books[id]!.copy(
      trashedPageIds: [
        ...{
          ...?existing?.trashedPageIds,
          for (final pageId in book.trashedPageIds!) ?remappedPageIds[pageId],
        },
      ],
    );
  }

  final active = current.activePageId ?? restoredPageIds[backup.activePageId];
  final merged = applyOriginalRemovals(
    current.copy(
      books: books.values.toList(),
      noteSchedules: mergeNoteSchedules(current.noteSchedules, [
        for (final entry in backup.noteSchedules)
          if (remappedPageIds[entry.pageId] case final pageId?)
            pageId == entry.pageId ? entry : entry.relinked(pageId),
      ]),
      sourceBooks: {
        for (final book in backup.sourceBooks) book.key: book,
        for (final book in current.sourceBooks) book.key: book,
      }.values.toList(),
      worksShelfOrder: current.worksShelfOrder.isEmpty
          ? backup.worksShelfOrder
          : current.worksShelfOrder,
      records: records.values.toList(),
      pages: pages.values.toList(),
      trashedPages: trash.values.toList(),
      activePageId: active,
      firstTranscriptionPageId:
          current.firstTranscriptionPageId ??
          restoredFirstTranscription ??
          backup.firstTranscriptionPageId,
      bookPositions: {
        for (final entry in backup.bookPositions.entries)
          ?bookIds[entry.key]: ?restoredPageIds[entry.value],
        ...current.bookPositions,
      },
      writing:
          active != null &&
          (current.activePageId == null ? backup.writing : current.writing),
      style: current.style.copy(
        favoriteBookIds: [
          ...{
            ...current.style.favoriteBookIds,
            ...backup.style.favoriteBookIds.map((id) => bookIds[id]).nonNulls,
          },
        ],
      ),
    ),
    [
      ...current.originalRemovals,
      for (final removed in backup.originalRemovals)
        if ((removed.book ? bookIds : recordIds)[removed.ownerId]
            case final ownerId?)
          (
            ownerId: ownerId,
            originalId: removed.originalId,
            book: removed.book,
          ),
    ],
  );
  final reconciled = merged.reconcileBookTrash();
  reconciled.validate();
  return reconciled;
}
