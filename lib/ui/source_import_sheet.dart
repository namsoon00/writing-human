import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/library_controller.dart';
import '../data/model.dart';
import '../data/original_photo_store.dart';
import '../source/camera_page.dart';
import '../source/ocr_photo_adjustment.dart';
import '../source/photo_lines.dart';
import '../source/photo_content_analysis.dart';
import '../source/photo_line_review.dart';
import '../source/photo_text_layout.dart';
import '../source/source_intake.dart';
import '../source/source_scan.dart';
import '../source/screenshot_text_region.dart';
import '../source/source_recommendations.dart';
import 'book_details.dart';
import 'paper.dart';
import 'photo_excerpt_paper.dart';
import 'photo_content_review.dart';
import 'photo_original_paper.dart';
import 'notebook_photo_import.dart';
import 'paper_panel.dart';
import 'original_photo_crop.dart';
import 'original_text_cleanup.dart';
import 'long_source_text.dart';
import 'source_search.dart';
import 'source_intake_home.dart';
import 'daily_transcription_preview.dart';
import 'writing_pen.dart';

/// Experimental photo classification and notebook ingestion are suspended in
/// the regular import flow. Existing stored originals and notebook photos
/// remain readable. The build flag keeps the earlier workflow testable.
const bool advancedPhotoImportEnabled = bool.fromEnvironment(
  'WRITING_HUMAN_ADVANCED_PHOTO_IMPORT',
);

typedef SourceImportResult = ({
  String text,
  bool isFullPage,
  List<OriginalPhotoLine> photoLines,
  List<OriginalExercisePart> exerciseParts,
  String? photoId,
  List<double>? photoRegion,
  String citation,
  String? bookId,
  bool startWriting,
  bool photoGuide,
});

enum _ImportAction { share }

enum _PhotoAction {
  adjust,
  reviewLine,
  lineLayout,
  join,
  photoOnly,
  replace,
  textKinds,
  exerciseKinds,
  textSelection,
  entireScreenshot,
}

class SourceImportSheet extends StatefulWidget {
  const SourceImportSheet({
    super.key,
    required this.intake,
    required this.initialText,
    required this.style,
    this.initialPhoto,
    this.existingPhotoId,
    this.onSaveExtraction,
    this.onSaveOriginal,
    this.onSaveTranscription,
    this.onSaveNotebook,
    this.initialPhotoRegion,
    this.initialCitation = '',
    this.shared = false,
    this.registration = false,
    this.books = const {},
    this.bookId,
    this.allowUnbound = true,
    this.recommendations = const [],
    this.shelfLibrary,
  });

  final SourceIntake intake;
  final String initialText, initialCitation;
  final WritingStyle style;

  Color get penColor => penColors[style.penIndex];
  final SourcePhoto? initialPhoto;
  final String? existingPhotoId;
  final Future<bool> Function(SourceImportResult)? onSaveExtraction;
  final Future<bool> Function(SourceImportResult)? onSaveOriginal;
  final Future<bool> Function(SourceImportResult)? onSaveTranscription;
  final Future<bool> Function(NotebookPhotoImportResult)? onSaveNotebook;
  final List<double>? initialPhotoRegion;
  final bool shared, registration, allowUnbound;
  final Map<String, String> books;
  final List<SourceRecommendation> recommendations;
  final LibraryController? shelfLibrary;
  final String? bookId;

  @override
  State<SourceImportSheet> createState() => _SourceImportSheetState();
}

class _SourceImportSheetState extends State<SourceImportSheet> {
  late final _text = TextEditingController(text: widget.initialText)
    ..addListener(_changed);
  late final _focus = FocusNode()..addListener(_textFocusChanged);
  late final _citationFocus = FocusNode()..addListener(_citationFocusChanged);
  late final _backFocus = FocusNode()..addListener(_backFocusChanged);
  FocusNode? _editorBeforeBack;
  final _bodyScroll = ScrollController();
  late final _citation = TextEditingController(text: widget.initialCitation)
    ..addListener(_changed);
  late String? _bookId = widget.bookId;
  TextEditingController? _wholeEditor;
  bool _correctingPhoto = false;
  TextRange? _photoRange;
  TextRange? _photoTapAnchor;
  String _photoRangeText = '';
  bool _editingLongText = false;
  ({String text, String citation, bool composing})? _lastDraft;
  String? _normalizedFrom;
  String _normalizedText = '';
  SourceScan? _scan;
  SourceScan? _selectedScan;
  PhotoContentAnalysis? _contentAnalysis;
  ({SourceScan scan, PhotoContentAnalysis analysis})? _recognizedContent;
  PhotoContentFilter? _contentFilter;
  bool _exerciseContent = false;
  int? _exerciseQuestion;
  Set<int> _contentRows = {};
  bool get _contentReview => _contentFilter != null;

  late PhotoTextLayout _printedLayout;
  late PhotoTextLayout _readingLayout;
  bool _showPrintedLines = false;
  late SourcePhoto? _originalPhoto = widget.initialPhoto;
  late List<double>? _photoRegion = widget.initialPhotoRegion;
  Rect? _scanRegion;
  bool _smartScreenshot = false;
  String? _smartCitation, _priorSmartCitation;
  CameraPage? _cameraPage;
  ({
    SourceScan scan,
    CameraPage? page,
    PhotoContentAnalysis? analysis,
    bool printedLines,
  })?
  _beforeAdjustment;
  bool _savingPhoto = false;
  bool _showPhotoText = false;
  bool _draftEntry = false;
  late final OriginalPhotoStore _photos = const OriginalPhotoStore();
  String? _error;
  bool _busy = false, _readingPhoto = false;
  int _recognitionVersion = 0;
  bool _allowClose = false, _askingToClose = false;
  bool _keepBodyEditor = false;

  bool get _hasDraft =>
      _confirmedText != widget.initialText ||
      _citation.text != widget.initialCitation ||
      _originalPhoto != widget.initialPhoto ||
      _bookId != widget.bookId ||
      _scan != null;

  bool get _hasIntakeHome =>
      widget.registration &&
      !widget.shared &&
      widget.initialPhoto == null &&
      widget.initialText.isEmpty &&
      widget.initialCitation.isEmpty &&
      !_extractionOnly;

  bool get _showIntakeHome => _hasIntakeHome && !_draftEntry;
  bool get _backToIntakeHome => _hasIntakeHome && _draftEntry;
  bool get _changingDraft => _backToIntakeHome && _busy && !_readingPhoto;

  void _openDraft({bool focus = false}) {
    setState(() {
      _draftEntry = true;
      _error = null;
    });
    if (_bodyScroll.hasClients) _bodyScroll.jumpTo(0);
    if (focus) _focus.requestFocus();
  }

