import 'dart:convert';
import 'package:crypto/crypto.dart';

enum NoteScheduleKind {
  ordinary('일반 일정'),
  birthday('생일'),
  wedding('결혼기념일'),
  meeting('만난 날'),
  education('입학·졸업'),
  career('입사·퇴직'),
  family('가족 기념일'),
  travel('여행 기념일'),
  memorial('추모일'),
  personal('나만의 기념일');

  const NoteScheduleKind(this.label);
  final String label;
}

/// Suggest a kind only from explicit wording. The user may change it when
/// reviewing the discovered appointment.
NoteScheduleKind classifyNoteSchedule(String title) {
  if (RegExp(r'(생일|생신|기념일)\s*(선물|준비)').hasMatch(title)) {
    return NoteScheduleKind.ordinary;
  }
  if (RegExp(r'생일|생신|탄생일').hasMatch(title)) {
    return NoteScheduleKind.birthday;
  }
  if (RegExp(r'결혼\s*(?:기념일|\d+\s*주년|한\s*날)|혼인\s*기념일').hasMatch(title)) {
    return NoteScheduleKind.wedding;
  }
  if (RegExp(
    r'만난\s*날|만남\s*기념일|사귄\s*날|(?:만난|사귄)\s*지\s*\d+\s*일',
  ).hasMatch(title)) {
    return NoteScheduleKind.meeting;
  }
  if (RegExp(
    r'입학식|졸업식|(?:입학|졸업)\s*(?:기념일|한\s*날)|(?:^|\s)(?:입학|졸업)$',
  ).hasMatch(title)) {
    return NoteScheduleKind.education;
  }
  if (RegExp(
    r'입사일|퇴직일|퇴임식|(?:입사|퇴직|퇴임)\s*(?:기념일|한\s*날)|(?:^|\s)(?:입사|퇴직|퇴임)$',
  ).hasMatch(title)) {
    return NoteScheduleKind.career;
  }
  if (RegExp(r'(?:가족|부모님|어머니|아버지)\s*기념일').hasMatch(title)) {
    return NoteScheduleKind.family;
  }
  if (RegExp(r'여행\s*기념일|여행\s*떠난\s*날').hasMatch(title)) {
    return NoteScheduleKind.travel;
  }
  if (RegExp(r'추모일|제삿날|(?:^|\s)기일(?:$|\s|[.!])').hasMatch(title)) {
    return NoteScheduleKind.memorial;
  }
  if (RegExp(r'기념일|특별한\s*날|\d+\s*주년').hasMatch(title)) {
    return NoteScheduleKind.personal;
  }
  return NoteScheduleKind.ordinary;
}

/// A calendar entry is independent of later edits to its originating note.
/// Deleted entries keep their identity so the same sentence is not suggested
/// repeatedly and a synchronized deletion cannot resurrect an old entry.
class NoteSchedule {
  const NoteSchedule({
    required this.id,
    required this.pageId,
    required this.title,
    required this.date,
    this.minute,
    this.endDate,
    this.weekly = false,
    this.yearly = false,
    this.kind,
    this.deleted = false,
    this.modifiedAt = 0,
  });
  final String id, pageId, title, date;
  final int? minute;
  final String? endDate;
  final bool weekly, yearly, deleted;
  final NoteScheduleKind? kind;
  final int modifiedAt;

  // Existing notes gain a visual badge without changing saved dates/repetition.
  NoteScheduleKind get displayKind => kind ?? classifyNoteSchedule(title);

  bool sameAppointment(NoteSchedule other) =>
      pageId == other.pageId &&
      title == other.title &&
      date == other.date &&
      minute == other.minute &&
      endDate == other.endDate &&
      weekly == other.weekly;

  NoteSchedule edited({
    required String title,
    required String date,
    required int? minute,
    required String? endDate,
    required bool weekly,
    bool? yearly,
    NoteScheduleKind? kind,
    bool deleted = false,
    int? modifiedAt,
  }) => NoteSchedule(
    id: id,
    pageId: pageId,
    title: title,
    date: date,
    minute: minute,
    endDate: endDate,
    weekly: weekly,
    yearly: yearly ?? this.yearly,
    kind: kind ?? this.kind,
    deleted: deleted,
    modifiedAt: modifiedAt ?? this.modifiedAt,
  );

  NoteSchedule relinked(String newPageId) => NoteSchedule(
    id: '$newPageId:${id.split(':').last}',
    pageId: newPageId,
    title: title,
    date: date,
    minute: minute,
    endDate: endDate,
    weekly: weekly,
    yearly: yearly,
    kind: kind,
    deleted: deleted,
    modifiedAt: modifiedAt,
  );

