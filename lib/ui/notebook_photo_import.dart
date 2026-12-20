import 'package:flutter/material.dart';

import '../data/model.dart';
import '../data/original_photo_store.dart';
import '../source/photo_lines.dart';
import '../source/source_intake.dart';
import 'original_photo.dart';
import 'original_photo_crop.dart';
import 'paper.dart';
import 'paper_panel.dart';
import 'photo_original_paper.dart';

typedef NotebookPhotoImportResult = ({
  String? bookId,
  String text,
  NotebookPhoto photo,
});

/// Confirm an existing piece of personal writing and its photograph as a new
/// notebook page. Selecting crops never changes the original photograph.
class NotebookPhotoImport extends StatefulWidget {
  const NotebookPhotoImport({
    super.key,
    required this.source,
    required this.text,
    required this.books,
    required this.bookId,
    required this.allowUnbound,
    required this.backLabel,
    required this.onSave,
  });
  final SourcePhoto source;
  final String text;
  final Map<String, String> books;
  final String? bookId;
  final bool allowUnbound;
  final String backLabel;
  final Future<bool> Function(NotebookPhotoImportResult) onSave;

  @override
  State<NotebookPhotoImport> createState() => _NotebookPhotoImportState();
}

class _NotebookPhotoImportState extends State<NotebookPhotoImport> {
  late final _text = TextEditingController(text: widget.text)
    ..addListener(_changed);
  final _focus = FocusNode();
  late bool _includeText = widget.text.trim().isNotEmpty;
  late String? _bookId = widget.bookId;
  final _clips = <List<double>>[];
  bool _editing = false,
      _saving = false,
      _allowClose = false,
      _askingToClose = false;
  String? _error;
  bool get _composing =>
      _text.value.isComposingRangeValid && !_text.value.composing.isCollapsed;
  bool get _editable => !_saving && !_composing;
  bool get _changedDraft => _text.text != widget.text || _clips.isNotEmpty;

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _text.removeListener(_changed);
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _addClip() async {
    if (!_editable || _clips.length >= NotebookPhoto.clipLimit) return;
    _focus.unfocus();
    final chosen = await chooseOriginalPhotoRegion(
      context,
      widget.source.bytes,
      color: originalPanelColor,
      current: null,
    );
    if (!mounted || chosen == null || !_editable) return;
    final region = chosen.region;
    setState(() {
      if (region == null) {
        _clips.clear();
      } else if (validPhotoRegion(region)) {
        _clips.add(List.unmodifiable(region));
      }
    });
  }

