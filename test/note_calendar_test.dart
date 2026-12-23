import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/data/korean_holidays.dart';
import 'package:writing_human/data/library_backup.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/sqlite_store.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/ui/note_calendar.dart';
import 'widget_test.dart' show MemoryStore;

const note = WritingPage(
  id: 'p',
  recordId: 'r',
  number: 1,
  writtenOn: '2026-12-20',
  text: '오늘은 창가에서 글을 썼다.\n내일 오전 10시 치과 예약.\n23일 오후 2시 친구와 약속.',
);
const library = Library(
  books: [Book(id: 'b', title: '하루의 기록')],
  records: [WritingRecord(id: 'r', bookId: 'b', title: '오늘')],
  pages: [note],
  activePageId: 'p',
  writing: true,
);

void main() {
  test(
    'Recognizes personal anniversary kinds and suggests annual repetition',
    () {
      final entries = discoverNoteSchedules(
        'p',
        '1월 21일 내 생일\n5월 15일 결혼기념일\n6월 2일 처음 만난 날\n2월 20일 졸업식\n3월 5일 친구와 약속\n4월 3일 여행 기념일\n2월 4일 생일 선물 준비\n2015년 4월 20일 결혼기념일',
        DateTime(2026, 12, 21),
      );
      expect(entries.map((entry) => entry.displayKind), [
        NoteScheduleKind.birthday,
        NoteScheduleKind.wedding,
        NoteScheduleKind.meeting,
        NoteScheduleKind.education,
        NoteScheduleKind.ordinary,
        NoteScheduleKind.travel,
        NoteScheduleKind.ordinary,
        NoteScheduleKind.wedding,
      ]);
      expect(entries.map((entry) => entry.yearly), [
        true,
        true,
        true,
        false,
        false,
        true,
        false,
        true,
      ]);
      expect(entries.first.date, '2027-01-21');
      expect(entries.last.date, '2015-04-20');
      expect(
        entries.last.calendarDate(DateTime(2026, 12, 21)),
        DateTime(2027, 4, 20),
      );
      expect(entries.first.occursOn(DateTime(2028, 1, 21)), isTrue);
      expect(entries.first.occursOn(DateTime(2028, 1, 22)), isFalse);
      expect(entries.first.occursOn(DateTime(2026, 1, 21)), isFalse);
      final leap = discoverNoteSchedules(
        'p',
        '2월 29일 생일',
        DateTime(2026, 12, 21),
      ).single;
      expect(leap.date, '2028-02-29');
      expect(leap.occursOn(DateTime(2029, 2, 28)), isFalse);
      expect(leap.occursOn(DateTime(2032, 2, 29)), isTrue);
      expect(
        discoverNoteSchedules('p', '음력 1월 21일 생일', DateTime(2026, 12, 21)),
        isEmpty,
      );
    },
  );

  test('Numeric dates preserve memo titles, sentence boundaries and IDs', () {
    final anchor = DateTime(2026, 12, 22);
    List<NoteSchedule> discover(String text) =>
        discoverNoteSchedules('p', text, anchor);
    final expected = discover('1월 21일 내 생일').single;
    for (final text in [
      '내 생일 1.21',
      '1.21 내 생일',
      '내 생일 1. 21',
      '1. 21. 내 생일',
      '1.21.내 생일',
      '내 생일 1.21.',
      '내 생일 1．21',
      '1．21． 내 생일',
      '내 생일 1 / 21',
      '내 생일 1／21',
      '2027. 1. 21. 내 생일',
      '2027-1-21 내 생일',
      '내 생일 1.21. 오늘은 글을 썼다.',
      '1.21. 내 생일. 오늘은 글을 썼다.',
    ]) {
      final entry = discover(text).single;
      expect(entry.id, expected.id, reason: text);
      expect(entry.date, '2027-01-21', reason: text);
      expect(entry.title, '내 생일', reason: text);
      expect(entry.yearly, isTrue, reason: text);
    }
    expect(discover('1. 21'), isEmpty);
    expect(discover('1.21.'), isEmpty);
    expect(discover('2. 30. 생일'), isEmpty);
    expect(discover('13. 1 생일'), isEmpty);
    final multiple = discover('내 생일 1.21. 2. 3. 친구 약속');
    expect(multiple.map((entry) => entry.title), ['내 생일', '친구 약속']);
  });

  test('Numeric quantities and numbered lists do not suggest appointments', () {
    final anchor = DateTime(2026, 12, 22);
    for (final text in [
      '원주율 3.14',
      '원주율은 3.14',
      '3.14 원주율',
      '버전 1.21',
      '평균 점수 9. 5점',
      '오늘 기온은 1.5도',
      '오늘 평균 점수 9.5점',
      '1. 21세기의 문학',
      '1. 21쪽 읽기',
      '2. 3가지 목표',
      '1.21배 성장',
      '2.5 kg',
      '성장률 3.14%',
    ]) {
      expect(discoverNoteSchedules('p', text, anchor), isEmpty, reason: text);
    }
    for (final text in [
      '1.21 점심 약속',
      '1.21 도서관',
      '1.21 배 타기',
      '1.21 원고 마감',
      '1.21 체중 측정',
      '1.21 치과',
      '내 생일 1.21',
    ]) {
      final entry = discoverNoteSchedules('p', text, anchor).single;
      expect(entry.date, '2027-01-21', reason: text);
    }
    final entries = discoverNoteSchedules('p', '버전 1.21. 2. 3. 친구 약속', anchor);
    expect(entries.single.title, '친구 약속');
  });

  test(
    'Confirmed anniversary fields round-trip and legacy birthdays keep their repetition',
    () {
      final legacy = NoteSchedule.fromJson({
        'id': 'p:old',
        'pageId': 'p',
        'title': '내 생일',
        'date': '2027-01-21',
        'modifiedAt': 1,
      });
      expect(legacy.displayKind, NoteScheduleKind.birthday);
      expect(legacy.yearly, isFalse);
      expect(legacy.occursOn(DateTime(2028, 1, 21)), isFalse);
      final annual = legacy.edited(
        title: legacy.title,
        date: legacy.date,
        minute: null,
        endDate: null,
        weekly: false,
        yearly: true,
        kind: NoteScheduleKind.birthday,
      );
      expect(NoteSchedule.fromJson(annual.toJson()).toJson(), annual.toJson());
      expect(annual.relinked('copy').yearly, isTrue);
      expect(annual.relinked('copy').displayKind, NoteScheduleKind.birthday);
      expect(mergeNoteSchedules([annual], []).single.yearly, isTrue);
      final ordinary = annual.edited(
        title: annual.title,
        date: annual.date,
        minute: null,
        endDate: null,
        weekly: false,
        yearly: false,
        kind: NoteScheduleKind.ordinary,
      );
      expect(
        NoteSchedule.fromJson(ordinary.toJson()).displayKind,
        NoteScheduleKind.ordinary,
      );
      expect(ordinary.occursOn(DateTime(2028, 1, 21)), isFalse);
      expect(legacy.sameAppointment(annual), isTrue);
    },
  );

  test(
    'Offline Korean holidays cover published years and additional decisions',
    () {
      expect(koreanPublicHolidays(DateTime(2024, 10, 1)), ['임시공휴일(국군의 날)']);
      expect(koreanPublicHolidays(DateTime(2025, 1, 27)), ['임시공휴일']);
      expect(koreanPublicHolidays(DateTime(2025, 5, 5)), ['어린이날', '부처님오신날']);
      expect(koreanPublicHolidays(DateTime(2025, 6, 3)), ['대통령선거']);
      expect(koreanPublicHolidays(DateTime(2026, 5, 1)), ['노동절']);
      expect(koreanPublicHolidays(DateTime(2026, 7, 17)), ['제헌절']);
      expect(koreanPublicHolidays(DateTime(2027, 2, 9)), ['대체공휴일(설날)']);
      expect(koreanPublicHolidays(DateTime(2027, 7, 19)), ['대체공휴일(제헌절)']);
      expect(koreanPublicHolidays(DateTime(2027, 1, 1)), ['신정']);
      expect(koreanPublicHolidays(DateTime(2027, 1, 3)), isEmpty);
      expect(koreanPublicHolidays(DateTime(2028, 1, 1)), isEmpty);
    },
  );

  test('Annual anniversary survives SQLite, backup, and relinking', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp(
      'writing-anniversary-test-',
    );
    addTearDown(() => dir.delete(recursive: true));
    Future<SqliteLibraryStore> open() => SqliteLibraryStore.open(
      '${dir.path}/anniversary.db',
      factory: databaseFactoryFfi,
    );
    final store = await open();
    final birthday = note.edited(
      text: '1월 21일 내 생일',
      base: 0,
      extent: 0,
      scroll: 0,
    );
    final data = library.copy(pages: [birthday]);
    await store.save(data);
    final controller = LibraryController(store, data);
    final candidate = pendingNoteSchedules(data, birthday).single;
    expect(await controller.saveNoteSchedules([candidate]), isTrue);
    controller.dispose();
    await store.close();
    final reopened = await open();
    addTearDown(reopened.close);
    final loaded = await reopened.load();
    final entry = loaded.noteSchedules.single;
    expect(entry.displayKind, NoteScheduleKind.birthday);
    expect(entry.yearly, isTrue);
    final backup = LibraryBackup.decode(
      LibraryBackup(loaded, DateTime(2026, 12, 21)).encode(),
    ).library;
    final restored = mergeBackup(library, backup);
    final restoredEntry = restored.noteSchedules.single;
    expect(restoredEntry.pageId, isNot(birthday.id));
    expect(restoredEntry.kind, NoteScheduleKind.birthday);
    expect(restoredEntry.yearly, isTrue);
    expect(restoredEntry.occursOn(DateTime(2028, 1, 21)), isTrue);
  });

  testWidgets(
    'Calendar shows holiday and personal badges, and yearly repetition can be edited',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final birthday = NoteSchedule(
        id: 'p:birthday',
        pageId: note.id,
        title: '내 생일',
        date: '2027-01-21',
      );
      final data = library.copy(noteSchedules: [birthday]);
      final store = MemoryStore()..data = data;
      final controller = LibraryController(store, data);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NoteCalendar(
              controller: controller,
              initialDate: DateTime(2027, 1, 1),
              onOpenPage: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final holiday = find.byKey(const ValueKey('calendar-2027-01-01'));
      final birthdayDate = find.byKey(const ValueKey('calendar-2027-01-21'));
      expect(
        find.descendant(of: holiday, matching: find.text('신정')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: birthdayDate, matching: find.text('생일')),
        findsOneWidget,
      );
      expect(find.text('공휴일'), findsWidgets);
      await tester.tap(birthdayDate);
      await tester.pumpAndSettle();
      final edit = find.byTooltip('내 생일 일정 수정');
      await tester.ensureVisible(edit);
      await tester.pumpAndSettle();
      await tester.tap(edit);
      await tester.pumpAndSettle();
      final yearly = find.byKey(const ValueKey('note-schedule-yearly'));
      expect(tester.widget<SwitchListTile>(yearly).value, isFalse);
      await tester.ensureVisible(yearly);
      await tester.tap(yearly);
      await tester.pumpAndSettle();
      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();
      expect(store.data.noteSchedules.single.yearly, isTrue);
      expect(
        store.data.noteSchedules.single.displayKind,
        NoteScheduleKind.birthday,
      );
      expect(
        store.data.noteSchedules.single.occursOn(DateTime(2028, 1, 21)),
        isTrue,
      );
      await tester.ensureVisible(edit);
      await tester.pumpAndSettle();
      await tester.tap(edit);
      await tester.pumpAndSettle();
      final kind = find.byKey(const ValueKey('note-schedule-kind'));
      await tester.ensureVisible(kind);
      await tester.pumpAndSettle();
      await tester.tap(kind);
      await tester.pumpAndSettle();
      await tester.tap(find.text('일반 일정').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();
      expect(store.data.noteSchedules.single.kind, NoteScheduleKind.ordinary);
      expect(store.data.noteSchedules.single.yearly, isTrue);
      expect(
        find.descendant(of: birthdayDate, matching: find.text('생일')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Holiday, anniversary, and record marks fit together at enlarged text size',
    (tester) async {
      tester.view.physicalSize = const Size(320, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final data = library.copy(
        pages: [note.withDetails(writtenOn: '2027-01-01')],
        noteSchedules: const [
          NoteSchedule(
            id: 'p:one',
            pageId: 'p',
            title: '우리 기념일',
            date: '2027-01-01',
            kind: NoteScheduleKind.personal,
            yearly: true,
          ),
          NoteSchedule(
            id: 'p:two',
            pageId: 'p',
            title: '약속',
            date: '2027-01-01',
            kind: NoteScheduleKind.ordinary,
          ),
        ],
      );
      final controller = LibraryController(MemoryStore()..data = data, data);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 690),
                textScaler: TextScaler.linear(1.6),
              ),
              child: NoteCalendar(
                controller: controller,
                initialDate: DateTime(2027, 1, 1),
                onOpenPage: (_, _) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final day = find.byKey(const ValueKey('calendar-2027-01-01'));
      expect(
        find.descendant(of: day, matching: find.text('신정')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: day, matching: find.byIcon(Icons.star_border)),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('우리 기념일'),
        180,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('calendar-scroll')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('우리 기념일'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('Recognizes a birthday without a time across the year boundary', () {
    final birthday = note
        .edited(text: '1월 21일 내 생일\n', base: 12, extent: 12, scroll: 0)
        .withDetails(writtenOn: '2026-12-21');
    final olderRecord = library.records.single.copy(source: '1월 20일 소설 속 약속');
    final data = library.copy(records: [olderRecord], pages: [birthday]);
    final appointment = pendingNoteSchedules(data, birthday).single;
    expect(appointment.title, '내 생일');
    expect(appointment.date, '2027-01-21');
    expect(appointment.minute, isNull);

    final copied = birthday.edited(
      text: '1월 20일 소설 속 약속\n1월 21일 내 생일\n',
      base: 0,
      extent: 0,
      scroll: 0,
    );
    expect(pendingNoteSchedules(data, copied).single.id, appointment.id);
    expect(
      pendingNoteSchedules(
        data,
        birthday.withDetails(guidedOriginalId: 'original'),
      ),
      isEmpty,
    );
  });

  test('Names before dates are recognized across free-writing boundaries', () {
    final birthday = note
        .edited(text: '내 생일 1월 21일', base: 11, extent: 11, scroll: 0)
        .withDetails(writtenOn: '2026-12-21');
    final plain = pendingNoteSchedules(library, birthday).single;
    expect(plain.title, '내 생일');
    expect(plain.date, '2027-01-21');
    expect(plain.yearly, isTrue);
    expect(plain.displayKind, NoteScheduleKind.birthday);
    final detached = birthday.withDetails(
      passages: [
        const PagePassage(id: 'link-detached', start: 0, attached: true),
      ],
    );
    expect(pendingNoteSchedules(library, detached).single.id, plain.id);
    const copied = '1월 20일 소설 속 약속';
    const first = '내 생일 1월 21일';
    const last = '2월 3일 여행 기념일';
    final mixed = birthday
        .edited(text: '$first\n$copied\n$last', base: 0, extent: 0, scroll: 0)
        .withDetails(
          passages: [
            PagePassage(
              id: 'link-source',
              start: first.length + 1,
              source: copied,
              attached: true,
            ),
            PagePassage(
              id: 'link-free',
              start: first.length + copied.length + 2,
              attached: true,
            ),
          ],
        );
    final found = pendingNoteSchedules(library, mixed);
    expect(found.map((entry) => entry.title), ['내 생일', '여행 기념일']);
    expect(found.first.id, plain.id);
    final onlySource = birthday.withDetails(
      passages: [
        const PagePassage(
          id: 'link-source',
          start: 0,
          source: first,
          attached: true,
        ),
      ],
    );
    expect(pendingNoteSchedules(library, onlySource), isEmpty);
  });

  test(
    'Recognizes ordinary Korean writing, memo forms, recurrence and date ranges',
    () {
      final entries = pendingNoteSchedules(library, note);
      expect(entries.map((e) => [e.title, e.date, e.minute]), [
        ['치과 예약', '2026-12-21', 600],
        ['친구와 약속', '2026-12-23', 840],
      ]);
      final more = discoverNoteSchedules(
        'm',
        '다음 주 금요일 저녁 약속\n매주 월요일 요가\n3일부터 5일까지 제주 여행\n23일 / 14시 / 치과\n다음에는 25일에 만나기로 했다.',
        DateTime(2026, 12, 20),
      );
      expect(more, hasLength(5));
      expect(more[0].date, '2026-12-25');
      expect(more[1].weekly, isTrue);
      expect(more[1].occursOn(DateTime(2026, 12, 28)), isTrue);
      expect(more[2].date, '2027-01-03');
      expect(more[2].endDate, '2027-01-05');
      expect(more[3].minute, 840);
      expect(more[3].title, '치과');
      expect(more[4].date, '2026-12-25');
      final photographed = note.withDetails(
        notebookPhoto: const NotebookPhoto(
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        ),
      );
      expect(pendingNoteSchedules(library, photographed), hasLength(2));
      expect(
        pendingNoteSchedules(
          library,
          note.withDetails(guidedOriginalId: 'quoted'),
        ),
        isEmpty,
      );
    },
  );

  test(
    'Sentence dates use the event before or after the date as the title',
    () {
      final anchor = DateTime(2026, 12, 23);
      final examples = {
        '태오의 첫 축구 시합은 1월 2일이다. 어떤 모습이든 기대된다.': '태오의 첫 축구 시합',
        '태오의 첫 축구 시합은 1월 2일입니다.': '태오의 첫 축구 시합',
        '1월 2일은 태오의 첫 축구 시합이다.': '태오의 첫 축구 시합',
        '1월 2일에 축구 시합이 열린다.': '축구 시합',
        '1월 2일에는 축구 시합이 있다.': '축구 시합',
        '1월 2일에는 축구 시합이 예정되어 있다.': '축구 시합',
        '1월 2일에 축구 시합이 잡혀 있다.': '축구 시합',
        '1월 2일에 치과에 간다.': '치과 방문',
        '1월 2일에 치과에 가기로 했다.': '치과 방문',
        '1월 2일에 친구와 만나기로 했다.': '친구와 만남',
        '2월 12일부터 15일까지 동계 훈련을 한다.': '동계 훈련',
        '2월 12일 ~ 15일 동계 훈련을 할 예정이다.': '동계 훈련',
        '동계 훈련은 2월 12일부터 15일까지이다.': '동계 훈련',
        '내 생일은 1월 21일이다.': '내 생일',
        '1월 2일 은하수 관측': '은하수 관측',
        '1월 2일 이다희 선생님 면담': '이다희 선생님 면담',
        '1월 2일 친구와 약속': '친구와 약속',
      };
      for (final example in examples.entries) {
        final entry = discoverNoteSchedules('p', example.key, anchor).single;
        expect(entry.title, example.value, reason: example.key);
      }
      final sentence = discoverNoteSchedules(
        'p',
        '태오의 첫 축구 시합은 1월 2일 오전 10시이다.',
        anchor,
      ).single;
      final memo = discoverNoteSchedules(
        'p',
        '1월 2일 오전 10시 태오의 첫 축구 시합',
        anchor,
      ).single;
      expect(sentence.id, memo.id);
      expect(
        discoverNoteSchedules(
          'p',
          '태오의 첫 축구 시합은 오전 10시 1월 2일이다.',
          anchor,
        ).single.id,
        memo.id,
      );
      final multiple = discoverNoteSchedules(
        'p',
        '첫 시합은 1월 2일이고, 다음 시합은 1월 5일이다.',
        anchor,
      );
      expect(multiple.map((entry) => [entry.title, entry.date]), [
        ['첫 시합', '2027-01-02'],
        ['다음 시합', '2027-01-05'],
      ]);
      expect(sentence.date, '2027-01-02');
      expect(sentence.minute, 600);
      final range = discoverNoteSchedules(
        'p',
        '동계 훈련은 2월 12일부터 15일까지이다.',
        anchor,
      ).single;
      expect(range.date, '2027-02-12');
      expect(range.endDate, '2027-02-15');
      expect(
        range.id,
        discoverNoteSchedules('p', '2월 12일 ~ 15일 동계 훈련', anchor).single.id,
      );
    },
  );

  test(
    'Date-only predicates, past events and non-event descriptions are excluded',
    () {
      final anchor = DateTime(2026, 12, 23);
      for (final text in [
        '1월 2일이다.',
        '날짜는 1월 2일이다.',
        '오늘은 1월 2일이다.',
        '1월 2일은 토요일이다.',
        '1월 5일에 축구를 했다.',
        '1월 5일에 시합이 열렸다.',
        '1월 2일 약속을 취소했다.',
        '1월 2일은 기분이 좋다.',
        '1월 2일을 기억한다.',
        '1월 2일인 것 같다.',
        '1월 2일에 시합이 없다.',
      ]) {
        expect(discoverNoteSchedules('p', text, anchor), isEmpty, reason: text);
      }
    },
  );

  test('Memo date-range symbols inherit the start month and calendar year', () {
    final anchor = DateTime(2026, 12, 22);
    final expected = discoverNoteSchedules(
      'p',
      '2월 12일부터 15일까지 동계 훈련',
      anchor,
    ).single;
    for (final mark in [
      '~',
      '～',
      '∼',
      '〜',
      '-',
      '‐',
      '‑',
      '‒',
      '–',
      '—',
      '−',
    ]) {
      for (final text in [
        '2월 12일 $mark 15일 : 동계 훈련',
        '2월 12일${mark}2월 15일 동계 훈련',
        '2월 12${mark}15일:동계 훈련',
        '2/12${mark}2/15 동계 훈련',
        '2.12. $mark 2.15. 동계 훈련',
        '동계 훈련 2월 12일 $mark 15일',
      ]) {
        final entry = discoverNoteSchedules('p', text, anchor).single;
        expect(entry.id, expected.id, reason: text);
        expect(entry.title, '동계 훈련', reason: text);
        expect(entry.date, '2027-02-12', reason: text);
        expect(entry.endDate, '2027-02-15', reason: text);
        expect(entry.minute, isNull, reason: text);
        expect(entry.occursOn(DateTime(2027, 2, 11)), isFalse);
        for (var day = 12; day <= 15; day++) {
          expect(entry.occursOn(DateTime(2027, 2, day)), isTrue);
        }
        expect(entry.occursOn(DateTime(2027, 2, 16)), isFalse);
      }
    }
    final entries = discoverNoteSchedules(
      'p',
      '1월 2일 : 10시 50분 체육관\n'
          '1월 18일 : 16시 연습\n'
          '1월 23일 : 10시 공원\n'
          '2월 12일 ~ 15일 : 동계 훈련',
      anchor,
    );
    expect(entries, hasLength(4));
    expect(entries.map((e) => e.date), [
      '2027-01-02',
      '2027-01-18',
      '2027-01-23',
      '2027-02-12',
    ]);
    expect(entries.map((e) => e.minute), [650, 960, 600, null]);
    expect(entries.last.id, expected.id);
    expect(NoteSchedule.fromJson(entries.last.toJson()).endDate, '2027-02-15');
  });

  test(
    'Ranges cross months and years without guessing ambiguous end dates',
    () {
      final anchor = DateTime(2026, 12, 22);
      for (final (text, start, end) in [
        ('2월 27일 ~ 3월 2일 여행', '2027-02-27', '2027-03-02'),
        ('12월 30일 – 1월 2일 여행', '2026-12-30', '2027-01-02'),
        ('2027-02-12 - 2027-02-15 훈련', '2027-02-12', '2027-02-15'),
        ('12월 30일부터 1월 2일까지 여행', '2026-12-30', '2027-01-02'),
        ('2월 12일에서 15일까지 훈련', '2027-02-12', '2027-02-15'),
        ('내일~모레 여행', '2026-12-23', '2026-12-24'),
        ('금요일~일요일 여행', '2026-12-25', '2026-12-27'),
      ]) {
        final entry = discoverNoteSchedules('p', text, anchor).single;
        expect(entry.date, start, reason: text);
        expect(entry.endDate, end, reason: text);
        expect(entry.yearly, isFalse);
        expect(entry.weekly, isFalse);
      }
      for (final text in [
        '2월 15일 ~ 12일 훈련',
        '2월 15일 ~ 2월 12일 훈련',
        '2027년 2월 12일 ~ 2026년 2월 15일 훈련',
        '2월 12일 ~ 30일 훈련',
        '2월 31일 ~ 3월 2일 훈련',
        '온도 2.12~2.15도',
        '버전 1.21~2.12 업데이트',
        '2.12 ~ 2.15 kg',
      ]) {
        expect(discoverNoteSchedules('p', text, anchor), isEmpty, reason: text);
      }
      final separate = discoverNoteSchedules(
        'p',
        '2월 12일 회의 / 2월 15일 산책',
        anchor,
      );
      expect(separate.map((e) => e.endDate), [null, null]);
      expect(separate.map((e) => e.date), ['2027-02-12', '2027-02-15']);
    },
  );

  test('Entries survive disk, backup collisions and sync deletion', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('writing-calendar-test-');
    addTearDown(() => dir.delete(recursive: true));
    Future<SqliteLibraryStore> open() => SqliteLibraryStore.open(
      '${dir.path}/calendar.db',
      factory: databaseFactoryFfi,
    );
    final store = await open();
    await store.save(library);
    final controller = LibraryController(store, library);
    final entry = pendingNoteSchedules(library, note).first;
    expect(await controller.saveNoteSchedules([entry]), isTrue);
    final saved = controller.library.noteSchedules.single;
    controller.dispose();
    await store.close();
    final reopened = await open();
    addTearDown(reopened.close);
    final loaded = await reopened.load();
    expect(loaded.noteSchedules.single.toJson(), saved.toJson());
    expect(loaded.pages.single.text, note.text);
    final backup = LibraryBackup.decode(
      LibraryBackup(loaded, DateTime(2026, 12, 20)).encode(),
    ).library;
    final edited = library.copy(
      pages: [note.edited(text: '다른 글', base: 0, extent: 0, scroll: 0)],
    );
    final restored = mergeBackup(edited, backup);
    final restoredEntry = restored.noteSchedules.single;
    expect(restoredEntry.pageId, isNot('p'));
    expect(
      restored.pages.singleWhere((p) => p.id == restoredEntry.pageId).text,
      note.text,
    );
    expect(mergeBackup(restored, backup).noteSchedules, hasLength(1));
    final deleted = saved.edited(
      title: saved.title,
      date: saved.date,
      minute: saved.minute,
      endDate: null,
      weekly: false,
      deleted: true,
      modifiedAt: saved.modifiedAt + 1,
    );
    final merged = mergeNoteSchedules([deleted], [saved]);
    expect(merged.single.deleted, isTrue);
    expect(
      pendingNoteSchedules(loaded.copy(noteSchedules: merged), note),
      hasLength(1),
    );
  });

  testWidgets('Editing a note lets the user update its saved appointment', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = pendingNoteSchedules(library, note).first;
    final edited = note.edited(
      text: '내일 오전 11시 치과 예약.',
      base: 0,
      extent: 0,
      scroll: 0,
    );
    final data = library.copy(pages: [edited], noteSchedules: [original]);
    final store = MemoryStore()..data = data;
    final controller = LibraryController(store, data);
    addTearDown(controller.dispose);
    final candidates = pendingNoteSchedules(data, edited);
    expect(candidates.single.minute, 660);
    expect(controller.library.noteSchedules.single.minute, 600);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NoteScheduleReview(
            controller: controller,
            pageId: note.id,
            entries: candidates,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('이미 담은 일정'), findsOneWidget);
    expect(find.text('새로 발견한 일정'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    await tester.tap(find.byTooltip('담은 치과 예약 수정'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(2), '11:00');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(store.data.noteSchedules.single.id, original.id);
    expect(store.data.noteSchedules.single.minute, 660);
    expect(pendingNoteSchedules(store.data, edited), isEmpty);
    expect(find.text('새로 담을 일정이 없어요.'), findsOneWidget);
    expect(store.data.pages.single.text, edited.text);

    await tester.tap(find.byTooltip('담은 치과 예약 수정'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('일정 삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    expect(store.data.noteSchedules.every((entry) => entry.deleted), isTrue);
    expect(
      store.data.noteSchedules.map((entry) => entry.id),
      containsAll([original.id, candidates.single.id]),
    );
    expect(pendingNoteSchedules(store.data, edited), isEmpty);
    expect(store.data.pages.single.text, edited.text);
  });

  testWidgets(
    'Trashed notes hide linked schedules, restoration returns them, and purging removes them',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final entry = pendingNoteSchedules(library, note).first;
      final data = library.copy(noteSchedules: [entry]);
      final store = MemoryStore()..data = data;
      final controller = LibraryController(store, data);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NoteCalendar(
              controller: controller,
              initialDate: DateTime(2026, 12, 21),
              onOpenPage: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('치과 예약'), findsOneWidget);
      expect(await controller.trashPage(note), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('치과 예약'), findsNothing);
      expect(store.data.noteSchedules.single.id, entry.id);
      expect(
        await controller.changeTrashedPage(note.id, restore: true),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(find.text('치과 예약'), findsOneWidget);
      expect(await controller.trashPage(store.data.pages.single), isTrue);
      expect(
        await controller.changeTrashedPage(note.id, restore: false),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(find.text('치과 예약'), findsNothing);
      expect(store.data.noteSchedules, isEmpty);
    },
  );

  testWidgets('A photo-only personal note is shown on its recorded day', (
    tester,
  ) async {
    final photoPage = note
        .edited(text: '', base: 0, extent: 0, scroll: 0)
        .withDetails(
          notebookPhoto: const NotebookPhoto(
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          ),
        );
    final photoLibrary = library.copy(pages: [photoPage]);
    final store = MemoryStore()..data = photoLibrary;
    final controller = LibraryController(store, photoLibrary);
    addTearDown(controller.dispose);
    String? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NoteCalendar(
            controller: controller,
            initialDate: DateTime(2026, 12, 20),
            onOpenPage: (_, id) => opened = id,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('사진 기록'),
      100,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('calendar-scroll')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('사진 기록'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('사진 기록'));
    expect(opened, 'p');
  });

  testWidgets(
    'Wall calendar sheet follows a horizontal drag and keeps date records',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore()..data = library;
      final controller = LibraryController(store, library);
      addTearDown(controller.dispose);
      String? opened;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NoteCalendar(
              controller: controller,
              initialDate: DateTime(2026, 12, 20),
              onOpenPage: (_, id) => opened = id,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final sheet = find.byKey(const ValueKey('calendar-turn-edge'));
      final bottom = tester.getBottomLeft(sheet) + const Offset(140, -18);
      final drag = await tester.startGesture(bottom);
      await drag.moveBy(const Offset(-20, 0));
      await drag.moveBy(const Offset(-110, 0));
      await tester.pump();
      expect(find.text('2027년'), findsOneWidget);
      expect(find.text('12월 20일 일요일'), findsOneWidget);
      await drag.up();
      await tester.pumpAndSettle();
      expect(find.text('1월 1일 금요일'), findsOneWidget);
      expect(find.byKey(const ValueKey('calendar-2027-01-31')), findsOneWidget);

      await tester.dragFrom(bottom, const Offset(125, 0));
      await tester.pumpAndSettle();
      expect(find.text('12월 1일 화요일'), findsOneWidget);
      final cancel = await tester.startGesture(bottom);
      await cancel.moveBy(const Offset(-20, 0));
      await cancel.moveBy(const Offset(-100, 0));
      await tester.pump();
      await cancel.cancel();
      await tester.pumpAndSettle();
      expect(find.text('12월 1일 화요일'), findsOneWidget);
      expect(find.text('2027년'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('calendar-2026-12-20')));
      await tester.pumpAndSettle();
      expect(find.text('12월 20일 일요일'), findsOneWidget);
      await tester.ensureVisible(find.text(note.text));
      await tester.tap(find.text(note.text));
      expect(opened, 'p');
      expect(store.data.pages.single.text, note.text);
      await tester.tap(find.byTooltip('다음 달'));
      await tester.pumpAndSettle();
      expect(find.text('1월 1일 금요일'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Short large-text calendar scrolls vertically and turns horizontally with reduced motion',
    (tester) async {
      tester.view.physicalSize = const Size(320, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore()..data = library;
      final controller = LibraryController(store, library);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 690),
                textScaler: TextScaler.linear(1.6),
                disableAnimations: true,
              ),
              child: NoteCalendar(
                controller: controller,
                initialDate: DateTime(2026, 12, 20),
                onOpenPage: (_, _) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scroll = find.descendant(
        of: find.byKey(const ValueKey('calendar-scroll')),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scroll).position;
      // A vertical swipe starting directly on the calendar scrolls the list.
      await tester.dragFrom(const Offset(210, 380), const Offset(0, -150));
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(0));
      expect(find.byKey(const ValueKey('calendar-2026-12-31')), findsOneWidget);
      await tester.dragFrom(const Offset(210, 300), const Offset(-100, 0));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('calendar-2027-01-31')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Vertical scroll from a regular size calendar never changes the month',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final data = library.copy(
        pages: [
          note,
          for (var i = 2; i < 13; i++)
            WritingPage(
              id: 'p$i',
              recordId: 'r',
              number: i,
              writtenOn: '2026-12-20',
              text: '기록 $i',
            ),
        ],
      );
      final store = MemoryStore()..data = data;
      final controller = LibraryController(store, data);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NoteCalendar(
              controller: controller,
              initialDate: DateTime(2026, 12, 20),
              onOpenPage: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scroll = find.descendant(
        of: find.byKey(const ValueKey('calendar-scroll')),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scroll).position;
      await tester.dragFrom(const Offset(210, 380), const Offset(0, -160));
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(0));
      expect(find.byKey(const ValueKey('calendar-2026-12-31')), findsOneWidget);
      expect(find.byKey(const ValueKey('calendar-2027-01-01')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Note review saves, opens calendar, returns to source and shelf',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryStore()..data = library;
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      expect(store.data.noteSchedules, isEmpty);
      await tester.tap(find.byKey(const ValueKey('review-note-schedules')));
      await tester.pumpAndSettle();
      expect(find.text('발견한 일정'), findsOneWidget);
      expect(store.data.noteSchedules, isEmpty);
      await tester.tap(find.text('달력에 담기'));
      await tester.pumpAndSettle();
      expect(store.data.noteSchedules, hasLength(2));
      expect(find.text('달력'), findsOneWidget);
      expect(find.text('치과 예약'), findsOneWidget);
      await tester.tap(find.byTooltip('치과 예약 일정 수정'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '치과 진료');
      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();
      expect(find.text('치과 진료'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('calendar-2026-12-23')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('친구와 약속 일정 수정'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('일정 삭제'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('삭제'));
      await tester.pumpAndSettle();
      expect(
        store.data.noteSchedules.where((entry) => entry.deleted),
        hasLength(1),
      );
      expect(find.text('친구와 약속'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('calendar-2026-12-21')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('치과 진료'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('page-text')), findsOneWidget);
      expect(store.data.activePageId, 'p');
      expect(store.data.pages.single.text, note.text);
      expect(find.text('담은 일정 1개'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('review-note-schedules')));
      await tester.pumpAndSettle();
      expect(find.text('담은 일정'), findsOneWidget);
      expect(find.text('치과 진료'), findsOneWidget);
      expect(find.byTooltip('담은 치과 진료 수정'), findsOneWidget);
      expect(find.text('달력에 담기'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-note-calendar')));
      await tester.pumpAndSettle();
      expect(find.text('달력'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
