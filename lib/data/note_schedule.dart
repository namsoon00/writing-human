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
  r'(만났다|다녀왔다|했었다|있었다|갔다|끝났다|마쳤다|썼다|읽었다|먹었다|했다|봤다|보았다|열렸다|치렀다|이었다|였다)\s*[.!。]?$',
);
final _cancelled = RegExp(
  r'(취소했다|취소됐다|취소되었다|취소되다|취소한다|없다|없어졌다|안\s*간다|가지\s*않는다|하지\s*않는다)\s*[.!。]?$',
);
bool _isPast(String text) =>
    _past.hasMatch(text) && !RegExp(r'(기로\s*했다|예약|약속|예정)').hasMatch(text);

// A date may be the predicate of a sentence ("첫 시합은 1월 2일이다")
// or introduce the event ("1월 2일에 첫 시합이 있다"). Keep compact memo
// titles as written and only remove recognizable grammatical endings.
final _dateParticle = RegExp(r'^(?:에는|에도|에|은|는|이|가|을|를|의|까지)(?=\s|$)\s*');
final _predicateOnly = RegExp(
  r'^(?:이다|입니다|이에요|예요|이야|일이다|일정이다|예정이다|있다|있습니다|있어요|열린다|열립니다|열려요|진행된다|진행됩니다|한다|합니다|할\s*예정이다|할\s*예정입니다|간다|갑니다|갈\s*예정이다)$',
);
final _subjectPredicate = RegExp(
  r'[은는이가]\s+(?:있다|있습니다|있어요|열린다|열립니다|열려요|진행된다|진행됩니다|예정이다|예정입니다|예정되어\s*있다|예정돼\s*있다|잡혀\s*있다)$',
);
final _actionPredicate = RegExp(
  r'[을를]\s+(?:한다|합니다|해요|할\s*예정이다|할\s*예정입니다|하기로\s*했다|하기로\s*했어요|해야\s*한다)$',
);
final _copula = RegExp(r'(?:이다|입니다|이에요|예요)$');
final _visitPredicate = RegExp(r'에\s+(?:간다|갑니다|가요|갈\s*예정이다|가기로\s*했다|가야\s*한다)$');
final _meetingPredicate = RegExp(r'(?:^|\s)(?:만난다|만나요|만나기로\s*했다|만날\s*예정이다)$');
final _nonEventTitle = RegExp(
  r'^(?:이다|입니다|이에요|예요|은|는|이|가|에|에는|에도|일|날|날짜|일자|시간|그날|오늘|내일|모레|(?:[월화수목금토일])요일|일정|예정)$',
);
final _descriptiveSentence = RegExp(
  r'(?:날씨|기온|기분|마음|생각)[은는이가]\s+.+(?:다|요)$|'
  r'(?:기대된다|좋겠다|것\s*같다|어떤\s*날일까|기억한다|기억이\s*난다|떠올린다)$',
);

String _trimScheduleTitle(String text) =>
    text.replaceAll(RegExp(r'^[\s,/·:：\-]+|[\s,./·:：\-]+$'), '').trim();

String? _scheduleTitle(String prefix, String detail) {
  final after = _trimScheduleTitle(detail).replaceFirst(_dateParticle, '');
  final before = _trimScheduleTitle(prefix);
  if (_cancelled.hasMatch(after) || _descriptiveSentence.hasMatch(after)) {
    return null;
  }
  String name;
  if (after.isEmpty) {
    name = before;
  } else if (_predicateOnly.hasMatch(after)) {
    // The subject before the date is the event name. Remove its case marker
    // only in this sentence form; a memo title may legitimately end in 은/이.
    name = before.replaceFirst(RegExp(r'[은는이가]$'), '');
  } else if (_visitPredicate.hasMatch(after)) {
    name = '${after.replaceFirst(_visitPredicate, '')} 방문';
  } else if (_meetingPredicate.hasMatch(after)) {
    final subject = after.replaceFirst(_meetingPredicate, '').trim();
    name = subject.isEmpty ? '약속' : '$subject 만남';
  } else {
    name = after
        .replaceFirst(_subjectPredicate, '')
        .replaceFirst(_actionPredicate, '')
        .replaceFirst(_copula, '')
        .trim();
  }
  final normalized = _trimScheduleTitle(name);
  return normalized.isEmpty || _nonEventTitle.hasMatch(normalized)
      ? null
      : normalized;
}

