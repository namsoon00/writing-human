import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../data/model.dart';
import '../data/library_search.dart';
import '../data/writing_title.dart';
import '../source/original_scene.dart';
import '../source/work_illustrations.dart';
import '../source/originals.dart';
import '../source/photo_lines.dart';
import 'paper.dart';
import 'paper_word_text.dart';
import 'paper_panel.dart';
import 'original_edit.dart';
import 'original_credit.dart';
import 'original_list_item.dart';
import 'original_photo.dart';
import 'original_photo_crop.dart';
import '../data/original_photo_store.dart';
import 'original_reading_layout.dart';
import 'source_browser.dart';
import 'paper_search_field.dart';
import 'pencil_marks.dart';
import 'reflection_ink.dart';
import 'search_completions.dart';
import 'transcription_scene_note.dart';
import 'writing_pen.dart';

class SourceReading extends StatefulWidget {
  const SourceReading({
    super.key,
    required this.originals,
    required this.transcribeLabel,
    this.match,
    this.initialOriginalId,
    this.revealOriginalId,
    this.writingOriginalId,
    this.bookTitle,
    this.style = const WritingStyle(),
    this.onRegister,
    this.writingLocations = const {},
    this.startedIds = const {},
    this.initiallyUnwritten = false,
    this.onTranscribe,
    this.onExtractPhoto,
    this.onOpenWriting,
    this.onSetPosition,
    this.onRetry,
    this.onSaveReflection,
    this.onDelete,
    this.onEdit,
  });

  final List<RegisteredOriginal> originals;
  final Set<String> startedIds;
  final bool initiallyUnwritten;
  final String transcribeLabel;
  final OriginalMatch? match;
  final String? initialOriginalId,
      revealOriginalId,
      writingOriginalId,
      bookTitle;
  final WritingStyle style;
  final Future<RegisteredOriginal?> Function()? onRegister;
  final Map<String, ({Passage passage, bool marked})> writingLocations;
  final ValueChanged<RegisteredOriginal>? onTranscribe;
  final Future<RegisteredOriginal?> Function(RegisteredOriginal)?
  onExtractPhoto;
  final ValueChanged<Passage>? onOpenWriting;
  final Future<bool> Function(RegisteredOriginal, int)? onSetPosition;
  final VoidCallback? onRetry;
  final Future<bool> Function(RegisteredOriginal)? onDelete;
  final Future<RegisteredOriginal?> Function(
    RegisteredOriginal,
    String,
    String,
  )?
  onEdit;
  final Future<bool> Function(RegisteredOriginal, OriginalReflection?)?
  onSaveReflection;

  @override
  State<SourceReading> createState() => _SourceReadingState();
}

class _SourceReadingState extends State<SourceReading> {
  late String? selectedId = widget.initialOriginalId;
  late String? _recentlySavedId = widget.revealOriginalId;
  final searchField = TextEditingController();
  final _listScroll = ScrollController();
  final searchFocus = FocusNode(debugLabel: 'saved original search');
  String query = '';
  final reflectionField = TextEditingController();
  final reflectionFocus = FocusNode();
  final readingItem = GlobalKey();
  String? _readingId;
  bool _openedFromList = false;
  RegisteredOriginal? _editingOriginal;
  Timer? _autosave;
  Future<void>? _inFlight;
  String _saved = '';
  bool _leaveEditor = false;
  late _SavedOriginalView _view = widget.initiallyUnwritten
      ? _SavedOriginalView.unwritten
      : _SavedOriginalView.all;
  bool saving = false, failed = false;
  bool _choosingPosition = false, _positionFailed = false;
  int? _sourcePosition;
  PencilMark? draftMark;

  bool get editing => _editingOriginal != null;
  bool get _composing =>
      reflectionField.value.isComposingRangeValid &&
      !reflectionField.value.composing.isCollapsed;
  String get _draft => reflectionField.text.trim();
  bool get _canLeave =>
      !saving && !_composing && !failed && (!editing || _draft == _saved);

  bool _isMarked(RegisteredOriginal item) =>
      item.reflection?.mark != null ||
      widget.writingLocations[item.id]?.marked == true;

  bool _isUnwritten(RegisteredOriginal item) =>
      (item.canTranscribe || item.photoId != null) &&
      !widget.startedIds.contains(item.id);

  void _selectView(_SavedOriginalView view) {
    if (_view == view) return;
    setState(() => _view = view);
    if (_listScroll.hasClients) _listScroll.jumpTo(0);
  }

  @override
  void initState() {
    super.initState();
    reflectionField.addListener(_reflectionChanged);
    reflectionFocus.addListener(_focusChanged);
  }

  Iterable<String> _searchFields(Iterable<RegisteredOriginal> originals) sync* {
    for (final item in originals) {
      yield* item.citation.split(' · ');
      yield item.text.replaceAll(_previewWhitespace, ' ');
    }
  }

  void _clearSearch() {
    searchField.clear();
    searchFocus.unfocus();
    setState(() => query = '');
  }

  void _open(String id, {bool fromList = false}) {
    searchFocus.unfocus();
    setState(() {
      selectedId = id;
      _openedFromList = fromList;
    });
  }