  void _editText() {
    if (!_editable) return;
    if (_editing) {
      _focus.unfocus();
      setState(() => _editing = false);
      return;
    }
    setState(() {
      _editing = true;
      _includeText = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editing) _focus.requestFocus();
    });
  }

  Future<void> _close() async {
    if (!_editable || _askingToClose) return;
    if (_changedDraft) {
      _askingToClose = true;
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('노트 가져오기를 닫을까요?'),
          content: const Text('고친 글과 고른 사진 조각은 저장되지 않아요.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('계속 담기'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('닫기'),
            ),
          ],
        ),
      );
      _askingToClose = false;
      if (!mounted || discard != true) return;
    }
    _finish(false);
  }

  Future<void> _save() async {
    if (!_editable || _includeText && _text.text.length > sourceLengthLimit) {
      return;
    }
    final text = _includeText ? normalizeSource(_text.text) : '';
    final clips = [for (final region in _clips) List<double>.of(region)];
    _focus.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    bool saved = false;
    try {
      final id = await const OriginalPhotoStore().save(widget.source.bytes);
      if (!mounted) return;
      saved = await widget.onSave((
        bookId: _bookId,
        text: text,
        photo: NotebookPhoto(id, clips: clips),
      ));
    } catch (_) {
      // The photograph, edited text and selected regions stay in this form.
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          if (!saved) _error = '노트를 저장하지 못했어요. 다시 시도해 주세요.';
        });
      }
    }
    if (saved && mounted) _finish(true);
  }

  void _finish(bool saved) {
    setState(() => _allowClose = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(saved);
      }
    });
  }

  Widget _photo() => Stack(
    children: [
      Image.memory(
        widget.source.bytes,
        width: double.infinity,
        fit: BoxFit.fitWidth,
        semanticLabel: '가져올 노트 사진',
        errorBuilder: (_, _, _) => const Text('이 사진을 표시할 수 없어요.'),
      ),
      for (final region in _clips)
        Positioned.fill(
          child: PhotoRangeMark(
            region: Rect.fromLTRB(region[0], region[1], region[2], region[3]),
            corners: photoRangeCorners(
              Rect.fromLTRB(region[0], region[1], region[2], region[3]),
              0,
            ),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _allowClose || (!_saving && !_composing && !_changedDraft),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _close();
    },
    child: PaperPanel(
      color: originalPanelColor,
      child: Column(
        children: [
          Padding(
            padding: PaperLayout.headerInsets(context),
            child: PaperPanelHeader(
              '내 노트에 담기',
              backLabel: widget.backLabel,
              onBack: _close,
              canClose: _editable,
              allowWritingReturn: false,
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                if (widget.books.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    key: const ValueKey('notebook-import-book'),
                    initialValue: _bookId ?? '',
                    decoration: const InputDecoration(labelText: '보관할 책'),
                    isExpanded: true,
                    items: [
                      if (widget.allowUnbound)
                        const DropdownMenuItem(
                          value: '',
                          child: Text('책 없이 담기'),
                        ),
                      for (final book in widget.books.entries)
                        DropdownMenuItem(
                          value: book.key,
                          child: Text(
                            book.value,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _editable
                        ? (id) => setState(() => _bookId = id == '' ? null : id)
                        : null,
                  ),
                  const SizedBox(height: 12),
                ],
                _photo(),
                PaperActionBar(
                  children: [
                    TextButton.icon(
                      key: const ValueKey('notebook-import-crop'),
                      onPressed:
                          _editable && _clips.length < NotebookPhoto.clipLimit
                          ? _addClip
                          : null,
                      icon: const Icon(Icons.crop, size: 18),
                      label: Text(_clips.isEmpty ? '사진 조각 고르기' : '사진 조각 추가'),
                    ),
                    if (_clips.isNotEmpty)
                      TextButton(
                        onPressed: _editable
                            ? () => setState(() => _clips.removeLast())
                            : null,
                        child: const Text('마지막 조각 빼기'),
                      ),
                    if (_clips.isNotEmpty)
                      TextButton(
                        onPressed: _editable
                            ? () => setState(_clips.clear)
                            : null,
                        child: const Text('사진 전체'),
                      ),
                  ],
                ),
                if (_clips.isNotEmpty)
                  Text(
                    '${_clips.length}개 조각을 담아요.',
                    style: const TextStyle(color: muted),
                  ),
                if (_text.text.trim().isNotEmpty) ...[
                  const Divider(height: 24, color: line),
                  PaperActionBar(
                    children: [
                      for (final include in [true, false])
                        Semantics(
                          selected: _includeText == include,
                          child: TextButton(
                            key: ValueKey(
                              include
                                  ? 'notebook-import-text-and-photo'
                                  : 'notebook-import-photo-only',
                            ),
                            onPressed: _editable
                                ? () {
                                    _focus.unfocus();
                                    setState(() {
                                      _includeText = include;
                                      _editing = false;
                                    });
                                  }
                                : null,
                            child: InkMarkedLabel(
                              visible: _includeText == include,
                              child: Text(include ? '글과 사진' : '사진만'),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (_includeText)
                  _editing
                      ? PhotoOriginalCorrection(
                          controller: _text,
                          focusNode: _focus,
                          style: Theme.of(
                            context,
                          ).textTheme.bodyLarge!.copyWith(height: 1.7),
                          ink: brandInk,
                          readOnly: _saving,
                        )
                      : Text(
                          _text.text,
                          style: Theme.of(
                            context,
                          ).textTheme.bodyLarge!.copyWith(height: 1.7),
                        ),
                if (_includeText || _text.text.trim().isEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: _editable ? _editText : null,
                      child: Text(
                        _editing
                            ? '고치기 마치기'
                            : _text.text.trim().isEmpty
                            ? '글 적기'
                            : '글 고치기',
                      ),
                    ),
                  ),
                if (_includeText && _text.text.length > sourceLengthLimit)
                  const Text('글이 너무 길어요. 조금 줄여 주세요.'),
              ],
            ),
          ),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Semantics(
                liveRegion: true,
                child: Text(error, style: const TextStyle(color: burgundy)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: PaperActionFooter(
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('notebook-import-save'),
                  onPressed:
                      _editable &&
                          (!_includeText ||
                              _text.text.length <= sourceLengthLimit)
                      ? _save
                      : null,
                  child: _saving ? const Text('저장 중') : const Text('내 노트에 담기'),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