final _dateCopulaConjunction = RegExp(
  '(?:${_datePattern.pattern})(?:이고|이며)(?:[,，]\\s*|\\s+)',
);
final _copulaConjunctionEnding = RegExp(r'(?:이고|이며)(?:[,，]\s*|\s+)$');
final _separator = RegExp(r'[\r\n;。!?]+');
final _periodSeparator = RegExp(r'[.．]\s+');
const _rangeMarks = '~～∼〜‐‑‒–—−-';
final _rangeSymbol = RegExp('^[$_rangeMarks]+\$');
final _rangeWord = RegExp(r'^(?:부터|에서)$');
final _compactRangeStart = RegExp(
  r'(?:\d{4}년\s*)?\d{1,2}월\s*\d{1,2}(?=\s*['
  '$_rangeMarks'
  r']+\s*\d{1,2}일)',
);

String _dateSuffix(String detail, RegExpMatch match) =>
    (match[5] != null || match[7] != null)
    ? detail.replaceFirst(RegExp(r'^[.．]'), '').trimLeft()
    : detail;

bool _isRangeLink(String text) =>
    _rangeSymbol.hasMatch(text) || _rangeWord.hasMatch(text);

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
  final separated = text.replaceAllMapped(
    _dateCopulaConjunction,
    (match) => '${match[0]!.replaceFirst(_copulaConjunctionEnding, "")}이다. ',
  );
  for (final segment in separated.split(_separator)) {
    final dates = _datePattern.allMatches(segment).toList();
    bool joinedRange(int left, int right) => _isRangeLink(
      _dateSuffix(
        segment.substring(dates[left].end, dates[right].start).trim(),
        dates[left],
      ),
    );
    var start = 0;
    for (final separator in _periodSeparator.allMatches(segment)) {
      // Preserve internal date separators and a conventional final dot when
      // the date introduces the memo (e.g. 1. 21. 생일).
      final datePeriod = dates.indexed.any(((int, RegExpMatch) item) {
        final (index, date) = item;
        if (date[5] == null && date[7] == null) return false;
        if (date.start > separator.start) {
          return false;
        }
        if (separator.start < date.end) return true;
        if (separator.start != date.end || date.start < start) return false;
        return segment.substring(start, date.start).trim().isEmpty ||
            (index + 1 < dates.length && joinedRange(index, index + 1)) ||
            (index > 0 && joinedRange(index - 1, index));
      });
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

DateTime? _resolveNoteDate(RegExpMatch match, DateTime anchor) {
  if (match[2] != null || match[5] != null || match[7] != null) {
    final year = int.tryParse(match[1] ?? match[4] ?? '');
    final month = int.parse((match[2] ?? match[5] ?? match[7])!);
    final day = int.parse((match[3] ?? match[6] ?? match[8])!);
    return year == null
        ? _nextMonthDay(anchor, month, day)
        : _exactDate(year, month, day);
  }
  if (match[10] != null) {
    final day = '월화수목금토일'.indexOf(match[10]!) + 1;
    final qualifier = (match[9] ?? '').replaceAll(' ', '');
    if (qualifier == '다음주' || qualifier == '이번주') {
      return anchor.add(
        Duration(days: day - anchor.weekday + (qualifier == '다음주' ? 7 : 0)),
      );
    }
    return anchor.add(Duration(days: (day - anchor.weekday + 7) % 7));
  }
  if (match[11] != null) {
    return anchor.add(Duration(days: {'오늘': 0, '내일': 1, '모레': 2}[match[11]]!));
  }
  final day = int.parse(match[12]!);
  final date = _exactDate(anchor.year, anchor.month, day);
  if (date != null && date.isBefore(anchor)) {
    final next = DateTime(anchor.year, anchor.month + 1);
    return _exactDate(next.year, next.month, day);
  }
  return date;
}

DateTime? _resolveRangeEnd(RegExpMatch match, DateTime start, DateTime anchor) {
  if (match[12] != null) {
    // A day with no month belongs to the starting month, never the note's
    // written month or the next month guessed for a standalone appointment.
    return _exactDate(start.year, start.month, int.parse(match[12]!));
  }
  final monthText = match[2] ?? match[5] ?? match[7];
  if (monthText != null) {
    final month = int.parse(monthText);
    final day = int.parse((match[3] ?? match[6] ?? match[8])!);
    final year =
        int.tryParse(match[1] ?? match[4] ?? '') ??
        (start.year + (month < start.month ? 1 : 0));
    return _exactDate(year, month, day);
  }
  // A bare weekday after a weekday follows the beginning of the interval.
  final reference = match[10] != null && match[9] == null ? start : anchor;
  return _resolveNoteDate(match, reference);
}

bool _isWeekly(RegExpMatch match) =>
    (match[9] ?? '').replaceAll(' ', '') == '매주';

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
    final line = raw.trim().replaceAllMapped(
      _compactRangeStart,
      (match) => '${match[0]}일',
    );
    if (line.isEmpty ||
        _isPast(line) ||
        _cancelled.hasMatch(line) ||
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
      final start = match.start;
      final next = i + 1 < matches.length ? matches[i + 1] : null;
      final end = next?.start ?? line.length;
      var prefix = i == 0 ? line.substring(0, start).trim() : '';
      var detail = _dateSuffix(line.substring(match.end, end).trim(), match);
      final after = next == null
          ? ''
          : _dateSuffix(
              line
                  .substring(
                    next.end,
                    i + 2 < matches.length ? matches[i + 2].start : line.length,
                  )
                  .trim(),
              next,
            );
      final range =
          next != null &&
          (_rangeSymbol.hasMatch(detail) ||
              (_rangeWord.hasMatch(detail) && after.startsWith('까지')));
      if (range) {
        // Consume both date tokens even for an invalid interval. Treating the
        // second token as a separate appointment would silently change its date.
        i++;
        detail = after.replaceFirst(RegExp(r'^까지\s*'), '').trim();
      }
      if (values.contains(match) || (range && values.contains(next))) continue;
      // A relative date in a quantity statement (e.g. 오늘 기온은 1.5도)
      // should not independently produce an appointment with the label.
      if (!range &&
          match[11] != null &&
          next != null &&
          values.contains(next) &&
          _numericValueLabel.firstMatch(detail)?.start == 0) {
        continue;
      }
      if (RegExp(r'^(동안|전[에 ]|후[에 ])').hasMatch(detail)) continue;
      final date = _resolveNoteDate(match, anchor);
      if (date == null) continue;
      final weekly = _isWeekly(match);
      final endDate = range ? _resolveRangeEnd(next, date, anchor) : null;
      if (range &&
          (endDate == null ||
              endDate.isBefore(date) ||
              weekly ||
              _isWeekly(next))) {
        continue;
      }
      if (range) {
        detail = detail.replaceFirst(RegExp(r'^[\s,/·:：\-]+'), '');
      }
      int? minute;
      final detailTime = _timePattern.firstMatch(detail);
      final time = detailTime ?? _timePattern.firstMatch(prefix);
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
        if (detailTime != null) {
          detail =
              '${detail.substring(0, time.start)} ${detail.substring(time.end)}';
        } else {
          prefix =
              '${prefix.substring(0, time.start)} ${prefix.substring(time.end)}'
                  .trim();
        }
      }
      final name = _scheduleTitle(prefix, detail);
      if (name == null ||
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