  bool occursOn(DateTime day) {
    final key = scheduleDate(day);
    if (deleted || key.compareTo(date) < 0) return false;
    if (weekly) return day.weekday == DateTime.parse(date).weekday;
    if (yearly) {
      final start = DateTime.parse(date);
      return day.month == start.month && day.day == start.day;
    }
    return key.compareTo(endDate ?? date) <= 0;
  }

  DateTime calendarDate(DateTime today) {
    final start = DateTime.parse(date);
    if (!yearly || !start.isBefore(today)) return start;
    final day = DateTime(today.year, today.month, today.day);
    return _nextMonthDay(day, start.month, start.day) ?? start;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'pageId': pageId,
    if (!deleted) 'title': title,
    if (!deleted) 'date': date,
    if (!deleted && minute != null) 'minute': minute,
    if (!deleted && endDate != null) 'endDate': endDate,
    if (!deleted && weekly) 'weekly': true,
    if (!deleted && yearly) 'yearly': true,
    if (!deleted && kind != null) 'kind': kind!.name,
    if (deleted) 'deleted': true,
    'modifiedAt': modifiedAt,
  };
  factory NoteSchedule.fromJson(Map<String, dynamic> json) {
    final rawKind = json['kind'];
    final kind = NoteScheduleKind.values
        .where((value) => value.name == rawKind)
        .firstOrNull;
    if (rawKind != null && kind == null) {
      throw const FormatException('일정 종류가 올바르지 않습니다.');
    }
    final entry = NoteSchedule(
      id: json['id'] as String,
      pageId: json['pageId'] as String,
      title: json['title'] as String? ?? '',
      date: json['date'] as String? ?? '',
      minute: json['minute'] as int?,
      endDate: json['endDate'] as String?,
      weekly: json['weekly'] == true,
      yearly: json['yearly'] == true,
      kind: kind,
      deleted: json['deleted'] == true,
      modifiedAt: json['modifiedAt'] as int? ?? 0,
    );
    if (!entry.isValid) {
      throw const FormatException('일정 형식이 올바르지 않습니다.');
    }
    return entry;
  }
  bool get isValid =>
      id.isNotEmpty &&
      pageId.isNotEmpty &&
      id.length <= 350 &&
      pageId.length <= 250 &&
      modifiedAt >= 0 &&
      (deleted ||
          (title.trim().isNotEmpty &&
              title.length <= 5000 &&
              validScheduleDate(date) &&
              !(yearly && (weekly || endDate != null)) &&
              (minute == null || (minute! >= 0 && minute! < 1440)) &&
              (endDate == null ||
                  (validScheduleDate(endDate!) &&
                      endDate!.compareTo(date) >= 0))));

  static List<NoteSchedule> read(Object? value) => (value as List? ?? [])
      .map((item) => NoteSchedule.fromJson(item as Map<String, dynamic>))
      .toList();
}

String scheduleDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
bool validScheduleDate(String value) {
  final date = DateTime.tryParse(value);
  return date != null && scheduleDate(date) == value;
}

List<NoteSchedule> mergeNoteSchedules(
  List<NoteSchedule> local,
  List<NoteSchedule> remote,
) {
  final entries = {for (final entry in remote) entry.id: entry};
  for (final entry in local) {
    final other = entries[entry.id];
    if (other == null ||
        entry.modifiedAt > other.modifiedAt ||
        (entry.modifiedAt == other.modifiedAt &&
            entry.deleted &&
            !other.deleted)) {
      entries[entry.id] = entry;
    }
  }
  return entries.values.toList()..sort((a, b) => a.id.compareTo(b.id));
}

final _datePattern = RegExp(
  r'(?:(\d{4})년\s*)?(\d{1,2})월\s*(\d{1,2})일|'
  r'(?<!\d)(\d{4})\s*[-./．／]\s*(\d{1,2})\s*[-./．／]\s*(\d{1,2})(?!\d)|'
  r'(?<!\d)(\d{1,2})\s*[./．／]\s*(\d{1,2})(?!\d)|'
  r'((?:다음\s*주|이번\s*주|매주)\s*)?([월화수목금토일])요일|(오늘|내일|모레)|(?<!\d)(\d{1,2})일',
);
final _timePattern = RegExp(
  r'(오전|오후|아침|저녁|밤)?\s*(\d{1,2})(?:\s*시(?:\s*(\d{1,2})\s*분|\s*(반))?|:(\d{2}))',
);
final _past = RegExp(
  r'(만났다|다녀왔다|했었다|있었다|갔다|끝났다|마쳤다|썼다|읽었다|먹었다|했다|봤다|보았다|취소[됐되]|취소했다)\s*[.!。]?$',
);
bool _isPast(String text) =>
    _past.hasMatch(text) && !RegExp(r'(기로\s*했다|예약|약속|예정)').hasMatch(text);