  void _showList() {
    final restoreScrollOffset = _openedFromList;
    setState(() {
      _readingId = selectedId;
      _openedFromList = false;
      if (_view == _SavedOriginalView.marked &&
          !widget.originals.any(
            (item) => item.id == selectedId && _isMarked(item),
          )) {
        _view = _SavedOriginalView.all;
      }
      selectedId = null;
    });
    if (restoreScrollOffset) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final item = readingItem.currentContext;
      if (item != null) Scrollable.ensureVisible(item, alignment: .35);
    });
  }

  Future<void> _register() async {
    searchFocus.unfocus();
    final registered = await widget.onRegister!();
    if (!mounted || registered == null) return;
    searchField.clear();
    setState(() {
      query = '';
      if (_view == _SavedOriginalView.marked ||
          (_view == _SavedOriginalView.unwritten &&
              !_isUnwritten(registered))) {
        _view = _SavedOriginalView.all;
      }
      _recentlySavedId = registered.id;
    });
    if (_listScroll.hasClients) _listScroll.jumpTo(0);
  }

  @override
  void dispose() {
    _autosave?.cancel();
    searchField.dispose();
    _listScroll.dispose();
    searchFocus.dispose();
    reflectionField.dispose();
    reflectionFocus.dispose();
    super.dispose();
  }

  void _editReflection(RegisteredOriginal original, OriginalMatch? match) {
    final text = original.reflection?.text ?? '';
    _saved = text.trim();
    _leaveEditor = false;
    reflectionField.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {
      _editingOriginal = original;
      failed = false;
      draftMark =
          original.reflection?.mark ??
          (match != null && match.end > match.start
              ? PencilMark(match.start, match.end)
              : null);
    });
  }

  void _reflectionChanged() {
    if (!editing) return;
    _autosave?.cancel();
    if (!_composing && (_draft != _saved || _leaveEditor)) {
      _autosave = Timer(
        const Duration(milliseconds: 350),
        () => unawaited(_flush()),
      );
    }
    setState(() {});
  }

  void _focusChanged() {
    if (!editing || reflectionFocus.hasFocus) return;
    _leaveEditor = true;
    unawaited(_flush());
  }

  Future<void> _flush() async {
    _autosave?.cancel();
    while (_inFlight != null) {
      await _inFlight;
    }
    if (!mounted || _composing || !editing) return;
    if (_draft != _saved || failed) {
      final original = _editingOriginal!;
      final draft = _draft;
      setState(() {
        saving = true;
        failed = false;
      });
      final pending = () async {
        var success = false;
        try {
          success = await widget.onSaveReflection!(
            original,
            draft.isEmpty ? null : OriginalReflection(draft, mark: draftMark),
          );
        } catch (_) {
          success = false;
        } finally {
          if (mounted) {
            setState(() {
              saving = false;
              failed = !success;
              if (success) _saved = draft;
            });
          }
        }
      }();
      _inFlight = pending;
      try {
        await pending;
      } finally {
        _inFlight = null;
      }
      if (!mounted || failed || _composing) return;
      if (_draft != _saved && _leaveEditor) {
        await _flush();
        return;
      }
    }
    if (_leaveEditor && _canLeave) setState(() => _editingOriginal = null);
  }

  Future<void> _navigate(VoidCallback action) async {
    if (_composing) return;
    if (editing) {
      _leaveEditor = true;
      reflectionFocus.unfocus();
      await _flush();
    }
    if (mounted && _canLeave && ModalRoute.of(context)?.isCurrent == true) {
      action();
    }
  }

  Future<void> _editOriginal(RegisteredOriginal original, Color color) async {
    if (!_canLeave) return;
    final saved = await Navigator.of(context).push(
      paperPanelRoute<RegisteredOriginal>(
        (_) => OriginalEdit(
          original: original,
          color: color,
          style: widget.style,
          onSave: (text, citation) => widget.onEdit!(original, text, citation),
        ),
        color: color,
      ),
    );
    if (mounted && saved != null) _open(saved.id);
  }

  Future<void> _delete(RegisteredOriginal original) async {
    if (!_canLeave || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('원문을 삭제할까요?'),
        content: const Text('이 원문과 원문에 남긴 느낀 점이 삭제돼요. 이미 작성한 필사는 남아요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('삭제', style: TextStyle(color: burgundy)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || !_canLeave) return;
    setState(() => saving = true);
    var deleted = false;
    try {
      deleted = await widget.onDelete!(original);
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
          if (deleted) selectedId = null;
        });
      }
    }
    if (mounted && !deleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('원문을 삭제하지 못했어요. 다시 시도해 주세요.')),
      );
    }
  }

  Future<void> _extractPhoto(RegisteredOriginal original) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      final updated = await widget.onExtractPhoto!(original);
      if (mounted && updated != null) _open(updated.id);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _writePhoto(RegisteredOriginal original) async {
    if (saving || original.photoId == null) return;
    setState(() => saving = true);
    try {
      final bytes = await const OriginalPhotoStore().load(original.photoId!);
      if (!mounted) return;
      if (bytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('이 기기에 원본 사진이 없어요. 사진을 담은 기기에서 열어 주세요.'),
          ),
        );
        return;
      }
      final chosen = await chooseOriginalPhotoRegion(
        context,
        bytes,
        color: originalPanelColor,
        current: original.photoRegion,
      );
      if (!mounted || chosen == null) return;
      widget.onTranscribe?.call(
        original.withDetails(
          reflection: original.reflection,
          writingRange: original.writingRange,
          photoGuide: true,
          photoRegion: chosen.region,
          clearPhotoRegion: chosen.region == null,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('사진을 열지 못했어요. 다시 시도해 주세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _showPhoto(RegisteredOriginal original) => showOriginalPhoto(
    context,
    original.photoId!,
    color: originalPanelColor,
    original: original,
  );

  Widget _saveNotice(String message, VoidCallback? onRetry) => Row(
    children: [
      Expanded(child: Semantics(liveRegion: true, child: Text(message))),
      TextButton(onPressed: onRetry, child: const Text('다시 저장')),
    ],
  );

  void _stopChoosingPosition() => setState(() {
    _choosingPosition = false;
    _positionFailed = false;
    _sourcePosition = null;
  });

  Future<void> _setPosition(RegisteredOriginal original) async {
    final offset = _sourcePosition;
    if (offset == null || saving) return;
    setState(() {
      saving = true;
      _positionFailed = false;
    });
    var saved = false;
    try {
      saved = await widget.onSetPosition!(original, offset);
    } on Exception {
      saved = false;
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
          _positionFailed = !saved;
        });
      }
    }
  }

  Widget _originalMenu(
    RegisteredOriginal original,
  ) => PopupMenuButton<_OriginalAction>(
    tooltip: '원문 더 보기',
    icon: const Icon(CupertinoIcons.ellipsis, size: 19),
    enabled: !saving,
    itemBuilder: (_) => [
      if (original.citation.trim().isNotEmpty)
        const PopupMenuItem(
          value: _OriginalAction.credit,
          child: Text('출처 정보'),
        ),
      if (widget.onSetPosition != null &&
          original.id == widget.match?.original.id &&
          original.text == widget.match?.original.text)
        const PopupMenuItem(
          value: _OriginalAction.position,
          child: Text('필사 위치 고르기'),
        ),
      if (widget.onEdit != null)
        const PopupMenuItem(value: _OriginalAction.edit, child: Text('원문 수정')),
      if (widget.onDelete != null)
        const PopupMenuItem(
          value: _OriginalAction.delete,
          child: Text('원문 삭제', style: TextStyle(color: burgundy)),
        ),
    ],
    onSelected: (action) => switch (action) {
      _OriginalAction.credit => showOriginalCredit(context, original.citation),
      _OriginalAction.position => setState(() => _choosingPosition = true),
      _OriginalAction.edit => _editOriginal(original, originalPanelColor),
      _OriginalAction.delete => _delete(original),
    },
  );

  Widget _emptyLibrary() => Center(
    child: SingleChildScrollView(
      child: Text(
        widget.onRegister == null
            ? '담은 원문이 없어요.'
            : '담은 원문이 없어요. 위에서 원문을 담아 보세요.',
        textAlign: TextAlign.center,
      ),
    ),
  );

  Widget _readingActions(RegisteredOriginal original) {
    final transcribe = widget.onTranscribe;
    final writing = widget.writingLocations[original.id]?.passage;
    final resume =
        (original.canTranscribe || original.photoId != null) &&
            widget.onOpenWriting != null
        ? writing
        : null;
    final link = original.canTranscribe
        ? null
        : RegisteredOriginal.webLink(original.citation);
    void startTranscription() => transcribe!(
      !original.photoGuide
          ? original
          : original.withDetails(
              reflection: original.reflection,
              writingRange: original.writingRange,
              photoGuide: false,
            ),
    );

    final actions = <Widget>[
      if (resume != null)
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const ValueKey('source-open-writing'),
            onPressed: saving ? null : () => widget.onOpenWriting!(resume),
            icon: const Icon(CupertinoIcons.book, size: 18),
            label: const Text('이어서 쓰기'),
            style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
          ),
        ),
      if (link != null)
        TextButton(
          onPressed: () => openSourceBrowser(
            context,
            url: link,
            title: '원문 링크',
            launchLabel: '링크 열기',
            hasCitation: true,
          ),
          child: const Text('링크 열기'),
        ),
      if (transcribe != null && original.photoId != null)
        TextButton.icon(
          onPressed: saving ? null : () => _writePhoto(original),
          icon: const Icon(CupertinoIcons.photo),
          label: const Text('사진 보며 필사하기'),
        ),
      if (transcribe != null &&
          (original.canTranscribe || original.photoId == null))
        original.canTranscribe && resume == null
            ? SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('source-start-transcription'),
                  onPressed: saving ? null : startTranscription,
                  icon: const Icon(CupertinoIcons.pencil, size: 18),
                  label: Text(
                    widget.transcribeLabel,
                    textAlign: TextAlign.center,
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 56),
                  ),
                ),
              )
            : TextButton(
                onPressed: saving ? null : startTranscription,
                key: const ValueKey('source-start-transcription'),
                child: Text(
                  resume != null ? '새로 필사하기' : widget.transcribeLabel,
                ),
              ),
    ];
    if (actions.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 24),
        if (original.canTranscribe && transcribe != null && resume == null)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              '새 글의 첫 쪽에서 시작해요.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.5, color: muted),
            ),
          ),
        ...actions,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final original = widget.originals
        .where((item) => item.id == selectedId)
        .firstOrNull;
    final previousMatch = widget.match;
    final match =
        previousMatch != null &&
            original?.id == previousMatch.original.id &&
            original?.text == previousMatch.original.text
        ? previousMatch
        : null;
    final reflection = original?.reflection;
    final searching = original == null && widget.originals.isNotEmpty;
    final pattern = searching ? originalSearchPattern(query) : null;
    final bookTitle = widget.bookTitle?.trim() ?? '';
    final scopedOriginals = switch (_view) {
      _SavedOriginalView.all => widget.originals,
      _SavedOriginalView.unwritten => widget.originals.where(_isUnwritten),
      _SavedOriginalView.marked => widget.originals.where(_isMarked),
    };
    final visibleOriginals =
        scopedOriginals
            .where(
              (item) =>
                  pattern == null ||
                  pattern.hasMatch(item.citation) ||
                  pattern.hasMatch(item.text),
            )
            .indexed
            .toList()
          ..sort((a, b) {
            final firstSaved = a.$2.id == _recentlySavedId;
            final secondSaved = b.$2.id == _recentlySavedId;
            if (firstSaved != secondSaved) return firstSaved ? -1 : 1;
            final byDate = (b.$2.registeredAt ?? 0).compareTo(
              a.$2.registeredAt ?? 0,
            );
            return byDate == 0 ? b.$1.compareTo(a.$1) : byDate;
          });
    final mark = editing ? draftMark : reflection?.mark;
    final note =
        original == null ||
            original.text.trim().isEmpty ||
            (!editing && reflection == null)
        ? null
        : _ReflectionNote(
            controller: editing ? reflectionField : null,
            focus: reflectionFocus,
            text: reflection?.text,
            onEdit: widget.onSaveReflection == null
                ? null
                : () => _editReflection(original, match),
          );
    final style = widget.style;
    final inlineNote = editing || reflection != null;
    final originalText = original == null
        ? null
        : _OriginalText(
            key: ValueKey(original.id),
            original: original,
            style: style,
            match: match,
            mark: mark,
            note: inlineNote && !_choosingPosition ? note : null,
            onPosition: !_choosingPosition || saving
                ? null
                : (offset) {
                    final range = match?.useWritingRange == true
                        ? original.writingRange
                        : null;
                    final start = range?.start ?? 0;
                    final end = range?.end ?? original.text.length;
                    final slice = original.text.substring(start, end);
                    final first = end - slice.trimLeft().length;
                    final next = offset >= first && offset < end
                        ? offset
                        : null;
                    if (next != _sourcePosition || _positionFailed) {
                      setState(() {
                        _sourcePosition = next;
                        _positionFailed = false;
                      });
                    }
                  },
            selecting: _choosingPosition,
            footer: !original.canTranscribe || editing || _choosingPosition
                ? null
                : _SourceAttribution(
                    original: original,
                    onOpenPhoto: original.photoId == null || saving
                        ? null
                        : () => _showPhoto(original),
                  ),
            editing: editing,
          );
    const panel = originalPanelColor;
    final internalBack = original != null && _openedFromList;
    final localBack = internalBack || _choosingPosition;
    void back() {
      if (_choosingPosition) {
        if (!saving) _stopChoosingPosition();
      } else if (internalBack) {
        _showList();
      } else {
        Navigator.pop(context);
      }
    }

    final resume = original == null
        ? null
        : widget.writingLocations[original.id]?.passage;
    final resumesOrigin =
        resume != null &&
        resume.page.id ==
            PaperNavigationScope.maybeOf(context)?.currentWritingPageId?.call();
    final navigation = PaperNavigationScope.maybeOf(context);
    navigation?.name(
      context,
      _choosingPosition
          ? '필사 위치'
          : original == null
          ? '담은 원문'
          : '원문',
    );
    final registrationHeader = original == null && widget.onRegister != null;
    final showWritingReturn =
        !editing &&
        !resumesOrigin &&
        !_choosingPosition &&
        (internalBack || navigation?.hasParentScreen(context) == true);
    final backButton = PaperBackButton(
      label: _choosingPosition
          ? '원문'
          : internalBack
          ? '담은 원문'
          : null,
      enabled: !saving,
      onPressed: () => _navigate(back),
    );
    return PopScope(
      canPop: _canLeave && !editing && !localBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !saving && !_composing && !failed) {
          unawaited(_navigate(back));
        }
      },
      child: PaperInternalBack(
        enabled: localBack && _canLeave && !editing,
        onBack: () => _navigate(back),
        child: PaperPanel(
          key: const ValueKey('source-paper'),
          color: panel,
          header: registrationHeader
              ? PaperTitledActionHeader(
                  title: '담은 원문',
                  leading: backButton,
                  actionLabel: '담기',
                  actionName: '원문 담기',
                  actionIcon: CupertinoIcons.plus,
                  actionKey: const ValueKey('original-list-register'),
                  onPressed: saving ? null : _register,
                )
              : null,
          child: Padding(
            padding: original == null
                ? EdgeInsets.fromLTRB(
                    PaperLayout.pageGutter,
                    registrationHeader ? 0 : 12,
                    PaperLayout.pageGutter,
                    12,
                  )
                : const EdgeInsets.fromLTRB(24, 2, 24, 12),
            child: Column(
              children: [
                if (!registrationHeader)
                  PaperHeaderRow(
                    compactActions: original == null || _choosingPosition,
                    children: [
                      backButton,
                      Expanded(
                        child: PaperPanelTitle(
                          _choosingPosition
                              ? '필사 위치'
                              : original != null &&
                                    !original.canTranscribe &&
                                    originalCredit(original.citation).isNotEmpty
                              ? originalCredit(original.citation)
                              : original == null
                              ? '담은 원문'
                              : '원문',
                          fontSize: PaperLayout.screenTitleSize,
                        ),
                      ),
                      if (original != null &&
                          !editing &&
                          !_choosingPosition &&
                          (original.citation.trim().isNotEmpty ||
                              widget.onSetPosition != null ||
                              widget.onEdit != null ||
                              widget.onDelete != null))
                        _originalMenu(original),
                      if (showWritingReturn)
                        PaperWritingReturn(force: internalBack),
                    ],
                  ),
                if (_choosingPosition)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('이어 쓸 글자의 앞을 눌러 주세요.'),
                  ),
                if (original != null && !internalBack && !_choosingPosition)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Tooltip(
                      message: '담은 원문',
                      child: TextButton(
                        onPressed: () => _navigate(_showList),
                        child: const Text('담은 원문'),
                      ),
                    ),
                  ),
                if (original == null &&
                    (bookTitle.isNotEmpty ||
                        (registrationHeader && showWritingReturn)))
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          bookTitle,
                          style: const TextStyle(color: muted, fontSize: 14),
                        ),
                      ),
                      if (registrationHeader && showWritingReturn)
                        const PaperWritingReturn(),
                    ],
                  ),
                if (searching) ...[
                  const SizedBox(height: 10),
                  const Divider(color: line, height: 1),
                  const SizedBox(height: 7),
                  PaperSearchField(
                    fieldKey: const ValueKey('saved-original-search'),
                    controller: searchField,
                    focusNode: searchFocus,
                    hint: '담은 원문 찾기',
                    onSubmitted: (_) => searchFocus.unfocus(),
                    onChanged: (value) => setState(() => query = value),
                    onClear: query.isEmpty ? null : _clearSearch,
                  ),
                  const SizedBox(height: 4),
                  _SavedOriginalViews(selected: _view, onSelected: _selectView),
                  const Divider(color: line, height: 1),
                  const SizedBox(height: 8),
                ] else
                  const Divider(),
                if (widget.onRetry != null && !editing && !_choosingPosition)
                  _saveNotice('원문을 저장하지 못했어요.', widget.onRetry),
                Expanded(
                  key: const ValueKey('source-reading-content'),
                  child: original != null
                      ? Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: original.canTranscribe
                              ? originalText!
                              : OriginalReadingLayout(
                                  original: original,
                                  onOpenPhoto:
                                      original.photoId == null || saving
                                      ? null
                                      : () => _showPhoto(original),
                                  child: originalText!,
                                ),
                        )
                      : widget.originals.isEmpty
                      ? _emptyLibrary()
                      : CustomScrollView(
                          key: const PageStorageKey('saved-original-list'),
                          controller: _listScroll,
                          slivers: [
                            if (pattern == null &&
                                _view != _SavedOriginalView.marked &&
                                visibleOriginals.firstOrNull?.$2.id ==
                                    _recentlySavedId &&
                                _recentlySavedId != null)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Semantics(
                                    liveRegion: true,
                                    child: const Text('원문을 담았어요.'),
                                  ),
                                ),
                              ),
                            SliverToBoxAdapter(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 48,
                                ),
                                child: SearchCompletions(
                                  controller: searchField,
                                  focusNode: searchFocus,
                                  options: (query) => searchCompletions(
                                    query.replaceAll(_previewWhitespace, ' '),
                                    _searchFields(scopedOriginals),
                                  ),
                                  onSelected: (value) =>
                                      setState(() => query = value),
                                ),
                              ),
                            ),
                            if (visibleOriginals.isEmpty)
                              SliverFillRemaining(
                                hasScrollBody: false,
                                child: Center(
                                  child: Text(
                                    pattern != null
                                        ? '일치하는 원문이 없어요.'
                                        : _view == _SavedOriginalView.unwritten
                                        ? '아직 안 쓴 원문이 없어요.'
                                        : '밑칠한 구절이 없어요.',
                                  ),
                                ),
                              )
                            else
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(0, 2, 2, 16),
                                sliver: SliverList.builder(
                                  itemCount: visibleOriginals.length,
                                  itemBuilder: (context, index) {
                                    final item = visibleOriginals[index].$2;
                                    final artwork = originalIllustration(item);
                                    return OriginalListItem(
                                      key: item.id == _readingId
                                          ? readingItem
                                          : ValueKey(item.id),
                                      title: _originalPreview(item, pattern),
                                      subtitle:
                                          item.citation.isEmpty ||
                                              (!item.canTranscribe &&
                                                  item.photoId == null)
                                          ? null
                                          : originalCredit(item.citation),
                                      statusLabel:
                                          item.id == widget.writingOriginalId
                                          ? '쓰는 중'
                                          : null,
                                      photoId: item.photoId,
                                      illustration: artwork,
                                      onTap: () =>
                                          _open(item.id, fromList: true),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                ),
                if (original != null &&
                    original.photoId != null &&
                    !original.canTranscribe &&
                    widget.onExtractPhoto != null &&
                    !editing)
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 6),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: saving
                            ? null
                            : () => _extractPhoto(original),
                        icon: const Icon(
                          CupertinoIcons.doc_text_viewfinder,
                          size: 17,
                        ),
                        label: const Text(
                          '사진에서 글자 읽기',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                if (original != null && _choosingPosition) ...[
                  const Divider(height: 24),
                  if (_positionFailed)
                    Semantics(
                      liveRegion: true,
                      child: const Text('필사 위치를 저장하지 못했어요.'),
                    ),
                  FilledButton(
                    onPressed: saving || _sourcePosition == null
                        ? null
                        : () => _setPosition(original),
                    child: Text(_positionFailed ? '다시 저장' : '이 위치에서 이어 쓰기'),
                  ),
                ] else if (original != null && !editing)
                  _readingActions(original),
                if (failed && editing)
                  _saveNotice('느낀 점을 저장하지 못했어요.', _composing ? null : _flush),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _OriginalAction { credit, position, edit, delete }

enum _SavedOriginalView {
  all('전체', 'all-originals-filter'),
  unwritten('아직 안 쓴 원문', 'unwritten-original-filter'),
  marked('밑칠한 원문', 'saved-original-marks');

  const _SavedOriginalView(this.label, this.key);
  final String label, key;
}

class _SavedOriginalViews extends StatelessWidget {
  const _SavedOriginalViews({required this.selected, required this.onSelected});

  final _SavedOriginalView selected;
  final ValueChanged<_SavedOriginalView> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final view in _SavedOriginalView.values)
          MergeSemantics(
            key: ValueKey(view.key),
            child: Semantics(
              button: true,
              selected: selected == view,
              child: TextButton(
                isSemanticButton: false,
                onPressed: () => onSelected(view),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, PaperLayout.minTarget),
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 6, 4),
                  foregroundColor: selected == view ? brandInk : muted,
                ),
                child: InkMarkedLabel(
                  visible: selected == view,
                  emphasized: true,
                  reserveSpace: false,
                  child: Text(view.label),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _OriginalText extends StatefulWidget {
  const _OriginalText({
    super.key,
    required this.original,
    required this.style,
    this.match,
    this.mark,
    this.note,
    this.footer,
    required this.editing,
    this.selecting = false,
    this.onPosition,
  });

  final RegisteredOriginal original;
  final WritingStyle style;
  final OriginalMatch? match;
  final PencilMark? mark;
  final Widget? note, footer;
  final bool editing, selecting;
  final ValueChanged<int>? onPosition;

  @override
  State<_OriginalText> createState() => _OriginalTextState();
}

final _sentenceEnd = RegExp(r'[.!?。！？]+|\n');
final _previewWhitespace = RegExp(r'\s+');

String _originalPreview(RegisteredOriginal item, RegExp? pattern) {
  if (item.text.trim().isEmpty) {
    if (item.photoId != null) return '원본 사진';
    return item.citation;
  }
  final text = item.text.replaceAll(_previewWhitespace, ' ').trim();
  final match = pattern?.firstMatch(text);
  return match == null
      ? searchExcerpt(text, 0, 50)
      : searchExcerpt(text, match.start, match.end);
}

class _OriginalTextState extends State<_OriginalText> {
  final scroll = ScrollController();
  final beforeNote = GlobalKey();
  final afterNote = GlobalKey();
  final noteKey = GlobalKey();
  late OriginalScene? _scene = OriginalScene.forOriginal(widget.original);
  double? _readingOffset;
  late bool _groupedExercise = widget.match == null && widget.mark == null;
  double _exerciseWholeOffset = 0;
  double _exerciseGroupedOffset = 0;

  @override
  void didUpdateWidget(_OriginalText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selecting != widget.selecting) {
      _moveBetweenReadingAndSelection();
    }
    if (oldWidget.original.photoId != widget.original.photoId ||
        oldWidget.original.text != widget.original.text ||
        oldWidget.original.citation != widget.original.citation ||
        oldWidget.original.writingRange != widget.original.writingRange) {
      _scene = OriginalScene.forOriginal(widget.original);
    }
    if (widget.editing && !oldWidget.editing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final field = noteKey.currentContext;
        if (field != null) Scrollable.ensureVisible(field, alignment: .7);
      });
    }
  }

  double _offsetOf(RenderObject target) =>
      RenderAbstractViewport.of(target).getOffsetToReveal(target, 0).offset;

  T? _textRenderObject<T extends RenderObject>(RenderObject? root) {
    if (root is T) return root;
    T? result;
    root?.visitChildren((child) {
      result ??= _textRenderObject<T>(child);
    });
    return result;
  }

  ({GlobalKey section, TextPosition position, double inset})? _readingAnchor(
    double pixels,
  ) {
    final after = afterNote.currentContext?.findRenderObject();
    final note = noteKey.currentContext?.findRenderObject();
    final section = after != null && pixels >= _offsetOf(note ?? after)
        ? afterNote
        : beforeNote;
    final paragraph = _textRenderObject<RenderParagraph>(
      section.currentContext?.findRenderObject(),
    );
    if (paragraph == null || !paragraph.hasSize) return null;
    final y = (pixels - _offsetOf(paragraph)).clamp(0.0, paragraph.size.height);
    final x = paragraph.textDirection == TextDirection.rtl
        ? paragraph.size.width
        : 0.0;
    final position = paragraph.getPositionForOffset(Offset(x, y));
    final inset = paragraph.getOffsetForCaret(position, Rect.zero).dy - y;
    return (section: section, position: position, inset: inset);
  }

  void _moveBetweenReadingAndSelection() {
    if (!scroll.hasClients) return;
    final selecting = widget.selecting;
    final offset = selecting ? scroll.offset : _readingOffset;
    _readingOffset = selecting ? offset : null;
    if (offset == null) return;
    // The selection cursor changes wrapping, and the reading note is hidden.
    // Anchor selection to the visible text and cancellation to the reading offset.
    final enteringFromGroup =
        selecting &&
        _groupedExercise &&
        widget.original.exerciseParts.isNotEmpty;
    final anchor = selecting && !enteringFromGroup
        ? _readingAnchor(offset)
        : null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.selecting != selecting || !scroll.hasClients) {
        return;
      }
      var destination = enteringFromGroup ? _exerciseWholeOffset : offset;
      if (anchor != null) {
        final editable = _textRenderObject<RenderEditable>(
          anchor.section.currentContext?.findRenderObject(),
        );
        if (editable != null && editable.hasSize) {
          destination =
              _offsetOf(editable) +
              editable.getLocalRectForCaret(anchor.position).top -
              anchor.inset;
        }
      }
      final pixels = destination.clamp(0.0, scroll.position.maxScrollExtent);
      if (scroll.offset != pixels) scroll.jumpTo(pixels);
    });
  }

  bool positioned = false;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  TextStyle get _readingStyle => writingTextStyle(
    widget.style.fontIndex,
    size: widget.style.fontSize,
    color: penColors[widget.style.penIndex],
    useDevelopmentTypeface: widget.style.useDevelopmentTypeface,
  ).copyWith(height: 1.8, letterSpacing: 0);

  TextSpan _span(String text, int from, int to) {
    final style = widget.style;
    final pencil = style.bookDetails.pencil;
    final mark = pencil.enabled ? widget.mark : null;
    final current = widget.match;
    final match =
        current != null &&
            (mark == null ||
                current.end <= mark.start ||
                current.start >= mark.end)
        ? current
        : null;
    final boundaries = {
      from,
      to,
      if (mark != null) ...[
        mark.start.clamp(from, to),
        mark.end.clamp(from, to),
      ],
      if (match != null) ...[
        match.start.clamp(from, to),
        match.end.clamp(from, to),
      ],
    }.toList()..sort();
    return TextSpan(
      style: _readingStyle,
      children: [
        for (var i = 0; i + 1 < boundaries.length; i++)
          TextSpan(
            text: text.substring(boundaries[i], boundaries[i + 1]),
            style:
                mark != null &&
                    boundaries[i] >= mark.start &&
                    boundaries[i] < mark.end
                ? passageWashStyle(pencil)
                : match != null &&
                      boundaries[i] >= match.start &&
                      boundaries[i] < match.end
                ? const TextStyle(backgroundColor: Color(0x30a78356))
                : null,
          ),
      ],
    );
  }

  Widget _body(TextSpan span, int start, {Key? key}) {
    if (!widget.selecting) {
      final original = widget.original.text.substring(
        start,
        start + span.toPlainText().length,
      );
      return Text.rich(
        span,
        key: key,
        semanticsLabel: span.toPlainText() == original ? null : original,
      );
    }
    return SelectableText.rich(
      span,
      key: key,
      showCursor: true,
      cursorWidth: 1.5,
      cursorColor: brandInk,
      contextMenuBuilder: (_, _) => const SizedBox.shrink(),
      onSelectionChanged: (selection, cause) {
        if (selection.isValid && cause != null) {
          widget.onPosition?.call(start + selection.start);
        }
      },
    );
  }

  Widget _exerciseViewSelector(bool grouped) => PaperActionBar(
    children: [
      for (final value in [true, false])
        TextButton(
          key: ValueKey(
            value ? 'original-exercise-grouped' : 'original-exercise-whole',
          ),
          onPressed: () {
            if (_groupedExercise == value) return;
            if (scroll.hasClients) {
              if (_groupedExercise) {
                _exerciseGroupedOffset = scroll.offset;
              } else {
                _exerciseWholeOffset = scroll.offset;
              }
            }
            setState(() => _groupedExercise = value);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || !scroll.hasClients || _groupedExercise != value) {
                return;
              }
              final offset = value
                  ? _exerciseGroupedOffset
                  : _exerciseWholeOffset;
              scroll.jumpTo(offset.clamp(0.0, scroll.position.maxScrollExtent));
            });
          },
          child: InkMarkedLabel(
            visible: grouped == value,
            emphasized: grouped == value,
            child: Text(value ? '문항별 보기' : '전체 글'),
          ),
        ),
    ],
  );

  String _exerciseText(Iterable<OriginalExercisePart> parts) {
    final text = widget.original.text;
    final buffer = StringBuffer();
    OriginalExercisePart? previous;
    for (final part in parts) {
      if (previous != null) {
        final gap = text.substring(previous.range.end, part.range.start);
        buffer.write(gap.trim().isEmpty ? gap : '\n');
      }
      buffer.write(text.substring(part.range.start, part.range.end));
      previous = part;
    }
    return buffer.toString();
  }

  Widget _exerciseGroups() {
    final original = widget.original;
    final groups = <int, List<OriginalExercisePart>>{};
    for (final part in original.exerciseParts) {
      (groups[part.question] ??= []).add(part);
    }
    final unclassified = <String>[];
    var end = 0;
    for (final part in original.exerciseParts) {
      final gap = original.text.substring(end, part.range.start).trim();
      if (gap.isNotEmpty) unclassified.add(gap);
      end = part.range.end;
    }
    final remaining = original.text.substring(end).trim();
    if (remaining.isNotEmpty) unclassified.add(remaining);
    final style = writingTextStyle(
      widget.style.fontIndex,
      size: widget.style.fontSize,
      color: penColors[widget.style.penIndex],
      useDevelopmentTypeface: widget.style.useDevelopmentTypeface,
    ).copyWith(height: 1.8, letterSpacing: 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in groups.values) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Text(
              group.first.label,
              style: const TextStyle(color: brandInk, fontSize: 16),
            ),
          ),
          for (final kind in ExercisePartKind.values)
            if (group.any((part) => part.kind == kind)) ...[
              Text(switch (kind) {
                ExercisePartKind.problem => '문제',
                ExercisePartKind.explanation => '공식 해설',
                ExercisePartKind.personalSolution => '내 풀이',
              }, style: const TextStyle(color: muted, fontSize: 14)),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _exerciseText(group.where((part) => part.kind == kind)),
                  style: style,
                ),
              ),
            ],
          const Divider(height: 16),
        ],
        if (unclassified.isNotEmpty) ...[
          const Text('그 밖의 글', style: TextStyle(color: muted, fontSize: 14)),
          Text(unclassified.join('\n\n'), style: style),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.original.text;
    if (text.trim().isEmpty) return const Center(child: Text('출처를 남긴 기록입니다.'));
    final canGroup =
        widget.original.exerciseParts.isNotEmpty &&
        !widget.editing &&
        !widget.selecting;
    final grouped = canGroup && _groupedExercise;
    final mark = widget.mark;
    final noteStart =
        (mark ?? widget.original.reflection?.mark)?.end ??
        widget.match?.end ??
        text.length;
    final sentenceEnd = _sentenceEnd.firstMatch(text.substring(noteStart));
    final split = sentenceEnd == null
        ? text.length
        : noteStart + sentenceEnd.end;
    const from = 0;
    return LayoutBuilder(
      builder: (context, box) {
        final font = _readingStyle;
        // The scroll view has four points of padding on each side. Reserve
        // the selection caret width too, so reading and selection wrap alike.
        final width = box.maxWidth - 11;
        final displayText =
            wrapReadingWords(
              context,
              text.substring(from, split),
              font,
              width,
            ) +
            wrapReadingWords(context, text.substring(split), font, width);
        final before = _span(displayText, from, split);
        final after = _span(displayText, split, text.length);
        final scene = _scene;
        final focus = widget.editing
            ? null
            : widget.match?.start ?? mark?.start;
        if (!positioned && focus != null && !grouped) {
          positioned = true;
          final inAfter = focus >= split;
          final painter = TextPainter(
            text: inAfter ? after : before,
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout(maxWidth: width);
          final offset = painter
              .getOffsetForCaret(
                TextPosition(offset: focus - (inAfter ? split : from)),
                Rect.zero,
              )
              .dy;
          painter.dispose();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !scroll.hasClients) return;
            final target = (inAfter ? afterNote : beforeNote).currentContext
                ?.findRenderObject();
            final start = target == null ? 0.0 : _offsetOf(target);
            scroll.jumpTo(
              (start + offset - box.maxHeight * .22).clamp(
                0,
                scroll.position.maxScrollExtent,
              ),
            );
          });
        }
        return SingleChildScrollView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (canGroup) _exerciseViewSelector(grouped),
              if (grouped) _exerciseGroups(),
              if (!grouped)
                KeyedSubtree(
                  key: beforeNote,
                  child: _body(
                    before,
                    from,
                    key: const ValueKey('source-reading-text'),
                  ),
                ),
              if (widget.note case final note?)
                KeyedSubtree(key: noteKey, child: note),
              if (!grouped && split < text.length)
                Padding(
                  key: afterNote,
                  padding: const EdgeInsets.only(top: 10),
                  child: _body(after, split),
                ),
              if (widget.footer case final footer?)
                Padding(padding: const EdgeInsets.only(top: 24), child: footer),
              if (scene != null && !widget.editing && !widget.selecting)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: TranscriptionSceneNote(
                    scene: scene,
                    showHeading:
                        scene.heading != originalWritingTitle(widget.original),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Attribution stays with the passage; the small photograph opens its full original.
class _SourceAttribution extends StatelessWidget {
  const _SourceAttribution({required this.original, this.onOpenPhoto});
  final RegisteredOriginal original;
  final VoidCallback? onOpenPhoto;

  Widget get _photo => DecoratedBox(
    decoration: BoxDecoration(
      color: paper,
      border: Border.all(color: line),
      boxShadow: [
        BoxShadow(
          color: brandInk.withValues(alpha: .10),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.all(5),
      child: OriginalPhoto(
        id: original.photoId!,
        region: originalPhotoPreviewRegion(original),
        compact: true,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final credit = originalCredit(original.citation);
    return Column(
      key: const ValueKey('source-details'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (credit.isNotEmpty)
          Text(
            credit,
            key: const ValueKey('source-attribution'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, height: 1.6, color: muted),
          ),
        if (original.photoId != null)
          InkWell(
            key: const ValueKey('source-photo-preview'),
            onTap: onOpenPhoto,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  SizedBox(width: 64, height: 72, child: _photo),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      '원본 사진 보기',
                      style: TextStyle(fontSize: 14, color: brandInk),
                    ),
                  ),
                  const Icon(
                    CupertinoIcons.arrow_up_left_arrow_down_right,
                    size: 14,
                    color: muted,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ReflectionNote extends StatelessWidget {
  const _ReflectionNote({
    this.controller,
    required this.focus,
    this.text,
    this.onEdit,
  });

  final TextEditingController? controller;
  final FocusNode focus;
  final String? text;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final field = controller;
    if (field == null && text == null) return const SizedBox.shrink();
    final lineHeight = MediaQuery.textScalerOf(context).scale(27) * 1.24;
    final note = Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 4, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(
            child: CustomPaint(size: Size(24, 22), painter: ReflectionArrow()),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: CustomPaint(
              painter: _NotebookLines(lineHeight),
              child: field == null
                  ? Transform.rotate(
                      angle: -.014,
                      alignment: Alignment.topLeft,
                      child: Text(text ?? '', style: reflectionHandwriting),
                    )
                  : Semantics(
                      label: '느낀 점 입력',
                      child: WritingCaret(
                        controller: field,
                        focusNode: focus,
                        color: reflectionGraphite,
                        builder: (focus, scroll) => TextField(
                          key: const ValueKey('original-reflection-input'),
                          controller: field,
                          focusNode: focus,
                          scrollController: scroll,
                          showCursor: false,
                          autofocus: true,
                          onTapOutside: (_) => focus.unfocus(),
                          minLines: 2,
                          maxLines: 5,
                          keyboardType: TextInputType.multiline,
                          style: reflectionHandwriting,
                          decoration: InputDecoration(
                            isCollapsed: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            hintText: '이 문장이 남긴 생각',
                            hintStyle: reflectionHandwriting.copyWith(
                              color: reflectionGraphite.withValues(alpha: .62),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
    if (field != null || onEdit == null) return note;
    return Semantics(
      button: true,
      hint: '느낀 점 고치기',
      child: InkWell(
        onTap: onEdit,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: note,
        ),
      ),
    );
  }
}

class _NotebookLines extends CustomPainter {
  const _NotebookLines(this.lineHeight);
  final double lineHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final rule = Paint()
      ..color = const Color(0x287a593c)
      ..strokeWidth = .75;
    for (var y = lineHeight - 1; y < size.height; y += lineHeight) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }
  }

  @override
  bool shouldRepaint(_NotebookLines oldDelegate) =>
      oldDelegate.lineHeight != lineHeight;
}
