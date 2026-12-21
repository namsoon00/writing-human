import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../data/korean_holidays.dart';
import '../data/library_controller.dart';
import '../data/model.dart';
import 'browser_motion_stub.dart'
    if (dart.library.js_interop) 'browser_motion_web.dart';
import 'paper.dart';
import 'paper_panel.dart';

const _eventInk = Color(0xff69734b);
const _sundayInk = Color(0xffa05c53);
const _saturdayInk = Color(0xff5f7480);
const _anniversaryInk = Color(0xff98703b);
const _calendarInk = Color(0xff51453e);
const _calendarStock = Color(0xfffcf9f2);
const _calendarRule = Color(0xffdfd5ca);
const _calendarBinding = Color(0xffa36a5e);
const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

String _dayLabel(DateTime day) =>
    '${day.month}월 ${day.day}일 ${_weekdays[day.weekday - 1]}요일';
String _timeLabel(int? minute) {
  if (minute == null) return '시간 미정';
  final hour = minute ~/ 60;
  final minutes = minute % 60;
  return '${hour < 12 ? '오전' : '오후'} ${hour % 12 == 0 ? 12 : hour % 12}시${minutes == 0 ? '' : ' $minutes분'}';
}

String _scheduleLabel(NoteSchedule entry) {
  final date = DateTime.parse(entry.date);
  final when = entry.yearly
      ? '매년 ${date.month}월 ${date.day}일'
      : '${entry.weekly ? '매주 ' : ''}${_dayLabel(date)}';
  return '$when${entry.endDate == null ? '' : ' ~ ${_dayLabel(DateTime.parse(entry.endDate!))}'} · ${_timeLabel(entry.minute)}';
}

IconData _anniversaryIcon(NoteScheduleKind kind) => switch (kind) {
  NoteScheduleKind.birthday => Icons.cake_outlined,
  NoteScheduleKind.wedding => Icons.diamond_outlined,
  NoteScheduleKind.meeting => Icons.favorite_border,
  NoteScheduleKind.education => Icons.school_outlined,
  NoteScheduleKind.career => Icons.work_outline,
  NoteScheduleKind.family => Icons.local_florist_outlined,
  NoteScheduleKind.travel => Icons.luggage_outlined,
  NoteScheduleKind.memorial => Icons.local_florist_outlined,
  _ => Icons.star_border,
};

String _anniversaryShortLabel(NoteScheduleKind kind) => switch (kind) {
  NoteScheduleKind.wedding => '결혼',
  NoteScheduleKind.education => '학업',
  NoteScheduleKind.career => '직장',
  NoteScheduleKind.family => '가족',
  NoteScheduleKind.travel => '여행',
  NoteScheduleKind.personal => '기념일',
  _ => kind.label,
};

class _CalendarBadge extends StatelessWidget {
  const _CalendarBadge(
    this.label,
    this.color, {
    this.icon,
    this.compact = true,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: color.withValues(alpha: .8), width: .8),
      borderRadius: BorderRadius.circular(3),
      color: color.withValues(alpha: .035),
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 3 : 5, vertical: 1),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: compact ? 10 : 15),
            const SizedBox(width: 2),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: compact ? 10 : 13,
              height: 1.1,
            ),
          ),
        ],
      ),
    ),
  );
}

class _AnniversaryBadge extends StatelessWidget {
  const _AnniversaryBadge(this.kind, {this.compact = true});
  final NoteScheduleKind kind;
  final bool compact;

  @override
  Widget build(BuildContext context) => _CalendarBadge(
    compact ? _anniversaryShortLabel(kind) : kind.label,
    _anniversaryInk,
    icon: _anniversaryIcon(kind),
    compact: compact,
  );
}

bool _knownSchedule(Library library, NoteSchedule candidate) =>
    library.noteSchedules.any(
      (entry) =>
          entry.id == candidate.id ||
          (!entry.deleted && entry.sameAppointment(candidate)),
    );

List<NoteSchedule> pendingNoteSchedules(Library library, WritingPage page) {
  // Transcription and registered-source pages can contain fictional dates.
  final record = library.records
      .where((r) => r.id == page.recordId)
      .firstOrNull;
  if (record == null ||
      page.referenceOnly ||
      page.guidedOriginalId != null ||
      page.originalSlip != null ||
      page.passages.isNotEmpty) {
    return const [];
  }
  final anchor = DateTime.tryParse(page.writtenOn ?? '');
  if (anchor == null) return const [];
  // Older records kept a source on the record, even for later free pages.
  // Suppress appointments actually present in that source, while allowing
  // personal writing on pages with no attached original.
  final legacySourceIds = discoverNoteSchedules(
    page.id,
    record.source,
    anchor,
  ).map((entry) => entry.id).toSet();
  return discoverNoteSchedules(page.id, page.text, anchor)
      .where(
        (entry) =>
            !legacySourceIds.contains(entry.id) &&
            !_knownSchedule(library, entry),
      )
      .toList();
}