final _separator = RegExp(r'[\r\n;。!?]+');
final _periodSeparator = RegExp(r'[.．]\s+');

// Month/day notation is also used for decimals and numbered lists. A unit
// immediately after the number or an explicit quantity label makes it a value.
final _numericValueLabel = RegExp(
  r'(?:^|[\s(])(?:원주율|버전|version|ver\.?|(?:평균\s*)?점수|평균|기온|온도|체중|몸무게|키|거리|길이|높이|비율|가격|수치)'
  r'(?:은|는|이|가)?\s*[:=]?\s*$',
  caseSensitive: false,
);
final _attachedNumericUnit = RegExp(
  r'^(?:세기|가지|페이지|쪽|점|배|도|원|그램|킬로그램|미터|퍼센트)'
  r'(?=$|[\s.,!?은는이가을를의에로만과와])',
);
final _numericSymbolUnit = RegExp(
  r'^\s*(?:[%％°℃℉]|(?:kg|g|km|cm|mm|m|ml|l|kcal|gb|mb|hz)(?![a-z]))',
  caseSensitive: false,
);

bool _isNumericValue(String line, RegExpMatch match) {
  if (match[5] == null && match[7] == null) return false;
  final before = line.substring(0, match.start);
  final after = line.substring(match.end);
  final afterLabel = after.replaceFirst(RegExp(r'^[.．]'), '').trim();
  return _numericValueLabel.hasMatch(before) ||
      _numericValueLabel.firstMatch(afterLabel)?.start == 0 ||
      _attachedNumericUnit.hasMatch(after) ||
      _numericSymbolUnit.hasMatch(after);
}

Iterable<String> _scheduleSentences(String text) sync* {
  for (final segment in text.split(_separator)) {
    final numericDates = _datePattern
        .allMatches(segment)
        .where((match) => match[5] != null || match[7] != null)
        .toList();
    var start = 0;
    for (final separator in _periodSeparator.allMatches(segment)) {
      // Preserve internal date separators and a conventional final dot when
      // the date introduces the memo (e.g. 1. 21. 생일).
      final datePeriod = numericDates.any(
        (date) =>
            date.start <= separator.start &&
            (separator.start < date.end ||
                (separator.start == date.end &&
                    date.start >= start &&
                    segment.substring(start, date.start).trim().isEmpty)),
      );
      if (datePeriod) continue;
      yield segment.substring(start, separator.start);
      start = separator.end;
    }
    yield segment.substring(start);
  }
}

DateTime? _exactDate(int year, int month, int day) {
  final date = DateTime(year, month, day);
  return date.year == year && date.month == month && date.day == day
      ? date
      : null;
}

DateTime? _nextMonthDay(DateTime anchor, int month, int day) {
  // A leap-day anniversary may need to skip several non-leap years.
  for (var year = anchor.year; year <= anchor.year + 8; year++) {
    final date = _exactDate(year, month, day);
    if (date != null && !date.isBefore(anchor)) return date;
  }
  return null;
}

