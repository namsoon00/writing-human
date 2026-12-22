import 'dart:convert';
import 'dart:typed_data' show BytesBuilder;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../cafe/cafe_space.dart';
import '../source/catalog_bookmark.dart';
import '../data/library_backup.dart';
import '../data/library_controller.dart';
import '../data/model.dart';
import '../data/writing_title.dart';
import '../data/writing_export.dart';
import 'paper.dart';
import 'paper_word_text.dart';
import 'paper_panel.dart';
import 'page_trash.dart';

class ArchiveSheet extends StatefulWidget {
  const ArchiveSheet({
    super.key,
    required this.controller,
    required this.canAccess,
    this.record,
    this.book,
    this.openCafeStore,
  });

  final LibraryController controller;
  final bool Function() canAccess;
  final WritingRecord? record;
  final Book? book;
  final Future<CafeSpaceStore> Function()? openCafeStore;

  @override
  State<ArchiveSheet> createState() => _ArchiveSheetState();
}

class _ArchiveSheetState extends State<ArchiveSheet> {
  bool _busy = false;
  bool _failed = false;
  String? _status;
  LibraryController get _controller => widget.controller;
  bool get _available => mounted && widget.canAccess();

  Future<void> _run(Future<String?> Function() action, String failure) async {
    if (_busy || !_available) return;
    setState(() {
      _busy = true;
      _failed = false;
      _status = null;
    });
    try {
      final result = await action();
      if (mounted) setState(() => _status = result);
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _failed = true;
          _status = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _status = failure;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _save(String name, Uint8List bytes) async {
    if (!_available) return false;
    final location = await FilePicker.platform.saveFile(
      fileName: name,
      bytes: bytes,
    );
    return kIsWeb || location != null;
  }

  String get _savedMessage => kIsWeb ? '브라우저에 다운로드를 요청했어요.' : '파일을 내보냈어요.';

  Future<String?> _backup() async {
    await _controller.settled;
    if (!_available) return null;
    if (_controller.saveError != null) {
      throw const FormatException('글을 먼저 저장한 뒤 다시 백업해 주세요.');
    }
    final now = DateTime.now();
    final cafeStore = await widget.openCafeStore?.call();
    if (!_available) return null;
    final backup = await LibraryBackup.collect(
      _controller.library,
      now,
      bookmarkStore: cafeStore == null ? null : const CatalogBookmarkStore(),
      cafeStore: cafeStore,
    );
    final missing = backup.omittedPhotoIds.length;
    if (missing > 0) {
      if (!mounted || !widget.canAccess()) return null;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('사진이 빠진 백업'),
          content: Text(
            '이 기기에 원본 사진 $missing장이 없어요.\n'
            '글과 있는 사진만 내보낼 수 있어요.\n'
            '사진까지 옮기려면 원본이 보이는 기기에서 백업해 주세요.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('있는 기록 내보내기'),
            ),
          ],
        ),
      );
      if (confirmed != true || !_available) return null;
    }
    final bytes = utf8.encode(backup.encode());
    if (bytes.length > maxBackupBytes) {
      throw const FormatException('백업 파일이 ${maxBackupMegabytes}MB를 넘었어요.');
    }
    final timestamp = now
        .toIso8601String()
        .substring(0, 19)
        .replaceAll(':', '-');
    if (!await _save(
      'writing-human-${missing > 0 ? 'partial-' : ''}$timestamp.json',
      bytes,
    )) {
      return null;
    }
    if (_available && missing == 0) {
      _controller.recordBackupExport(now);
      await _controller.settled;
    }
    return missing == 0
        ? '$_savedMessage${kIsWeb ? '' : '\n앱을 삭제하기 전에 파일 앱에서 백업을 확인해 주세요.'}'
        : '원본 사진 $missing장이 빠진 백업이에요.\n$_savedMessage';
  }

  Future<String?> _restore() async {
    final result = await FilePicker.platform.pickFiles(
      withData: false,
      withReadStream: true,
    );
    final file = result?.files.single;
    if (file == null || !_available) return null;
    if (file.size > maxBackupBytes) {
      throw const FormatException(
        '${maxBackupMegabytes}MB 이하의 백업 파일을 선택해 주세요.',
      );
    }
    final stream = file.readStream;
    if (stream == null) throw const FormatException('파일을 읽을 수 없습니다.');
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      if (!_available) return null;
      if (bytes.length + chunk.length > maxBackupBytes) {
        throw const FormatException(
          '${maxBackupMegabytes}MB 이하의 백업 파일을 선택해 주세요.',
        );
      }
      bytes.add(chunk);
    }
    final LibraryBackup backup;
    try {
      backup = LibraryBackup.decode(utf8.decode(bytes.takeBytes()));
    } on FormatException {
      throw const FormatException('이 백업 파일을 읽을 수 없습니다.');
    }
    if (!mounted || !widget.canAccess()) return null;
    final missing = (await backup.unavailablePhotoIds()).length;
    if (!mounted || !widget.canAccess()) return null;
    final retained = backup.omittedPhotoIds.length - missing;
    final library = backup.library;
    final date = MaterialLocalizations.of(
      context,
    ).formatMediumDate(backup.createdAt.toLocal());
    final message =
        '$date\n${library.visibleBooks.length}권 · ${library.records.length}편 · ${library.pages.length}쪽'
        '${backup.photos.isEmpty ? '' : ' · 사진 ${backup.photos.length}장'}'
        '${library.trashedPages.isEmpty ? '' : '\n휴지통 ${library.trashedPages.length}쪽'}\n\n'
        '지금 기록에 합칩니다. 내용이 다른 기록은 따로 보관합니다.'
        '${backup.hasAppState ? '\n\n읽는 책 ${library.sourceBooks.length}권과 독서 위치·카페 설정도 가져와요. 이 기기에 이미 있는 독서 위치와 카페 설정은 유지해요.' : ''}'
        '${retained == 0 ? '' : '\n\n이 기기에 있는 사진 $retained장은 그대로 사용해요.'}'
        '${missing == 0 ? '' : '\n\n원본 사진 $missing장은 파일과 이 기기에 없어요.\n글과 있는 사진을 먼저 가져와요.\n사진이 포함된 백업을 다시 가져오면 이어서 복구할 수 있어요.'}';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        const inset = EdgeInsets.symmetric(horizontal: 40, vertical: 24);
        const padding = EdgeInsets.fromLTRB(24, 20, 24, 24);
        final width =
            (MediaQuery.sizeOf(context).width -
                    MediaQuery.paddingOf(context).horizontal -
                    inset.horizontal -
                    padding.horizontal)
                .clamp(1.0, 320.0);
        return AlertDialog(
          scrollable: true,
          insetPadding: inset,
          contentPadding: padding,
          title: const Text('백업에서 가져오기'),
          content: SizedBox(
            width: width,
            child: Builder(
              builder: (context) => Text(
                wrapReadingWords(context, message, null, width),
                semanticsLabel: message,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(missing == 0 ? '가져오기' : '있는 기록 가져오기'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !_available) return null;
    try {
      await backup.restorePhotos();
    } catch (_) {
      throw const FormatException('백업에 담긴 사진을 저장하지 못했어요. 다시 가져와 주세요.');
    }
    if (!_available) return null;
    BackupRestoreIds? restoredIds;
    if (!await _controller.restoreBackup(
      library,
      onRestoredIds: (ids) => restoredIds = ids,
    )) {
      throw const FormatException('가져온 기록을 저장하지 못했어요. 다시 저장해 주세요.');
    }
    var keptCafe = false;
    if (backup.hasAppState && _available && widget.openCafeStore != null) {
      try {
        final cafeStore = await widget.openCafeStore!();
        if (!_available) return null;
        keptCafe = !await backup.restoreAppState(
          bookmarkStore: const CatalogBookmarkStore(),
          cafeStore: cafeStore,
          ids: restoredIds!,
        );
      } catch (_) {
        throw const FormatException(
          '글은 가져왔지만 독서 위치나 카페 설정을 모두 저장하지 못했어요. 같은 백업을 다시 가져와 주세요.',
        );
      }
    }
    final remaining = (await backup.unavailablePhotoIds()).length;
    return remaining == 0
        ? '백업을 가져왔어요.${keptCafe ? '\n이 기기의 카페 설정은 유지했어요.' : ''}${!backup.hasAppState && widget.openCafeStore != null ? '\n이전 백업에는 독서 위치와 카페 설정이 없어요.' : ''}'
        : '글과 있는 사진을 가져왔어요. 원본 사진 $remaining장은 없어요.\n사진이 포함된 백업을 다시 가져와 주세요.';
  }

  String _fileName(String title, String extension) {
    final clean = title
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
        .trim();
    return '${clean.isEmpty ? '쓰는 인간' : String.fromCharCodes(clean.runes.take(80))}.$extension';
  }

  Future<String?> _text(WritingRecord record) async =>
      await _save(
        _fileName(
          writingTitle(
            record,
            _controller.library.volumePages(recordId: record.id),
          ),
          'txt',
        ),
        exportRecordText(_controller.library, record),
      )
      ? _savedMessage
      : null;

  Future<String?> _pdf(Book book) async {
    final bytes = await exportBookPdf(_controller.library, book);
    return await _save(_fileName(book.title, 'pdf'), bytes)
        ? _savedMessage
        : null;
  }

  Future<String?> _retrySave() async {
    _controller.retrySave();
    await _controller.settled;
    if (_controller.saveError != null) {
      throw const FormatException('기기에 저장하지 못했어요. 다시 시도해 주세요.');
    }
    return '기기에 저장했어요.';
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final last = _controller.library.lastBackupAt?.toLocal();
        final locale = MaterialLocalizations.of(context);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                PaperLayout.pageGutter,
                6,
                PaperLayout.pageGutter,
                8,
              ),
              child: PaperPanelHeader('기록 관리', canClose: !_busy),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                children: [
                  ListTile(
                    leading: const Icon(CupertinoIcons.trash),
                    title: const Text('휴지통'),
                    subtitle: Text(
                      '${_controller.library.trashedBooks.isEmpty ? '' : '${_controller.library.trashedBooks.length}권 · '}${_controller.library.trashedPages.length}쪽',
                    ),
                    onTap: _busy || !_available
                        ? null
                        : () => Navigator.of(context).push(
                            paperPanelRoute<void>(
                              (_) => PaperPanel(
                                child: PageTrash(
                                  controller: _controller,
                                  canAccess: widget.canAccess,
                                ),
                              ),
                            ),
                          ),
                  ),
                  ListTile(
                    leading: const Icon(CupertinoIcons.arrow_down_doc),
                    title: const Text('전체 백업 내보내기'),
                    subtitle: last == null
                        ? const Text('글·사진·책장·독서 위치·카페 설정')
                        : Wrap(
                            spacing: 4,
                            children: [
                              Text('마지막 내보내기 ${locale.formatMediumDate(last)}'),
                              Text(
                                locale.formatTimeOfDay(
                                  TimeOfDay.fromDateTime(last),
                                ),
                              ),
                            ],
                          ),
                    onTap: _busy
                        ? null
                        : () => _run(_backup, '백업 파일을 내보내지 못했어요.'),
                  ),
                  ListTile(
                    leading: const Icon(CupertinoIcons.arrow_up_doc),
                    title: const Text('백업에서 가져오기'),
                    onTap: _busy
                        ? null
                        : () => _run(_restore, '백업 파일을 열지 못했어요.'),
                  ),
                  if (widget.record case final record?)
                    ListTile(
                      leading: const Icon(CupertinoIcons.doc_plaintext),
                      title: const Text('이 글을 텍스트로 내보내기'),
                      onTap: _busy
                          ? null
                          : () =>
                                _run(() => _text(record), '텍스트 파일을 내보내지 못했어요.'),
                    ),
                  if (widget.book case final book?)
                    ListTile(
                      leading: const Icon(CupertinoIcons.book),
                      title: const Text('이 책 PDF 내보내기'),
                      subtitle: Text(book.title),
                      onTap: _busy
                          ? null
                          : () => _run(() => _pdf(book), 'PDF를 내보내지 못했어요.'),
                    ),
                  if (_busy) const LinearProgressIndicator(),
                  if (_status case final status?)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          status,
                          style: TextStyle(color: _failed ? burgundy : ink),
                        ),
                      ),
                    ),
                  if (_controller.saveError != null)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => _run(_retrySave, '기기에 저장하지 못했어요.'),
                      child: const Text('저장 실패 · 다시 시도'),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}