String _sourceLabel(Library library, String pageId) {
  final page = library.pages.where((p) => p.id == pageId).firstOrNull;
  if (page == null) return '';
  final book = library.bookForRecord(page.recordId);
  final record = library.records
      .where((r) => r.id == page.recordId)
      .firstOrNull;
  final volume = library.volumePages(bookId: book?.id, recordId: page.recordId);
  final index = volume.indexWhere((item) => item.id == page.id);
  return '${book?.title ?? record?.title ?? '낱장'} · ${index < 0 ? page.number : index + 1}쪽';
}

class NoteCalendar extends StatefulWidget {
  const NoteCalendar({
    super.key,
    required this.controller,
    required this.onOpenPage,
    this.initialDate,
  });
  final LibraryController controller;
  final void Function(BuildContext, String) onOpenPage;
  final DateTime? initialDate;
  @override
  State<NoteCalendar> createState() => _NoteCalendarState();
}

class _NoteCalendarState extends State<NoteCalendar>
    with SingleTickerProviderStateMixin {
  late DateTime selected = widget.initialDate ?? DateTime.now();
  late DateTime month = DateTime(selected.year, selected.month);
  late final AnimationController _turn = AnimationController(vsync: this);
  int _turnOffset = 0;
  double _dragDistance = 0;
  bool _settling = false;

  bool get _reduceMotion =>
      MediaQuery.disableAnimationsOf(context) ||
      browserRequestsReducedMotion() ||
      !widget.controller.library.style.pageMotion;

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  void _startDrag(DragStartDetails _) {
    if (_settling) return;
    _dragDistance = 0;
  }

  void _updateDrag(DragUpdateDetails details) {
    if (_settling) return;
    _dragDistance += details.primaryDelta ?? 0;
    final offset = _dragDistance < 0 ? 1 : -1;
    if (_turnOffset != offset) setState(() => _turnOffset = offset);
    if (!_reduceMotion) {
      _turn.value = (_dragDistance.abs() / 260).clamp(0.0, 1.0);
    }
  }

  void _endDrag(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    final forward = speed * _dragDistance > 0;
    final commit =
        !(speed.abs() >= 450 && !forward) &&
        (_dragDistance.abs() >= 70 ||
            (_dragDistance.abs() >= 24 && forward && speed.abs() >= 450));
    _finishTurn(commit: commit);
  }

  void _changeMonth(int offset) {
    if (_settling || _turnOffset != 0) return;
    setState(() => _turnOffset = offset);
    _finishTurn(commit: true);
  }

  Future<void> _finishTurn({required bool commit}) async {
    if (_settling || _turnOffset == 0) return;
    setState(() => _settling = true);
    try {
      if (!_reduceMotion) {
        await _turn
            .animateTo(
              commit ? 1 : 0,
              duration: const Duration(milliseconds: 290),
              curve: Curves.easeOutCubic,
            )
            .orCancel;
      }
      if (!mounted) return;
      setState(() {
        if (commit) {
          month = DateTime(month.year, month.month + _turnOffset);
          selected = month;
        }
        _turnOffset = 0;
        _dragDistance = 0;
        _settling = false;
        _turn.value = 0;
      });
    } on TickerCanceled {
      // Disposal ends an in-progress turn without changing the selected date.
    }
  }

  void _today() {
    if (_settling || _turnOffset != 0) return;
    setState(() {
      selected = DateTime.now();
      month = DateTime(selected.year, selected.month);
    });
  }

  Future<void> _edit(NoteSchedule entry) async {
    await Navigator.of(context).push(
      paperPanelRoute<void>(
        (_) => _ScheduleEditor(
          entry: entry,
          onSave: (updated) => widget.controller.saveNoteSchedules([updated]),
          allowDelete: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final library = widget.controller.library;
      final visible = library.pages.where((page) => page.hasContent).toList();
      final activeIds = library.pages.map((page) => page.id).toSet();
      final events = library.noteSchedules
          .where((entry) => !entry.deleted && activeIds.contains(entry.pageId))
          .toList();
      final byDate = <String, List<WritingPage>>{};
      for (final page in visible) {
        final date = page.writtenOn;
        if (date != null && validScheduleDate(date)) {
          (byDate[date] ??= []).add(page);
        }
      }
      final dateKey = scheduleDate(selected);
      final dayPages = byDate[dateKey] ?? [];
      final dayEvents =
          events.where((entry) => entry.occursOn(selected)).toList()
            ..sort((a, b) => (a.minute ?? 1440).compareTo(b.minute ?? 1440));
      final dayHolidays = koreanPublicHolidays(selected);
      return PaperPanel(
        header: PaperPanelHeader(
          '달력',
          allowWritingReturn: false,
          action: (
            label: '오늘',
            icon: CupertinoIcons.calendar_today,
            onPressed: _settling || _turnOffset != 0 ? null : _today,
            key: const ValueKey('calendar-today'),
          ),
        ),
        child: Builder(
          builder: (context) {
            final metrics = _CalendarMetrics(context);
            final turns = _turnOffset != 0;
            Widget sheet(DateTime date, {required bool live}) => _CalendarSheet(
              month: date,
              selected: live ? selected : date,
              metrics: metrics,
              byDate: byDate,
              events: events,
              onSelect: live && !turns
                  ? (day) => setState(() => selected = day)
                  : null,
              onPrevious: live && !turns ? () => _changeMonth(-1) : null,
              onNext: live && !turns ? () => _changeMonth(1) : null,
            );
            final currentSheet = sheet(month, live: true);
            final neighbour = turns
                ? sheet(
                    DateTime(month.year, month.month + _turnOffset),
                    live: false,
                  )
                : null;
            final calendar = DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(3),
                ),
                boxShadow: [
                  BoxShadow(
                    color: brandInk.withValues(alpha: .13),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _CalendarBinding(),
                  SizedBox(
                    height: metrics.height,
                    child: AnimatedBuilder(
                      animation: _turn,
                      builder: (context, _) {
                        if (neighbour == null || _reduceMotion) {
                          return currentSheet;
                        }
                        final progress = _turnOffset > 0
                            ? _turn.value
                            : 1 - _turn.value;
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            IgnorePointer(
                              child: ExcludeSemantics(
                                child: _turnOffset > 0
                                    ? neighbour
                                    : currentSheet,
                              ),
                            ),
                            if (progress < 1)
                              ClipPath(
                                clipper: _CalendarLeafClipper(progress),
                                child: IgnorePointer(
                                  child: ExcludeSemantics(
                                    child: _turnOffset > 0
                                        ? currentSheet
                                        : neighbour,
                                  ),
                                ),
                              ),
                            if (progress > 0 && progress < 1)
                              IgnorePointer(
                                child: CustomPaint(
                                  painter: _CalendarFoldPainter(progress),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
            return ListView(
              key: const ValueKey('calendar-scroll'),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
              children: [
                _dragRegion(calendar),
                if (month.year < firstHolidayYear ||
                    month.year > lastHolidayYear)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '공휴일 자료는 $firstHolidayYear~$lastHolidayYear년을 제공해요.',
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                  ),
                const SizedBox(height: 24),
                const Divider(color: _calendarRule, height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    _dayLabel(selected),
                    style: const TextStyle(fontSize: 20, color: brandInk),
                  ),
                ),
                if (dayEvents.isEmpty &&
                    dayPages.isEmpty &&
                    dayHolidays.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      '이날의 기록과 일정이 없어요.',
                      style: TextStyle(color: muted),
                    ),
                  ),
                for (final holiday in dayHolidays) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const _CalendarBadge(
                      '공휴일',
                      _sundayInk,
                      compact: false,
                    ),
                    title: Text(holiday),
                  ),
                  const Divider(color: line, height: 1),
                ],
                for (final entry in dayEvents) ...[
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => widget.onOpenPage(context, entry.pageId),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                if (entry.displayKind !=
                                    NoteScheduleKind.ordinary)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 10),
                                    child: SizedBox(
                                      width: 65,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: _AnniversaryBadge(
                                          entry.displayKind,
                                          compact: false,
                                        ),
                                      ),
                                    ),
                                  ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.title,
                                        style: const TextStyle(fontSize: 19),
                                      ),
                                      Text(
                                        '${_timeLabel(entry.minute)}${entry.weekly
                                            ? ' · 매주'
                                            : entry.yearly
                                            ? ' · 매년'
                                            : ''}',
                                        style: const TextStyle(
                                          color: _eventInk,
                                        ),
                                      ),
                                      Text(
                                        _sourceLabel(library, entry.pageId),
                                        style: const TextStyle(
                                          color: muted,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '${entry.title} 일정 수정',
                        onPressed: () => _edit(entry),
                        icon: const Icon(CupertinoIcons.pencil, size: 20),
                      ),
                    ],
                  ),
                  const Divider(color: line, height: 1),
                ],
                for (final page in dayPages) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: _recordCover(library, page),
                    title: Text(
                      page.text.trim().isEmpty ? '사진 기록' : page.text.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(_sourceLabel(library, page.id)),
                    trailing: const Icon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                    ),
                    onTap: () => widget.onOpenPage(context, page.id),
                  ),
                  const Divider(color: line, height: 1),
                ],
              ],
            );
          },
        ),
      );
    },
  );

  Widget _dragRegion(Widget child) => Listener(
    // An accepted drag can report a pointer cancellation as a drag end.
    // Restore the sheet before that callback can commit a different month.
    onPointerCancel: (_) => _finishTurn(commit: false),
    child: GestureDetector(
      key: const ValueKey('calendar-turn-edge'),
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: _startDrag,
      onHorizontalDragUpdate: _updateDrag,
      onHorizontalDragEnd: _endDrag,
      onHorizontalDragCancel: () => _finishTurn(commit: false),
      child: child,
    ),
  );

  Widget _recordCover(Library library, WritingPage page) {
    final book = library.bookForRecord(page.recordId);
    if (book == null) {
      return const Icon(CupertinoIcons.doc_text, color: brandInk, size: 25);
    }
    return ExcludeSemantics(
      child: BookCover(
        title: '',
        width: 38,
        variant: widget.controller.coverIndexFor(book),
        details: widget.controller.detailsFor(book),
      ),
    );
  }
}

