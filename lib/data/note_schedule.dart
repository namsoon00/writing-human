import 'dart:convert';
import 'package:crypto/crypto.dart';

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
    this.deleted = false,
    this.modifiedAt = 0,
  });
  final String id, pageId, title, date;
  final int? minute;
  final String? endDate;
  final bool weekly, deleted;
  final int modifiedAt;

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
    deleted: deleted,
    modifiedAt: modifiedAt,
  );

  bool occursOn(DateTime day) {
    final key = scheduleDate(day);
    if (deleted || key.compareTo(date) < 0) return false;
    if (weekly) return day.weekday == DateTime.parse(date).weekday;
    return key.compareTo(endDate ?? date) <= 0;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'pageId': pageId,
    if (!deleted) 'title': title,
    if (!deleted) 'date': date,
    if (!deleted && minute != null) 'minute': minute,
    if (!deleted && endDate != null) 'endDate': endDate,
    if (!deleted && weekly) 'weekly': true,
    if (deleted) 'deleted': true,
    'modifiedAt': modifiedAt,
  };
  factory NoteSchedule.fromJson(Map<String, dynamic> json) {
    final entry = NoteSchedule(
      id: json['id'] as String,
      pageId: json['pageId'] as String,
      title: json['title'] as String? ?? '',
      date: json['date'] as String? ?? '',
      minute: json['minute'] as int?,
      endDate: json['endDate'] as String?,
      weekly: json['weekly'] == true,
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
  r'(?:(\d{4})년\s*)?(\d{1,2})월\s*(\d{1,2})일|(?<!\d)(\d{4})[-./](\d{1,2})[-./](\d{1,2})(?!\d)|(?<!\d)(\d{1,2})[./](\d{1,2})(?!\d)|((?:다음\s*주|이번\s*주|매주)\s*)?([월화수목금토일])요일|(오늘|내일|모레)|(?<!\d)(\d{1,2})일',
);
final _timePattern = RegExp(
  r'(오전|오후|아침|저녁|밤)?\s*(\d{1,2})(?:\s*시(?:\s*(\d{1,2})\s*분|\s*(반))?|:(\d{2}))',
);
final _past = RegExp(
  r'(만났다|다녀왔다|했었다|있었다|갔다|끝났다|마쳤다|썼다|읽었다|먹었다|했다|봤다|보았다|취소[됐되]|취소했다)\s*[.!。]?$',
);
bool _isPast(String text) =>
    _past.hasMatch(text) && !RegExp(r'(기로\s*했다|예약|약속|예정)').hasMatch(text);

final _separator = RegExp(r'[\n;。!?]+|\.\s+');

DateTime? _exactDate(int year, int month, int day) {
  final date = DateTime(year, month, day);
  return date.year == year && date.month == month && date.day == day
      ? date
      : null;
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
  for (final raw in text.split(_separator)) {
    final line = raw.trim();
    if (line.isEmpty ||
        _isPast(line) ||
        line.startsWith('“') ||
        line.startsWith('"')) {
      continue;
    }
    final matches = _datePattern.allMatches(line).toList();
    for (var i = 0; i < matches.length; i++) {
      final match = matches[i];
      final start = match.start;
      final end = i + 1 < matches.length ? matches[i + 1].start : line.length;
      final prefix = i == 0 ? line.substring(0, start).trim() : '';
      var detail = line.substring(match.end, end).trim();
      if (RegExp(r'^(동안|전[에 ]|후[에 ])').hasMatch(detail)) continue;
      DateTime? date;
      DateTime? endDate;
      var weekly = false;
      if (match[2] != null || match[5] != null || match[7] != null) {
        final y = int.tryParse(match[1] ?? match[4] ?? '') ?? anchor.year;
        final m = int.parse((match[2] ?? match[5] ?? match[7])!);
        final d = int.parse((match[3] ?? match[6] ?? match[8])!);
        date = _exactDate(y, m, d);
        if (match[1] == null &&
            match[4] == null &&
            date != null &&
            date.isBefore(anchor)) {
          date = _exactDate(y + 1, m, d);
        }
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
      if (date == null || date.isBefore(anchor)) continue;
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
      );
    }
  }
  return result.values.toList();
}
