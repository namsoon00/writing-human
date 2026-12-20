import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../data/library_controller.dart';
import '../data/model.dart';
import 'paper.dart';
import 'paper_panel.dart';

const _eventInk = Color(0xff69734b);
const _sundayInk = Color(0xff893e35);
const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

String _dayLabel(DateTime day) =>
    '${day.month}월 ${day.day}일 ${_weekdays[day.weekday - 1]}요일';
String _timeLabel(int? minute) {
  if (minute == null) return '시간 미정';
  final hour = minute ~/ 60;
  final minutes = minute % 60;
  return '${hour < 12 ? '오전' : '오후'} ${hour % 12 == 0 ? 12 : hour % 12}시${minutes == 0 ? '' : ' $minutes분'}';
}

String _scheduleLabel(NoteSchedule entry) =>
    '${entry.weekly ? '매주 ' : ''}${_dayLabel(DateTime.parse(entry.date))}${entry.endDate == null ? '' : ' ~ ${_dayLabel(DateTime.parse(entry.endDate!))}'} · ${_timeLabel(entry.minute)}';

List<NoteSchedule> pendingNoteSchedules(Library library, WritingPage page) {
  // Transcription and registered-source pages can contain fictional dates.
  final record = library.records
      .where((r) => r.id == page.recordId)
      .firstOrNull;
  if (record == null ||
      record.source.trim().isNotEmpty ||
      page.referenceOnly ||
      page.guidedOriginalId != null ||
      page.originalSlip != null ||
      page.passages.isNotEmpty) {
    return const [];
  }
  final existing = library.noteSchedules.map((entry) => entry.id).toSet();
  final anchor = DateTime.tryParse(page.writtenOn ?? '');
  if (anchor == null) return const [];
  return discoverNoteSchedules(
    page.id,
    page.text,
    anchor,
  ).where((entry) => !existing.contains(entry.id)).toList();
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

class _NoteCalendarState extends State<NoteCalendar> {
  late DateTime selected = widget.initialDate ?? DateTime.now();
  late DateTime month = DateTime(selected.year, selected.month);

  void _changeMonth(int offset) => setState(() {
    month = DateTime(month.year, month.month + offset);
    selected = month;
  });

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
      final start = month.weekday % 7;
      final length = DateTime(month.year, month.month + 1, 0).day;
      final weeks = (start + length + 6) ~/ 7;
      final dateKey = scheduleDate(selected);
      final dayPages = byDate[dateKey] ?? [];
      final dayEvents =
          events.where((entry) => entry.occursOn(selected)).toList()
            ..sort((a, b) => (a.minute ?? 1440).compareTo(b.minute ?? 1440));
      return PaperPanel(
        header: PaperPanelHeader(
          '달력',
          allowWritingReturn: false,
          action: (
            label: '오늘',
            icon: CupertinoIcons.calendar_today,
            onPressed: () => setState(() {
              selected = DateTime.now();
              month = DateTime(selected.year, selected.month);
            }),
            key: const ValueKey('calendar-today'),
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          children: [
            const _DoubleRule(),
            Row(
              children: [
                IconButton(
                  tooltip: '이전 달',
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(CupertinoIcons.chevron_left, size: 19),
                ),
                Expanded(
                  child: Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 7,
                      children: [
                        Text(
                          '${month.year}년',
                          style: const TextStyle(
                            fontFamily: 'NanumMyeongjo',
                            fontSize: 19,
                            color: brandInk,
                          ),
                        ),
                        Text(
                          '${month.month}',
                          style: const TextStyle(
                            fontFamily: 'NanumMyeongjo',
                            fontSize: 42,
                            color: brandInk,
                          ),
                        ),
                        const Text(
                          '월',
                          style: TextStyle(fontSize: 23, color: brandInk),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: '다음 달',
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(CupertinoIcons.chevron_right, size: 19),
                ),
              ],
            ),
            const _DoubleRule(),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final label in ['일', ..._weekdays.take(6)])
                  Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: TextStyle(
                          color: label == '일' ? _sundayInk : brandInk,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            for (var week = 0; week < weeks; week++)
              Row(
                children: [
                  for (var column = 0; column < 7; column++)
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final number = week * 7 + column - start + 1;
                          final day = DateTime(month.year, month.month, number);
                          final key = scheduleDate(day);
                          final valid = number >= 1 && number <= length;
                          return _CalendarCell(
                            day: valid ? day : null,
                            sunday: column == 0,
                            lastColumn: column == 6,
                            lastRow: week == weeks - 1,
                            selected: valid && key == dateKey,
                            hasRecord: valid && byDate.containsKey(key),
                            hasEvent:
                                valid &&
                                events.any((event) => event.occursOn(day)),
                            onSelect: () => setState(() => selected = day),
                          );
                        },
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 14),
            const Wrap(
              spacing: 20,
              children: [_Legend(brandInk, '기록'), _Legend(_eventInk, '일정')],
            ),
            const SizedBox(height: 16),
            const _DoubleRule(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                _dayLabel(selected),
                style: const TextStyle(fontSize: 20, color: brandInk),
              ),
            ),
            if (dayEvents.isEmpty && dayPages.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('이날의 기록과 일정이 없어요.', style: TextStyle(color: muted)),
              ),
            for (final entry in dayEvents) ...[
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => widget.onOpenPage(context, entry.pageId),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.title,
                              style: const TextStyle(fontSize: 19),
                            ),
                            Text(
                              '${_timeLabel(entry.minute)}${entry.weekly ? ' · 매주' : ''}',
                              style: const TextStyle(color: _eventInk),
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
                leading: const Icon(
                  CupertinoIcons.book,
                  color: brandInk,
                  size: 20,
                ),
                title: Text(
                  page.text.trim().isEmpty ? '사진 기록' : page.text.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(_sourceLabel(library, page.id)),
                trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
                onTap: () => widget.onOpenPage(context, page.id),
              ),
              const Divider(color: line, height: 1),
            ],
          ],
        ),
      );
    },
  );
}

class _CalendarCell extends StatelessWidget {
  const _CalendarCell({
    required this.day,
    required this.sunday,
    required this.lastColumn,
    required this.lastRow,
    required this.selected,
    required this.hasRecord,
    required this.hasEvent,
    required this.onSelect,
  });
  final DateTime? day;
  final bool sunday, lastColumn, lastRow, selected, hasRecord, hasEvent;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(19);
    final height = (textScale * 1.4 + 25).clamp(52.0, 160.0);
    final date = day;
    return Container(
      height: height,
      decoration: BoxDecoration(
        border: Border(
          top: const BorderSide(color: line, width: .6),
          right: lastColumn
              ? BorderSide.none
              : const BorderSide(color: line, width: .5),
          bottom: lastRow
              ? const BorderSide(color: line, width: .6)
              : BorderSide.none,
        ),
      ),
      child: date == null
          ? null
          : Semantics(
              button: true,
              selected: selected,
              label:
                  '${_dayLabel(date)}${hasRecord ? ', 기록 있음' : ''}${hasEvent ? ', 일정 있음' : ''}',
              child: InkWell(
                key: ValueKey('calendar-${scheduleDate(date)}'),
                onTap: onSelect,
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 40,
                    ),
                    decoration: selected
                        ? BoxDecoration(
                            border: Border.all(color: brandInk),
                            borderRadius: BorderRadius.circular(28),
                          )
                        : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 3,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExcludeSemantics(
                          child: Text(
                            '${date.day}',
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: serif,
                              fontSize: 19,
                              color: sunday ? _sundayInk : brandInk,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hasRecord) const _Dot(brandInk),
                            if (hasRecord && hasEvent) const SizedBox(width: 3),
                            if (hasEvent) const _Dot(_eventInk),
                          ],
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
  const _Legend(this.color, this.label);
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Dot(color),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: muted)),
    ],
  );
}