class _CalendarMetrics {
  _CalendarMetrics(BuildContext context)
    : monthHeight = math.max(
        96,
        MediaQuery.textScalerOf(context).scale(68) * 1.25,
      ),
      weekHeight = math.max(
        58,
        MediaQuery.textScalerOf(context).scale(26) * 1.35 + 24,
      ),
      weekdayHeight = math.max(
        37,
        MediaQuery.textScalerOf(context).scale(16) + 14,
      ),
      footerHeight = math.max(
        52,
        MediaQuery.textScalerOf(context).scale(14) * 3 + 14,
      );

  final double monthHeight, weekHeight, weekdayHeight, footerHeight;
  double get gridHeight => weekHeight * 6;
  double get height =>
      monthHeight + weekdayHeight + gridHeight + footerHeight + 2;
}

class _CalendarBinding extends StatelessWidget {
  const _CalendarBinding();

  @override
  Widget build(BuildContext context) => Container(
    height: 10,
    decoration: BoxDecoration(
      color: _calendarBinding,
      image: paperGrain(_calendarBinding, .13),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
    ),
    alignment: Alignment.center,
    child: Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: paper,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xff916258), width: .6),
      ),
    ),
  );
}

class _CalendarSheet extends StatelessWidget {
  const _CalendarSheet({
    required this.month,
    required this.selected,
    required this.metrics,
    required this.byDate,
    required this.events,
    required this.onSelect,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month, selected;
  final _CalendarMetrics metrics;
  final Map<String, List<WritingPage>> byDate;
  final List<NoteSchedule> events;
  final ValueChanged<DateTime>? onSelect;
  final VoidCallback? onPrevious, onNext;

  @override
  Widget build(BuildContext context) {
    final start = month.weekday % 7;
    final length = DateTime(month.year, month.month + 1, 0).day;
    final weeks = (start + length + 6) ~/ 7;
    final selectedKey = scheduleDate(selected);
    final footer = SizedBox(
      height: metrics.footerHeight,
      child: const Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            _Legend(brandInk, '기록'),
            _Legend(_eventInk, '일정'),
            _Legend(_sundayInk, '공휴일', icon: Icons.crop_square),
            _Legend(_anniversaryInk, '기념일', icon: Icons.star_border),
          ],
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _calendarStock,
        image: paperGrain(_calendarStock, .12),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(3)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9),
        child: Column(
          children: [
            SizedBox(
              height: metrics.monthHeight,
              child: Row(
                children: [
                  IconButton(
                    tooltip: '이전 달',
                    onPressed: onPrevious,
                    icon: const Icon(CupertinoIcons.chevron_left, size: 19),
                  ),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '${month.year}년',
                              style: const TextStyle(
                                fontSize: 17,
                                color: _calendarInk,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${month.month}',
                              style: const TextStyle(
                                fontFamily: 'NanumGothic',
                                fontWeight: FontWeight.w400,
                                fontSize: 68,
                                height: 1.08,
                                color: _calendarInk,
                              ),
                            ),
                            const SizedBox(width: 7),
                            const Text(
                              '월',
                              style: TextStyle(
                                fontSize: 20,
                                color: _calendarInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '다음 달',
                    onPressed: onNext,
                    icon: const Icon(CupertinoIcons.chevron_right, size: 19),
                  ),
                ],
              ),
            ),
            const Divider(color: _calendarBinding, height: 1, thickness: 1),
            SizedBox(
              height: metrics.weekdayHeight,
              child: Row(
                children: [
                  for (final label in ['일', ..._weekdays.take(6)])
                    Expanded(
                      child: Center(
                        child: Text(
                          label,
                          style: TextStyle(
                            color: label == '일'
                                ? _sundayInk
                                : label == '토'
                                ? _saturdayInk
                                : _calendarInk,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: metrics.gridHeight,
              child: Column(
                children: [
                  for (var week = 0; week < weeks; week++)
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var column = 0; column < 7; column++)
                            Expanded(
                              child: Builder(
                                builder: (context) {
                                  final number = week * 7 + column - start + 1;
                                  final day = DateTime(
                                    month.year,
                                    month.month,
                                    number,
                                  );
                                  final key = scheduleDate(day);
                                  final valid = number >= 1 && number <= length;
                                  final holidays = valid
                                      ? koreanPublicHolidays(day)
                                      : const <String>[];
                                  final appointments = valid
                                      ? events
                                            .where(
                                              (event) => event.occursOn(day),
                                            )
                                            .toList()
                                      : const <NoteSchedule>[];
                                  return _CalendarCell(
                                    day: valid ? day : null,
                                    color: column == 0 || holidays.isNotEmpty
                                        ? _sundayInk
                                        : column == 6
                                        ? _saturdayInk
                                        : _calendarInk,
                                    lastColumn: column == 6,
                                    lastRow: week == weeks - 1,
                                    selected: valid && key == selectedKey,
                                    hasRecord: valid && byDate.containsKey(key),
                                    hasEvent: appointments.any(
                                      (event) =>
                                          event.displayKind ==
                                          NoteScheduleKind.ordinary,
                                    ),
                                    holidays: holidays,
                                    anniversaries: appointments
                                        .where(
                                          (event) =>
                                              event.displayKind !=
                                              NoteScheduleKind.ordinary,
                                        )
                                        .toList(),
                                    onSelect: onSelect == null
                                        ? null
                                        : () => onSelect!(day),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: 1),
            footer,
          ],
        ),
      ),
    );
  }
}

class _CalendarCell extends StatelessWidget {
  const _CalendarCell({
    required this.day,
    required this.color,
    required this.lastColumn,
    required this.lastRow,
    required this.selected,
    required this.hasRecord,
    required this.hasEvent,
    required this.holidays,
    required this.anniversaries,
    required this.onSelect,
  });
  final DateTime? day;
  final Color color;
  final bool lastColumn, lastRow, selected, hasRecord, hasEvent;
  final List<String> holidays;
  final List<NoteSchedule> anniversaries;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final date = day;
    final badgeHeight = math.max(
      14.0,
      MediaQuery.textScalerOf(context).scale(10) + 4,
    );
    final kinds = anniversaries.map((event) => event.displayKind).toSet();
    final hasBadge = holidays.isNotEmpty || kinds.isNotEmpty;
    final dots = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasRecord) const _Dot(brandInk),
        if (hasRecord && hasEvent) const SizedBox(width: 3),
        if (hasEvent) const _Dot(_eventInk),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: const BorderSide(color: _calendarRule, width: .65),
          right: lastColumn
              ? BorderSide.none
              : const BorderSide(color: _calendarRule, width: .6),
          bottom: lastRow
              ? const BorderSide(color: _calendarRule, width: .65)
              : BorderSide.none,
        ),
      ),
      child: date == null
          ? null
          : Semantics(
              button: true,
              selected: selected,
              label:
                  '${_dayLabel(date)}${hasRecord ? ', 기록 있음' : ''}${hasEvent ? ', 일정 있음' : ''}${holidays.isEmpty ? '' : ', ${holidays.join(', ')}'}${anniversaries.isEmpty ? '' : ', 기념일 ${anniversaries.map((event) => event.title).join(', ')}'}',
              child: InkWell(
                key: onSelect == null
                    ? null
                    : ValueKey('calendar-${scheduleDate(date)}'),
                onTap: onSelect,
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Column(
                      children: [
                        Expanded(
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: DecoratedBox(
                                decoration: selected
                                    ? BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: _sundayInk,
                                          width: 1.15,
                                        ),
                                      )
                                    : const BoxDecoration(),
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${date.day}',
                                      style: TextStyle(
                                        fontFamily: 'NanumGothic',
                                        fontWeight: FontWeight.w400,
                                        fontSize: 25,
                                        height: 1.08,
                                        color: color,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: badgeHeight,
                          child: !hasBadge
                              ? Center(child: dots)
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (holidays.isNotEmpty)
                                        _CalendarBadge(
                                          publicHolidayBadge(holidays),
                                          _sundayInk,
                                        ),
                                      if (holidays.isNotEmpty &&
                                          kinds.isNotEmpty)
                                        const Padding(
                                          padding: EdgeInsets.only(left: 2),
                                          child: Icon(
                                            Icons.star_border,
                                            color: _anniversaryInk,
                                            size: 12,
                                          ),
                                        )
                                      else if (kinds.isNotEmpty)
                                        _AnniversaryBadge(
                                          kinds.length == 1
                                              ? kinds.single
                                              : NoteScheduleKind.personal,
                                        ),
                                    ],
                                  ),
                                ),
                        ),
                        SizedBox(
                          height: 8,
                          child: hasBadge ? Center(child: dots) : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// The binding stays fixed. The printed front recedes horizontally along
/// the curved fold, revealing the already laid-out next sheet.
class _CalendarLeafClipper extends CustomClipper<Path> {
  const _CalendarLeafClipper(this.progress);
  final double progress;

  @override
  Path getClip(Size size) {
    final x = size.width * (1 - progress);
    final bend = size.width * .075 * math.sin(math.pi * progress);
    return Path()
      ..moveTo(0, 0)
      ..lineTo(x - bend, 0)
      ..quadraticBezierTo(
        x + bend,
        size.height * .55,
        x + bend * .45,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_CalendarLeafClipper oldClipper) =>
      progress != oldClipper.progress;
}

class _CalendarFoldPainter extends CustomPainter {
  const _CalendarFoldPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width * (1 - progress);
    final bend = size.width * .075 * math.sin(math.pi * progress);
    final fold = Path()
      ..moveTo(x - bend, 0)
      ..quadraticBezierTo(
        x + bend,
        size.height * .55,
        x + bend * .45,
        size.height,
      )
      ..quadraticBezierTo(x + bend * 3, size.height * .65, x - bend, 0)
      ..close();
    canvas.drawShadow(fold, const Color(0x6b51453e), 9, true);
    canvas.drawPath(
      fold,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xffd6c9b7), Color(0xfff4efe5), Color(0xfffffcf6)],
        ).createShader(Rect.fromLTRB(x - bend, 0, x + bend * 3, size.height)),
    );
  }

  @override
  bool shouldRepaint(_CalendarFoldPainter oldDelegate) =>
      progress != oldDelegate.progress;
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label, {this.icon});
  final Color color;
  final String label;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) Icon(icon, color: color, size: 14) else _Dot(color),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: muted)),
    ],
  );
}

class NoteScheduleReview extends StatefulWidget {
  const NoteScheduleReview({
    super.key,
    required this.controller,
    required this.pageId,
    required this.entries,
  });
  final LibraryController controller;
  final String pageId;
  final List<NoteSchedule> entries;
  @override
  State<NoteScheduleReview> createState() => _NoteScheduleReviewState();
}

class _NoteScheduleReviewState extends State<NoteScheduleReview> {
  late final entries = [...widget.entries];
  late final selected = entries
      .where(
        (candidate) => !_savedAppointments.any(
          (entry) =>
              entry.pageId == candidate.pageId &&
              entry.title == candidate.title,
        ),
      )
      .map((e) => e.id)
      .toSet();
  bool saving = false;
  String? error;

  List<NoteSchedule> get _savedAppointments {
    return widget.controller.library.noteSchedules
        .where((entry) => !entry.deleted && entry.pageId == widget.pageId)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  void _removeKnownCandidates() {
    entries.removeWhere(
      (entry) => _knownSchedule(widget.controller.library, entry),
    );
    selected.retainAll(entries.map((entry) => entry.id).toSet());
  }

  Future<void> _edit(int index) async {
    final updated = await Navigator.of(context).push(
      paperPanelRoute<NoteSchedule>(
        (_) => _ScheduleEditor(entry: entries[index]),
      ),
    );
    if (updated != null && mounted) setState(() => entries[index] = updated);
  }

  Future<void> _editSaved(NoteSchedule entry) async {
    await Navigator.of(context).push(
      paperPanelRoute<void>(
        (_) => _ScheduleEditor(
          entry: entry,
          onSave: (updated) => widget.controller.saveNoteSchedules([updated]),
          allowDelete: true,
        ),
      ),
    );
    if (mounted) setState(_removeKnownCandidates);
  }

  Future<void> _save() async {
    setState(() {
      _removeKnownCandidates();
      error = null;
    });
    final chosen = entries
        .where((entry) => selected.contains(entry.id))
        .toList();
    if (chosen.isEmpty) return;
    setState(() => saving = true);
    final success = await widget.controller.saveNoteSchedules(chosen);
    if (!mounted) return;
    setState(() {
      saving = false;
      if (!success) error = '일정을 저장하지 못했어요. 다시 시도해 주세요.';
    });
    if (success) {
      Navigator.of(
        context,
      ).pop(scheduleDate(chosen.first.calendarDate(DateTime.now())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = _savedAppointments;
    return PopScope(
      canPop: !saving,
      child: PaperPanel(
        header: PaperPanelHeader(
          widget.entries.isEmpty ? '담은 일정' : '발견한 일정',
          canClose: !saving,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    if (saved.isNotEmpty) ...[
                      if (widget.entries.isNotEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 12, bottom: 6),
                          child: Text(
                            '이미 담은 일정',
                            style: TextStyle(color: brandInk, fontSize: 19),
                          ),
                        ),
                      const Text(
                        '글을 고쳐도 담은 일정은 그대로 남아요.',
                        style: TextStyle(color: muted),
                      ),
                      for (final entry in saved) ...[
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading:
                              entry.displayKind == NoteScheduleKind.ordinary
                              ? null
                              : _AnniversaryBadge(entry.displayKind),
                          title: Text(entry.title),
                          subtitle: Text(
                            _scheduleLabel(entry),
                            style: const TextStyle(color: muted),
                          ),
                          trailing: IconButton(
                            tooltip: '담은 ${entry.title} 수정',
                            onPressed: saving ? null : () => _editSaved(entry),
                            icon: const Icon(CupertinoIcons.pencil),
                          ),
                        ),
                        const Divider(height: 1, color: line),
                      ],
                      if (entries.isNotEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 20, bottom: 6),
                          child: Text(
                            '새로 발견한 일정',
                            style: TextStyle(color: brandInk, fontSize: 19),
                          ),
                        ),
                    ],
                    if (entries.isEmpty &&
                        (widget.entries.isNotEmpty || saved.isEmpty))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                          widget.entries.isEmpty
                              ? '담은 일정이 없어요.'
                              : '새로 담을 일정이 없어요.',
                          style: const TextStyle(color: muted),
                        ),
                      ),
                    for (final (index, entry) in entries.indexed) ...[
                      Row(
                        children: [
                          Checkbox(
                            value: selected.contains(entry.id),
                            onChanged: saving
                                ? null
                                : (value) => setState(() {
                                    if (value == true) {
                                      selected.add(entry.id);
                                    } else {
                                      selected.remove(entry.id);
                                    }
                                  }),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.title,
                                    style: const TextStyle(fontSize: 19),
                                  ),
                                  if (entry.displayKind !=
                                      NoteScheduleKind.ordinary)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 3,
                                      ),
                                      child: _AnniversaryBadge(
                                        entry.displayKind,
                                        compact: false,
                                      ),
                                    ),
                                  Text(
                                    _scheduleLabel(entry),
                                    style: const TextStyle(color: muted),
                                  ),
                                  Text(
                                    _sourceLabel(
                                      widget.controller.library,
                                      entry.pageId,
                                    ),
                                    style: const TextStyle(
                                      color: muted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: '${entry.title} 수정',
                            onPressed: saving ? null : () => _edit(index),
                            icon: const Icon(CupertinoIcons.pencil),
                          ),
                        ],
                      ),
                      const Divider(height: 1, color: line),
                    ],
                  ],
                ),
              ),
              if (error != null)
                Text(error!, style: const TextStyle(color: _sundayInk)),
              if (entries.isNotEmpty)
                PaperActionFooter(
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: saving || selected.isEmpty ? null : _save,
                      child: Text(saving ? '담는 중' : '달력에 담기'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScheduleEditor extends StatefulWidget {
  const _ScheduleEditor({
    required this.entry,
    this.onSave,
    this.allowDelete = false,
  });
  final NoteSchedule entry;
  final Future<bool> Function(NoteSchedule)? onSave;
  final bool allowDelete;
  @override
  State<_ScheduleEditor> createState() => _ScheduleEditorState();
}

class _ScheduleEditorState extends State<_ScheduleEditor> {
  late final title = TextEditingController(text: widget.entry.title);
  late final date = TextEditingController(text: widget.entry.date);
  late final time = TextEditingController(
    text: widget.entry.minute == null
        ? ''
        : '${(widget.entry.minute! ~/ 60).toString().padLeft(2, '0')}:${(widget.entry.minute! % 60).toString().padLeft(2, '0')}',
  );
  late final endDate = TextEditingController(text: widget.entry.endDate ?? '');
  late bool weekly = widget.entry.weekly;
  late bool yearly = widget.entry.yearly;
  late NoteScheduleKind kind = widget.entry.displayKind;
  late final fields = Listenable.merge([title, date, time, endDate]);
  bool saving = false, confirmingDelete = false;
  bool get composing => [title, date, time, endDate].any(
    (field) =>
        field.value.isComposingRangeValid && !field.value.composing.isCollapsed,
  );
  String? error;
  @override
  void dispose() {
    title.dispose();
    date.dispose();
    time.dispose();
    endDate.dispose();
    super.dispose();
  }

  Future<void> _save({bool deleting = false}) async {
    if (saving || composing) return;
    final name = title.text.trim(),
        day = date.text.trim(),
        end = endDate.text.trim();
    final clock = time.text.trim();
    final pieces = clock.split(':');
    final h = int.tryParse(pieces.first),
        m = pieces.length == 2 ? int.tryParse(pieces.last) : null;
    final validTime =
        clock.isEmpty ||
        (h != null && m != null && h >= 0 && h < 24 && m >= 0 && m < 60);
    if (!deleting &&
        (name.isEmpty ||
            name.length > 5000 ||
            !validScheduleDate(day) ||
            !validTime ||
            (!weekly &&
                !yearly &&
                end.isNotEmpty &&
                (!validScheduleDate(end) || end.compareTo(day) < 0)))) {
      setState(() => error = '일정 이름과 날짜, 시간을 확인해 주세요.');
      return;
    }
    final original = widget.entry;
    final entry = original.edited(
      title: deleting ? original.title : name,
      date: deleting ? original.date : day,
      minute: deleting
          ? original.minute
          : clock.isEmpty
          ? null
          : h! * 60 + m!,
      endDate: deleting
          ? original.endDate
          : weekly || yearly || end.isEmpty
          ? null
          : end,
      weekly: deleting ? original.weekly : weekly,
      yearly: deleting ? original.yearly : yearly,
      kind: deleting ? original.kind : kind,
      deleted: deleting,
    );
    FocusScope.of(context).unfocus();
    if (widget.onSave == null) {
      Navigator.of(context).pop(entry);
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    final success = await widget.onSave!(entry);
    if (!mounted) return;
    setState(() {
      saving = false;
      if (!success) error = '일정을 저장하지 못했어요. 다시 시도해 주세요.';
    });
    if (success) Navigator.of(context).pop();
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? hint,
    TextInputType? type,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: TextField(
      controller: controller,
      enabled: !saving,
      keyboardType: type,
      decoration: InputDecoration(labelText: label, hintText: hint),
    ),
  );
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: fields,
    builder: (context, _) => PopScope(
      canPop: !saving && !composing,
      child: PaperPanel(
        header: PaperPanelHeader('일정 수정', canClose: !saving && !composing),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    _field('일정 이름', title),
                    _field(
                      '날짜',
                      date,
                      hint: '2026-12-23',
                      type: TextInputType.datetime,
                    ),
                    _field(
                      '시간',
                      time,
                      hint: '14:00',
                      type: TextInputType.datetime,
                    ),
                    Row(
                      children: [
                        const Text('종류', style: TextStyle(color: muted)),
                        const SizedBox(width: 20),
                        Expanded(
                          child: DropdownButton<NoteScheduleKind>(
                            key: const ValueKey('note-schedule-kind'),
                            value: kind,
                            isExpanded: true,
                            onChanged: saving || composing
                                ? null
                                : (value) {
                                    if (value != null) {
                                      setState(() => kind = value);
                                    }
                                  },
                            items: [
                              for (final choice in NoteScheduleKind.values)
                                DropdownMenuItem(
                                  value: choice,
                                  child: Text(
                                    choice.label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('매주 반복'),
                      value: weekly,
                      onChanged: saving
                          ? null
                          : (value) => setState(() {
                              weekly = value;
                              if (value) yearly = false;
                            }),
                    ),
                    SwitchListTile(
                      key: const ValueKey('note-schedule-yearly'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text('매년 반복'),
                      value: yearly,
                      onChanged: saving
                          ? null
                          : (value) => setState(() {
                              yearly = value;
                              if (value) weekly = false;
                            }),
                    ),
                    if (!weekly && !yearly)
                      _field(
                        '종료 날짜 (선택)',
                        endDate,
                        hint: '2026-12-25',
                        type: TextInputType.datetime,
                      ),
                    if (widget.allowDelete)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: saving || composing
                              ? null
                              : () => setState(() => confirmingDelete = true),
                          child: const Text(
                            '일정 삭제',
                            style: TextStyle(color: _sundayInk),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (confirmingDelete) ...[
                const Text('이 일정을 삭제할까요?'),
                PaperActionBar(
                  primary: TextButton(
                    onPressed: saving || composing
                        ? null
                        : () => _save(deleting: true),
                    child: const Text(
                      '삭제',
                      style: TextStyle(color: _sundayInk),
                    ),
                  ),
                  children: [
                    TextButton(
                      onPressed: saving
                          ? null
                          : () => setState(() => confirmingDelete = false),
                      child: const Text('취소'),
                    ),
                  ],
                ),
              ],
              if (error != null)
                Text(error!, style: const TextStyle(color: _sundayInk)),
              PaperActionFooter(
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: saving || composing || confirmingDelete
                        ? null
                        : () => _save(),
                    child: Text(saving ? '저장 중' : '저장'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
