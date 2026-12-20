import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/sqlite_store.dart';
import 'package:writing_human/sync/context.dart';
import 'package:writing_human/sync/coordinator.dart';
import 'package:writing_human/sync/merge.dart';
import 'package:writing_human/sync/remote.dart';

class Hub {
  int revision = 0, writes = 0;
  Library? data;
}

class DeviceRemote implements CloudRemote {
  DeviceRemote(this.hub);
  final Hub hub;
  bool offline = false;
  String user = 'same-account';
  Completer<void>? entered, release;
  void check() {
    if (offline) {
      throw const CloudFailure('unavailable');
    }
  }

  @override
  Future<CloudSession> session() async {
    check();
    return CloudSession(user, 'writer@example.test');
  }

  @override
  Future<CloudSnapshot> read() async {
    check();
    return CloudSnapshot(hub.revision, hub.data, '2026-11-09T00:00:00Z');
  }

  @override
  Future<CloudSnapshot> write(int revision, Library library) async {
    check();
    entered?.complete();
    await release?.future;
    if (revision != hub.revision) {
      throw RevisionConflict();
    }
    hub.revision++;
    hub.writes++;
    hub.data = Library.decode(jsonEncode(library.toCloudJson()));
    return read();
  }

  @override
  void close() {}
}

void main() {
  test('Two deleted copies retain every page moved with their book', () {
    const base = Library(
      books: [Book(id: 'b', title: '책')],
      records: [WritingRecord(id: 'r', bookId: 'b', title: '글')],
      pages: [WritingPage(id: 'p', recordId: 'r', number: 1)],
    );
    final marked = base.copy(
      books: [base.books.single.copy(trashedPageIds: const [])],
    );
    final left = marked.reconcileBookTrash();
    final right = marked
        .copy(
          pages: [
            ...base.pages,
            const WritingPage(id: 'new', recordId: 'r', number: 2, text: '새 쪽'),
          ],
        )
        .reconcileBookTrash();
    final merged = mergeLibraries(base, left, right).library;
    expect(
      merged.trashedBooks.single.trashedPageIds,
      unorderedEquals(['p', 'new']),
    );
    expect(
      merged.trashedPages.map((page) => page.id),
      unorderedEquals(['p', 'new']),
    );
  });
  test('A deleted book retains concurrent edits in the trash', () {
    const base = Library(
      books: [Book(id: 'b', title: '책')],
      records: [WritingRecord(id: 'r', bookId: 'b', title: '글')],
      pages: [WritingPage(id: 'p', recordId: 'r', number: 1, text: '원래 글')],
    );
    final deleted = base
        .copy(books: [base.books.single.copy(trashedPageIds: const [])])
        .reconcileBookTrash();
    final edited = base.copy(
      pages: [
        base.pages.single.edited(text: '수정한 글', base: 2, extent: 2, scroll: 0),
      ],
    );
    for (final (local, remote) in [(deleted, edited), (edited, deleted)]) {
      final merged = mergeLibraries(base, local, remote).library;
      expect(merged.visibleBooks, isEmpty);
      expect(merged.trashedBooks.single.trashedPageIds, ['p']);
      expect(merged.pages, isEmpty);
      expect(merged.trashedPages.single.text, '수정한 글');
    }
  });
  test('Moving a page survives concurrent text and caret changes', () {
    const oldPage = WritingPage(
      id: 'moved',
      recordId: 'r',
      number: 2,
      text: '기존 글',
    );
    const base = Library(
      books: [
        Book(id: 'a', title: '첫 책'),
        Book(id: 'b', title: '둘째 책'),
      ],
      records: [WritingRecord(id: 'r', bookId: 'a', title: '기록')],
      pages: [
        WritingPage(id: 'kept', recordId: 'r', number: 1),
        oldPage,
      ],
    );
    final moved = base.copy(
      records: [
        ...base.records,
        const WritingRecord(id: 's', bookId: 'b', title: '기록'),
      ],
      pages: [
        base.pages.first,
        oldPage.withDetails(recordId: 's', number: 1),
      ],
    );
    for (final text in ['기존 글', '기존 글과 새 문장']) {
      final edited = base.copy(
        pages: [
          base.pages.first,
          oldPage.edited(text: text, base: 1, extent: 1, scroll: 4),
        ],
      );
      for (final (local, remote) in [(moved, edited), (edited, moved)]) {
        final result = mergeLibraries(base, local, remote);
        expect(result.conflictCopies, 0);
        expect(result.library.volumePages(bookId: 'a').single.id, 'kept');
        final received = result.library.volumePages(bookId: 'b').single;
        expect(received.id, oldPage.id);
        expect(received.text, text);
        expect(received.extent, 1);
      }
    }

    // A previously trashed page stays in the old record when its final visible
    // page is moved.
    final withTrash = base.copy(
      pages: [oldPage],
      trashedPages: [base.pages.first],
    );
    final movedLast = moved.copy(
      pages: [moved.pages.last],
      trashedPages: [base.pages.first],
    );
    final result = mergeLibraries(withTrash, movedLast, withTrash).library;
    expect(result.volumePages(bookId: 'a'), isEmpty);
    expect(result.volumePages(bookId: 'b').single.id, oldPage.id);
    expect(result.trashedPages.single.id, 'kept');
  });

  test('A saved photo crop merges independently of the original text', () {
    const original = RegisteredOriginal(
      'o',
      '기존 글',
      photoId:
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
    );
    const base = Library(
      books: [
        Book(id: 'b', title: '책', originals: [original]),
      ],
    );
    final cropped = original.withDetails(
      reflection: null,
      writingRange: null,
      photoRegion: const [.1, .2, .8, .9],
    );
    Library withOriginal(RegisteredOriginal source) => base.copy(
      books: [
        base.books.single.copy(originals: [source]),
      ],
    );
    final remote = withOriginal(cropped);
    final local = withOriginal(original.edited('수정한 글', ''));
    final merged = mergeLibraries(
      base,
      local,
      remote,
    ).library.books.single.originals.single;
    expect(merged.text, '수정한 글');
    expect(merged.photoRegion, cropped.photoRegion);
    final reset = mergeLibraries(remote, remote, withOriginal(original));
    expect(reset.library.books.single.originals.single.photoRegion, isNull);
  });

  test('Trash, restore and permanent deletion sync across devices', () {
    const kept = WritingPage(id: 'kept', recordId: 'r', number: 1);
    const page = WritingPage(
      id: 'trashed',
      recordId: 'r',
      number: 2,
      text: '본문',
    );
    const base = Library(
      records: [WritingRecord(id: 'r', title: '필사')],
      pages: [kept, page],
      activePageId: 'kept',
      writing: true,
    );
    final moved = base.copy(pages: [kept], trashedPages: [page]);
    final receiving = mergeLibraries(base, base, moved).library;
    expect(receiving.pages.single.id, kept.id);
    expect(receiving.trashedPages.single.text, page.text);
    final restored = mergeLibraries(moved, base, moved).library;
    expect(restored.pages.map((p) => p.id), [kept.id, page.id]);
    expect(restored.trashedPages, isEmpty);
    final gone = moved.copy(trashedPages: [], purgedPageIds: [page.id]);
    final stale = mergeLibraries(base, moved, gone).library;
    expect(stale.pages.single.id, kept.id);
    expect(stale.trashedPages, isEmpty);
    expect(stale.purgedPageIds, [page.id]);
  });

  test(
    'Page deletion syncs in both directions and preserves concurrent edits',
    () {
      const kept = WritingPage(id: 'kept', recordId: 'r', number: 1);
      const target = WritingPage(
        id: 'target',
        recordId: 'r',
        number: 2,
        text: '본문',
      );
      const base = Library(
        records: [WritingRecord(id: 'r', title: '필사')],
        pages: [kept, target],
        activePageId: 'kept',
        writing: true,
      );
      final deleted = base.copy(pages: [kept]);
      final movedCaret = base.copy(
        pages: [
          kept,
          target.edited(text: target.text, base: 1, extent: 1, scroll: 0),
        ],
      );
      final edited = base.copy(
        pages: [
          kept,
          target.edited(text: '수정한 본문', base: 0, extent: 0, scroll: 0),
        ],
      );
      for (final (left, right) in [
        (deleted, movedCaret),
        (movedCaret, deleted),
      ]) {
        expect(
          mergeLibraries(base, left, right).library.pages.single.id,
          'kept',
        );
      }
      for (final (left, right) in [(deleted, edited), (edited, deleted)]) {
        final merged = mergeLibraries(base, left, right).library;
        expect(
          merged.pages.singleWhere((page) => page.id == 'target').text,
          '수정한 본문',
        );
      }
    },
  );

  test('Concurrent changes to different book positions both survive', () {
    const base = Library(
      books: [
        Book(id: 'a', title: '첫 책'),
        Book(id: 'b', title: '둘째 책'),
      ],
      records: [
        WritingRecord(id: 'r', bookId: 'a', title: '첫 필사'),
        WritingRecord(id: 's', bookId: 'b', title: '둘째 필사'),
      ],
      pages: [
        WritingPage(id: 'a1', recordId: 'r', number: 1),
        WritingPage(id: 'a2', recordId: 'r', number: 2),
        WritingPage(id: 'b1', recordId: 's', number: 1),
        WritingPage(id: 'b2', recordId: 's', number: 2),
      ],
      bookPositions: {'a': 'a1', 'b': 'b1'},
    );
    final local = base.copy(bookPositions: {'a': 'a2', 'b': 'b1'});
    final remote = base.copy(bookPositions: {'a': 'a1', 'b': 'b2'});
    expect(mergeLibraries(base, local, remote).library.bookPositions, {
      'a': 'a2',
      'b': 'b2',
    });
    final olderClient = base.copy(bookPositions: {});
    expect(
      mergeLibraries(base, local, olderClient).library.bookPositions,
      local.bookPositions,
    );
  });

  test(
    'Source position merges independently without making conflict copies',
    () {
      const source = '첫 문단\n\n둘째 문단';
      const base = Library(
        records: [WritingRecord(id: 'r', title: '필사', source: source)],
      );
      final local = base.copy(
        records: const [
          WritingRecord(
            id: 'r',
            title: '필사',
            source: source,
            sourceParagraph: 1,
          ),
        ],
      );
      final remote = base.copy(
        records: const [WritingRecord(id: 'r', title: '바뀐 제목', source: source)],
      );
      final result = mergeLibraries(base, local, remote);
      expect(result.conflictCopies, 0);
      expect(result.library.records.single.title, '바뀐 제목');
      expect(result.library.records.single.sourceParagraph, 1);

      final editedSource = remote.copy(
        records: const [WritingRecord(id: 'r', title: '바뀐 제목', source: '새 원문')],
      );
      final edited = mergeLibraries(base, local, editedSource);
      expect(edited.conflictCopies, 0);
      expect(edited.library.records.single.source, '새 원문');
      expect(edited.library.records.single.sourceParagraph, 0);
    },
  );

  test('Originals registered on separate devices are both retained', () {
    const base = Library(
      books: [Book(id: 'b', title: '책')],
      records: [WritingRecord(id: 'r', title: '필사')],
    );
    final local = base.copy(
      books: [
        base.books.single.copy(
          originals: const [RegisteredOriginal('a', '첫 구절')],
        ),
      ],
      records: [
        base.records.single.copy(
          originals: const [RegisteredOriginal('r-a', '내 구절')],
        ),
      ],
    );
    final remote = base.copy(
      books: [
        base.books.single.copy(
          originals: const [RegisteredOriginal('b', '둘째 구절')],
        ),
      ],
      records: [
        base.records.single.copy(
          originals: const [RegisteredOriginal('r-b', '다른 구절')],
        ),
      ],
    );
    final merged = mergeLibraries(base, local, remote);
    final decoded = Library.decode(merged.library.encode());
    expect(merged.conflictCopies, 0);
    expect(decoded.books.single.originals.map((o) => o.id).toSet(), {'a', 'b'});
    expect(decoded.records.single.originals.map((o) => o.id).toSet(), {
      'r-a',
      'r-b',
    });
  });

  test(
    'An original reflection survives sync and retains concurrent changes',
    () {
      const source = RegisteredOriginal('o', '햇빛이 내려앉았다.', registeredAt: 300);
      const base = Library(
        books: [
          Book(id: 'b', title: '책', originals: [source]),
        ],
      );
      Library write(String text) => base.copy(
        books: [
          base.books.single.copy(
            originals: [
              source.withReflection(
                OriginalReflection(text, mark: const PencilMark(0, 3)),
              ),
            ],
          ),
        ],
      );
      final local = write('첫 메모.');
      final remote = write('다른 메모.');
      OriginalReflection? note(Library library) =>
          library.books.single.originals.single.reflection;
      expect(note(mergeLibraries(base, base, remote).library)!.text, '다른 메모.');
      final merged = mergeLibraries(base, local, remote).library;
      expect(merged.books.single.originals.single.registeredAt, 300);
      expect(note(merged)!.text.split('\n\n').toSet(), {'첫 메모.', '다른 메모.'});
      expect(
        note(mergeLibraries(base, remote, local).library)!.text,
        note(merged)!.text,
      );
      expect(
        note(mergeLibraries(base, merged, local).library)!.text,
        note(merged)!.text,
      );
    },
  );

  test(
    'Font fallback index and development flag remain one choice when merging',
    () {
      const base = Library();
      final local = base.copy(
        style: base.style.copy(fontIndex: 2, useDevelopmentTypeface: false),
      );
      final remote = base.copy(
        style: base.style.copy(useDevelopmentTypeface: true),
      );
      final merged = mergeLibraries(base, local, remote).library;
      expect(merged.style.fontIndex, 2);
      expect(merged.style.useDevelopmentTypeface, isFalse);
      final paperOnly = base.copy(style: base.style.copy(paperIndex: 2));
      final complementary = mergeLibraries(base, paperOnly, remote).library;
      expect(complementary.style.useDevelopmentTypeface, isTrue);
      expect(complementary.style.paperIndex, 2);
    },
  );
  sqfliteFfiInit();
  late Directory dir;
  late SqliteLibraryStore aStore, bStore;
  late LibraryController a, b;
  late SyncCoordinator sa, sb;
  late DeviceRemote ra, rb;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('writing-human-sync-');
    aStore = await SqliteLibraryStore.open(
      '${dir.path}/pc.db',
      factory: databaseFactoryFfi,
    );
    bStore = await SqliteLibraryStore.open(
      '${dir.path}/mobile.db',
      factory: databaseFactoryFfi,
    );
    a = LibraryController(aStore, await aStore.load());
    b = LibraryController(bStore, await bStore.load());
    final hub = Hub();
    ra = DeviceRemote(hub);
    rb = DeviceRemote(hub);
    sa = SyncCoordinator(
      a,
      SyncContext(
        store: aStore,
        remote: ra,
        account: const CloudSession('same-account', ''),
      ),
      automatic: false,
    );
    sb = SyncCoordinator(
      b,
      SyncContext(
        store: bStore,
        remote: rb,
        account: const CloudSession('same-account', ''),
      ),
      automatic: false,
    );
  });
  tearDown(() async {
    sa.dispose();
    sb.dispose();
    await a.settled;
    await b.settled;
    a.dispose();
    b.dispose();
    await aStore.close();
    await bStore.close();
    await dir.delete(recursive: true);
  });
  Future<void> establish() async {
    a.createBook('두 기기에서 쓰는 책', '나');
    a.editPage(a.library.activePageId!, '처음 쓴 한글 문장', 2, 4, 44);
    await a.settled;
    await sa.syncNow();
    await sb.syncNow();
    expect(a.saveError, isNull);
    expect(b.saveError, isNull);
  }

  test(
    'Separate SQLite devices receive content, position, preferences and durable baseline',
    () async {
      await establish();
      expect(b.library.activePage!.text, '처음 쓴 한글 문장');
      expect(b.library.activePage!.base, 2);
      expect(b.library.activePage!.scroll, 44);
      a.setStyle(
        a.library.style.copy(
          paperIndex: 2,
          penIndex: 1,
          fontIndex: 2,
          useDevelopmentTypeface: true,
          penMotion: false,
        ),
      );
      await a.settled;
      await sa.syncNow();
      await sb.syncNow();
      expect(b.library.style.paperIndex, 2);
      expect(b.library.style.penIndex, 1);
      expect(b.library.style.fontIndex, 2);
      expect(b.library.style.useDevelopmentTypeface, isTrue);
      expect(b.library.style.penMotion, isFalse);
      await bStore.close();
      bStore = await SqliteLibraryStore.open(
        '${dir.path}/mobile.db',
        factory: databaseFactoryFfi,
      );
      final persisted = await bStore.load();
      expect(persisted.style.useDevelopmentTypeface, isTrue);
      expect(persisted.sync.accountId, 'same-account');
      expect(persisted.sync.revision, ra.hub.revision);
      expect(persisted.sync.baseline, isNotNull);
      expect(persisted.activePage!.text, '처음 쓴 한글 문장');
    },
  );

  test(
    'Offline edits on the same page preserve both prose versions and converge',
    () async {
      await establish();
      final id = a.library.activePageId!;
      ra.offline = true;
      rb.offline = true;
      a.editPage(id, 'PC에서 고친 문장', 3, 3, 0);
      b.editPage(id, '모바일에서 고친 문장', 4, 4, 0);
      await a.settled;
      await b.settled;
      await sa.syncNow();
      expect(sa.phase, 'offline');
      expect((await aStore.load()).activePage!.text, 'PC에서 고친 문장');
      ra.offline = false;
      rb.offline = false;
      await sa.syncNow();
      await sb.syncNow();
      await sa.syncNow();
      for (final c in [a, b]) {
        expect(
          c.library.pages.map((p) => p.text),
          containsAll(['PC에서 고친 문장', '모바일에서 고친 문장']),
        );
        expect(
          c.library.records.where((r) => r.title.contains('충돌 보관')).length,
          1,
        );
        expect(c.saveError, isNull);
      }
      expect(
        sameData(a.library.toCloudJson(), b.library.toCloudJson()),
        isTrue,
      );
    },
  );

  test(
    'Offline page-number collisions keep both new pages in real SQLite',
    () async {
      await establish();
      a.addPage();
      b.addPage();
      a.editPage(a.library.activePageId!, 'PC의 새 페이지', 0, 0, 0);
      b.editPage(b.library.activePageId!, '모바일의 새 페이지', 0, 0, 0);
      await a.settled;
      await b.settled;
      await sa.syncNow();
      await sb.syncNow();
      await sa.syncNow();
      final data = await aStore.load();
      expect(data.pages.length, 3);
      expect(data.pages.map((p) => p.number).toSet(), {1, 2, 3});
      expect(
        data.pages.map((p) => p.text),
        containsAll(['PC의 새 페이지', '모바일의 새 페이지']),
      );
      expect(a.saveError, isNull);
      expect(b.saveError, isNull);
    },
  );

  test(
    'Edits during an in-flight upload are rebased without rolling back typing',
    () async {
      await establish();
      final id = a.library.activePageId!;
      a.editPage(id, '요청을 시작한 문장', 2, 2, 0);
      await a.settled;
      ra.entered = Completer<void>();
      ra.release = Completer<void>();
      final pending = sa.syncNow();
      await ra.entered!.future;
      a.editPage(id, '요청 도중 더 쓴 마지막 문장', 4, 4, 0);
      await a.settled;
      ra.release!.complete();
      await pending;
      expect(a.library.activePage!.text, '요청 도중 더 쓴 마지막 문장');
      expect(sa.phase, 'pending');
      ra.entered = null;
      ra.release = null;
      await sa.syncNow();
      await sb.syncNow();
      expect(b.library.activePage!.text, '요청 도중 더 쓴 마지막 문장');
    },
  );

  test(
    'IME composition and focused remote edits never replace the active editor',
    () async {
      await establish();
      final id = a.library.activePageId!;
      b.editPage(id, '다른 기기에서 온 새 문장', 2, 2, 0);
      await b.settled;
      await sb.syncNow();
      a.setEditorState(focused: true, isComposing: true);
      await sa.syncNow();
      expect(sa.phase, 'composing');
      expect(a.library.activePage!.text, '처음 쓴 한글 문장');
      a.setEditorState(focused: true, isComposing: false);
      await sa.syncNow();
      expect(sa.phase, 'incoming');
      expect(a.editorEpoch, 0);
      a.setEditorState(focused: false, isComposing: false);
      await sa.syncNow();
      expect(a.library.activePage!.text, '다른 기기에서 온 새 문장');
      expect(a.editorEpoch, 1);
    },
  );

  test(
    'Idle devices do not send stale navigation back and forth; reopen resumes the cloud position',
    () async {
      await establish();
      final first = a.library.activePageId!;
      a.addPage();
      final second = a.library.activePageId!;
      await a.settled;
      await sa.syncNow();
      await sb.syncNow();
      b.openPage(first);
      await b.settled;
      await sb.syncNow();
      final writes = ra.hub.writes;
      await sa.syncNow();
      await sa.syncNow();
      expect(
        a.library.activePageId,
        second,
      ); // Keep the current visible reading route.
      expect(
        ra.hub.data!.activePageId,
        first,
      ); // Preserve the most recent real interaction.
      expect(ra.hub.writes, writes);
      expect(sa.phase, 'synced');
      final disk = await aStore.load();
      expect(disk.sync.positionDirty, isFalse);
      sa.dispose();
      a.dispose();
      a = LibraryController(aStore, disk);
      sa = SyncCoordinator(
        a,
        SyncContext(
          store: aStore,
          remote: ra,
          account: const CloudSession('same-account', ''),
        ),
        automatic: false,
      );
      await sa.syncNow();
      expect(a.library.activePageId, first);
    },
  );

  test(
    'Explicit legacy import keeps the original device file unchanged',
    () async {
      final legacyStore = await SqliteLibraryStore.open(
        '${dir.path}/guest.db',
        factory: databaseFactoryFfi,
      );
      final legacy = LibraryController(legacyStore, await legacyStore.load());
      try {
        legacy.createBook('이전 기기 기록', '나');
        legacy.editPage(
          legacy.library.activePageId!,
          '먼저 쓴 문장을 지우지 않는다.',
          3,
          3,
          0,
        );
        await legacy.settled;
        final before = (await legacyStore.load()).encode();
        sa.dispose();
        sa = SyncCoordinator(
          a,
          SyncContext(
            store: aStore,
            remote: ra,
            account: const CloudSession('same-account', ''),
            legacy: legacyStore,
          ),
          automatic: false,
        );
        await sa.inspectLegacy();
        await sa.syncNow();
        expect(sa.hasLegacy, isTrue);
        expect(ra.hub.data!.books, isEmpty);
        await sa.importLegacy();
        expect(ra.hub.data!.pages.single.text, '먼저 쓴 문장을 지우지 않는다.');
        expect((await aStore.load()).sync.legacyImported, isTrue);
        expect(sa.hasLegacy, isFalse);
        expect((await legacyStore.load()).encode(), before);
      } finally {
        legacy.dispose();
        await legacyStore.close();
      }
    },
  );

  test(
    'An account change stops writes rather than copying the previous account',
    () async {
      await establish();
      final writes = ra.hub.writes;
      ra.user = 'another-account';
      a.editPage(a.library.activePageId!, '보내면 안 되는 이전 계정 기록', 0, 0, 0);
      await a.settled;
      await sa.syncNow();
      expect(sa.accountMismatch, isTrue);
      expect(ra.hub.writes, writes);
      expect(ra.hub.data!.pages.single.text, '처음 쓴 한글 문장');
    },
  );
}