class _DoubleRule extends StatelessWidget {
  const _DoubleRule();
  @override
  Widget build(BuildContext context) => const Column(
    children: [
      Divider(height: 1, thickness: .8, color: line),
      SizedBox(height: 3),
      Divider(height: 1, thickness: .5, color: line),
    ],
  );
}

class NoteScheduleReview extends StatefulWidget {
  const NoteScheduleReview({
    super.key,
    required this.controller,
    required this.entries,
  });
  final LibraryController controller;
  final List<NoteSchedule> entries;
  @override
  State<NoteScheduleReview> createState() => _NoteScheduleReviewState();
}

class _NoteScheduleReviewState extends State<NoteScheduleReview> {
  late final entries = [...widget.entries];
  late final selected = entries.map((e) => e.id).toSet();
  bool saving = false;
  String? error;
  Future<void> _edit(int index) async {
    final updated = await Navigator.of(context).push(
      paperPanelRoute<NoteSchedule>(
        (_) => _ScheduleEditor(entry: entries[index]),
      ),
    );
    if (updated != null && mounted) setState(() => entries[index] = updated);
  }

  Future<void> _save() async {
    setState(() {
      saving = true;
      error = null;
    });
    final chosen = entries
        .where((entry) => selected.contains(entry.id))
        .toList();
    final success = await widget.controller.saveNoteSchedules(chosen);
    if (!mounted) return;
    setState(() {
      saving = false;
      if (!success) error = '일정을 저장하지 못했어요. 다시 시도해 주세요.';
    });
    if (success) Navigator.of(context).pop(chosen.first.date);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: PaperPanel(
      header: PaperPanelHeader('발견한 일정', canClose: !saving),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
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
            (end.isNotEmpty &&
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
          : weekly || end.isEmpty
          ? null
          : end,
      weekly: deleting ? original.weekly : weekly,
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
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('매주 반복'),
                      value: weekly,
                      onChanged: saving
                          ? null
                          : (value) => setState(() => weekly = value),
                    ),
                    if (!weekly)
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