  Future<bool> _confirmDraftDiscard() async {
    final primary = FocusManager.instance.primaryFocus;
    final draftFocus = primary == _focus || primary == _citationFocus
        ? primary
        : _editorBeforeBack;
    final resumeEditor = draftFocus?.context
        ?.findAncestorStateOfType<EditableTextState>();
    // Keep a long draft mounted when the dialog takes its keyboard focus.
    _keepBodyEditor = draftFocus == _focus;
    _editorBeforeBack = null;
    _askingToClose = true;
    try {
      ModalRoute<dynamic>? confirmation;
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) {
          confirmation = ModalRoute.of(context);
          return AlertDialog(
            title: const Text('담지 않은 원문을 닫을까요?'),
            content: const Text('입력하거나 고친 내용이 사라져요.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('계속 편집'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('닫기'),
              ),
            ],
          );
        },
      );
      if (discard == true) return true;
      if (resumeEditor != null) {
        await confirmation?.completed;
        if (mounted &&
            resumeEditor.mounted &&
            ModalRoute.isCurrentOf(context) == true) {
          resumeEditor.requestKeyboard();
        }
      }
      return false;
    } finally {
      _askingToClose = false;
      _keepBodyEditor = false;
    }
  }

  Future<void> _close() async {
    if (_savingPhoto || _askingToClose || _composing || _changingDraft) {
      return;
    }
    if (_hasDraft && !await _confirmDraftDiscard()) return;
    if (!mounted) return;
    if (_backToIntakeHome) {
      if (_readingPhoto) {
        _recognitionVersion++;
        widget.intake.cancelRecognition();
      }
      _focus.unfocus();
      _text.clear();
      _citation.clear();
      setState(() {
        _clearWholeEditor();
        _draftEntry = false;
        _busy = false;
        _readingPhoto = false;
        _showPhotoText = false;
        _editingLongText = false;
        _originalPhoto = null;
        _photoRegion = null;
        _scan = null;
        _cameraPage = null;
        _scanRegion = null;
        _smartScreenshot = false;
        _smartCitation = _priorSmartCitation = null;
        _beforeAdjustment = null;
        _bookId = widget.bookId;
        _error = null;
      });
      if (_bodyScroll.hasClients) _bodyScroll.jumpTo(0);
      return;
    }
    setState(() => _allowClose = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  bool get _reviewing => _wholeEditor != null;
  bool get _composing => [
    _wholeEditor ?? _text,
    _citation,
  ].any((c) => c.value.isComposingRangeValid && !c.value.composing.isCollapsed);
  bool get _editable => !_busy && !_composing;

  bool get _extractionOnly => widget.existingPhotoId != null;
  bool get _photoReady => _originalPhoto != null && _scan == null;
  bool get _offerExtraction => _photoReady && _text.text.trim().isEmpty;

  void _changed() {
    final draft = (
      text: (_wholeEditor ?? _text).text,
      citation: _citation.text,
      composing: _composing,
    );
    if (draft == _lastDraft) return;
    if (_wholeEditor != null &&
        !draft.composing &&
        draft.text != _photoRangeText) {
      final range = _photoRange;
      if (range != null) {
        final adjusted = PencilMark(
          range.start,
          range.end,
        ).afterCorrection(_photoRangeText, draft.text);
        _photoRange = adjusted.start < adjusted.end
            ? TextRange(start: adjusted.start, end: adjusted.end)
            : null;
      }
      _photoRangeText = draft.text;
    }
    _lastDraft = draft;
    setState(() {});
  }

  bool get _longText => _text.text.length >= LongSourceText.threshold;
  bool get _readingLongText =>
      _longText &&
      !_editingLongText &&
      !_focus.hasFocus &&
      _editorBeforeBack != _focus &&
      !_keepBodyEditor;

  void _rememberEditorBeforeBack(FocusNode editor) {
    // The web can move focus to the back button before its action runs.
    if (!editor.hasFocus && _backFocus.hasPrimaryFocus) {
      _editorBeforeBack = editor;
    }
  }

  void _backFocusChanged() {
    if (!_backFocus.hasFocus && _editorBeforeBack != null) {
      final hadBodyEditor = _editorBeforeBack == _focus;
      _editorBeforeBack = null;
      if (hadBodyEditor && _readingLongText) setState(() {});
    }
  }

  void _textFocusChanged() {
    _rememberEditorBeforeBack(_focus);
    if (!_reviewing && _longText && !_editingLongText) setState(() {});
  }

  void _citationFocusChanged() => _rememberEditorBeforeBack(_citationFocus);

  void _toggleLongTextEditing() {
    if (!_editable) return;
    final edit = _readingLongText;
    _focus.unfocus();
    setState(() => _editingLongText = edit);
    if (edit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _editingLongText && !_reviewing) _focus.requestFocus();
      });
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialPhoto != null && widget.initialText.trim().isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _extractPhoto();
      });
    }
  }

  @override
  void dispose() {
    if (_readingPhoto) widget.intake.cancelRecognition();
    for (final controller in [_text, _citation, ?_wholeEditor]) {
      controller.removeListener(_changed);
      controller.dispose();
    }
    _focus.dispose();
    _citationFocus.dispose();
    _backFocus.dispose();
    _bodyScroll.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    if (!_editable) return;
    final beforePaste = _text.text;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (!mounted) return;
      final text = normalizeSource(data?.text ?? '');
      if (text.isEmpty) {
        setState(() => _error = '복사한 문장이 없어요. 문장을 복사한 뒤 붙여넣어 주세요.');
      } else if (text.length > sourceLengthLimit) {
        setState(() => _error = '원문이 너무 길어요. 글을 줄인 뒤 붙여넣어 주세요.');
      } else if (_text.text != beforePaste) {
        setState(() => _error = '입력한 원문을 유지했어요. 다시 붙여넣어 주세요.');
      } else if (!_composing) {
        if (_showIntakeHome) _openDraft();
        if (text.length >= LongSourceText.threshold) {
          _editingLongText = false;
          _focus.unfocus();
        }
        _text.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(
            offset: text.length >= LongSourceText.threshold ? 0 : text.length,
          ),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = '붙여넣지 못했어요. 입력칸을 눌러 키보드로 붙여넣어 주세요.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _searchSources({
    SourceRecommendation? work,
    RegisteredOriginal? passage,
  }) async {
    if (!_editable) return;
    FocusScope.of(context).unfocus();
    SourceImportResult? catalogResult;
    (String, String, bool)? confirmedCatalog;
    final saveTranscription = widget.onSaveTranscription;
    final saveOriginal = widget.onSaveOriginal;
    final browseWorks = _showIntakeHome;

    Future<bool?> saveWork(
      String text,
      String citation,
      bool startWriting,
      Future<bool> Function(SourceImportResult) save,
    ) async {
      if (!mounted || !_editable) return null;
      final work = (text, citation, startWriting);
      if (confirmedCatalog != work) {
        if (!await _confirmSourceReplacement(
              text: text,
              citation: citation,
              replacePhoto: _originalPhoto != null,
              startWriting: startWriting,
            ) ||
            !mounted ||
            !_editable) {
          return null;
        }
        confirmedCatalog = work;
      }
      final SourceImportResult result = (
        text: text,
        citation: citation,
        bookId: _bookId,
        isFullPage: false,
        photoLines: const [],
        exerciseParts: const [],
        photoId: null,
        photoGuide: false,
        photoRegion: null,
        startWriting: startWriting,
      );
      if (!await save(result)) return false;
      catalogResult = result;
      return true;
    }

    final SourceSearchChoice? choice;
    if (passage != null) {
      choice = await _previewRecommendedPassage(
        passage,
        onCollect: saveOriginal == null
            ? null
            : (text, citation) => saveWork(text, citation, false, saveOriginal),
        onWrite: saveTranscription == null
            ? null
            : (text, citation) =>
                  saveWork(text, citation, true, saveTranscription),
      );
    } else {
      choice = await showSourceSearch(
        context,
        widget.style,
        widget.intake,
        shelfLibrary: widget.shelfLibrary,
        recommendations: widget.recommendations,
        initialWork: work?.korean,
        initialWorldWork: work?.world,
        onCatalogSave: browseWorks && saveOriginal != null
            ? (text, citation) => saveWork(text, citation, false, saveOriginal)
            : null,
        onCatalogTranscription: saveTranscription == null
            ? null
            : (text, citation) =>
                  saveWork(text, citation, true, saveTranscription),
      );
    }
    if (!mounted) return;
    if (catalogResult case final result?) {
      _finish(result);
      return;
    }
    if (!_editable) return;
    if (choice == null) return;
    final SourceSearchChoice(:text, :citation, :photo) = choice;
    if (!await _confirmSourceReplacement(
          text: photo == null ? text : '',
          citation: citation,
          replacePhoto:
              (text != null || photo != null) && _originalPhoto != null,
        ) ||
        !mounted ||
        !_editable) {
      return;
    }
    if (_showIntakeHome) _openDraft();
    if (photo != null) {
      await _importScreenshot(photo, citation);
      return;
    }
    if (text != null) {
      if (_originalPhoto != null) {
        setState(() {
          _originalPhoto = null;
          _photoRegion = null;
        });
      }
      _editingLongText = false;
      if (text.length >= LongSourceText.threshold) {
        _text.value = TextEditingValue(
          text: text,
          selection: const TextSelection.collapsed(offset: 0),
        );
      } else {
        _text.text = text;
      }
    }
    if (citation != null) _citation.text = citation;
  }

  Future<SourceSearchChoice?> _previewRecommendedPassage(
    RegisteredOriginal original, {
    CatalogTranscription? onCollect,
    CatalogTranscription? onWrite,
  }) async {
    var busy = false;
    String? error;
    final route = paperPanelRoute<SourceSearchChoice>(
      (context) => StatefulBuilder(
        builder: (context, update) {
          Future<void> choose(CatalogTranscription? save) async {
            if (busy) return;
            if (save == null) {
              Navigator.of(context).pop(
                SourceSearchChoice(
                  text: original.text,
                  citation: original.citation,
                ),
              );
              return;
            }
            update(() {
              busy = true;
              error = null;
            });
            bool? saved;
            try {
              saved = await save(original.text, original.citation);
            } on Exception {
              saved = false;
            }
            if (!context.mounted) return;
            update(() {
              busy = false;
              if (saved == false) error = '원문을 저장하지 못했어요. 다시 시도해 주세요.';
            });
            if (saved == true && ModalRoute.isCurrentOf(context) == true) {
              Navigator.of(context).pop();
            }
          }

          return TranscriptionPassagePreview(
            key: const ValueKey('intake-passage-preview'),
            original: original,
            attribution: original.citation.split(' · ').take(2).join(' · '),
            title: '원문',
            backLabel: '원문 담기',
            keyPrefix: 'intake-preview',
            secondaryLabel: '원문 담기',
            secondaryKey: const ValueKey('intake-preview-collect'),
            busy: busy,
            error: error,
            onSecondary: () => choose(onCollect),
            onWrite: onWrite == null ? null : () => choose(onWrite),
          );
        },
      ),
      color: originalPanelColor,
    );
    final choice = await Navigator.of(context).push(route);
    await route.completed;
    return choice;
  }

  Future<void> _importScreenshot(SourcePhoto photo, String? citation) async {
    final hasDraft = _text.text.trim().isNotEmpty || _originalPhoto != null;
    final scan = hasDraft ? await _recognizeInitialPhoto(photo) : null;
    if (!mounted || (hasDraft && scan == null)) return;
    setState(() => _setPickedPhoto(photo));
    if (_bodyScroll.hasClients) _bodyScroll.jumpTo(0);
    if (citation != null) _citation.text = citation;
    if (scan == null) {
      await _extractPhoto();
    } else {
      _text.clear();
      _reviewInitialPhoto(scan);
    }
  }

  Future<bool> _confirmSourceReplacement({
    String? text,
    String? citation,
    bool replacePhoto = false,
    bool startWriting = false,
  }) async {
    final replacesText =
        text != null && _text.text.trim().isNotEmpty && _text.text != text;
    final replacesCitation =
        citation != null &&
        _citation.text.trim().isNotEmpty &&
        _citation.text != citation;
    if (replacePhoto || replacesText || replacesCitation) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            startWriting
                ? '작성 중인 원문을 바꾸고 필사할까요?'
                : replacePhoto
                ? '담을 사진을 이 원문으로 바꿀까요?'
                : replacesText
                ? '입력한 원문을 바꿀까요?'
                : '입력한 출처를 바꿀까요?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(startWriting ? '필사하기' : '바꾸기'),
            ),
          ],
        ),
      );
      return replace == true;
    }
    return true;
  }

  Future<void> _shareHelp() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('다른 앱에서 공유'),
      content: Text(
        !kIsWeb && widget.intake.canUseCamera
            ? '다른 앱에서 문장을 고르고 공유 메뉴의 ‘쓰는 인간’을 누르세요. 앱으로 돌아오면 받은 문장을 확인할 수 있어요.'
            : '다른 앱에서 문장을 복사한 뒤 이 화면에서 붙여넣으세요.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('확인'),
        ),
      ],
    ),
  );

  Future<void> _choosePhoto({required bool camera}) async {
    if (!_editable) return;
    FocusScope.of(context).unfocus();
    final replacing = _wholeEditor != null;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final photo = await widget.intake.pickPhoto(camera: camera);
      if (!mounted || photo == null) return;
      ScreenshotReading? replacement;
      if (replacing) {
        replacement = await _recognizeInitialPhoto(photo);
        if (!mounted || replacement == null) return;
      }
      setState(() => _setPickedPhoto(photo));
      if (_bodyScroll.hasClients) _bodyScroll.jumpTo(0);
      if (replacement != null) {
        _reviewInitialPhoto(replacement);
        return;
      }
    } on SourceIntakeException catch (error) {
      if (mounted) setState(() => _error = error.message);
      return;
    } catch (_) {
      if (mounted) {
        setState(() => _error = '사진을 가져오지 못했어요. 권한을 확인하거나 다른 사진을 골라 주세요.');
      }
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mounted && _text.text.trim().isEmpty) await _extractPhoto();
  }

  void _setPickedPhoto(SourcePhoto photo) {
    _clearSmartScreenshot();
    _clearWholeEditor();
    _draftEntry = true;
    _originalPhoto = photo;
    _photoRegion = null;
    _scan = null;
    _scanRegion = null;
    _beforeAdjustment = null;
  }

  Future<SourceScan?> _recognize(
    SourcePhoto photo, {
    Rect? region,
    List<Offset> outline = const [],
    Future<SourcePhoto> Function()? preparePhoto,
    bool excludePageNumbers = true,
  }) async {
    final version = ++_recognitionVersion;
    bool current() => mounted && _recognitionVersion == version;
    setState(() {
      _busy = true;
      _readingPhoto = true;
      _error = null;
    });
    try {
      final input = preparePhoto == null ? photo : await preparePhoto();
      if (!current()) return null;
      SourceScan? leveled;
      if (preparePhoto == null) {
        final tilt = await measurePhotoTilt(photo.bytes, region: region);
        if (!current()) return null;
        if (tilt.angle != 0) {
          leveled = await _recognizeLeveled(
            photo,
            region,
            outline,
            tilt.angle,
            current,
          );
        }
      }
      if (!current()) return null;
      final recognized =
          leveled ??
          await widget.intake
              .scan(input, region: region, outline: outline)
              .timeout(const Duration(seconds: 90));
      if (!current()) return null;
      final scan = excludePageNumbers && region == null && outline.isEmpty
          ? recognized.withoutMarginPageNumbers()
          : recognized;
      if (scan.paragraphs.isEmpty) {
        setState(() => _error = '읽힌 글자가 없어요. 글자 영역을 고르거나 선명한 사진으로 다시 시도해 주세요.');
        if (_bodyScroll.hasClients) _bodyScroll.jumpTo(0);
        return null;
      }
      if (advancedPhotoImportEnabled &&
          !_extractionOnly &&
          photoContentRows(scan).any((row) => row.bounds != null)) {
        try {
          final analysis = scan.photo.length <= 4096
              ? analyzePhotoContent(scan)
              : await compute(analyzePhotoContent, scan);
          if (!current()) return null;
          _recognizedContent = (scan: scan, analysis: analysis);
        } catch (_) {
          // OCR remains usable if classification is unavailable.
          _recognizedContent = null;
        }
      } else {
        _recognizedContent = null;
      }
      if (!current()) return null;
      return scan;
    } on SourceIntakeException catch (error) {
      if (current()) setState(() => _error = error.message);
    } catch (_) {
      if (current()) {
        widget.intake.cancelRecognition();
        setState(() => _error = '글자를 읽지 못했어요. 다시 시도하거나 원문을 붙여넣어 주세요.');
      }
    } finally {
      if (current()) {
        setState(() {
          _readingPhoto = false;
          _busy = false;
        });
      }
    }
    return null;
  }

  Future<SourceScan?> _recognizeLeveled(
    SourcePhoto photo,
    Rect? region,
    List<Offset> outline,
    double angle,
    bool Function() current,
  ) async {
    try {
      final normalized = await ScanImage.decode(
        photo.bytes,
        region: region,
        outline: outline,
        preserveRegionDetail: true,
      );
      if (!current()) return null;
      final leveled = await compute(straightenOcrPhoto, (
        normalized.bytes,
        angle,
      ));
      if (!current() || leveled.projection == null) return null;
      final scan = await widget.intake
          .scan(
            SourcePhoto(photo.path, leveled.bytes),
            region: region == null ? null : const Rect.fromLTWH(0, 0, 1, 1),
          )
          .timeout(const Duration(seconds: 90));
      if (!current() || scan.paragraphs.isEmpty) return null;
      return SourceScan(
        scan.photo,
        scan.paragraphs,
        width: scan.width,
        height: scan.height,
        projection: leveled.projection,
      );
    } catch (_) {
      if (current()) widget.intake.cancelRecognition();
      return null;
    }
  }

  Future<ScreenshotReading?> _recognizeInitialPhoto(
    SourcePhoto photo, {
    Rect? region,
  }) async {
    if (region != null) {
      final scan = await _recognize(photo, region: region);
      return scan == null ? null : ScreenshotReading(scan, region: region);
    }
    // Detect only high-confidence panels before asking the platform OCR to read
    // them. The full photograph and the ordinary recognition path remain available.
    final version = ++_recognitionVersion;
    bool current() => mounted && version == _recognitionVersion;
    setState(() {
      _busy = true;
      _readingPhoto = true;
      _error = null;
    });
    Rect? panel;
    try {
      panel = await screenshotPanel(photo.bytes);
    } catch (_) {
      // A failed thumbnail analysis must not prevent ordinary photo recognition.
    } finally {
      if (current()) {
        setState(() {
          _busy = false;
          _readingPhoto = false;
        });
      }
    }
    if (!current()) return null;
    if (panel != null) {
      final cropped = await _recognize(photo, region: panel);
      if (!mounted || _recognitionVersion != version + 1) return null;
      if (cropped != null && hasScreenshotText(cropped)) {
        return readScreenshotPanel(cropped, panel);
      }
    }
    final scan = await _recognize(photo);
    if (scan == null || !mounted) return null;
    return readScreenshotChrome(scan);
  }

  void _reviewInitialPhoto(ScreenshotReading reading) {
    _scanRegion = reading.region;
    _smartScreenshot = reading.automatic;
    var scan = reading.scan;
    final citation = reading.citation;
    if (citation != null && !_citation.text.contains(citation)) {
      final existing = _citation.text.trim();
      final suggested = existing.isEmpty ? citation : '$citation · $existing';
      if (suggested.length <= 500) {
        _priorSmartCitation = _citation.text;
        _smartCitation = suggested;
        _citation.text = suggested;
      } else {
        scan = reading.unseparatedScan ?? scan;
      }
    }
    _reviewScan(
      scan,
      selectAll: reading.automatic,
      printedLines: reading.printedLines,
    );
    _updateSmartPhotoRegion();
  }

  void _updateSmartPhotoRegion() {
    if (!_smartScreenshot) return;
    setState(() {
      final region = _scanRegion;
      _photoRegion =
          photoExcerptRegion([
            for (final row in _photoLayout.rows)
              if (row.line.bounds case final bounds?) _onOriginalPhoto(bounds),
          ]) ??
          (region == null
              ? null
              : [region.left, region.top, region.right, region.bottom]);
    });
  }

  void _clearSmartScreenshot() {
    if (_smartCitation != null && _citation.text == _smartCitation) {
      _citation.text = _priorSmartCitation ?? '';
    }
    _smartCitation = _priorSmartCitation = null;
    _smartScreenshot = false;
  }

  Future<void> _readEntireScreenshot() async {
    final photo = _originalPhoto;
    final editor = _wholeEditor;
    if (photo == null ||
        editor == null ||
        !await _confirmWholeReplacement('사진 전체의 글을 읽을까요?') ||
        !mounted ||
        editor != _wholeEditor ||
        !_editable) {
      return;
    }
    final scan = await _recognize(photo, excludePageNumbers: false);
    if (scan == null || !mounted || editor != _wholeEditor) return;
    _clearSmartScreenshot();
    _scanRegion = null;
    _photoRegion = null;
    _beforeAdjustment = null;
    _reviewScan(scan);
  }

  Future<void> _extractPhoto() async {
    final photo = _originalPhoto;
    if (photo == null || !_editable || !_photoReady) return;
    if (_text.text.trim().isNotEmpty) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('사진에서 글자를 읽을까요?'),
          content: const Text('읽은 글을 담으면 지금 입력한 글이 바뀌어요.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('사진에서 글자 읽기'),
            ),
          ],
        ),
      );
      if (!mounted || replace != true || !_editable) return;
    }
    FocusScope.of(context).unfocus();
    final reading = await _recognizeInitialPhoto(photo, region: _cropRegion);
    if (reading == null || !mounted) return;
    _reviewInitialPhoto(reading);
  }

  Iterable<ScanParagraph> get _wholeParagraphs => (_selectedScan ?? _scan!)
      .pageReadingOrder
      .map((index) => (_selectedScan ?? _scan!).paragraphs[index]);

  PhotoTextLayout get _photoLayout =>
      _showPrintedLines ? _printedLayout : _readingLayout;

  String get _wholeText => _photoLayout.text;

  void _clearWholeEditor() {
    final editor = _wholeEditor;
    _selectedScan = null;
    _contentAnalysis = null;
    _contentFilter = null;
    _contentRows = {};
    _exerciseContent = false;
    _exerciseQuestion = null;
    if (editor == null) return;
    _wholeEditor = null;
    _correctingPhoto = false;
    _photoRange = null;
    _photoTapAnchor = null;
    _photoRangeText = '';
    editor.removeListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => editor.dispose());
  }

  Future<bool> _confirmWholeReplacement(String title) async {
    final editor = _wholeEditor;
    if (!_editable) return false;
    if (editor == null || editor.text == _wholeText) return true;
    final replace = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: const Text('지금 고친 글이 사진에서 읽은 글로 바뀔 수 있어요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('계속 편집'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('계속하기'),
          ),
        ],
      ),
    );
    return mounted && replace == true && _editable;
  }

  Rect? get _cropRegion {
    final region = _photoRegion;
    return region == null
        ? null
        : Rect.fromLTRB(region[0], region[1], region[2], region[3]);
  }

  Rect _onOriginalPhoto(Rect bounds) {
    final box = _cameraPage?.originalBounds(bounds) ?? bounds;
    final region = _scanRegion;
    return region == null
        ? box
        : Rect.fromLTRB(
            region.left + box.left * region.width,
            region.top + box.top * region.height,
            region.left + box.right * region.width,
            region.top + box.bottom * region.height,
          );
  }

  void _reviewScan(
    SourceScan scan, {
    CameraPage? cameraPage,
    bool selectAll = false,
    bool printedLines = false,
    PhotoContentAnalysis? analysis,
  }) {
    FocusScope.of(context).unfocus();
    setState(() {
      _clearWholeEditor();
      _scan = scan;
      _contentAnalysis =
          analysis ??
          (identical(_recognizedContent?.scan, scan)
              ? _recognizedContent?.analysis
              : null);
      final content = _contentAnalysis;
      if (advancedPhotoImportEnabled &&
          !_extractionOnly &&
          content != null &&
          (content.hasExercise || content.hasMixedText)) {
        _exerciseContent = content.hasExercise;
        _contentFilter = PhotoContentFilter.all;
        _contentRows = content.rowsFor(PhotoContentFilter.all);
      }
      _printedLayout = PhotoTextLayout.fromScan(scan, joinWraps: false);
      _readingLayout = PhotoTextLayout.fromScan(scan);
      _showPrintedLines = printedLines;
      _cameraPage = cameraPage ?? scan.projection;
      _error = null;
      final text = _wholeText;
      _wholeEditor = TextEditingController(text: text)..addListener(_changed);
      _photoRangeText = text;
      if (!_extractionOnly &&
          text.isNotEmpty &&
          (_contentReview ||
              selectAll ||
              (text.length <= 240 &&
                  splitSourceParagraphs(text).length == 1 &&
                  photoSentenceRanges(
                        text,
                        TextRange(start: 0, end: text.length),
                      ).length ==
                      1))) {
        _photoRange = TextRange(start: 0, end: text.length);
      }
    });
  }

  Future<void> _readAdjusted() async {
    final photo = _originalPhoto;
    final scan = _scan;
    if (photo == null ||
        scan == null ||
        !_editable ||
        _beforeAdjustment != null) {
      return;
    }
    final baseline = (
      scan: scan,
      page: _cameraPage,
      analysis: _contentAnalysis,
      printedLines: _showPrintedLines,
    );
    CameraPage? projection;
    final adjusted = await _recognize(
      photo,
      excludePageNumbers: _scanRegion == null,
      preparePhoto: () async {
        final normalized = await ScanImage.decode(
          photo.bytes,
          region: _scanRegion,
          preserveRegionDetail: true,
        );
        final result = await compute(
          _scanRegion == null ? adjustOcrPage : adjustOcrPhoto,
          normalized.bytes,
        );
        projection = result.projection;
        return SourcePhoto(photo.path, result.bytes);
      },
    );
    if (!mounted || adjusted == null) return;
    _beforeAdjustment = baseline;
    final screenshot = _smartScreenshot
        ? (_scanRegion == null
              ? readScreenshotChrome(adjusted)
              : readScreenshotPanel(adjusted, _scanRegion))
        : null;
    _reviewScan(
      screenshot?.scan ?? adjusted,
      cameraPage: projection,
      selectAll: _smartScreenshot,
      printedLines: screenshot?.printedLines ?? false,
    );
    _updateSmartPhotoRegion();
  }

  void _restoreUnadjusted() {
    final before = _beforeAdjustment;
    if (before == null || !_editable) return;
    _beforeAdjustment = null;
    _reviewScan(
      before.scan,
      cameraPage: before.page,
      analysis: before.analysis,
      selectAll: _smartScreenshot,
      printedLines: before.printedLines,
    );
    _updateSmartPhotoRegion();
  }

  ScanLine? get _lineToReview {
    if (_scan == null || _contentReview || _wholeEditor?.text != _wholeText) {
      return null;
    }
    final range = _photoRange;
    final rows = _photoLayout.rows.where((row) => row.line.bounds != null);
    final selected = range == null
        ? const <PhotoTextRow>[]
        : rows.where(
            (row) => row.range.start < range.end && range.start < row.range.end,
          );
    return selected.where((row) => row.line.needsReview).firstOrNull?.line ??
        selected.firstOrNull?.line ??
        rows.where((row) => row.line.needsReview).firstOrNull?.line;
  }

  Future<void> _reviewPhotoLine() async {
    final scan = _scan;
    final editor = _wholeEditor;
    final line = _lineToReview;
    if (scan == null || editor == null || line == null || !_editable) return;
    final version = ++_recognitionVersion;
    bool current() =>
        mounted &&
        _recognitionVersion == version &&
        _wholeEditor == editor &&
        _scan == scan;
    _focus.unfocus();
    setState(() {
      _busy = true;
      _readingPhoto = true;
      _error = null;
    });
    PhotoLineReview? result;
    try {
      result = await reviewPhotoLine(
        widget.intake,
        scan,
        line,
        current: current,
      );
      if (current() && result == null) {
        setState(() => _error = '한 줄을 다시 읽지 못했어요. 원본을 보며 글을 고쳐 주세요.');
      }
    } catch (_) {
      if (current()) {
        widget.intake.cancelRecognition();
        setState(() => _error = '글줄을 다시 읽지 못했어요. 다시 시도해 주세요.');
      }
    } finally {
      if (current()) {
        setState(() {
          _busy = false;
          _readingPhoto = false;
        });
      }
    }
    final retry = result;
    if (!mounted || !current() || retry == null) return;
    var reviewedText = retry.text;
    final apply = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('글줄 다시 읽기'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.memory(retry.photo, fit: BoxFit.contain),
                const SizedBox(height: 12),
                const Text('처음 읽은 글'),
                SelectableText(line.text),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: retry.text,
                  decoration: const InputDecoration(
                    labelText: '다시 읽은 글',
                    helperText: '사진을 보고 글자를 고칠 수 있어요.',
                  ),
                  minLines: 1,
                  maxLines: 3,
                  inputFormatters: [
                    FilteringTextInputFormatter.singleLineFormatter,
                  ],
                  onChanged: (value) => setDialogState(() {
                    reviewedText = value;
                  }),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('기존 글 유지'),
            ),
            FilledButton(
              onPressed: reviewedText.trim().isEmpty
                  ? null
                  : () => Navigator.pop(context, reviewedText.trim()),
              child: Text(
                reviewedText == retry.text ? '다시 읽은 글 사용' : '고친 글 사용',
              ),
            ),
          ],
        ),
      ),
    );
    if (apply == null ||
        apply == line.text ||
        !current() ||
        !_editable ||
        editor.text != _wholeText) {
      return;
    }
    final corrected = ScanLine(
      apply,
      bounds: line.bounds,
      words: [
        for (final word in line.words) ScanWord(word.text, word.bounds, null),
      ],
    );
    final updated = SourceScan(
      scan.photo,
      [
        for (final paragraph in scan.paragraphs)
          ScanParagraph([
            for (final row in paragraph.lines)
              identical(row, line) ? corrected : row,
          ]),
      ],
      width: scan.width,
      height: scan.height,
      projection: scan.projection,
    );
    PhotoContentAnalysis? analysis = _contentAnalysis;
    if (analysis != null) {
      try {
        analysis = updated.photo.length <= 4096
            ? analyzePhotoContent(updated)
            : await compute(analyzePhotoContent, updated);
      } catch (_) {
        // The accepted text and its source row can still be preserved.
      }
    }
    if (!current() ||
        !_editable ||
        _contentReview ||
        editor.text != _wholeText) {
      return;
    }
    final previous = _photoLayout;
    final printed = PhotoTextLayout.fromScan(updated, joinWraps: false);
    final reading = PhotoTextLayout.fromScan(updated);
    final next = _showPrintedLines ? printed : reading;
    final range = previous.correspondingRange(
      _photoRange,
      next,
      correctedLine: line,
    );
    setState(() {
      _scan = updated;
      _contentAnalysis = analysis;
      _printedLayout = printed;
      _readingLayout = reading;
      _photoRange = range;
      _photoRangeText = next.text;
      _photoTapAnchor = null;
    });
    editor.value = TextEditingValue(
      text: next.text,
      selection: TextSelection.collapsed(offset: range?.start ?? 0),
    );
  }

  String get _confirmedText {
    final current = (_wholeEditor ?? _text).text;
    if (_normalizedFrom != current) {
      _normalizedFrom = current;
      _normalizedText = normalizeSource(current);
    }
    return _normalizedText;
  }

  bool get _pickingPhotoExcerpt => _reviewing && !_extractionOnly;

  void _selectPhotoRange(TextRange? range) {
    if (!_editable) return;
    setState(() {
      _photoRange = range;
      _photoTapAnchor = null;
    });
  }

  void _selectPhotoSentence(TextRange sentence) {
    if (!_editable) return;
    setState(() {
      final first = _photoTapAnchor ??= sentence;
      _photoRange = TextRange(
        start: first.start < sentence.start ? first.start : sentence.start,
        end: first.end > sentence.end ? first.end : sentence.end,
      );
    });
  }

  ({String text, int start})? get _photoExcerpt {
    final range = _photoRange;
    final raw = _wholeEditor?.text;
    if (range == null || raw == null || range.end > raw.length) return null;
    final inside = range.textInside(raw);
    final text = normalizeSource(inside);
    if (text.isEmpty) return null;
    final start = range.start + inside.length - inside.trimLeft().length;
    // The OCR line offsets use normalized newlines and omit leading space.
    final prefix = raw
        .substring(0, start)
        .trimLeft()
        .replaceAll(RegExp(r'\r\n?'), '\n');
    return (text: text, start: prefix.length);
  }

  List<OriginalPhotoLine> _photoLines(String text) {
    if (text == _wholeText || _contentReview) {
      final lines = <OriginalPhotoLine>[];
      for (final row in _photoLayout.rows) {
        if (row.line.bounds case final bounds?) {
          final adjusted = PencilMark(
            row.range.start,
            row.range.end,
          ).afterCorrection(_wholeText, text);
          final start = adjusted.start.clamp(
            lines.lastOrNull?.range.end ?? 0,
            text.length,
          );
          final end = adjusted.end.clamp(start, text.length);
          if (start == end ||
              !validOriginalRange(text, PencilMark(start, end))) {
            continue;
          }
          if (photoLineForRange(
                TextRange(start: start, end: end),
                _onOriginalPhoto(bounds),
              )
              case final line?) {
            lines.add(line);
            if (lines.length == OriginalPhotoLine.limit) break;
          }
        }
      }
      return lines;
    }
    return mapPhotoLines(
      [
        (text, [for (final paragraph in _wholeParagraphs) ...paragraph.lines]),
      ],
      transformBounds: _onOriginalPhoto,
      matchByPosition: false,
    );
  }

  List<OriginalExercisePart> _exerciseParts(
    String fullText,
    int start,
    String text,
  ) {
    final content = _contentAnalysis;
    final scan = _scan;
    if (content == null || scan == null || !content.hasExercise) {
      return const [];
    }
    final indexes = {
      for (final (i, row) in photoContentRows(scan).indexed) row: i,
    };
    final parts = <OriginalExercisePart>[];
    for (final row in _photoLayout.rows) {
      final index = indexes[row.line];
      if (index == null) continue;
      final question = content.questions[index];
      final kind = switch (content.roles[index]) {
        PhotoTextRole.problem => ExercisePartKind.problem,
        PhotoTextRole.solution => ExercisePartKind.explanation,
        PhotoTextRole.personalSolution => ExercisePartKind.personalSolution,
        PhotoTextRole.uncertain => null,
      };
      if (question == null || kind == null) continue;
      final adjusted = PencilMark(
        row.range.start,
        row.range.end,
      ).afterSectionCorrection(_wholeText, fullText);
      if (adjusted == null) continue;
      final from = (adjusted.start - start).clamp(
        parts.lastOrNull?.range.end ?? 0,
        text.length,
      );
      final to = (adjusted.end - start).clamp(from, text.length);
      final range = PencilMark(from, to);
      if (!validOriginalRange(text, range)) continue;
      parts.add(
        OriginalExercisePart(
          question,
          content.questionLabels[question]!,
          kind,
          range,
        ),
      );
      if (parts.length == OriginalPhotoLine.limit) break;
    }
    return parts;
  }

  Future<void> _submit({
    bool startWriting = false,
    bool photoOnly = false,
    bool photoGuide = false,
  }) async {
    if (photoOnly && (_extractionOnly || _originalPhoto == null)) return;
    final excerpt = _pickingPhotoExcerpt ? _photoExcerpt : null;
    if (_pickingPhotoExcerpt && !photoOnly && excerpt == null) return;
    final text = photoOnly ? '' : excerpt?.text ?? _confirmedText;
    final citation = _citation.text.trim();
    if (!_editable ||
        (!photoGuide && !photoOnly && !_hasContent(text)) ||
        text.length > sourceLengthLimit ||
        citation.length > 500) {
      return;
    }
    final isFullPage = !photoOnly && _reviewing;
    final photo = _originalPhoto;
    final bookId = _bookId;
    final fullText = _confirmedText;
    final fullLines = isFullPage
        ? _photoLines(fullText)
        : const <OriginalPhotoLine>[];
    final isExcerpt = excerpt != null && text != fullText;
    final photoLines = isExcerpt
        ? photoLinesWithin(fullLines, excerpt.start, text.length)
        : fullLines;
    final exerciseParts = isFullPage
        ? _exerciseParts(fullText, excerpt?.start ?? 0, text)
        : const <OriginalExercisePart>[];
    final photoRegion =
        _contentReview && _contentRows.length != _contentAnalysis!.kinds.length
        ? photoExcerptRegion([
                for (final row in _photoLayout.rows)
                  if (_photoRange == null ||
                      _contentRowOverlaps(row, _photoRange!))
                    if (row.line.bounds case final bounds?)
                      _onOriginalPhoto(bounds),
              ]) ??
              _photoRegion
        : isExcerpt
        ? photoExcerptRegion(photoLines.map((line) => line.bounds)) ??
              _photoRegion
        : _photoRegion;
    var photoId = widget.existingPhotoId;
    if (photo != null && photoId == null) {
      FocusScope.of(context).unfocus();
      setState(() {
        _busy = true;
        _savingPhoto = true;
        _error = null;
      });
      try {
        photoId = await _photos.save(photo.bytes);
      } catch (_) {
        if (mounted) {
          setState(() => _error = '사진을 보관하지 못했어요. 이 화면에서 다시 저장해 주세요.');
        }
        return;
      } finally {
        if (mounted) {
          setState(() {
            _busy = false;
            _savingPhoto = false;
          });
        }
      }
    }
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final result = (
      text: text,
      citation: citation,
      bookId: bookId,
      isFullPage: isFullPage,
      photoLines: photoLines,
      exerciseParts: exerciseParts,
      photoId: photoId,
      photoRegion: photo == null ? null : photoRegion,
      startWriting: startWriting,
      photoGuide: photoGuide,
    );
    final save =
        widget.onSaveExtraction ??
        (startWriting ? widget.onSaveTranscription : null) ??
        widget.onSaveOriginal;
    if (save != null) {
      FocusScope.of(context).unfocus();
      setState(() {
        _busy = true;
        _savingPhoto = true;
        _error = null;
      });
      var saved = false;
      try {
        saved = await save(result);
      } catch (_) {
        // Keep editable text on this screen if the save fails.
      } finally {
        if (mounted) {
          setState(() {
            _busy = false;
            _savingPhoto = false;
            if (!saved) {
              _error = _extractionOnly
                  ? '원문 글을 저장하지 못했어요. 다시 저장해 주세요.'
                  : '원문을 저장하지 못했어요. 이 화면에서 다시 담아 주세요.';
            }
          });
        }
      }
      if (!saved || !mounted || ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
    }
    _finish(result);
  }

  void _finish(SourceImportResult result) {
    setState(() => _allowClose = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.isCurrentOf(context) == true) {
        Navigator.pop<SourceImportResult>(context, result);
      }
    });
  }

  Future<void> _joinLines(TextEditingController field) async {
    if (!_editable) return;
    final original = field.text;
    final joined = original.replaceAll(
      RegExp(r'[^\S\n]*\n(?!\n)[^\S\n]*(?=\S)'),
      ' ',
    );
    if (joined == original) return;
    final apply = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('줄바꿈 정리'),
        content: SingleChildScrollView(child: Text(joined)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('적용'),
          ),
        ],
      ),
    );
    if (apply == true && mounted && _editable && field.text == original) {
      field.text = joined;
    }
  }

  Future<void> _import(_ImportAction action) => switch (action) {
    _ImportAction.share => _shareHelp(),
  };

  Widget _otherImports() => PopupMenuButton<_ImportAction>(
    key: const ValueKey('source-import-more'),
    enabled: _editable,
    onSelected: _import,
    tooltip: '가져오기 더 보기',
    icon: const Icon(CupertinoIcons.ellipsis, size: 21),
    color: originalPanelColor,
    surfaceTintColor: Colors.transparent,
    itemBuilder: (_) => const [
      PopupMenuItem(value: _ImportAction.share, child: Text('다른 앱에서 공유')),
    ],
  );

  Widget _importTools() => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    children: [
      if (!widget.shared && !_extractionOnly)
        TextButton.icon(
          key: const ValueKey('source-search-direct'),
          onPressed: _editable ? _searchSources : null,
          icon: const Icon(CupertinoIcons.search, size: 18),
          label: const Text('새 원문 찾기'),
        ),
      if (!widget.shared && !_extractionOnly) ...[
        if (widget.intake.canUseCamera)
          TextButton.icon(
            key: const ValueKey('source-camera-direct'),
            onPressed: _editable ? () => _choosePhoto(camera: true) : null,
            icon: const Icon(CupertinoIcons.camera, size: 19),
            label: const Text('사진 찍기'),
          ),
        TextButton.icon(
          key: const ValueKey('source-photo-direct'),
          onPressed: _editable ? () => _choosePhoto(camera: false) : null,
          icon: const Icon(CupertinoIcons.photo, size: 19),
          label: Text(_originalPhoto == null ? '사진 고르기' : '사진 바꾸기'),
        ),
      ],
      if (!_extractionOnly)
        TextButton.icon(
          key: const ValueKey('source-paste'),
          onPressed: _editable
              ? () {
                  if (_originalPhoto != null) {
                    setState(() => _showPhotoText = true);
                  }
                  _paste();
                }
              : null,
          icon: const Icon(CupertinoIcons.doc_on_clipboard, size: 17),
          label: const Text('붙여넣기'),
        ),
    ],
  );

  Widget _details() {
    final citation = _citation.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1, thickness: 1, color: line),
        if (widget.books.isNotEmpty)
          _metadataRow(
            '보관할 책',
            DropdownButtonFormField<String>(
              initialValue: _bookId ?? '',
              decoration: _recordDecoration,
              icon: const Icon(CupertinoIcons.chevron_down, size: 15),
              dropdownColor: originalPanelColor,
              isExpanded: true,
              items: [
                if (widget.allowUnbound)
                  const DropdownMenuItem(value: '', child: Text('책 없이 담기')),
                for (final book in widget.books.entries)
                  DropdownMenuItem(
                    value: book.key,
                    child: Text(book.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _editable
                  ? (id) => setState(() => _bookId = id == '' ? null : id)
                  : null,
            ),
          ),
        _metadataRow(
          '출처 정보 · 선택',
          WritingCaret(
            controller: _citation,
            focusNode: _citationFocus,
            color: widget.penColor,
            builder: (focus, scroll) => TextField(
              key: const ValueKey('original-citation'),
              controller: _citation,
              focusNode: focus,
              scrollController: scroll,
              showCursor: false,
              readOnly: _busy,
              decoration: _recordDecoration.copyWith(
                hintText: '작품명, 쪽수 또는 링크',
                errorText: citation.length > 500 ? '출처를 조금 줄여 주세요.' : null,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _metadataRow(String label, Widget field) => LayoutBuilder(
    builder: (context, constraints) {
      final caption = Text(
        label,
        style: const TextStyle(color: muted, fontSize: 12),
      );
      final content = Semantics(label: label, child: field);
      return DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: line)),
        ),
        child:
            constraints.maxWidth < 245 ||
                MediaQuery.textScalerOf(context).scale(14) > 24
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [const SizedBox(height: 8), caption, content],
              )
            : Row(
                children: [
                  SizedBox(width: constraints.maxWidth * .37, child: caption),
                  const SizedBox(width: 8),
                  Expanded(child: content),
                ],
              ),
      );
    },
  );

  static const _recordDecoration = InputDecoration(
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: UnderlineInputBorder(
      borderSide: BorderSide(color: brandInk),
    ),
    contentPadding: EdgeInsets.symmetric(vertical: 11),
    filled: false,
  );

  Future<void> _showOriginalPhoto(SourcePhoto photo) {
    if (_pickingPhotoExcerpt) {
      return _chooseReviewedPhotoRegion(fromPhoto: true);
    }
    return Navigator.of(context).push<void>(
      paperPanelRoute<void>(
        (_) => PaperPanel(
          color: originalPanelColor,
          header: const PaperPanelHeader(
            '원본 사진',
            allowWritingReturn: false,
            backLabel: '원문 확인',
          ),
          child: InteractiveViewer(
            maxScale: 6,
            child: Image.memory(
              photo.bytes,
              key: const ValueKey('source-scan-preview'),
              fit: BoxFit.contain,
              semanticLabel: '인식한 책 사진',
              errorBuilder: (_, _, _) =>
                  const Center(child: Text('이 사진을 표시할 수 없어요.')),
            ),
          ),
        ),
        color: originalPanelColor,
      ),
    );
  }

  Widget _field() {
    final longPreview = _readingLongText;
    return SourceSlip(
      choice: widget.style.bookDetails.sourceSlip,
      showCaption: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (longPreview)
            LongSourceText(text: _confirmedText)
          else
            WritingCaret(
              controller: _text,
              focusNode: _focus,
              color: widget.penColor,
              builder: (focus, scroll) => TextField(
                key: const ValueKey('source-text'),
                controller: _text,
                focusNode: focus,
                scrollController: scroll,
                showCursor: false,
                readOnly: _busy,
                minLines: _longText ? 8 : 4,
                maxLines: 8,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  hintText: '옮겨 쓸 글을 적어 주세요.',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  filled: false,
                ),
              ),
            ),
          if (_longText || _editingLongText)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: _editable ? _toggleLongTextEditing : null,
                child: Text(longPreview ? '글 고치기' : '고치기 마치기'),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _chooseReviewedPhotoRegion({bool fromPhoto = false}) async {
    final editor = _wholeEditor;
    final photo = _originalPhoto;
    if (editor == null || photo == null || !_editable) return;
    _focus.unfocus();
    final projection = _cameraPage?.projection;
    final scanRegion = _scanRegion;
    final PhotoLineProjection? projectLine = projection == null
        ? null
        : (x, y) {
            final point = projection(x, y);
            return scanRegion == null
                ? point
                : Offset(
                    scanRegion.left + point.dx.clamp(0, 1) * scanRegion.width,
                    scanRegion.top + point.dy.clamp(0, 1) * scanRegion.height,
                  );
          };
    Rect lineBounds(Rect bounds) =>
        projectLine == null ? _onOriginalPhoto(bounds) : bounds;
    final lines = <Rect>[
      for (final row in photoContentRows(_scan!))
        if (row.bounds case final bounds?) lineBounds(bounds),
    ];
    final range = _photoRange;
    final chosen = await chooseOriginalPhotoRegion(
      context,
      photo.bytes,
      color: originalPanelColor,
      current: _photoRegion,
      lines: lines,
      projectLine: projectLine,
      wordSlope: projectLine != null
          ? 0
          : photoWordSlope(_photoLayout.rows.map((row) => row.line)) *
                (scanRegion == null ? 1 : scanRegion.height / scanRegion.width),
      markedLines: [
        if (range != null && editor.text == _wholeText)
          for (final row in _photoLayout.rows)
            if (range.start < row.range.end && row.range.start < range.end)
              if (row.line.bounds case final bounds?) lineBounds(bounds),
      ],
      fromPhoto: fromPhoto,
    );
    if (!mounted || chosen == null || _wholeEditor != editor || !_editable) {
      return;
    }
    if (!await _confirmWholeReplacement('사진에서 글자를 다시 읽을까요?') ||
        !mounted ||
        _wholeEditor != editor ||
        !_editable) {
      return;
    }
    final region = chosen.region;
    final box = region == null
        ? null
        : Rect.fromLTRB(region[0], region[1], region[2], region[3]);
    final scan = await _recognize(photo, region: box, outline: chosen.outline);
    if (scan == null || !mounted || _wholeEditor != editor) return;
    _clearSmartScreenshot();
    _photoRegion = region;
    _scanRegion = box;
    _beforeAdjustment = null;
    _reviewScan(scan, selectAll: region != null);
  }

  void _togglePrintedLines(TextEditingController editor) {
    if (editor.text != _wholeText) return;
    final previous = _photoLayout;
    final next = _showPrintedLines ? _readingLayout : _printedLayout;
    final range = previous.correspondingRange(_photoRange, next);
    final caret = editor.selection.isValid
        ? previous
              .correspondingRange(
                TextRange(
                  start: editor.selection.start,
                  end: editor.selection.start + 1,
                ),
                next,
              )
              ?.start
        : null;
    setState(() {
      _showPrintedLines = !_showPrintedLines;
      _photoRange = range;
      _photoRangeText = next.text;
      _photoTapAnchor = null;
    });
    editor.value = TextEditingValue(
      text: next.text,
      selection: TextSelection.collapsed(
        offset: caret ?? range?.start ?? next.text.length,
      ),
    );
  }

  Future<void> _photoAction(_PhotoAction action) async {
    final editor = _wholeEditor;
    if (editor == null || !_editable) return;
    switch (action) {
      case _PhotoAction.adjust:
        if (!await _confirmWholeReplacement('사진을 다시 읽을까요?')) return;
        if (_beforeAdjustment == null) {
          await _readAdjusted();
        } else {
          _restoreUnadjusted();
        }
      case _PhotoAction.entireScreenshot:
        await _readEntireScreenshot();
      case _PhotoAction.reviewLine:
        await _reviewPhotoLine();
      case _PhotoAction.lineLayout:
        _togglePrintedLines(editor);
      case _PhotoAction.join:
        await _joinLines(editor);
      case _PhotoAction.photoOnly:
        if (!await _confirmWholeReplacement('사진만 담을까요?')) return;
        await _submit(photoOnly: true);
      case _PhotoAction.textKinds:
        await _openContentReview(exercise: false);
      case _PhotoAction.exerciseKinds:
        await _openContentReview(exercise: true);
      case _PhotoAction.textSelection:
        await _closeContentReview();
      case _PhotoAction.replace:
        if (!await _confirmWholeReplacement('다른 사진을 고를까요?')) return;
        await _choosePhoto(camera: false);
    }
  }

  Widget _photoEditingMenu() => PopupMenuButton<_PhotoAction>(
    tooltip: '사진 편집 더 보기',
    enabled: _editable,
    onSelected: _photoAction,
    icon: const Icon(CupertinoIcons.ellipsis, size: 21),
    color: originalPanelColor,
    surfaceTintColor: Colors.transparent,
    itemBuilder: (_) => [
      if (_smartScreenshot)
        const PopupMenuItem(
          value: _PhotoAction.entireScreenshot,
          child: Text('사진 전체 다시 읽기'),
        ),
      PopupMenuItem(
        value: _PhotoAction.adjust,
        child: Text(_beforeAdjustment == null ? '보정해 다시 읽기' : '보정 전 결과 보기'),
      ),
      if (_lineToReview != null)
        const PopupMenuItem(
          value: _PhotoAction.reviewLine,
          child: Text('글줄 다시 읽기'),
        ),
      if (_wholeEditor?.text == _wholeText &&
          _printedLayout.text != _readingLayout.text)
        PopupMenuItem(
          value: _PhotoAction.lineLayout,
          child: Text(_showPrintedLines ? '읽기 좋게 줄 잇기' : '사진 속 줄바꿈 보기'),
        ),
      if (advancedPhotoImportEnabled &&
          _contentAnalysis != null &&
          !_extractionOnly) ...[
        if (!_contentReview || _exerciseContent)
          const PopupMenuItem(
            value: _PhotoAction.textKinds,
            child: Text('인쇄된 글과 손글씨 구분'),
          ),
        if (!_contentReview || !_exerciseContent)
          const PopupMenuItem(
            value: _PhotoAction.exerciseKinds,
            child: Text('문제와 풀이 구분'),
          ),
        if (_contentReview)
          const PopupMenuItem(
            value: _PhotoAction.textSelection,
            child: Text('글에서 구절 고르기'),
          ),
      ],
      const PopupMenuItem(value: _PhotoAction.join, child: Text('줄바꿈 정리')),
      if (!widget.shared && !_extractionOnly)
        const PopupMenuItem(value: _PhotoAction.replace, child: Text('사진 바꾸기')),
      if (!_extractionOnly)
        const PopupMenuItem(
          value: _PhotoAction.photoOnly,
          child: Text('사진만 담기'),
        ),
    ],
  );

  void _togglePhotoCorrection() {
    final editor = _wholeEditor;
    if (editor == null || !_editable) return;
    if (_correctingPhoto) {
      _focus.unfocus();
    } else if (_photoRange case final range?) {
      editor.selection = TextSelection.collapsed(offset: range.start);
    } else if (!editor.selection.isValid) {
      editor.selection = TextSelection.collapsed(offset: editor.text.length);
    }
    setState(() {
      _correctingPhoto = !_correctingPhoto;
      _photoTapAnchor = null;
    });
    if (_correctingPhoto) {
      // The footer action may already own focus when the editor is mounted.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _correctingPhoto && _wholeEditor == editor) {
          _focus.requestFocus();
        }
      });
    }
  }

  static String _contentLabel(PhotoContentFilter filter) => switch (filter) {
    PhotoContentFilter.all => '전체',
    PhotoContentFilter.printed => '인쇄된 글',
    PhotoContentFilter.handwriting => '손글씨',
    PhotoContentFilter.problem => '문제',
    PhotoContentFilter.solution => '풀이',
    PhotoContentFilter.explanation => '공식 해설',
    PhotoContentFilter.personalSolution => '내 풀이',
  };

  Future<void> _openContentReview({required bool exercise}) async {
    final content = _contentAnalysis;
    if (content == null || !await _confirmWholeReplacement('글 구분을 바꿀까요?')) {
      return;
    }
    if (!mounted || !_editable || content != _contentAnalysis) return;
    _focus.unfocus();
    _exerciseContent = exercise;
    _exerciseQuestion = null;
    _applyContentRows(
      PhotoContentFilter.all,
      content.rowsFor(PhotoContentFilter.all),
    );
    if (_bodyScroll.hasClients) _bodyScroll.jumpTo(0);
  }

  Future<void> _closeContentReview() async {
    if (!await _confirmWholeReplacement('전체 글에서 다시 고를까요?') ||
        !mounted ||
        !_editable) {
      return;
    }
    final scan = _scan;
    if (scan == null) return;
    _focus.unfocus();
    final editor = _wholeEditor!;
    setState(() {
      _contentFilter = null;
      _exerciseQuestion = null;
      _contentRows = {};
      _selectedScan = null;
      _correctingPhoto = false;
      _printedLayout = PhotoTextLayout.fromScan(scan, joinWraps: false);
      _readingLayout = PhotoTextLayout.fromScan(scan);
      _photoRange = null;
      _photoTapAnchor = null;
      _photoRangeText = _wholeText;
    });
    editor.value = TextEditingValue(
      text: _wholeText,
      selection: const TextSelection.collapsed(offset: 0),
    );
    if (_bodyScroll.hasClients) _bodyScroll.jumpTo(0);
  }

  Future<void> _filterPhotoContent(PhotoContentFilter filter) async {
    final content = _contentAnalysis;
    if (content == null || !await _confirmWholeReplacement('고른 글을 바꿀까요?')) {
      return;
    }
    if (!mounted || !_editable || content != _contentAnalysis) return;
    _applyContentRows(
      filter,
      content.rowsFor(filter, question: _exerciseQuestion),
    );
  }

  Future<void> _toggleContentRow(int index) async {
    if (!_editable ||
        !_contentReview ||
        !await _confirmWholeReplacement('고른 글을 바꿀까요?')) {
      return;
    }
    if (!mounted || !_editable || !_contentReview) return;
    final selected = _markedContentRows;
    if (!selected.add(index)) {
      selected.remove(index);
    } else if (_exerciseContent) {
      final content = _contentAnalysis!;
      final role = switch (_contentFilter) {
        PhotoContentFilter.problem => PhotoTextRole.problem,
        PhotoContentFilter.explanation => PhotoTextRole.solution,
        PhotoContentFilter.personalSolution => PhotoTextRole.personalSolution,
        _ => null,
      };
      final labels = {...content.questionLabels};
      var question =
          _exerciseQuestion ??
          content.questions[index] ??
          (labels.length == 1 ? labels.keys.single : null);
      if (role == PhotoTextRole.problem && question == null && labels.isEmpty) {
        question = 1;
        labels[question] = '문항 1';
      }
      if (role != null && question != null) {
        final roles = [...content.roles]..[index] = role;
        final questions = [...content.questions]..[index] = question;
        _contentAnalysis = PhotoContentAnalysis(
          content.kinds,
          roles,
          questions,
          labels,
        );
      }
    }
    _applyContentRows(_contentFilter!, selected);
  }

  void _applyContentRows(PhotoContentFilter filter, Set<int> selected) {
    final scan = _scan!;
    final editor = _wholeEditor!;
    _focus.unfocus();
    final selectedScan = selectPhotoContent(scan, selected);
    setState(() {
      _selectedScan = selectedScan;
      _contentFilter = filter;
      _contentRows = selected;
      _printedLayout = PhotoTextLayout.fromScan(selectedScan, joinWraps: false);
      _readingLayout = PhotoTextLayout.fromScan(selectedScan);
      _showPrintedLines = false;
      _correctingPhoto = false;
      _photoTapAnchor = null;
      _photoRangeText = _wholeText;
      _photoRange = _wholeText.isEmpty
          ? null
          : TextRange(start: 0, end: _wholeText.length);
      _error = null;
    });
    editor.value = TextEditingValue(
      text: _wholeText,
      selection: const TextSelection.collapsed(offset: 0),
    );
  }

  Future<void> _filterExerciseQuestion(int? question) async {
    final content = _contentAnalysis;
    if (content == null || !await _confirmWholeReplacement('고른 문항을 바꿀까요?')) {
      return;
    }
    if (!mounted || !_editable || content != _contentAnalysis) return;
    _exerciseQuestion = question;
    final filter = _contentFilter ?? PhotoContentFilter.all;
    _applyContentRows(filter, content.rowsFor(filter, question: question));
  }

  Widget _contentReviewTools() {
    final filters = [
      PhotoContentFilter.all,
      if (_exerciseContent) ...[
        PhotoContentFilter.problem,
        PhotoContentFilter.explanation,
        PhotoContentFilter.personalSolution,
      ] else ...[
        PhotoContentFilter.printed,
        PhotoContentFilter.handwriting,
      ],
    ];
    return PaperActionBar(
      children: [
        if (_exerciseContent && _contentAnalysis!.questionLabels.length > 1)
          DropdownButton<int>(
            key: const ValueKey('photo-exercise-question'),
            value: _exerciseQuestion ?? 0,
            items: [
              const DropdownMenuItem(value: 0, child: Text('전체 문항')),
              for (final entry in _contentAnalysis!.questionLabels.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: !_editable
                ? null
                : (value) => _filterExerciseQuestion(value == 0 ? null : value),
          ),
        for (final filter in filters)
          Semantics(
            selected: filter == _contentFilter,
            child: TextButton(
              key: ValueKey('photo-filter-${filter.name}'),
              style: _photoToolStyle,
              onPressed: _editable ? () => _filterPhotoContent(filter) : null,
              child: InkMarkedLabel(
                visible: filter == _contentFilter,
                emphasized: true,
                child: Text(_contentLabel(filter)),
              ),
            ),
          ),
      ],
    );
  }

  bool _contentRowOverlaps(PhotoTextRow row, TextRange range) {
    final corrected = PencilMark(
      row.range.start,
      row.range.end,
    ).afterCorrection(_wholeText, _wholeEditor!.text);
    return range.start < corrected.end && corrected.start < range.end;
  }

  Set<int> get _markedContentRows {
    final range = _photoRange;
    final selectedLines = <ScanLine>{
      if (range != null)
        for (final row in _photoLayout.rows)
          if (_contentRowOverlaps(row, range)) row.line,
    };
    return {
      for (final (index, row) in photoContentRows(_scan!).indexed)
        if (selectedLines.contains(row)) index,
    };
  }

  Widget _contentPhotoPreview() {
    final rows = photoContentRows(_scan!);
    final scanRegion = _scanRegion;
    final projection = _cameraPage?.projection;
    Offset project(double x, double y) {
      final point = projection?.call(x, y) ?? Offset(x, y);
      return scanRegion == null
          ? point
          : Offset(
              scanRegion.left + point.dx * scanRegion.width,
              scanRegion.top + point.dy * scanRegion.height,
            );
    }

    final slope = photoWordSlope(rows);
    return PhotoContentReview(
      photo: _originalPhoto!.bytes,
      regions: [
        for (final (index, row) in rows.indexed)
          if (row.bounds case final bounds?)
            PhotoContentRegion(
              index: index,
              text: row.text,
              corners: projection != null || scanRegion != null
                  ? photoLineRangeCorners([bounds], project: project)
                  : photoRangeCorners(
                      bounds
                          .inflate(.004)
                          .intersect(const Rect.fromLTWH(0, 0, 1, 1)),
                      slope,
                    ),
            ),
      ],
      selected: _markedContentRows,
      onToggle: _editable ? _toggleContentRow : null,
    );
  }

  static final _photoToolStyle = TextButton.styleFrom(
    minimumSize: const Size(PaperLayout.minTarget, PaperLayout.minTarget),
    padding: const EdgeInsets.symmetric(horizontal: 6),
  );

  Widget _photoReviewTools(TextEditingController editor) {
    if (!_pickingPhotoExcerpt) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: _editable ? _chooseReviewedPhotoRegion : null,
          icon: const Icon(CupertinoIcons.crop, size: 17),
          label: Text(_photoRegion == null ? '글자 영역 고르기' : '글자 영역 바꾸기'),
        ),
      );
    }
    if (_contentReview) return _contentReviewTools();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IndexedStack(
          index: _photoTapAnchor == null ? 0 : 1,
          alignment: AlignmentDirectional.centerStart,
          children: [
            Text(
              _smartScreenshot
                  ? '본문을 골랐어요. 사진에서 다시 고를 수 있어요.'
                  : '글줄을 긋거나 첫 문장을 눌러 보세요.',
            ),
            const Text('더 담으려면 마지막 문장을 눌러 보세요.'),
          ],
        ),
        PaperActionBar(
          children: [
            TextButton(
              style: _photoToolStyle,
              onPressed: _editable && editor.text.isNotEmpty
                  ? () => _selectPhotoRange(
                      TextRange(start: 0, end: editor.text.length),
                    )
                  : null,
              child: const Text('전체 선택'),
            ),
            TextButton(
              style: _photoToolStyle,
              onPressed: _editable && _photoRange != null
                  ? () => _selectPhotoRange(null)
                  : null,
              child: const Text('다시 고르기'),
            ),
            TextButton.icon(
              style: _photoToolStyle,
              onPressed: _editable ? _chooseReviewedPhotoRegion : null,
              icon: const Icon(CupertinoIcons.crop, size: 17),
              label: const Text('사진에서 다시 고르기'),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _wholeReviewPanel(TextEditingController editor) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge!.copyWith(
      inherit: false,
      color: theme.colorScheme.onSurface,
      height: 1.65,
    );
    return [
      if (_contentReview && !_correctingPhoto) ...[
        _contentPhotoPreview(),
        const SizedBox(height: 12),
        Text('고른 글', style: theme.textTheme.labelLarge),
        const SizedBox(height: 6),
        if (editor.text.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('사진에서 담을 글줄을 눌러 주세요.'),
          ),
      ],
      SourceSlip(
        key: const ValueKey('photo-review-paper'),
        choice: widget.style.bookDetails.sourceSlip,
        compact: true,
        showCaption: false,
        panelColor: originalPanelColor,
        child: _correctingPhoto
            ? PhotoOriginalCorrection(
                key: const ValueKey('photo-original-correction'),
                controller: editor,
                focusNode: _focus,
                style: style,
                ink: theme.colorScheme.primary,
                readOnly: _busy,
              )
            : _pickingPhotoExcerpt
            ? PhotoExcerptPaper(
                text: editor.text,
                style: style,
                ink: theme.colorScheme.primary,
                range: _photoRange,
                onSelected: _editable ? _selectPhotoRange : null,
                onSentenceSelected: _editable ? _selectPhotoSentence : null,
              )
            : Padding(
                padding: const EdgeInsets.symmetric(vertical: 22),
                child: editor.text.length >= LongSourceText.threshold
                    ? LongSourceText(text: editor.text, style: style)
                    : Text(
                        editor.text,
                        key: const ValueKey('photo-original-paper'),
                        style: style,
                      ),
              ),
      ),
      OriginalTextCleanup(controller: editor, enabled: _editable),
    ];
  }

  Widget _photoCorrectionButton() => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 8),
    ),
    onPressed: _editable ? _togglePhotoCorrection : null,
    child: Text(_correctingPhoto ? '고치기 마치기' : '글 고치기'),
  );

  bool get _canImportNotebookPhoto =>
      advancedPhotoImportEnabled &&
      widget.onSaveNotebook != null &&
      _originalPhoto != null &&
      !_extractionOnly;

  Future<void> _openNotebookImport() async {
    final photo = _originalPhoto;
    final save = widget.onSaveNotebook;
    if (!_canImportNotebookPhoto ||
        photo == null ||
        save == null ||
        _composing) {
      return;
    }
    if (_readingPhoto) {
      _recognitionVersion++;
      widget.intake.cancelRecognition();
      setState(() {
        _busy = false;
        _readingPhoto = false;
      });
    }
    if (!_editable) return;
    _focus.unfocus();
    _citationFocus.unfocus();
    final route = paperPanelRoute<bool>(
      (_) => NotebookPhotoImport(
        source: photo,
        text: _photoExcerpt?.text ?? _confirmedText,
        books: widget.books,
        bookId: _bookId,
        allowUnbound: widget.allowUnbound,
        backLabel: _reviewing ? '원문 확인' : '원문 담기',
        onSave: save,
      ),
      color: originalPanelColor,
    );
    final saved = await Navigator.of(context).push(route);
    await route.completed;
    if (saved != true || !mounted) return;
    setState(() => _allowClose = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    });
  }

  Future<void> _writeFromPhoto(SourcePhoto photo) async {
    if (_readingPhoto) {
      _recognitionVersion++;
      widget.intake.cancelRecognition();
      setState(() {
        _readingPhoto = false;
        _busy = false;
      });
    }
    if (!_editable || _extractionOnly) return;
    final chosen = await chooseOriginalPhotoRegion(
      context,
      photo.bytes,
      color: originalPanelColor,
      current: _photoRegion,
    );
    if (!mounted || chosen == null || photo != _originalPhoto || !_editable) {
      return;
    }
    setState(() => _photoRegion = chosen.region);
    await _submit(startWriting: true, photoGuide: true);
  }

  Future<void> _chooseRegion(SourcePhoto photo) async {
    final chosen = await chooseOriginalPhotoRegion(
      context,
      photo.bytes,
      color: originalPanelColor,
      current: _photoRegion,
    );
    if (!mounted || chosen == null || photo != _originalPhoto) return;
    setState(() {
      _photoRegion = chosen.region;
      _error = null;
    });
  }

  bool _hasContent(String text) =>
      text.isNotEmpty ||
      (!_extractionOnly &&
          !_reviewing &&
          (_originalPhoto != null ||
              (widget.shared &&
                  RegisteredOriginal.webLink(_citation.text) != null)));

  static final _confirmStyle = FilledButton.styleFrom(
    minimumSize: const Size(0, 48),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
  );

  static final _secondaryActionStyle = TextButton.styleFrom(
    minimumSize: const Size(0, 48),
  );

  Widget _actionButton({
    required Key key,
    required String label,
    required VoidCallback? onPressed,
    required bool primary,
  }) {
    final text = Text(label, textAlign: TextAlign.center);
    return primary
        ? FilledButton(
            key: key,
            style: _confirmStyle,
            onPressed: onPressed,
            child: text,
          )
        : TextButton(
            key: key,
            style: _secondaryActionStyle,
            onPressed: onPressed,
            child: text,
          );
  }

  Widget _completionActions(
    Widget confirm, {
    required bool showWriting,
    required bool writingPrimary,
    required bool canWrite,
  }) {
    if (!showWriting) return confirm;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: confirm),
        const SizedBox(width: 8),
        Expanded(
          child: _actionButton(
            key: const ValueKey('source-save-and-write'),
            label: '필사하기',
            onPressed: canWrite ? () => _submit(startWriting: true) : null,
            primary: writingPrimary,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final intakeHome = _showIntakeHome;
    final text = _confirmedText;
    final hasContent = _hasContent(text);
    final savingText = _pickingPhotoExcerpt ? _photoExcerpt?.text ?? '' : text;
    final canSubmit =
        _editable &&
        hasContent &&
        (!_pickingPhotoExcerpt || savingText.isNotEmpty) &&
        savingText.length <= sourceLengthLimit &&
        _citation.text.trim().length <= 500;
    final photoWriting =
        _originalPhoto != null &&
        !_offerExtraction &&
        !_extractionOnly &&
        text.isNotEmpty;
    final showWriting = !photoWriting && !_offerExtraction && !_extractionOnly;
    final writingPrimary = showWriting && (text.isNotEmpty || !hasContent);
    final confirm = _actionButton(
      key: const ValueKey('source-confirm'),
      label: _offerExtraction
          ? '사진에서 글자 읽기'
          : photoWriting
          ? '원문 담기'
          : _extractionOnly
          ? '원문에 글 추가'
          : '원문만 담기',
      onPressed: _offerExtraction
          ? (_editable ? _extractPhoto : null)
          : canSubmit
          ? _submit
          : null,
      primary: !writingPrimary,
    );
    PaperNavigationScope.maybeOf(
      context,
    )?.name(context, _reviewing ? '원문 확인' : '원문 담기');
    final surface = PopScope(
      canPop:
          !_composing &&
          (_allowClose || (!_savingPhoto && !_hasDraft && !_backToIntakeHome)),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: originalPanelColor,
          image: paperGrain(originalPanelColor, panelGrainOpacity),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final editor = _wholeEditor;
              final reviewTools = editor == null
                  ? null
                  : _photoReviewTools(editor);
              // Leave a usable editing area with a keyboard or large text.
              final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
              final pinReviewTools =
                  reviewTools != null &&
                  constraints.maxHeight >= 280 + 100 * textScale;
              return Column(
                children: [
                  Padding(
                    padding: PaperLayout.headerInsets(context),
                    child: PaperHeaderRow(
                      compactActions: !_reviewing,
                      actionExtent: _reviewing
                          ? 2 * PaperLayout.minTarget
                          : null,
                      children: [
                        TextFieldTapRegion(
                          child: PaperBackButton(
                            enabled:
                                !_savingPhoto && !_composing && !_changingDraft,
                            onPressed: _close,
                            focusNode: _backFocus,
                            label: _backToIntakeHome
                                ? (_pickingPhotoExcerpt
                                      ? '원문 담기로 돌아가기'
                                      : '원문 담기')
                                : null,
                          ),
                        ),
                        Expanded(
                          child: PaperPanelTitle(
                            _reviewing
                                ? '원문 확인'
                                : _extractionOnly
                                ? '사진에서 글자 읽기'
                                : widget.shared
                                ? '공유한 원문'
                                : '원문 담기',
                            fontSize: PaperLayout.screenTitleSize,
                            reserveMarkSpace: !_reviewing,
                          ),
                        ),
                        if (_wholeEditor != null) ...[
                          IconButton(
                            tooltip: '사진 크게 보기',
                            onPressed: _editable
                                ? () => _showOriginalPhoto(_originalPhoto!)
                                : null,
                            icon: const Icon(CupertinoIcons.photo, size: 20),
                          ),
                          _photoEditingMenu(),
                        ],
                        if (!_reviewing && !widget.shared && !_extractionOnly)
                          _otherImports(),
                      ],
                    ),
                  ),
                  if (intakeHome)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Divider(height: 1, color: line),
                    ),
                  if (_busy)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const LinearProgressIndicator(),
                          const SizedBox(height: 8),
                          Text(
                            _readingPhoto ? '사진 속 글자를 읽고 있어요' : '원문을 가져오고 있어요',
                          ),
                        ],
                      ),
                    ),
                  if (pinReviewTools)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        PaperLayout.pageGutter,
                        8,
                        PaperLayout.pageGutter,
                        0,
                      ),
                      child: Column(
                        children: [
                          reviewTools,
                          const Divider(height: 1, color: line),
                        ],
                      ),
                    ),
                  Expanded(
                    child: ListView(
                      key: const ValueKey('source-draft-scroll'),
                      controller: _bodyScroll,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      children: [
                        SizedBox(height: pinReviewTools ? 6 : 12),
                        if (_error case final error?)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                error,
                                style: const TextStyle(color: burgundy),
                              ),
                            ),
                          ),
                        if (intakeHome)
                          SourceIntakeHome(
                            enabled: _editable,
                            shelfLibrary: widget.shelfLibrary,
                            onBrowse: _searchSources,
                            onWork: (work) => _searchSources(work: work),
                            onPassage: (passage) =>
                                _searchSources(passage: passage),
                            onCamera: widget.intake.canUseCamera
                                ? () => _choosePhoto(camera: true)
                                : null,
                            onPhoto: () => _choosePhoto(camera: false),
                            onPaste: _paste,
                            onWrite: () => _openDraft(focus: true),
                          )
                        else if (editor != null) ...[
                          if (!pinReviewTools) reviewTools!,
                          ..._wholeReviewPanel(editor),
                        ] else if (!_readingPhoto) ...[
                          if (!_extractionOnly) _importTools(),
                          const SizedBox(height: 8),
                          if (_originalPhoto case final photo?) ...[
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: _editable
                                    ? () => _chooseRegion(photo)
                                    : null,
                                icon: const Icon(CupertinoIcons.crop, size: 16),
                                label: Text(
                                  _photoRegion == null
                                      ? '글자 영역 고르기'
                                      : '글자 영역 바꾸기',
                                ),
                              ),
                            ),
                            Image.memory(
                              photo.bytes,
                              key: const ValueKey('original-photo-preview'),
                              height: (constraints.maxHeight * .5).clamp(
                                100,
                                300,
                              ),
                              fit: BoxFit.contain,
                              semanticLabel: '담을 원본 사진',
                              errorBuilder: (_, _, _) =>
                                  const Text('이 사진을 표시할 수 없어요.'),
                            ),
                            Wrap(
                              children: [
                                if (!_offerExtraction)
                                  TextButton(
                                    onPressed: _editable ? _extractPhoto : null,
                                    child: const Text('사진에서 글자 읽기'),
                                  ),
                                if (!_extractionOnly &&
                                    !_showPhotoText &&
                                    _text.text.isEmpty)
                                  TextButton(
                                    onPressed: _editable
                                        ? () {
                                            setState(
                                              () => _showPhotoText = true,
                                            );
                                            WidgetsBinding.instance
                                                .addPostFrameCallback((_) {
                                                  if (mounted) {
                                                    _focus.requestFocus();
                                                  }
                                                });
                                          }
                                        : null,
                                    child: const Text('글 적기'),
                                  ),
                                if (!_extractionOnly)
                                  TextButton(
                                    onPressed: _editable
                                        ? () => setState(() {
                                            _originalPhoto = null;
                                            _photoRegion = null;
                                            _error = null;
                                          })
                                        : null,
                                    child: const Text('사진 빼기'),
                                  ),
                              ],
                            ),
                          ],
                          if (_originalPhoto == null ||
                              _showPhotoText ||
                              _text.text.isNotEmpty) ...[
                            _field(),
                            OriginalTextCleanup(
                              controller: _text,
                              enabled: _editable,
                            ),
                          ],
                        ],
                        if (!intakeHome &&
                            !_reviewing &&
                            !_extractionOnly &&
                            _originalPhoto != null)
                          TextButton.icon(
                            onPressed: _editable || _readingPhoto
                                ? () => _writeFromPhoto(_originalPhoto!)
                                : null,
                            icon: const Icon(Icons.photo_outlined),
                            label: const Text('사진 보며 필사하기'),
                          ),
                        if (savingText.length > sourceLengthLimit)
                          const Text('원문이 너무 길어요. 글을 줄여 주세요.'),
                        if (!intakeHome &&
                            (widget.registration || widget.shared)) ...[
                          const SizedBox(height: 12),
                          _details(),
                        ],
                      ],
                    ),
                  ),
                  if (!intakeHome)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: PaperLayout.pageGutter,
                      ),
                      child: PaperActionFooter(
                        child: TextFieldTapRegion(
                          enabled: _wholeEditor != null,
                          child: SizedBox(
                            width: double.infinity,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (photoWriting)
                                  _completionActions(
                                    confirm,
                                    showWriting: true,
                                    writingPrimary: false,
                                    canWrite: canSubmit,
                                  )
                                else if (_wholeEditor != null)
                                  Row(
                                    children: [
                                      _photoCorrectionButton(),
                                      const SizedBox(width: 8),
                                      Expanded(child: confirm),
                                    ],
                                  )
                                else
                                  _completionActions(
                                    confirm,
                                    showWriting: showWriting,
                                    writingPrimary: writingPrimary,
                                    canWrite: canSubmit && text.isNotEmpty,
                                  ),
                                if (photoWriting && _wholeEditor != null ||
                                    _canImportNotebookPhoto)
                                  PaperActionBar(
                                    children: [
                                      if (photoWriting && _wholeEditor != null)
                                        _photoCorrectionButton(),
                                      if (_canImportNotebookPhoto)
                                        TextButton(
                                          key: const ValueKey(
                                            'source-import-notebook',
                                          ),
                                          onPressed: _editable || _readingPhoto
                                              ? _openNotebookImport
                                              : null,
                                          child: const Text('내 노트에 담기'),
                                        ),
                                    ],
                                  ),
                                if (_offerExtraction &&
                                    !_readingPhoto &&
                                    !_extractionOnly)
                                  TextButton(
                                    onPressed: canSubmit ? _submit : null,
                                    child: const Text('사진만 담기'),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
    return PaperInternalBack(
      enabled: _backToIntakeHome,
      onBack: _close,
      child: surface,
    );
  }
}