/// Deterministic on-device recognition. Dates are relative to when the page
/// was written, never the day it happens to be reopened.
List<NoteSchedule> discoverNoteSchedules(
  String pageId,
  String text,
  DateTime anchor,
) {
  final result = <String, NoteSchedule>{};
  anchor = DateTime(anchor.year, anchor.month, anchor.day);
  for (final raw in _scheduleSentences(text)) {
    final line = raw.trim();
    if (line.isEmpty ||
        _isPast(line) ||
        line.startsWith('“') ||
        line.startsWith('"') ||
        line.contains('음력')) {
      continue;
    }
    final matches = _datePattern.allMatches(line).toList();
    final values = matches
        .where((match) => _isNumericValue(line, match))
        .toSet();
    for (var i = 0; i < matches.length; i++) {
      final match = matches[i];
      if (values.contains(match)) continue;
      final start = match.start;
      final end = i + 1 < matches.length ? matches[i + 1].start : line.length;
      final prefix = i == 0 ? line.substring(0, start).trim() : '';
      var detail = line.substring(match.end, end).trim();
      // A relative date in a quantity statement (e.g. 오늘 기온은 1.5도)
      // should not independently produce an appointment with the label.
      if (match[11] != null &&
          i + 1 < matches.length &&
          values.contains(matches[i + 1]) &&
          _numericValueLabel.firstMatch(detail)?.start == 0) {
        continue;
      }
      if (match[5] != null || match[7] != null) {
        detail = detail.replaceFirst(RegExp(r'^[.．]'), '').trimLeft();
      }
      if (RegExp(r'^(동안|전[에 ]|후[에 ])').hasMatch(detail)) continue;
      DateTime? date;
      DateTime? endDate;
      var weekly = false;
      if (match[2] != null || match[5] != null || match[7] != null) {
        final y = int.tryParse(match[1] ?? match[4] ?? '');
        final m = int.parse((match[2] ?? match[5] ?? match[7])!);
        final d = int.parse((match[3] ?? match[6] ?? match[8])!);
        date = y == null ? _nextMonthDay(anchor, m, d) : _exactDate(y, m, d);
      } else if (match[10] != null) {
        final day = '월화수목금토일'.indexOf(match[10]!) + 1;
        final qualifier = (match[9] ?? '').replaceAll(' ', '');
        weekly = qualifier == '매주';
        if (qualifier == '다음주' || qualifier == '이번주') {
          date = anchor.add(
            Duration(days: day - anchor.weekday + (qualifier == '다음주' ? 7 : 0)),
          );
        } else {
          date = anchor.add(Duration(days: (day - anchor.weekday + 7) % 7));
        }
      } else if (match[11] != null) {
        date = anchor.add(
          Duration(days: {'오늘': 0, '내일': 1, '모레': 2}[match[11]]!),
        );
      } else if (match[12] != null) {
        final day = int.parse(match[12]!);
        date = _exactDate(anchor.year, anchor.month, day);
        if (date != null && date.isBefore(anchor)) {
          final next = DateTime(anchor.year, anchor.month + 1);
          date = _exactDate(next.year, next.month, day);
        }
      }
      if (date == null) continue;
      if (i + 1 < matches.length && detail.trim() == '부터') {
        final next = matches[i + 1];
        final after = line.substring(
          next.end,
          i + 2 < matches.length ? matches[i + 2].start : line.length,
        );
        if (next[12] != null && after.trimLeft().startsWith('까지')) {
          endDate = _exactDate(date.year, date.month, int.parse(next[12]!));
          if (endDate == null || endDate.isBefore(date)) continue;
          detail = after.trimLeft().substring(2).trim();
          i++;
        }
      }
      int? minute;
      final time = _timePattern.firstMatch(detail);
      if (time != null) {
        var hour = int.parse(time[2]!);
        final min = time[4] == null
            ? int.tryParse(time[3] ?? time[5] ?? '0')!
            : 30;
        final pm = ['오후', '저녁', '밤'].contains(time[1]);
        if (time[1] != null && hour >= 1 && hour <= 12) {
          hour = hour % 12 + (pm ? 12 : 0);
        }
        if (hour < 24 && min < 60) minute = hour * 60 + min;
        detail =
            '${detail.substring(0, time.start)} ${detail.substring(time.end)}';
      }
      final title = detail
          .replaceAll(RegExp(r'^[\s,/·:\-]*(?:에|까지)?\s+|[\s,./·:\-]+$'), '')
          .trim();
      final name = title.isEmpty ? prefix : title;
      if (name.isEmpty ||
          name.length > 5000 ||
          !RegExp(r'[가-힣A-Za-z]').hasMatch(name) ||
          _isPast(name)) {
        continue;
      }
      final key = scheduleDate(date);
      final normalized = name.replaceAll(RegExp(r'\s+'), ' ').trim();
      final kind = classifyNoteSchedule(normalized);
      final yearly =
          !weekly &&
          endDate == null &&
          (RegExp(r'매년|해마다').hasMatch('$prefix $detail') ||
              (kind == NoteScheduleKind.birthday &&
                  !RegExp(r'파티|모임|선물|준비').hasMatch(normalized)) ||
              kind == NoteScheduleKind.wedding ||
              kind == NoteScheduleKind.memorial ||
              (kind == NoteScheduleKind.meeting &&
                  !RegExp(r'\d+\s*일').hasMatch(normalized)) ||
              normalized.contains('기념일'));
      if (date.isBefore(anchor) && !yearly) continue;
      final id = sha256
          .convert(
            utf8.encode(
              '$key|$minute|$normalized|$weekly|${endDate == null ? '' : scheduleDate(endDate)}',
            ),
          )
          .toString();
      final entryId = '$pageId:$id';
      result[entryId] = NoteSchedule(
        id: entryId,
        pageId: pageId,
        title: normalized,
        date: key,
        minute: minute,
        endDate: endDate == null ? null : scheduleDate(endDate),
        weekly: weekly,
        yearly: yearly,
        kind: kind,
      );
    }
  }
  return result.values.toList();
}
