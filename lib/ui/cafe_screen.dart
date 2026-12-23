import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../audio/cafe_ambience.dart';
import '../cafe/cafe_atmosphere.dart';
import 'cafe_atmosphere_sheet.dart';

import '../cafe/cafe_visit.dart';
import '../cafe/cafe_world.dart';
import '../cafe/cafe_camera.dart';
import '../cafe/cafe_checkpoint.dart';
import '../cafe/cafe_page_exit.dart';
import '../cafe/cafe_space.dart';
import '../cafe/cafe_tea.dart';
import '../cafe/cafe_home.dart';
import '../cafe/cafe_object_preview.dart';
import 'cafe_ritual.dart';
import '../cafe/cafe_view_controller.dart';
import '../data/library_controller.dart';
import '../data/model.dart';
import 'cafe_scene.dart';
import 'cafe_character_picker.dart';
import 'cafe_desk.dart';
import 'cafe_desk_appearance.dart';
import 'cafe_pen_picker.dart';
import 'cafe_guide.dart';
import 'cafe_tea.dart';
import 'cafe_tea_detail.dart';
import 'cafe_reading.dart';
import 'cafe_room_object_picker.dart';
import 'cafe_recommendation_shelf.dart';
import '../source/cafe_recommended_books.dart';
import 'paper.dart';
import 'paper_panel.dart';

const _seatMenuPaper = Color(0xeefaf5eb);

/// A private, eye-height 3D room connected to the existing writing editor.
class CafeScreen extends StatefulWidget {
  const CafeScreen({
    super.key,
    required this.books,
    this.initialBookId,
    required this.onWrite,
    required this.onLeave,
    required this.onRetry,
    this.initialSeat,
    this.saveFailed = false,
    this.onTools,
    this.spaceStore,
    this.moment,
    this.lastSentence = '',
    this.pastWriting,
    this.onOpenPastWriting,
    this.onTranscribe,
    this.onSavePassage,
    this.hasDailyWriting = false,
    this.preparedOriginal,
    this.dailySentence,
    this.deskBookmark = false,
    this.deskWriting = '',
    this.onChooseDeskBook,
    this.onOpenCalendar,
    this.onBrowseWorks,
    this.onSavedOriginals,
    this.onChooseDeskPen,
    this.onDeskPenChanged,
    this.showWritingReturn = true,
    this.coverIndexFor,
    this.notebookLibrary,
    this.onNotebookChanged,
    this.canResumeWriting,
    this.resumeVisit = true,
    this.deskOnly = false,
    this.notebookUpdates,
    this.currentNotebook,
    this.onResumeNotebook,
    this.createYardAudio,
  });
  final CafeSpaceStore? spaceStore;
  final CafeCalmAudio Function()? createYardAudio;
  final DateTime? moment;
  final String lastSentence;
  final CafePastWriting? pastWriting;
  final Future<bool> Function(String pageId)? onOpenPastWriting;
  final Future<bool> Function(
    CafeSeat seat,
    String? bookId,
    CafeSentence sentence,
  )?
  onTranscribe;
  final Future<bool?> Function(String? bookId, String text, String citation)?
  onSavePassage;
  final List<Book> books;
  final int Function(Book?)? coverIndexFor;
  final LibraryController? notebookLibrary;
  final ValueChanged<String?>? onNotebookChanged;
  final bool Function(String? bookId, CafeSentence? source)? canResumeWriting;
  final bool resumeVisit, deskOnly;
  final Listenable? notebookUpdates;
  final CafeNotebookVisit? Function()? currentNotebook;
  final Future<void> Function(CafeSeat seat, CafeNotebookVisit notebook)?
  onResumeNotebook;
  final String? initialBookId;
  final CafeSeat? initialSeat;
  final bool saveFailed, hasDailyWriting;
  final ({String title, String text, String citation})? preparedOriginal;
  final CafeSentence? dailySentence;
  final bool deskBookmark;
  final String deskWriting;
  final Future<CafeSentence?> Function(BuildContext)? onChooseDeskBook;
  final Future<void> Function(BuildContext)? onOpenCalendar;
  final Future<CafeBookChoice?> Function(BuildContext, String? bookId)?
  onBrowseWorks;
  final Future<void> Function(CafeSeat, String?)? onSavedOriginals;
  final Future<CafeDeskPen?> Function(BuildContext, CafeDeskPen, String?)?
  onChooseDeskPen;
  final Future<bool> Function(String? bookId, CafeDeskPen pen)?
  onDeskPenChanged;
  final bool showWritingReturn;
  final Future<bool> Function(CafeSeat seat, String? bookId) onWrite;
  final VoidCallback onLeave, onRetry;
  final Future<void> Function(String? bookId)? onTools;
  @override
  State<CafeScreen> createState() => _CafeScreenState();
}

class _CafeScreenState extends State<CafeScreen> with WidgetsBindingObserver {
  CafeCheckpointStore? get _visitStore => switch (widget.spaceStore) {
    final CafeCheckpointStore store => store,
    _ => null,
  };
  Timer? _checkpointTimer, _teaReadyTimer;
  DateTime? _scheduledTea;
  VoidCallback? _removePageExit;
  CafeCheckpoint? _queuedVisit;
  String? _savedVisit;
  bool _savingVisit = false, _backgrounded = false, _checkpointError = false;
  bool _deskReaderOpen = false;
  int? _pausedTrail;
  CafeReadingVisit? _readingBook, _recentReading;
  Object? _visitPose;
  bool _notebookWasOpen = false;
  late final _yardAudio = widget.createYardAudio?.call() ?? CafeCalmAudio();
  bool _yardForeground = true, _yardRouteCurrent = false;
  bool _audibleCupPlacement = false;
  int _lastYardFootfall = 0;

  bool get _canPlayYard =>
      _yardForeground &&
      _yardRouteCurrent &&
      view.inCourtyard &&
      !editing &&
      !dialogOpen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _yardRouteCurrent = ModalRoute.isCurrentOf(context) == true;
    if (!_yardRouteCurrent) {
      _audibleCupPlacement = false;
      _yardAudio.stop();
    }
  }

  void _notebookChanged() {
    final isOpen = widget.currentNotebook?.call() != null;
    if (!isOpen && !_notebookWasOpen) return;
    _notebookWasOpen = isOpen;
    _saveVisitNow();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _yardForeground = state == AppLifecycleState.resumed;
    if (!_yardForeground) {
      _audibleCupPlacement = false;
      _yardAudio.stop();
    }
    if (_visitStore == null) return;
    if (state == AppLifecycleState.resumed) {
      _backgrounded = false;
    } else if (!_backgrounded) {
      _pauseVisit();
    }
  }

  void _pauseVisit() {
    _yardAudio.stop();
    if (_backgrounded || !mounted) return;
    // The child scene then stops the walking ticker. Preserve the waypoint
    // before that cancellation can turn an active walk into a standing pose.
    _pausedTrail = _view?.nextStrollWaypoint ?? _pausedTrail;
    _saveVisitNow();
    _backgrounded = true;
    if (_pausedTrail != null) setState(() {});
  }

  void _queueVisit() {
    if (_visitStore == null ||
        roomLoading ||
        roomLoadFailed ||
        editing ||
        _backgrounded ||
        _view == null) {
      return;
    }
    _checkpointTimer ??= Timer(const Duration(milliseconds: 900), () {
      _checkpointTimer = null;
      _saveVisitNow();
    });
  }

  void _saveVisitNow() {
    _checkpointTimer?.cancel();
    _checkpointTimer = null;
    final store = _visitStore, controller = _view;
    if (store == null ||
        controller == null ||
        roomLoading ||
        roomLoadFailed ||
        editing ||
        _backgrounded ||
        (controller.seat == null &&
            !controller.resting &&
            !controller.world.canStand(controller.camera.position))) {
      return;
    }
    var source = _deskSentence;
    final original = _preparedOriginal;
    if (source == null && _deskReaderOpen && original != null) {
      source = CafeSentence(
        _daily.id,
        original.title,
        original.text,
        sourceCitation: original.citation,
      );
    }
    _queuedVisit = CafeCheckpoint(
      camera: controller.camera,
      bodyYaw: controller.bodyYaw,
      courtyard: controller.inCourtyard,
      seat: controller.seat,
      chair: controller.activeChairId,
      rest: controller.resting ? controller.restingTarget : null,
      barefoot: controller.barefoot,
      trail: controller.inCourtyard
          ? controller.nextStrollWaypoint ?? _pausedTrail
          : null,
      source: source,
      notebook: widget.currentNotebook?.call(),
      reading: _readingBook,
      recentReading: _recentReading,
      deskReader: _deskReaderOpen,
    );
    if (!_savingVisit) unawaited(_drainVisits(store));
  }

  Future<void> _drainVisits(CafeCheckpointStore store) async {
    _savingVisit = true;
    try {
      while (_queuedVisit != null) {
        final next = _queuedVisit!;
        _queuedVisit = null;
        final encoded = next.encode();
        if (_savedVisit == encoded) continue;
        try {
          await store.saveCheckpoint(next);
          _savedVisit = encoded;
          _checkpointError = false;
        } on Object {
          if (mounted && !_checkpointError) {
            _checkpointError = true;
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              const SnackBar(content: Text('카페에서 하던 일을 기억하지 못했어요.')),
            );
          }
        }
      }
    } finally {
      _savingVisit = false;
    }
  }

  void _rememberReading(CafeReadingVisit? reading) {
    if (!mounted) return;
    _readingBook = reading;
    if (reading != null) _rememberDeskBook(reading);
    _saveVisitNow();
  }

  Future<void> _resumeContent(CafeCheckpoint visit) async {
    if (!mounted ||
        ModalRoute.isCurrentOf(context) != true ||
        widget.saveFailed) {
      return;
    }
    if (visit.notebook case final notebook?) {
      await widget.onResumeNotebook?.call(
        view.seat ?? _favoriteWritingSeat,
        notebook,
      );
    } else if (visit.reading case final reading?) {
      await _resumeRecommendedBook(reading);
    } else if (visit.deskReader) {
      await _readDeskSource();
    }
  }

  void _rememberDeskBook(CafeReadingVisit? reading) {
    if (reading == null) return;
    _recentReading = reading;
    final index = cafeRecommendedBooks.indexWhere(
      (book) => book.key == reading.key,
    );
    if (index >= 0) view.changeRecentBook(index);
  }

  CafeRecommendedBook? _recommendedBook(String key) =>
      cafeRecommendedBooks.where((book) => book.key == key).firstOrNull;

  Future<void> _resumeRecommendedBook(CafeReadingVisit visit) async {
    final book = _recommendedBook(visit.key);
    if (book != null) {
      await _recommendations(book: book, preferOriginal: visit.original);
    }
  }

  late final _dailyBookIndex = cafeDailyBookIndex(moment);
  CafeRecommendedBook get _dailyBook => cafeRecommendedBooks[_dailyBookIndex];

  bool lastCourtyard = false;
  bool showIntro = true;
  bool ritualOpening = false;
  CafeSeat? _dailySeat;
  CafeSentence get _daily =>
      widget.dailySentence ?? CafeEditorial.daily(moment);
  CafeSentence? retrySentence;
  CafeSentence? _deskSentence;
  bool _showPreparedDeskSource = false;
  CafeLineBookmark? get _deskLine =>
      _showPreparedDeskSource ? null : view.space.home.lineBookmark;
  ({String title, String text, String citation})? get _preparedOriginal {
    final chosen = _deskSentence;
    return chosen == null
        ? widget.preparedOriginal
        : (title: chosen.topic, text: chosen.text, citation: chosen.citation);
  }

  late final moment = widget.moment ?? DateTime.now();
  String? calmHint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.notebookUpdates?.addListener(_notebookChanged);
    if (_visitStore != null) _removePageExit = listenCafePageExit(_pauseVisit);
    if (widget.spaceStore == null) {
      _installRoom(const CafeSpace());
    } else {
      _startRoomLoad();
    }
  }

  CafeViewController? _view;
  CafeViewController get view => _view!;
  Future<void>? _ready;

  int get _deskInk {
    final library = widget.notebookLibrary;
    final book = library?.library.visibleBooks
        .where((b) => b.id == bookId)
        .firstOrNull;
    return library?.styleFor(book).penIndex ?? 0;
  }

  void _refreshDeskInk() {
    final controller = _view;
    final library = widget.notebookLibrary;
    final book = (library?.library.visibleBooks ?? widget.books)
        .where((b) => b.id == bookId)
        .firstOrNull;
    final cover =
        (library?.coverIndexFor(book) ??
                widget.coverIndexFor?.call(book) ??
                book?.coverIndex ??
                0)
            .clamp(0, 2);
    final paper = (library?.styleFor(book).paperIndex ?? book?.paperIndex ?? 0)
        .clamp(0, 3);
    controller?.changeDeskAppearance(cover, paper, _deskInk);
  }

  void _installRoom(CafeSpace space) {
    final controller = CafeViewController(
      seat: widget.deskOnly ? CafeSeat.window : widget.initialSeat,
      focusWindowDesk: widget.deskOnly || widget.preparedOriginal != null,
      writingDesk: widget.deskOnly,
      deskBookmark: widget.deskBookmark,
      deskInk: _deskInk,
      reducedDetail: cafeReducedDetail,
      season: CafeSeason.at(moment),
      dailyBookIndex: _dailyBookIndex,
      space: space,
    );
    lastCourtyard = controller.inCourtyard;
    if (_ready case final ready?) controller.roomReady = ready;
    _view = controller..addListener(_viewChanged);
    _scheduleTeaReady();
  }

  void _startRoomLoad() {
    final ready = _ready = _loadRoom();
    _view?.roomReady = ready;
  }

  String? bookId;
  bool opening = false;
  String? error;
  @override
  void dispose() {
    if (_checkpointTimer != null) _saveVisitNow();
    WidgetsBinding.instance.removeObserver(this);
    widget.notebookUpdates?.removeListener(_notebookChanged);
    _removePageExit?.call();
    _checkpointTimer?.cancel();
    _waterFeedbackTimer?.cancel();
    _teaReadyTimer?.cancel();
    _yardAudio.dispose();
    _view?.removeListener(_viewChanged);
    _view?.dispose();
    super.dispose();
  }

  double? brightnessPreview, itemLightPreview;
  bool roomSaveFailed = false;
  bool roomLoading = false,
      roomLoadFailed = false,
      roomSaving = false,
      editing = false,
      placing = false;
  String? roomError, selectedObject;
  CafeSpace? _previousDecoration;
  bool _previewDecoration = false, _showPlacement = false;
  CafeSpace savedRoom = const CafeSpace();
  bool get roomDirty => view.space.encode() != savedRoom.encode();
  Future<void> _loadRoom() async {
    if (widget.spaceStore == null) return;
    setState(() {
      roomLoading = true;
      roomError = null;
    });
    try {
      final saved = await widget.spaceStore!.load();
      CafeCheckpoint? visit;
      if (_view == null) {
        try {
          visit = await _visitStore?.loadCheckpoint();
        } on Object {
          // A damaged visit does not prevent opening an otherwise valid room.
          _checkpointError = true;
        }
      }
      if (!mounted) return;
      final initial = widget.initialBookId;
      final value =
          !widget.books.any((book) => book.id == saved.selectedBookId) &&
              initial != null &&
              widget.books.any((book) => book.id == initial)
          ? saved.withNotebook(initial)
          : saved;
      bookId = widget.books.any((b) => b.id == value.selectedBookId)
          ? value.selectedBookId
          : null;
      // Schema and storage errors still fail the load. Preserve a prior valid
      // saved arrangement if newer item footprints require a small adjustment.
      if (_view == null) {
        _installRoom(value);
      } else {
        view.applySpace(value, validate: false);
      }
      final editedLayout = value.poses.isNotEmpty;
      final layoutError = editedLayout
          ? view.world.validateLayout() ??
                view.world.linkedWorld.validateLayout()
          : view.world.layoutError ?? view.world.linkedWorld.layoutError;
      if (layoutError != null) {
        roomError =
            '\uC800\uC7A5\uD55C \uBC30\uCE58\uB97C \uBD88\uB7EC\uC654\uC5B4\uC694. \uAFB8\uBBF8\uAE30\uC5D0\uC11C \uC0C1\uD310 \uB05D\uACFC \uD1B5\uB85C\uB97C \uD655\uC778\uD574 \uC8FC\uC138\uC694.';
      }
      savedRoom = saved;
      if (widget.onDeskPenChanged != null) {
        final library = widget.notebookLibrary;
        final selected = library?.library.visibleBooks
            .where((b) => b.id == bookId)
            .firstOrNull;
        final preset = library?.styleFor(selected).penPreset;
        final pen = CafeDeskPen.values
            .where((p) => p.writingPreset == preset)
            .firstOrNull;
        if (pen != null && pen != view.space.deskPen) {
          view.applySpace(
            view.space.withDeskPen(pen),
            validate: false,
            preserveCamera: true,
          );
          savedRoom = savedRoom.withDeskPen(pen);
        }
      }
      _refreshDeskInk();
      if (bookId != null || value.hasNotebookChoice) {
        widget.onNotebookChanged?.call(bookId);
      }
      if (_recentReading == null) {
        _rememberDeskBook(visit?.recentReading ?? visit?.reading);
      }
      if (widget.resumeVisit &&
          visit != null &&
          (widget.deskOnly || view.restoreCheckpoint(visit))) {
        final restored = visit;
        lastCourtyard = view.inCourtyard;
        showIntro = false;
        _deskSentence = restored.source;
        _showPreparedDeskSource = widget.deskOnly && restored.source != null;
        _pausedTrail = view.inCourtyard ? restored.trail : null;
        _savedVisit = restored.encode();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_resumeContent(restored));
        });
      }
      if (_checkpointError) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              const SnackBar(content: Text('지난 카페 자리와 하던 일을 불러오지 못했어요.')),
            );
          }
        });
      }
      roomLoadFailed = false;
    } catch (_) {
      if (mounted) {
        if (_view == null) _installRoom(const CafeSpace());
        roomLoadFailed = true;
        roomError =
            '\uACF5\uAC04 \uC124\uC815\uC744 \uC5F4\uC9C0 \uBABB\uD588\uC5B4\uC694. \uB2E4\uC2DC \uBD88\uB7EC\uC640 \uC8FC\uC138\uC694.';
      }
    } finally {
      if (mounted) {
        setState(() => roomLoading = false);
      }
    }
  }

  Future<bool> _saveRoom({CafeCharacter? character, CafeHome? home}) async {
    if (roomLoadFailed || roomSaving) return false;
    if (home == null &&
        (character == null ? !roomDirty : character == view.space.character)) {
      return true;
    }
    setState(() {
      roomSaving = true;
      roomSaveFailed = false;
      roomError = null;
    });
    final value = view.space.copy(character: character, home: home);
    try {
      await (widget.spaceStore ?? _memoryRoom).save(value);
      if (!mounted) return false;
      savedRoom = value;
      if (character != null) view.chooseCharacter(character);
      if (home != null) {
        view.applySpace(value, validate: false, preserveCamera: true);
      }
      final books =
          widget.notebookLibrary?.library.visibleBooks ?? widget.books;
      bookId = books.any((b) => b.id == value.selectedBookId)
          ? value.selectedBookId
          : null;
      _refreshDeskInk();
      return true;
    } catch (_) {
      if (mounted && character == null && home == null) {
        roomSaveFailed = true;
        setState(
          () => roomError =
              '\uACF5\uAC04\uC744 \uC800\uC7A5\uD558\uC9C0 \uBABB\uD588\uC5B4\uC694. \uB2E4\uC2DC \uC800\uC7A5\uC744 \uB20C\uB7EC \uC8FC\uC138\uC694.',
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => roomSaving = false);
    }
  }

  final _memoryRoom = MemoryCafeSpaceStore();
  void _changeRoom(CafeSpace next, {bool remember = true}) {
    if (roomSaving || roomLoadFailed) return;
    final previous = view.space;
    String? error;
    try {
      error = view.applySpace(CafeSpace.decode(next.encode()));
    } catch (_) {
      error = 'range';
    }
    setState(() {
      if (editing &&
          error == null &&
          previous.encode() != view.space.encode()) {
        _previousDecoration = remember ? previous : null;
      }
      roomSaveFailed = false;
      roomError = error == null
          ? null
          : '\uADF8\uACF3\uC5D0\uB294 \uB193\uC744 \uC218 \uC5C6\uC5B4\uC694. \uBB38 \uC55E\uACFC \uD1B5\uB85C\uB97C \uBE44\uC6CC \uC8FC\uC138\uC694.';
      placing = false;
      itemLightPreview = null;
    });
  }

  static const _roomDecorationIcon = Icons.chair_outlined;

  bool get _canEditRoom =>
      !opening && _deskReady && !view.travelling && !view.using;

  Future<void> _editRoom() async {
    if (editing ||
        opening ||
        widget.saveFailed ||
        !await _putDown() ||
        !mounted) {
      return;
    }
    view.inspect(null);
    if (roomLoading || roomLoadFailed || roomSaving || view.travelling) return;
    if (view.seat != null) {
      final point = view.world.targetApproach(CafeTarget.forSeat(view.seat!));
      view.seat = null;
      view.activeChairId = null;
      view.updateCamera(
        CafeCamera(position: point, yaw: view.camera.yaw, pitch: -.12),
      );
    }
    if (view.resting) {
      final point = view.world.targetApproach(
        view.restingTarget ?? CafeTarget.bench,
      );
      view.updateCamera(
        CafeCamera(position: point, yaw: view.camera.yaw, pitch: -.12),
      );
    }
    view.resting = false;
    view.look(0, 0);
    setState(() {
      editing = true;
      placing = false;
      selectedObject = null;
      _previewDecoration = false;
      _showPlacement = false;
      _previousDecoration = null;
      roomError = null;
    });
  }

  void _closeRoomEditor() {
    view.look(0, 0);
    setState(() {
      editing = false;
      placing = false;
      selectedObject = null;
      _previewDecoration = false;
      _previousDecoration = null;
      brightnessPreview = null;
      itemLightPreview = null;
      roomError = null;
      roomSaveFailed = false;
    });
  }

  Future<void> _finishRoom() async {
    if (await _saveRoom() && mounted) _closeRoomEditor();
  }

  void _discardRoom() {
    view.applySpace(savedRoom, validate: false);
    _closeRoomEditor();
  }

  Future<void> _requestClose({bool leaving = false}) async {
    if ((!leaving && !editing) ||
        ModalRoute.isCurrentOf(context) != true ||
        view.using ||
        !await _putDown() ||
        !mounted) {
      return;
    }
    if (ModalRoute.isCurrentOf(context) != true ||
        opening ||
        widget.saveFailed ||
        roomSaving ||
        dialogOpen) {
      return;
    }
    if (editing &&
        !leaving &&
        (placing || _previewDecoration || selectedObject != null)) {
      setState(() {
        if (placing) {
          placing = false;
        } else if (_previewDecoration) {
          _previewDecoration = false;
        } else {
          selectedObject = null;
          itemLightPreview = null;
        }
      });
      return;
    }
    if (roomDirty) {
      final wasEditing = editing;
      final save = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(
            '\uACF5\uAC04 \uBCC0\uACBD\uC744 \uC800\uC7A5\uD560\uAE4C\uC694?',
          ),
          content: const Text(
            '\uC800\uC7A5\uD558\uBA74 \uB2E4\uC74C\uC5D0\uB3C4 \uAC19\uC740 \uBC30\uCE58\uB85C \uB3CC\uC544\uC640\uC694.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('\uACC4\uC18D \uAFB8\uBBF8\uAE30'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('\uBCC0\uACBD \uCDE8\uC18C'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(wasEditing ? '저장' : '저장하고 나가기'),
            ),
          ],
        ),
      );
      if (save == null || !mounted) return;
      if (save) {
        if (!await _saveRoom() || !mounted) return;
        if (wasEditing) _closeRoomEditor();
      } else {
        _discardRoom();
      }
      if (wasEditing) return;
    }
    if (!mounted) return;
    if (editing) {
      _closeRoomEditor();
      return;
    }
    if (leaving && ModalRoute.isCurrentOf(context) == true) {
      _saveVisitNow();
      widget.onLeave();
    }
  }

  void _selectDecoration(String id, {bool preview = false}) {
    final object = view.world.objects[id];
    if (!editing ||
        object == null ||
        object.kind == CafeObjectKind.architecture) {
      return;
    }
    setState(() {
      selectedObject = id;
      placing = false;
      _previewDecoration = preview;
      _showPlacement = false;
      itemLightPreview = null;
    });
  }

  Future<void> _chooseRoomObject() async {
    if (!editing || roomSaving || dialogOpen) return;
    final route = paperPanelRoute<String>(
      (_) => CafeRoomObjectPicker(
        objects: view.world.objects.values
            .where(
              (item) =>
                  item.kind != CafeObjectKind.architecture &&
                  item.id != CafeWorld.lineBookmarkId,
            )
            .toList(),
        selected: selectedObject,
      ),
    );
    setState(() => dialogOpen = true);
    String? chosen;
    try {
      chosen = await Navigator.of(context).push(route);
      await route.completed;
    } finally {
      if (mounted) setState(() => dialogOpen = false);
    }
    if (mounted && chosen != null) _selectDecoration(chosen, preview: true);
  }

  Future<void> _openRitual(String page, {bool viaWalkways = false}) async {
    if (roomLoading ||
        roomSaving ||
        roomLoadFailed ||
        opening ||
        dialogOpen ||
        view.travelling ||
        view.using ||
        ritualOpening) {
      return;
    }
    if (!await _putDown() || !mounted) return;
    view.inspect(null);
    setState(() => dialogOpen = true);
    Widget buildRitual(BuildContext routeContext) => page == 'ambience'
        ? CafeAtmosphereSheet(
            value: view.space.atmosphere,
            legacyRain: view.space.home.mood == 2,
            onSave: (mix) => _storeUse(view.space.copy(atmosphere: mix)),
          )
        : CafeRitualSheet(
            page: page,
            home: view.space.home,
            moment: moment,
            currentSeat: view.seat,
            chair: view.activeChairId,
            lastSentence: widget.lastSentence,
            pastWriting: widget.pastWriting,
            canTranscribe: widget.onTranscribe != null,
            onSave: (home) => _storeUse(
              view.space.copy(
                home: home,
                atmosphere: view.space.atmosphere.copy(
                  weather: view.world.weather,
                ),
              ),
            ),
          );
    if (!context.mounted) return;
    final pending = page == 'ambience' || page == 'memory'
        ? Navigator.of(context).push<Object>(paperSheetRoute(buildRitual))
        : showDialog<Object>(context: context, builder: buildRitual);
    final result = await pending;
    if (!mounted) return;
    setState(() => dialogOpen = false);
    if (result is CafeSentence) {
      await _startSentence(result, viaWalkways: viaWalkways);
    } else if (result == CafeRitualAction.openPastWriting) {
      final past = widget.pastWriting;
      final open = widget.onOpenPastWriting;
      if (past == null || open == null) return;
      setState(() => ritualOpening = true);
      try {
        if (!await open(past.pageId) && mounted) {
          setState(() => calmHint = '필사한 쪽을 열지 못했어요. 다시 열어 주세요.');
        }
      } finally {
        if (mounted) setState(() => ritualOpening = false);
      }
    } else if (result == CafeRitualAction.rainWindow) {
      if (await _storeUse(
            view.space.copy(
              home: view.space.home.copy(mood: 2),
              atmosphere: view.space.atmosphere.copy(weather: CafeWeather.rain),
            ),
          ) &&
          mounted) {
        await _goToSeat(CafeSeat.window, viaWalkways: viaWalkways);
      }
    } else if (result == CafeRitualAction.returnSeat) {
      final seat =
          CafeSeat.values
              .where((s) => s.name == view.space.home.seat)
              .firstOrNull ??
          CafeSeat.window;
      await _goToSeat(
        seat,
        chair: view.space.home.chair,
        viaWalkways: viaWalkways,
      );
    }
  }

  Future<bool> _goToSeat(
    CafeSeat seat, {
    String? chair,
    bool viaWalkways = false,
  }) async {
    if (view.using || view.travelling || !await _putDown() || !mounted) {
      return false;
    }
    Future<bool> travel(CafeTarget target) async {
      if (!view.visit(target, viaWalkways: viaWalkways)) return false;
      return view.travelFinished;
    }

    if ((seat == CafeSeat.garden) != view.inCourtyard) {
      if (!await travel(
            view.inCourtyard ? CafeTarget.cafeReturn : CafeTarget.courtyard,
          ) ||
          !mounted) {
        return false;
      }
    }
    seat = seat.availableSeat;
    final defaultChair = view.world.defaultChairId(seat);
    final chairId = chair ?? defaultChair;
    final saved = view.world.objects[chairId];
    final okay = saved?.seat == seat
        ? view.visitChair(chairId!, viaWalkways: viaWalkways)
        : view.visit(CafeTarget.forSeat(seat), viaWalkways: viaWalkways);
    if (!okay) {
      setState(() => calmHint = '그 자리까지 걸어갈 수 없어요. 가까운 빈 바닥을 눌러 주세요.');
      return false;
    }
    final complete = await view.travelFinished;
    if (mounted && complete) setState(() => calmHint = '아무것도 쓰지 않고 머물러도 좋아요.');
    return mounted && complete;
  }

  Future<void> _startSentence(
    CafeSentence sentence, {
    bool viaWalkways = false,
  }) async {
    if (ritualOpening ||
        opening ||
        widget.saveFailed ||
        widget.onTranscribe == null) {
      return;
    }
    ritualOpening = true;
    try {
      if (view.seat == null &&
          !await _goToSeat(
            CafeSeat.values
                    .where((s) => s.name == view.space.home.seat)
                    .firstOrNull ??
                CafeSeat.window,
            chair: view.space.home.chair,
            viaWalkways: viaWalkways,
          )) {
        return;
      }
      if (!mounted || view.seat == null) return;
      setState(() => opening = true);
      if (view.space.home.seat == null) {
        view.applySpace(
          view.space.copy(
            home: view.space.home.copy(
              seat: view.seat!.name,
              chair: view.activeChairId,
            ),
          ),
          validate: false,
        );
      }
      if (roomDirty && !await _saveRoom()) return;
      final okay = await widget.onTranscribe!(view.seat!, bookId, sentence);
      if (okay) {
        await _reloadWritingSettings();
        retrySentence = null;
      } else if (mounted) {
        setState(() {
          retrySentence = sentence;
          error = '글을 열지 못했어요. 다시 눌러 주세요.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          retrySentence = sentence;
          error = '글을 열지 못했어요. 다시 눌러 주세요.';
        });
      }
    } finally {
      ritualOpening = false;
      if (mounted) setState(() => opening = false);
    }
  }

  CafeSeat get _favoriteWritingSeat => widget.deskOnly
      ? CafeSeat.window
      : CafeSeat.values
                .where(
                  (s) =>
                      s != CafeSeat.garden &&
                      s != CafeSeat.shared &&
                      s.name == view.space.home.seat,
                )
                .firstOrNull
                ?.availableSeat ??
            CafeSeat.window;

  Future<void> _openDailyCard() async {
    if (roomLoading ||
        roomLoadFailed ||
        roomSaving ||
        opening ||
        widget.saveFailed ||
        view.travelling ||
        view.using) {
      return;
    }
    view.inspect(null);
    final seat = view.seat;
    if (seat != null && seat != CafeSeat.garden) {
      if (!await _putDown() || !mounted || view.seat != seat) return;
      setState(() => _dailySeat = seat);
      await _startSentence(_daily);
      return;
    }
    final target = _favoriteWritingSeat;
    if (await _goToSeat(target, chair: view.space.home.chair) &&
        mounted &&
        view.seat == target) {
      setState(() {
        _dailySeat = target;
        calmHint = null;
      });
    }
  }

  bool get _showArrival =>
      !editing &&
      !opening &&
      !dialogOpen &&
      !view.travelling &&
      !view.using &&
      view.heldId == null &&
      view.contextId == null;

  CafeSentence? get _sentenceToWrite =>
      _dailySeat != null && _dailySeat == view.seat ? _daily : _deskSentence;

  String get _deskWriteLabel =>
      widget.canResumeWriting?.call(bookId, _sentenceToWrite) == true
      ? '이어서 쓰기'
      : '필사하기';

  bool get _deskReady =>
      !roomLoading && !roomLoadFailed && !roomSaving && !widget.saveFailed;

  Widget _preparedWrite({bool atDesk = false}) => FilledButton(
    key: const ValueKey('cafe-begin-transcription'),
    onPressed: _deskReady ? _write : null,
    style: atDesk
        ? FilledButton.styleFrom(
            backgroundColor: const Color(0xff583824),
            foregroundColor: const Color(0xfffff3df),
            minimumSize: const Size(112, 48),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            shape: const StadiumBorder(),
          )
        : null,
    child: Text(_deskWriteLabel),
  );

  ButtonStyle get _sceneActionStyle => TextButton.styleFrom(
    foregroundColor: brandInk,
    backgroundColor: const Color(0xeefaf5eb),
    minimumSize: const Size(48, 48),
    shape: const StadiumBorder(),
  );

  List<Widget> _arrivalActions() {
    if (view.atWindowDesk || !_showArrival) return const [];
    if (view.seat == CafeSeat.shared) {
      return [
        TextButton(
          key: const ValueKey('cafe-reading-chair-shelf'),
          onPressed: _deskReady ? _recommendations : null,
          style: _sceneActionStyle,
          child: const Text('책 고르기'),
        ),
      ];
    }
    if (_preparedOriginal != null) {
      return [if (view.seat != null) _preparedWrite(atDesk: true)];
    }
    final dailyAtSeat = _dailySeat != null && _dailySeat == view.seat;
    if (!showIntro && !dailyAtSeat) return const [];
    return [
      if (view.seat == null && showIntro)
        TextButton(
          key: const ValueKey('cafe-homecoming'),
          onPressed: _deskReady ? () => _openRitual('arrival') : null,
          style: _sceneActionStyle,
          child: const Text('잠시 쉬어 가기'),
        ),
      if (widget.onTranscribe != null)
        TextButton(
          key: const ValueKey('cafe-today'),
          onPressed: _deskReady ? _openDailyCard : null,
          style: _sceneActionStyle,
          child: const Text('오늘의 문장 쓰기'),
        ),
    ];
  }

  bool _readingAtCafe = false;

  Future<bool> _saveDeskLine(
    RegisteredOriginal original,
    PencilMark? range,
  ) async {
    final saved = await _saveRoom(
      home: view.space.home.copy(
        lineBookmark: range == null ? null : CafeLineBookmark(original, range),
        clearLineBookmark: range == null,
      ),
    );
    if (saved && mounted) {
      setState(() => _showPreparedDeskSource = false);
    }
    return saved;
  }

  Future<void> _readDeskLine() =>
      _readDeskSource(line: view.space.home.lineBookmark);

  Future<void> _readDeskSource({CafeLineBookmark? line}) async {
    final source = _preparedOriginal;
    final roomRoute = ModalRoute.of(context);
    if ((line == null && source == null) ||
        roomRoute?.isCurrent != true ||
        !_showArrival ||
        !await _putDown() ||
        !mounted ||
        roomRoute?.isCurrent != true ||
        !_showArrival) {
      return;
    }
    final original =
        line?.original ??
        RegisteredOriginal(
          'cafe-preview',
          source!.text,
          citation: source.citation,
        );
    setState(() {
      dialogOpen = true;
      _readingAtCafe = true;
    });
    if (line == null) {
      _deskReaderOpen = true;
      _saveVisitNow();
    }
    final bool write;
    try {
      write = await showCafeOriginal(
        context,
        title: line == null
            ? source!.title
            : line.title.isEmpty
            ? '원문'
            : line.title,
        original: original,
        canWrite: line == null && _deskReady,
        writeLabel: _deskWriteLabel,
        lineBookmark: line?.range,
        onSaveLine: _deskReady && original.text.trim().isNotEmpty
            ? (range) => _saveDeskLine(original, range)
            : null,
      );
    } finally {
      if (mounted) {
        if (line == null) {
          _deskReaderOpen = false;
          _saveVisitNow();
        }
        setState(() {
          dialogOpen = false;
          _readingAtCafe = false;
        });
      }
    }
    if (write && mounted && roomRoute?.isCurrent == true) {
      await _write();
    }
  }

  Future<void> _standUp() async {
    if (!await _putDown() || !mounted) return;
    pending = null;
    view.stand();
  }

  Future<void> _chooseDeskAppearance({required bool teaSet}) async {
    if (dialogOpen ||
        roomSaving ||
        roomLoadFailed ||
        !await _putDown() ||
        !mounted) {
      return;
    }
    final route = paperPanelRoute<int>(
      (_) => CafeDeskAppearance(
        teaSet: teaSet,
        current: teaSet ? view.space.teaSetIndex : view.space.penHolderIndex,
      ),
    );
    setState(() => dialogOpen = true);
    try {
      final selected = await Navigator.of(context).push(route);
      await route.completed;
      if (selected == null || !mounted) return;
      await _storeUse(
        teaSet
            ? view.space.withTeaSet(selected)
            : view.space.withPenHolder(selected),
      );
    } finally {
      if (mounted) setState(() => dialogOpen = false);
    }
  }

  Future<void> _tryDeskPen() async {
    if (dialogOpen || !mounted || widget.onChooseDeskPen == null) return;
    setState(() => dialogOpen = true);
    try {
      final picked = await widget.onChooseDeskPen!.call(
        context,
        view.space.deskPen,
        bookId,
      );
      if (picked != null && mounted) {
        await _storeUse(view.space.withDeskPen(picked));
      }
    } finally {
      if (mounted) setState(() => dialogOpen = false);
    }
  }

  Future<void> _choosePenAtDesk({required bool viaWalkways}) async {
    if (!view.atWindowDesk &&
        !await _goToSeat(CafeSeat.window, viaWalkways: viaWalkways)) {
      return;
    }
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      await _chooseDeskItem(book: false);
    }
  }

  Future<void> _chooseDeskItem({required bool book}) async {
    if (dialogOpen || !await _putDown()) return;
    if (!mounted || dialogOpen) return;
    view.inspect(null);
    setState(() {
      dialogOpen = true;
      _readingAtCafe = book;
    });
    try {
      if (book) {
        final chosen = await widget.onChooseDeskBook?.call(context);
        if (mounted && chosen != null) {
          setState(() {
            _deskSentence = chosen;
            _showPreparedDeskSource = true;
            _dailySeat = null;
            calmHint = null;
          });
          _queueVisit();
        }
      } else {
        final CafeDeskPen? chosen;
        if (widget.deskOnly) {
          final route = paperPanelRoute<CafeDeskPen>(
            (_) => CafePenPicker(atDesk: view, moment: widget.moment),
          );
          chosen = await Navigator.of(context).push(route);
          await route.completed;
        } else {
          chosen = await widget.onChooseDeskPen?.call(
            context,
            view.space.deskPen,
            bookId,
          );
        }
        if (mounted && chosen != null && chosen != view.space.deskPen) {
          await _selectDeskPen(chosen);
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          dialogOpen = false;
          _readingAtCafe = false;
        });
      }
    }
  }

  bool _activateItem(String id, {bool viaWalkways = false}) {
    if (editing ||
        roomLoading ||
        roomSaving ||
        opening ||
        dialogOpen ||
        widget.saveFailed ||
        view.travelling ||
        roomLoadFailed ||
        view.using) {
      return true;
    }
    final object = view.world.objects[id];
    if (object == null || (widget.deskOnly && !object.isWindowDeskProp)) {
      return false;
    }
    if (id == CafeWorld.diaryId && widget.onOpenCalendar != null) {
      unawaited(_openDiary());
      return true;
    }
    if (id == CafeWorld.lineBookmarkId &&
        view.atWindowDesk &&
        view.space.home.lineBookmark != null) {
      unawaited(_readDeskLine());
      return true;
    }
    if (id == CafeWorld.penTrayId &&
        (widget.deskOnly || widget.onChooseDeskPen != null)) {
      unawaited(_choosePenAtDesk(viaWalkways: viaWalkways));
      return true;
    }
    if (id == CafeWorld.teaTrayId && widget.deskOnly && view.atWindowDesk) {
      unawaited(_openTeaDetail(id));
      return true;
    }
    if (id == CafeDeskTea.leafDishId && widget.deskOnly && view.atWindowDesk) {
      unawaited(_openTeaDetail(id));
      return true;
    }
    if (id == CafeDeskTea.potId ||
        id == CafeDeskTea.kettleId ||
        id == CafeDeskTea.wasteId ||
        id == CafeDeskTea.cupId) {
      unawaited(
        widget.deskOnly && view.atWindowDesk
            ? _openTeaDetail(id)
            : _handleDeskTeaObject(id, viaWalkways: viaWalkways),
      );
      return true;
    }
    if (view.world.deskPenFor(id) case final pen?) {
      if (view.atWindowDesk) {
        unawaited(_swapDeskPen(id, pen));
      } else {
        unawaited(_choosePenAtDesk(viaWalkways: viaWalkways));
      }
      return true;
    }
    if (view.atWindowDesk) {
      if (id == 'desk.window.pen' && widget.onChooseDeskPen != null) {
        unawaited(_chooseDeskItem(book: false));
        return true;
      }
      if (id == CafeWorld.sourceBookId) {
        if (_recentReading case final visit?
            when _recommendedBook(visit.key) != null) {
          unawaited(_resumeRecommendedBook(visit));
          return true;
        }
        if (widget.onChooseDeskBook != null) {
          unawaited(_chooseDeskItem(book: true));
          return true;
        }
      }
    }
    if (view.world.readingChairBook(id) case final book?) {
      unawaited(_recommendations(book: book));
      return true;
    }
    if (id == CafeWorld.dailyBookId) {
      unawaited(
        _recommendations(
          book:
              cafeRecommendedBooks[view.world.deskDailyBookIndex ??
                  _dailyBookIndex],
        ),
      );
      return true;
    }
    if (cafeRecommendedBookForObject(id) case final recommended?) {
      unawaited(_recommendations(book: recommended));
      return true;
    }
    if (id == 'sound.musicbox') {
      if ((object.pivot - view.camera.position).length > 2.5) {
        setState(() => calmHint = '가까이 다가와 상자를 눌러 보세요.');
      } else {
        unawaited(_openRitual('ambience'));
      }
      return true;
    }
    if (id.startsWith('ritual.')) {
      if ((object.pivot - view.camera.position).length > 2) {
        setState(() => calmHint = '가까이 다가와 쪽지를 눌러 보세요.');
        return true;
      }
      if (view.atWindowDesk && id == 'ritual.window.today') {
        unawaited(_deskLine == null ? _readDeskSource() : _readDeskLine());
        return true;
      }
      if (id.endsWith('.today') && widget.onTranscribe != null) {
        unawaited(_openDailyCard());
        return true;
      }
      unawaited(
        _openRitual(
          id == 'ritual.memory'
              ? 'memory'
              : id == 'ritual.letter'
              ? 'letter'
              : 'today',
        ),
      );
      return true;
    }
    if (object.type == CafeItemType.chair) {
      unawaited(_useItem(id, viaWalkways: viaWalkways));
      return true;
    }
    if (id == CafeWorld.stonePagodaId) {
      view.inspect(CafeWorld.stoneStackId);
      return true;
    }
    if (object.type != CafeItemType.stoneStack &&
        !object.canUseFrom(view.camera.position, heldId: view.heldId)) {
      return false;
    }
    if (id == 'desk.window.vase') {
      unawaited(_chooseFoliage(id));
      return true;
    }
    if (object.type == CafeItemType.lamp) {
      view.inspect(null);
      unawaited(_useItem(id, viaWalkways: viaWalkways));
      return true;
    }
    unawaited(_useItem(id, viaWalkways: viaWalkways));
    return true;
  }

  Future<bool> _gesture(String id, CafeUseKind kind) async {
    final completed = await view.performUse(id, kind);
    return mounted && completed;
  }

  Future<bool> _putDown({bool audible = false}) async {
    if (view.using) return false;
    final id = view.heldId;
    if (id == null) return true;
    // Returning to the remembered support never changes the saved pose.
    _audibleCupPlacement = audible && id == 'garden.cup' && _canPlayYard;
    if (_audibleCupPlacement) _yardAudio.prepare(CafeYardCue.cup);
    try {
      return await _gesture(id, CafeUseKind.putDown);
    } finally {
      _audibleCupPlacement = false;
    }
  }

  Future<void> _walk(CafePoint point) async {
    if (await _putDown() && mounted) {
      view.inspect(null);
      view.walkTo(point);
    }
  }

  Future<void> _swapDeskPen(String id, CafeDeskPen pen) async {
    if (!await _putDown() ||
        !mounted ||
        !view.atWindowDesk ||
        view.world.deskPenFor(id) != pen ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    if (widget.deskOnly) {
      if (!await _gesture(id, CafeUseKind.pickUp) || !await _putDown()) return;
    } else if (!await _gesture(id, CafeUseKind.touch)) {
      return;
    }
    if (!mounted || !view.atWindowDesk) return;
    view.inspect(null);
    await _selectDeskPen(pen);
  }

  Future<void> _selectDeskPen(CafeDeskPen pen) async {
    final update = widget.onDeskPenChanged;
    if (update != null && !await update(bookId, pen)) return;
    if (mounted) await _storeUse(view.space.withDeskPen(pen));
  }

  Future<bool> _storeUse(CafeSpace next) async {
    // Use changes do not move anything: retain valid old layouts that newer
    // placement rules would flag, rather than blocking drinking or lighting.
    view.applySpace(next, validate: false, preserveCamera: true);
    return _saveRoom();
  }

  Future<void> _useItem(String id, {bool viaWalkways = false}) async {
    if (view.using || roomSaving || roomLoadFailed || editing) return;
    final obj = view.world.objects[id];
    if (obj == null) return;
    if (view.contextId != id) calmHint = null;
    if (view.heldId != null && view.heldId != id && !await _putDown()) return;
    if (!mounted) return;
    switch (obj.type) {
      case CafeItemType.chair:
        final readingChair = obj.seat == CafeSeat.shared;
        view.inspect(readingChair ? null : id);
        if (view.activeChairId == id && view.seat != null) {
          view.stand();
          return;
        }
        if (!readingChair &&
            (obj.pivot - view.camera.position).length < 2 &&
            view.space.uses[id] != true) {
          if (!await _moveChair(id, push: false)) return;
        }
        if (!view.visitChair(id, viaWalkways: viaWalkways)) {
          setState(() => calmHint = '의자 뒤의 통로를 비워 주세요.');
        }
      case CafeItemType.cup:
        if (view.heldId != id) {
          await _gesture(id, CafeUseKind.pickUp);
        } else {
          await _drink(id);
        }
      case CafeItemType.volume:
        if (view.heldId != id) {
          await _gesture(id, CafeUseKind.pickUp);
        } else {
          await _gesture(
            id,
            view.heldBookOpen ? CafeUseKind.close : CafeUseKind.open,
          );
        }
      case CafeItemType.pencil:
        if (view.heldId != id) {
          await _gesture(id, CafeUseKind.pickUp);
        } else {
          await _writeWith(id);
        }
      case CafeItemType.notebook:
        final open = view.space.state(
          id,
          fallback: id == 'shared.book' ? view.space.bookOpen : true,
        );
        if (!open) {
          if (await _gesture(id, CafeUseKind.open)) {
            await _storeUse(view.space.withState(id, true));
          }
        } else if (view.seat != null) {
          await _writeWith(id);
        } else {
          final target = _itemSeat(id);
          if (target != null) {
            view.visit(CafeTarget.forSeat(target), viaWalkways: viaWalkways);
          }
          view.inspect(id);
        }
      case CafeItemType.lamp:
        await _storeUse(view.space.withState(id, !view.space.state(id)));
      case CafeItemType.stoneStack:
        await _stackStone(obj, viaWalkways: viaWalkways);
      case CafeItemType.plant:
        _waterFeedbackTimer?.cancel();
        _wateredPlant = null;
        final wasSelected = view.contextId == id;
        view.inspect(wasSelected ? null : id);
      case CafeItemType.vase:
        if (await _gesture(id, CafeUseKind.touch)) {
          await _storeUse(
            view.space
                .withState(id, true)
                .withAccent(id, (view.space.accent(id) + 1) % 3),
          );
        }
      case CafeItemType.frame:
        view.inspect(id);
        setState(() => calmHint = '그림을 천천히 바라봐요. 길게 누르면 바꿀 수 있어요.');
      default:
        await _gesture(id, CafeUseKind.touch);
        setState(() => calmHint = '길게 누르면 내 취향으로 꾸밀 수 있어요.');
    }
  }

  Future<void> _stackStone(CafeObject tray, {bool viaWalkways = false}) async {
    if (roomSaveFailed || !view.inCourtyard || view.travelling) return;
    if (view.space.stackedStones == CafeSpace.stoneStackLimit) {
      view.inspect(tray.id);
      return;
    }
    final stand = view.world.stoneStackApproach(tray);
    if (view.resting || (view.camera.position - stand).length > .10) {
      if (!view.walkTo(stand, viaWalkways: viaWalkways)) {
        view.inspect(tray.id);
        setState(() => calmHint = '돌 받침 앞의 길로 다가가 주세요.');
        return;
      }
      if (!await view.travelFinished || !mounted) return;
    }
    final count = view.space.stackedStones;
    if (await _gesture(tray.id, CafeUseKind.stackStone)) {
      await _storeUse(view.space.copy(stackedStones: count + 1));
    }
  }

  CafeSeat? _itemSeat(String id) {
    if (id.startsWith('quiet.')) return CafeSeat.quiet;
    if (id.startsWith('garden.')) return CafeSeat.garden;
    for (final seat in CafeSeat.values) {
      if (id.startsWith('desk.${seat.name}.')) return seat;
    }
    return view.seat;
  }

  void _scheduleTeaReady() {
    final readyAt = view.space.deskTea.readyAt;
    if (_scheduledTea == readyAt) return;
    _scheduledTea = readyAt;
    _teaReadyTimer?.cancel();
    if (readyAt == null) return;
    final delay = readyAt.difference(DateTime.now());
    if (delay > Duration.zero) {
      final milliseconds = (delay.inMicroseconds + 999) ~/ 1000;
      _teaReadyTimer = Timer(Duration(milliseconds: milliseconds), () {
        if (!mounted || _scheduledTea != readyAt) return;
        if (readyAt.isAfter(DateTime.now())) {
          // A browser timer can fire before the wall-clock deadline.
          _scheduledTea = null;
          _scheduleTeaReady();
          return;
        }
        if (view.atWindowDesk) setState(() {});
      });
    }
  }

  Future<void> _handleDeskTeaObject(
    String id, {
    bool viaWalkways = false,
  }) async {
    if (!view.atWindowDesk) {
      if (!await _goToSeat(CafeSeat.window, viaWalkways: viaWalkways)) return;
    }
    if (!mounted || !_deskReady || dialogOpen || view.using) return;
    if (!await _putDown() || !mounted) return;
    if (!_deskReady ||
        dialogOpen ||
        view.using ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    view.inspect(null);
    final tea = view.space.deskTea;
    final amount = view.space.amount(CafeDeskTea.cupId, fallback: 0);
    if (id == CafeDeskTea.wasteId) {
      if (amount > 0 || tea.remaining > 0) {
        await _emptyDeskTea(cup: amount > 0);
      }
      return;
    }
    if (id == CafeDeskTea.cupId && amount > 0) {
      await _sipDeskTea();
      return;
    }
    if (tea.leaves == null) {
      await _chooseTea();
    } else if (tea.steeping(DateTime.now())) {
      setState(() => calmHint = null);
    } else if (id == CafeDeskTea.kettleId && tea.remaining == 0) {
      await _addTeaWater();
    } else if (id == CafeDeskTea.potId && tea.remaining == 0) {
      await _chooseTea();
    } else if (tea.remaining > 0) {
      if (id == CafeDeskTea.kettleId) {
        setState(() => calmHint = '다관에 우린 차가 남아 있어요.');
      } else {
        await _pourDeskTea();
      }
    } else {
      setState(() => calmHint = '물주전자를 눌러 다관에 물을 부어요.');
    }
  }

  Future<void> _openTeaDetail(String id) async {
    if (!_deskReady ||
        dialogOpen ||
        view.using ||
        !await _putDown() ||
        !mounted ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    view.inspect(null);
    final route = paperPanelRoute<bool>(
      (_) => CafeTeaDetail(
        atDesk: view,
        moment: widget.moment,
        fromCup: id == CafeDeskTea.cupId,
        onAction: _prepareTea,
        saveFailed: () => roomSaveFailed,
        onRetry: _saveRoom,
      ),
    );
    setState(() {
      dialogOpen = true;
      _readingAtCafe = true;
      calmHint = null;
    });
    bool? writing;
    try {
      writing = await Navigator.of(context).push(route);
      await route.completed;
    } finally {
      if (mounted) {
        setState(() {
          dialogOpen = false;
          _readingAtCafe = false;
        });
      }
    }
    if (writing == true && mounted) await _write();
  }

  /// Both the close-up and the desk shortcuts use the same action, animation,
  /// amount calculation and persistent room. The close-up has its own camera.
  Future<bool> _prepareTea(
    CafeViewController desk,
    CafeTeaAction action,
    CafeTea? leaves,
  ) async {
    if (!_deskReady || desk.using) return false;
    final space = desk.space;
    final tea = space.deskTea;
    final amount = space.amount(CafeDeskTea.cupId, fallback: 0);
    final now = DateTime.now();
    if (action == CafeTeaAction.leaves && leaves != null && tea.remaining > 0) {
      if (!await _prepareTea(desk, CafeTeaAction.emptyPot, null) || !mounted) {
        return false;
      }
      return _prepareTea(desk, action, leaves);
    }
    if (switch (action) {
      CafeTeaAction.leaves => leaves == null,
      CafeTeaAction.water => !tea.canAddWater(now),
      CafeTeaAction.pour =>
        !tea.canPour(now) ||
            amount >= CafeDeskTea.cupCapacity ||
            (amount > 0 && tea.cupTea != tea.leaves),
      CafeTeaAction.sip || CafeTeaAction.emptyCup => amount == 0,
      CafeTeaAction.emptyPot => tea.remaining == 0,
    }) {
      return false;
    }
    final (id, kind) = switch (action) {
      CafeTeaAction.leaves => (CafeDeskTea.potId, CafeUseKind.addTeaLeaves),
      CafeTeaAction.water => (CafeDeskTea.kettleId, CafeUseKind.fillTeapot),
      CafeTeaAction.pour => (CafeDeskTea.potId, CafeUseKind.pourDeskTea),
      CafeTeaAction.sip => (CafeDeskTea.cupId, CafeUseKind.sipDeskTea),
      CafeTeaAction.emptyCup => (CafeDeskTea.cupId, CafeUseKind.emptyDeskCup),
      CafeTeaAction.emptyPot => (CafeDeskTea.potId, CafeUseKind.emptyTeapot),
    };
    if (!await desk.performUse(id, kind, tea: leaves) || !mounted) return false;
    desk.inspect(null);
    final poured = math.min(CafeDeskTea.cupCapacity - amount, tea.remaining);
    final next = switch (action) {
      CafeTeaAction.leaves => space.copy(deskTea: tea.withLeaves(leaves!)),
      CafeTeaAction.water => space.copy(deskTea: tea.addWater(DateTime.now())),
      CafeTeaAction.pour =>
        space
            .withAmount(CafeDeskTea.cupId, amount + poured)
            .copy(deskTea: tea.pour(poured)),
      CafeTeaAction.sip =>
        space
            .withAmount(CafeDeskTea.cupId, amount - 1)
            .copy(deskTea: amount == 1 ? tea.emptyCup() : tea),
      CafeTeaAction.emptyCup =>
        space
            .withAmount(CafeDeskTea.wasteId, CafeDeskTea.cupCapacity)
            .withAmount(CafeDeskTea.cupId, 0)
            .copy(deskTea: tea.emptyCup()),
      CafeTeaAction.emptyPot =>
        space
            .withAmount(CafeDeskTea.wasteId, CafeDeskTea.cupCapacity)
            .copy(deskTea: tea.emptyPot()),
    };
    if (!identical(desk, view)) {
      desk.applySpace(next, validate: false, preserveCamera: true);
    }
    return _storeUse(next);
  }

  Future<void> _addTeaWater() async {
    if (!view.space.deskTea.canAddWater(DateTime.now())) return;
    setState(() => calmHint = null);
    await _prepareTea(view, CafeTeaAction.water, null);
  }

  Future<void> _pourDeskTea() async {
    final space = view.space;
    final tea = space.deskTea;
    final amount = space.amount(CafeDeskTea.cupId, fallback: 0);
    if (!tea.canPour(DateTime.now())) return;
    if (amount == CafeDeskTea.cupCapacity) {
      setState(() => calmHint = '잔에 차가 가득해요.');
      return;
    }
    if (amount > 0 && tea.cupTea != tea.leaves) {
      setState(
        () => calmHint = widget.deskOnly
            ? '잔에 남은 차를 비우고 새 차를 따라요.'
            : '잔에 남은 차를 마신 뒤 새 차를 따라요.',
      );
      return;
    }
    setState(() => calmHint = null);
    await _prepareTea(view, CafeTeaAction.pour, null);
  }

  Future<void> _emptyDeskTea({required bool cup}) async {
    if (!_deskReady || dialogOpen || view.using) return;
    setState(() => calmHint = null);
    await _prepareTea(
      view,
      cup ? CafeTeaAction.emptyCup : CafeTeaAction.emptyPot,
      null,
    );
  }

  Future<void> _sipDeskTea() async {
    setState(() => calmHint = null);
    await _prepareTea(view, CafeTeaAction.sip, null);
  }

  Widget _deskTeaAction() {
    final tea = view.space.deskTea;
    final now = DateTime.now();
    final amount = view.space.amount(CafeDeskTea.cupId, fallback: 0);
    if (!_deskReady || dialogOpen || view.heldId != null) {
      return const SizedBox.shrink();
    }
    final stage = switch (view.useFrame?.kind) {
      CafeUseKind.addTeaLeaves => '찻잎 담는 중',
      CafeUseKind.fillTeapot => '다관에 물 붓는 중',
      CafeUseKind.pourDeskTea => '잔에 차 따르는 중',
      CafeUseKind.emptyDeskCup => '잔 비우는 중',
      CafeUseKind.emptyTeapot => '다관 비우는 중',
      _ => tea.steeping(now) ? '차 우리는 중' : null,
    };
    if (stage != null) {
      return IgnorePointer(
        child: Semantics(
          liveRegion: true,
          child: Card(
            color: _seatMenuPaper,
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Text(stage, style: const TextStyle(fontSize: 13)),
            ),
          ),
        ),
      );
    }
    if (view.using) return const SizedBox.shrink();
    final (label, id) = switch ((
      amount > 0,
      tea.canPour(now),
      tea.leaves != null,
    )) {
      (true, _, _) => ('한 모금 마시기', CafeDeskTea.cupId),
      (_, true, _) => ('잔에 차 따르기', CafeDeskTea.potId),
      (_, _, true) => ('다관에 물 붓기', CafeDeskTea.kettleId),
      _ => ('찻잎 고르기', CafeDeskTea.potId),
    };
    final openDetail = widget.deskOnly && tea.leaves == null && amount == 0;
    final action = TextButton(
      key: const ValueKey('cafe-desk-tea-action'),
      onPressed: () =>
          openDetail ? _openTeaDetail(id) : _handleDeskTeaObject(id),
      style: _sceneActionStyle,
      child: Text(openDetail ? '차 우리기' : label),
    );
    if (!widget.deskOnly || (amount == 0 && tea.remaining == 0)) return action;
    return Wrap(
      spacing: 6,
      children: [
        action,
        TextButton(
          key: const ValueKey('cafe-desk-tea-discard'),
          onPressed: () => _handleDeskTeaObject(CafeDeskTea.wasteId),
          style: _sceneActionStyle,
          child: Text(amount > 0 ? '잔 비우기' : '다관 비우기'),
        ),
      ],
    );
  }

  Future<void> _drink(String id) async {
    final obj = view.world.objects[id]!;
    final amount = view.space.amount(id, fallback: obj.defaultState ? 3 : 0);
    if (view.atWindowDesk && id == CafeDeskTea.cupId) {
      await _handleDeskTeaObject(id);
      return;
    }
    if (amount == 0) {
      await _refill(id);
      return;
    }
    if (await _gesture(id, CafeUseKind.sip)) {
      await _storeUse(view.space.withAmount(id, amount - 1));
      if (mounted) {
        setState(
          () => calmHint = amount == 1
              ? '차를 다 마셨어요. 다시 따를 수 있어요.'
              : '따뜻한 한 모금. 잠시 쉬어 가요.',
        );
      }
    }
  }

  Future<void> _refill(String id) async {
    if (id == CafeDeskTea.cupId) {
      await _handleDeskTeaObject(CafeDeskTea.potId);
      return;
    }
    if (await _gesture(id, CafeUseKind.refill)) {
      if (id == 'garden.cup') view.pourTea();
      await _storeUse(view.space.withAmount(id, 3));
      if (mounted) {
        setState(() => calmHint = '따뜻한 차를 채웠어요.');
      }
    }
  }

  Future<void> _writeWith(String id) async {
    if (view.atWindowDesk && id == 'desk.window.book') {
      if (await _putDown() && mounted) await _write();
      return;
    }
    if (await _gesture(id, CafeUseKind.write) && await _putDown() && mounted) {
      if (view.seat != null) {
        await _write();
      } else {
        final seat = _itemSeat(id);
        if (seat != null) {
          view.visit(CafeTarget.forSeat(seat));
          setState(() => calmHint = '자리에 앉은 뒤 노트를 눌러 써요.');
        }
      }
    }
  }

  Future<void> _readHeldBook() async {
    final id = view.heldId;
    if (id == null || view.using) return;
    if (!view.heldBookOpen && !await _gesture(id, CafeUseKind.open)) return;
    if (!mounted) return;
    await _chooseBook();
  }

  Future<bool> _moveChair(String id, {required bool push}) async {
    final obj = view.world.objects[id]!;
    final delta =
        CafePoint(-math.sin(obj.yaw) * .06, 0, math.cos(obj.yaw) * .06) *
        (push ? -1 : 1);
    final next = view.world.placed(id, obj.pivot + delta).withUse(id, !push);
    if (next.pose(id).x.abs() > 1.5 || next.pose(id).z.abs() > 1.5) {
      return !push;
    }
    final trial = CafeWorld(space: next, reducedDetail: view.reducedDetail);
    if (trial.validateLayout() != null ||
        trial.linkedWorld.validateLayout() != null) {
      // If a nearby wall prevents pulling, use the existing accessible seat.
      if (push) {
        setState(() => calmHint = '의자 뒤의 통로를 비워 주세요.');
      }
      return !push;
    }
    if (!await _gesture(id, push ? CafeUseKind.push : CafeUseKind.pull)) {
      return false;
    }
    return _storeUse(next);
  }

  List<String> _foliageChoices(String id) => id == CafeWorld.windowFloorPlant
      ? const ['고무나무', '올리브', '고사리']
      : const ['들꽃과 잎', '가을 가지', '마른 풀'];

  Future<void> _chooseFoliage(String id) async {
    if (roomSaving ||
        dialogOpen ||
        !await _putDown() ||
        !mounted ||
        dialogOpen) {
      return;
    }
    view.inspect(null);
    setState(() => dialogOpen = true);
    try {
      final current = view.space.accent(id);
      final names = _foliageChoices(id);
      final route = paperPanelRoute<int>(
        (context) => PaperPanel(
          child: Column(
            children: [
              PaperPanelHeader(
                view.world.objects[id]!.label,
                backLabel: '카페',
                allowWritingReturn: false,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (var i = 0; i < names.length; i++)
                      ListTile(
                        key: ValueKey('cafe-foliage-$i'),
                        title: Text(names[i]),
                        trailing: i == current ? const Icon(Icons.check) : null,
                        onTap: () => Navigator.of(context).pop(i),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      final selection = await Navigator.of(context).push(route);
      await route.completed;
      if (mounted && selection != null) {
        await _storeUse(
          view.space.withAccent(id, selection).withState(id, true),
        );
      }
    } finally {
      if (mounted) setState(() => dialogOpen = false);
    }
  }

  Timer? _waterFeedbackTimer;
  String? _wateredPlant;

  Future<void> _water(String id) async {
    if (!await _gesture(id, CafeUseKind.water) || !mounted) return;
    if (view.inCourtyard) {
      view.markGardenWatered(id);
      if (!await _saveRoom() || !mounted) return;
    } else if (!await _storeUse(view.space.withUse(id, true)) || !mounted) {
      return;
    }
    setState(() => _wateredPlant = id);
    _waterFeedbackTimer?.cancel();
    _waterFeedbackTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted || view.contextId != id) return;
      _wateredPlant = null;
      view.inspect(null);
    });
  }

  Widget _useControls() {
    final id = view.heldId ?? view.contextId;
    final obj = view.world.objects[id];
    if (obj == null ||
        editing ||
        view.travelling ||
        opening ||
        dialogOpen ||
        (view.atWindowDesk &&
            (id == CafeDeskTea.cupId ||
                id == CafeDeskTea.kettleId ||
                id == CafeDeskTea.potId))) {
      return const SizedBox.shrink();
    }
    final busy =
        view.using ||
        roomSaving ||
        roomLoading ||
        roomLoadFailed ||
        widget.saveFailed;
    if (obj.type == CafeItemType.plant) {
      final done = _wateredPlant == id;
      final water = Semantics(
        liveRegion: true,
        child: TextButton.icon(
          key: const ValueKey('cafe-use-water'),
          onPressed: busy || done ? null : () => _water(obj.id),
          icon: Icon(done ? Icons.check : Icons.water_drop_outlined, size: 17),
          label: Text(
            done
                ? '물을 주었어요'
                : view.using
                ? '물 주는 중'
                : '물 주기',
          ),
          style: TextButton.styleFrom(
            foregroundColor: brandInk,
            disabledForegroundColor: brandInk,
            backgroundColor: const Color(0xf5faf5eb),
            disabledBackgroundColor: const Color(0xf5faf5eb),
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
        ),
      );
      if (id != CafeWorld.windowFloorPlant) return water;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          water,
          if (!done && !view.using) ...[
            const SizedBox(width: 5),
            IconButton(
              tooltip: '화초 고르기',
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xf5faf5eb),
                foregroundColor: brandInk,
                minimumSize: const Size(48, 48),
              ),
              onPressed: busy ? null : () => _chooseFoliage(obj.id),
              icon: const Icon(Icons.local_florist_outlined, size: 19),
            ),
          ],
        ],
      );
    }
    Widget action(String label, Future<void> Function() run, String key) =>
        TextButton(
          key: ValueKey('cafe-use-$key'),
          onPressed: busy ? null : run,
          child: Text(label),
        );
    if (obj.type == CafeItemType.stoneStack) {
      final count = view.space.stackedStones;
      final complete = count == CafeSpace.stoneStackLimit;
      return Semantics(
        liveRegion: true,
        value: '$count개 쌓음',
        child: TextButton(
          key: ValueKey(
            complete ? 'cafe-use-reset-stones' : 'cafe-use-add-stone',
          ),
          style: TextButton.styleFrom(
            foregroundColor: brandInk,
            backgroundColor: const Color(0xf5faf5eb),
            disabledBackgroundColor: const Color(0xf5faf5eb),
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          onPressed: busy || roomSaveFailed
              ? null
              : complete
              ? () async => _storeUse(view.space.copy(stackedStones: 0))
              : () => _useItem(obj.id),
          child: Text(
            complete
                ? '돌탑 다시 쌓기'
                : view.using
                ? '돌을 올리는 중'
                : '돌 하나 올리기 · $count/${CafeSpace.stoneStackLimit}',
          ),
        ),
      );
    }
    final cup = obj.type == CafeItemType.cup;
    final amount = view.space.amount(id!, fallback: obj.defaultState ? 3 : 0);
    return Card(
      key: const ValueKey('cafe-use-controls'),
      color: const Color(0xf5faf5eb),
      margin: const EdgeInsets.only(top: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    cup
                        ? '${obj.label} · ${['빈 잔', '한 모금 남음', '두 모금 남음', '가득'][amount]}'
                        : obj.label,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                if (view.heldId == null)
                  IconButton(
                    tooltip: '물건 사용 닫기',
                    onPressed: busy ? null : () => view.inspect(null),
                    icon: const Icon(Icons.close, size: 18),
                  ),
              ],
            ),
            Wrap(
              children: [
                if (view.heldId != null) ...[
                  if (cup) ...[
                    action(
                      amount == 0 ? '차 따르기' : '한 모금 마시기',
                      () => _drink(id),
                      'sip',
                    ),
                    if (amount > 0 && amount < 3)
                      action('차 채우기', () => _refill(id), 'refill'),
                  ],
                  if (obj.type == CafeItemType.volume) ...[
                    action(view.heldBookOpen ? '책 덮기' : '책 펼치기', () async {
                      await _gesture(
                        id,
                        view.heldBookOpen
                            ? CafeUseKind.close
                            : CafeUseKind.open,
                      );
                    }, 'open'),
                    action('책 살펴보기', _readHeldBook, 'read'),
                  ],
                  if (obj.type == CafeItemType.pencil)
                    action('필사하기', () => _writeWith(id), 'write'),
                  action(
                    obj.type == CafeItemType.volume ? '책 꽂기' : '제자리에 놓기',
                    () async {
                      await _putDown(audible: true);
                    },
                    'put-down',
                  ),
                ] else ...[
                  if (obj.type == CafeItemType.notebook) ...[
                    action('필사하기', () => _writeWith(id), 'write'),
                    action(view.space.state(id) ? '노트 덮기' : '노트 펼치기', () async {
                      final next = !view.space.state(id);
                      if (await _gesture(
                        id,
                        next ? CafeUseKind.open : CafeUseKind.close,
                      )) {
                        await _storeUse(view.space.withState(id, next));
                      }
                    }, 'note'),
                  ],
                  if (obj.type == CafeItemType.vase) ...[
                    action('가지 바꾸기', () => _useItem(id), 'arrange'),
                    action(view.space.state(id) ? '가지 비우기' : '가지 꽂기', () async {
                      if (await _gesture(id, CafeUseKind.touch)) {
                        await _storeUse(
                          view.space.withState(id, !view.space.state(id)),
                        );
                      }
                    }, 'branches'),
                  ],
                  if (obj.type == CafeItemType.lamp) ...[
                    action(
                      view.space.state(id) ? '조명 끄기' : '조명 켜기',
                      () => _useItem(id),
                      'light',
                    ),
                    action('밝기 바꾸기', () async {
                      await _storeUse(
                        view.space
                            .withState(id, true)
                            .withLight(
                              id,
                              (view.space.lights[id] ?? 1) > .7 ? .5 : 1,
                            ),
                      );
                    }, 'brightness'),
                  ],
                  if (obj.type == CafeItemType.chair)
                    action(
                      view.seat == null ? '앉기' : '일어나기',
                      () => _useItem(id),
                      'chair',
                    ),
                ],
              ],
            ),
            if (obj.type == CafeItemType.chair &&
                view.seat == null &&
                view.space.uses[id] == true)
              action('의자 넣기', () async {
                await _moveChair(id, push: true);
              }, 'push-chair'),
          ],
        ),
      ),
    );
  }

  void _nudgeDecoration(
    CafeObject object,
    double sideways,
    double depth,
    Size size,
  ) {
    final camera = _previewDecoration
        ? cafeObjectPreview(
                view.world,
                object.id,
                view.camera.position,
                size,
              ) ??
              view.viewCamera
        : view.viewCamera;
    final delta = object.kind == CafeObjectKind.frame
        ? CafePoint((camera.right.x < 0 ? -1 : 1) * sideways, -depth, 0)
        : camera.right * sideways +
              CafePoint(camera.forward.x, 0, camera.forward.z).normalized *
                  depth;
    _changeRoom(view.world.placed(object.id, object.pivot + delta));
  }

  void _rotateDecoration(String id, double delta) {
    final space = view.space, pose = view.world.placementPose(id);
    _changeRoom(
      space.copy(
        poses: {
          ...space.poses,
          id: pose.copy(turn: (pose.turn + delta) % (math.pi * 2)),
        },
      ),
    );
  }

  Widget _roomControls(double height, Size sceneSize) {
    final object = view.world.objects[selectedObject];
    final movable = object != null && object.kind != CafeObjectKind.light;
    final adjustingPosition = movable && _showPlacement;
    Widget action(String label, VoidCallback? run, {String? key}) => TextButton(
      key: key == null ? null : ValueKey(key),
      onPressed: run,
      child: Text(label),
    );
    Widget options(
      String label,
      int value,
      List<String> names,
      void Function(int) changed,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14)),
        Wrap(
          spacing: 4,
          children: [
            for (var i = 0; i < names.length; i++)
              ChoiceChip(
                key: ValueKey('room-option-${object?.id}-$label-$i'),
                label: Text(names[i]),
                selected: value == i,
                onSelected: roomSaving ? null : (_) => changed(i),
              ),
          ],
        ),
      ],
    );
    final space = view.space;
    final body = <Widget>[
      if (placing)
        const Text('장면에서 놓을 위치를 눌러 주세요.')
      else if (adjustingPosition) ...[
        Wrap(
          children: [
            action(
              '위치 고르기',
              roomSaving ? null : () => setState(() => placing = true),
              key: 'room-move',
            ),
            if (object.kind != CafeObjectKind.frame)
              for (final (label, icon, delta, key) in [
                (
                  '왼쪽으로 돌리기',
                  Icons.rotate_left,
                  -math.pi / 12,
                  'room-rotate-left',
                ),
                ('오른쪽으로 돌리기', Icons.rotate_right, math.pi / 12, 'room-rotate'),
              ])
                IconButton(
                  key: ValueKey(key),
                  tooltip: label,
                  icon: Icon(icon),
                  onPressed: roomSaving
                      ? null
                      : () => _rotateDecoration(object.id, delta),
                ),
          ],
        ),
        Wrap(
          children: [
            for (final (dx, dy, label) in [
              (-.05, 0.0, '왼쪽'),
              (.05, 0.0, '오른쪽'),
              (0.0, .05, object.kind == CafeObjectKind.frame ? '아래' : '앞'),
              (0.0, -.05, object.kind == CafeObjectKind.frame ? '위' : '뒤'),
            ])
              action(
                label,
                roomSaving
                    ? null
                    : () => _nudgeDecoration(object, dx, dy, sceneSize),
              ),
          ],
        ),
      ] else ...[
        if (object?.kind == CafeObjectKind.frame) ...[
          options(
            '\uC561\uC790',
            space.frames[object!.id] ?? 0,
            ['\uC6D4\uB11B', '\uC624\uD06C', '\uBA39\uAC08\uC0C9'],
            (v) => _changeRoom(
              space.copy(frames: {...space.frames, object.id: v}),
            ),
          ),
          if (object.id != 'ritual.memory')
            options(
              '\uADF8\uB9BC',
              space.art[object.id] ?? object.defaultArtwork ?? 0,
              [
                '\uC78E\uACFC \uAC00\uC9C0',
                '\uBB3C\uACB0\uACFC \uBE5B',
                '\uCC45\uACFC \uC5F0\uD544',
              ],
              (v) => _changeRoom(space.copy(art: {...space.art, object.id: v})),
            ),
          options(
            '\uC885\uC774 \uC5EC\uBC31',
            space.mats[object.id] ?? 0,
            [
              '\uBBF8\uC0C9',
              '\uBC1D\uC740 \uC885\uC774',
              '\uC881\uC740 \uC5EC\uBC31',
            ],
            (v) => _changeRoom(space.copy(mats: {...space.mats, object.id: v})),
          ),
        ],
        if (object != null) ...[
          if ([
            CafeItemType.cup,
            CafeItemType.notebook,
            CafeItemType.pencil,
            CafeItemType.vase,
            CafeItemType.plant,
            CafeItemType.table,
            CafeItemType.chair,
            CafeItemType.volume,
            CafeItemType.cloth,
            CafeItemType.stack,
          ].contains(object.type))
            options(
              switch (object.type) {
                CafeItemType.table || CafeItemType.chair => '원목',
                CafeItemType.notebook || CafeItemType.volume => '표지',
                CafeItemType.pencil => '필기구',
                CafeItemType.plant =>
                  object.id.startsWith('garden.tree')
                      ? '잎'
                      : object.id.startsWith('garden.flowers')
                      ? '꽃'
                      : '화분',
                CafeItemType.cloth => '천',
                _ => '색',
              },
              space.finish(
                object.id,
                fallback: object.type == CafeItemType.cup
                    ? space.mug
                    : object.type == CafeItemType.plant &&
                          object.id.startsWith('plant.')
                    ? space.pot
                    : object.defaultFinish,
              ),
              switch (object.type) {
                CafeItemType.table => ['오크', '월넛'],
                CafeItemType.chair => ['월넛', '오크', '먹갈색'],
                CafeItemType.pencil => ['원목', '먹갈색', '올리브'],
                CafeItemType.plant when object.id.startsWith('garden.tree') => [
                  '올리브',
                  '연녹',
                  '회녹',
                ],
                CafeItemType.plant
                    when object.id.startsWith('garden.flowers') =>
                  ['미색', '분홍', '연노랑'],
                CafeItemType.plant => ['토분', '올리브', '미색'],
                CafeItemType.notebook ||
                CafeItemType.volume => ['올리브', '흙빛', '회녹색'],
                _ => ['미색', '흙빛', '올리브'],
              },
              (v) => _changeRoom(space.withFinish(object.id, v)),
            ),
          if (object.id == CafeWorld.windowFloorPlant ||
              object.id == 'desk.window.vase')
            options(
              '식물 종류',
              space.accent(object.id),
              _foliageChoices(object.id),
              (i) => _changeRoom(space.withAccent(object.id, i)),
            ),
          if (object.id != 'desk.window.vase' &&
              object.id != CafeDeskTea.cupId &&
              [
                CafeItemType.cup,
                CafeItemType.vase,
                CafeItemType.chair,
              ].contains(object.type))
            options(
              object.type == CafeItemType.cup
                  ? '담을 차'
                  : object.type == CafeItemType.vase
                  ? '잎의 색'
                  : CafeWorld.isLoungeChair(object.id)
                  ? '천 색'
                  : '방석',
              space.accent(
                object.id,
                fallback: switch (object.id) {
                  CafeWorld.companionChairId => 1,
                  CafeWorld.readingChairId => 0,
                  _ => object.type == CafeItemType.chair ? space.cushion : 0,
                },
              ),
              object.type == CafeItemType.cup
                  ? ['홍차', '커피', '연한 차']
                  : ['올리브', '흙빛', '미색'],
              (v) => _changeRoom(space.withAccent(object.id, v)),
            ),
          if (!CafeWorld.isLoungeChair(object.id) &&
              object.id != CafeDeskTea.cupId &&
              [
                CafeItemType.cup,
                CafeItemType.notebook,
                CafeItemType.vase,
                CafeItemType.chair,
                CafeItemType.volume,
                CafeItemType.lamp,
              ].contains(object.type))
            SwitchListTile(
              key: const ValueKey('room-item-state'),
              contentPadding: EdgeInsets.zero,
              title: Text(switch (object.type) {
                CafeItemType.cup => '잔 채워 두기',
                CafeItemType.notebook => '노트 펼쳐 두기',
                CafeItemType.vase => '가지 꽂아 두기',
                CafeItemType.chair => '방석 놓기',
                CafeItemType.volume => '표지 보이게 두기',
                _ => '불 켜 두기',
              }),
              value: space.state(
                object.id,
                fallback: object.id == 'shared.book'
                    ? space.bookOpen
                    : object.id == 'shared.cup'
                    ? space.cupFull
                    : object.defaultState,
              ),
              onChanged: roomSaving
                  ? null
                  : (v) => _changeRoom(space.withState(object.id, v)),
            ),
          if (object.type == CafeItemType.lamp) ...[
            const Text('이 조명의 밝기'),
            Slider(
              key: const ValueKey('room-item-light'),
              value: itemLightPreview ?? space.lights[object.id] ?? 1,
              min: .2,
              max: 1.25,
              divisions: 7,
              onChanged: roomSaving
                  ? null
                  : (v) => setState(() => itemLightPreview = v),
              onChangeEnd: roomSaving
                  ? null
                  : (v) {
                      itemLightPreview = null;
                      _changeRoom(space.withLight(object.id, v));
                    },
            ),
          ],
          action(
            '이 물건만 처음처럼',
            roomSaving ? null : () => _changeRoom(space.resetItem(object.id)),
            key: 'room-reset-item',
          ),
        ],
        if (object == null) ...[
          const Text('\uC2E4\uB0B4 \uC870\uBA85 \uBC1D\uAE30'),
          Slider(
            key: const ValueKey('room-brightness'),
            value: brightnessPreview ?? space.brightness,
            min: .8,
            max: 1.25,
            divisions: 9,
            onChanged: roomSaving
                ? null
                : (v) => setState(() => brightnessPreview = v),
            onChangeEnd: roomSaving
                ? null
                : (v) {
                    brightnessPreview = null;
                    _changeRoom(space.copy(brightness: v));
                  },
          ),
          options(
            '\uBE5B\uC758 \uC628\uAE30',
            (space.warmth * 2).round(),
            [
              '\uBD80\uB4DC\uB7EC\uC6B4 \uBC31\uC0C9',
              '\uB530\uB73B\uD558\uAC8C',
              '\uB354 \uB530\uB73B\uD558\uAC8C',
            ],
            (v) => _changeRoom(space.copy(warmth: v / 2)),
          ),
        ],
        if (view.inCourtyard && object == null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('\uB730\uC758 \uCC3B\uC794 \uCC44\uC6B0\uAE30'),
            value: space.gardenTea,
            onChanged: roomSaving
                ? null
                : (v) => _changeRoom(space.withState('garden.cup', v)),
          ),
      ],
    ];
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: height,
      child: Material(
        key: const ValueKey('room-decoration-dock'),
        color: const Color(0xfff4eddf),
        child: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SizedBox(
                width: PaperLayout.contentWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            object?.label ?? '공간 조명',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: brandInk),
                          ),
                        ),
                        if (placing)
                          action(
                            '위치 선택 취소',
                            () => setState(() => placing = false),
                          )
                        else if (object != null) ...[
                          Flexible(
                            child: action(
                              _previewDecoration ? '공간 보기' : '가까이 보기',
                              roomSaving
                                  ? null
                                  : () => setState(
                                      () => _previewDecoration =
                                          !_previewDecoration,
                                    ),
                              key: 'room-inspect',
                            ),
                          ),
                          IconButton(
                            key: const ValueKey('room-find-object'),
                            tooltip: '물건 찾기',
                            onPressed: roomSaving ? null : _chooseRoomObject,
                            icon: const Icon(Icons.format_list_bulleted),
                          ),
                        ] else
                          action(
                            '물건 찾기',
                            roomSaving ? null : _chooseRoomObject,
                            key: 'room-find-object',
                          ),
                      ],
                    ),
                    if (movable && !placing)
                      Row(
                        children: [
                          for (final (label, placement) in [
                            ('모양', false),
                            ('배치', true),
                          ])
                            Semantics(
                              selected: _showPlacement == placement,
                              child: TextButton(
                                key: ValueKey(
                                  placement
                                      ? 'room-placement'
                                      : 'room-appearance',
                                ),
                                style: TextButton.styleFrom(
                                  backgroundColor: _showPlacement == placement
                                      ? const Color(0xffe4d9c8)
                                      : null,
                                ),
                                onPressed: roomSaving
                                    ? null
                                    : () => setState(
                                        () => _showPlacement = placement,
                                      ),
                                child: Text(label),
                              ),
                            ),
                        ],
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        key: ValueKey((object?.id, placing, adjustingPosition)),
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: body,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Row(
                      children: [
                        IconButton(
                          key: const ValueKey('room-undo'),
                          tooltip: '마지막 변경 되돌리기',
                          icon: const Icon(Icons.undo),
                          onPressed: roomSaving || _previousDecoration == null
                              ? null
                              : () => _changeRoom(
                                  _previousDecoration!,
                                  remember: false,
                                ),
                        ),
                        const Spacer(),
                        Flexible(
                          flex: 3,
                          child: action(
                            '변경 취소',
                            roomSaving ? null : _discardRoom,
                            key: 'room-cancel',
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          flex: 2,
                          child: FilledButton(
                            key: const ValueKey('room-finish'),
                            onPressed: roomSaving ? null : _finishRoom,
                            child: Text(roomSaving ? '저장 중' : '저장'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  CafeTarget? pending;
  int pendingRequest = 0;
  bool dialogOpen = false;

  @override
  void didUpdateWidget(CafeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_view == null) return;
    _refreshDeskInk();
    if (widget.deskBookmark != oldWidget.deskBookmark) {
      view.changeDeskBookmark(widget.deskBookmark);
    }
    if (widget.preparedOriginal != oldWidget.preparedOriginal &&
        widget.preparedOriginal?.text != _deskSentence?.text) {
      _deskSentence = null;
      _showPreparedDeskSource = false;
    }
    if (oldWidget.saveFailed && !widget.saveFailed) {
      error = null;
      final sentence = retrySentence;
      if (sentence != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !opening && !ritualOpening) {
            unawaited(_startSentence(sentence));
          }
        });
      }
    }
  }

  // Keep camera and object animation frames local to CafeScene.
  Object? _shownRoomState;
  Object _roomState(bool pondNearby) => (
    view.world,
    view.seat,
    view.resting,
    view.meditating,
    view.travelling,
    view.strolling,
    view.barefoot,
    view.activeChairId,
    view.heldId,
    view.heldBookOpen,
    view.contextId,
    view.using,
    showIntro,
    _dailySeat,
    pondNearby,
  );

  bool get _nearPond {
    if (!view.inCourtyard ||
        view.travelling ||
        view.walkSpeed >= .01 ||
        view.seat != null ||
        view.resting) {
      return false;
    }
    final offset =
        view.camera.position - view.world.targetApproach(CafeTarget.pond);
    return offset.x * offset.x + offset.z * offset.z < .85 * .85;
  }

  void _viewChanged() {
    if (!mounted) return;
    _scheduleTeaReady();
    final pondNearby = _nearPond;
    if (!_canPlayYard) {
      _audibleCupPlacement = false;
      _yardAudio.stop();
    } else {
      final frame = view.useFrame;
      if (_audibleCupPlacement &&
          frame != null &&
          frame.kind == CafeUseKind.putDown &&
          cafePropLift(frame) == 0) {
        _audibleCupPlacement = false;
        _yardAudio.play(CafeYardCue.cup);
      }
      if (!pondNearby) {
        _yardAudio.stop(only: CafeYardCue.pond, fadePond: true);
      }
      if (!view.strolling) _yardAudio.stop(only: CafeYardCue.step);
      if (_lastYardFootfall != view.yardFootfall) {
        _yardAudio.play(CafeYardCue.step, barefoot: view.barefoot);
      }
    }
    _lastYardFootfall = view.yardFootfall;
    if (!roomLoading) showIntro = false;
    if (_dailySeat != null && _dailySeat != view.seat) _dailySeat = null;
    if (lastCourtyard != view.inCourtyard) {
      lastCourtyard = view.inCourtyard;
      calmHint = null;
    }
    if (pending != null && pendingRequest != view.request) pending = null;
    final state = _roomState(pondNearby);
    if (state != _shownRoomState) {
      _shownRoomState = state;
      setState(() {});
    }
    if (_visitStore != null && !view.using && !_backgrounded) {
      final pose = (
        view.camera,
        view.bodyYaw,
        view.inCourtyard,
        view.seat,
        view.activeChairId,
        view.restingTarget,
        view.barefoot,
        view.strolling,
      );
      if (pose != _visitPose) {
        _visitPose = pose;
        if (!view.inCourtyard) _pausedTrail = null;
        _queueVisit();
      }
    }
    if (!view.travelling && pending != null) {
      final target = pending!, request = pendingRequest;
      pending = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            view.request != request ||
            ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
        if (target == CafeTarget.bookshelf) _chooseBook(openNotebook: true);
        if (target == CafeTarget.recommendations) _recommendations();
        if (target == CafeTarget.brew) unawaited(_openTeaCounter());
      });
    }
  }

  void _prepareYardTarget(Object target) {
    if (target == CafeTarget.bell) _yardAudio.prepare(CafeYardCue.bell);
    if (target == CafeTarget.trail) _yardAudio.prepare(CafeYardCue.step);
  }

  void _activate(CafeTarget target, {bool viaWalkways = false}) {
    if (view.using) return;
    if (view.heldId != null) {
      unawaited(
        _putDown().then((ok) {
          if (ok && mounted) _activate(target, viaWalkways: viaWalkways);
        }),
      );
      return;
    }
    view.inspect(null);
    if (opening ||
        widget.saveFailed ||
        dialogOpen ||
        view.travelling ||
        roomLoading ||
        roomSaving ||
        editing) {
      return;
    }
    _prepareYardTarget(target);
    if (target == CafeTarget.trail) {
      pending = null;
      if (view.startStroll(
        fromWaypoint: _pausedTrail,
        viaWalkways: viaWalkways,
      )) {
        setState(() {
          _pausedTrail = null;
          if (target == CafeTarget.brew &&
              view.seat == null &&
              !view.resting &&
              (view.camera.position - view.world.targetApproach(target))
                      .length <
                  .55) {
            unawaited(_openTeaCounter());
            return;
          }
          calmHint = null;
        });
      } else {
        setState(() => calmHint = '빈 바닥을 눌러 길 가까이로 와 주세요.');
      }
      return;
    }
    if (target == CafeTarget.barefoot ||
        target == CafeTarget.bell ||
        target == CafeTarget.tea) {
      pending = null;
      final distance =
          (view.camera.position - view.world.targetAnchor(target)).length;
      if (viaWalkways) {
        unawaited(_followGuideToYardAction(target));
      } else if (distance < 2.0) {
        _carryOutYardAction(target);
      } else if (view.visit(target)) {
        setState(
          () => calmHint = target == CafeTarget.barefoot
              ? '벤치에 도착하면 한 번 더 눌러 주세요.'
              : '가까이 가면 한 번 더 눌러 주세요.',
        );
      }
      return;
    }
    calmHint = null;
    if (target == CafeTarget.stationery) {
      if (widget.onChooseDeskPen != null) {
        unawaited(_choosePenAtDesk(viaWalkways: viaWalkways));
      } else {
        widget.onTools?.call(bookId);
      }
      return;
    }
    if (target == CafeTarget.shared && view.seat == CafeSeat.shared) {
      unawaited(_recommendations());
      return;
    }
    if (target.seat == view.seat && target.seat != null) {
      _write();
      return;
    }
    pending = target.seat == null ? target : null;
    pendingRequest = view.request + 1;
    if (!view.visit(target, viaWalkways: viaWalkways)) {
      pending = null;
      setState(() => error = '그곳까지 걸어갈 수 없어요. 가까운 빈 바닥을 눌러 주세요.');
    } else {
      setState(() => error = null);
    }
  }

  Future<void> _followGuideToYardAction(CafeTarget target) async {
    final route = ModalRoute.of(context);
    final moved =
        view.resting ||
        view.seat != null ||
        (view.camera.position - view.world.targetApproach(target)).length > .18;
    if (moved) {
      if (!view.visit(target, viaWalkways: true)) {
        setState(() => error = '그곳까지 걸어갈 수 없어요. 가까운 빈 바닥을 눌러 주세요.');
        return;
      }
      final request = view.request;
      if (!await view.travelFinished ||
          !mounted ||
          route?.isCurrent != true ||
          view.request != request ||
          view.using ||
          widget.saveFailed) {
        return;
      }
    }
    setState(() => error = null);
    _carryOutYardAction(target);
  }

  void _carryOutYardAction(CafeTarget target) {
    switch (target) {
      case CafeTarget.barefoot:
        view.toggleBarefoot();
        setState(
          () => calmHint = view.barefoot
              ? '신발을 벗었어요. 황토길을 눌러 걸어요.'
              : '신발을 신었어요. 편하게 둘러보세요.',
        );
      case CafeTarget.bell:
        view.ring();
        if (_canPlayYard) _yardAudio.play(CafeYardCue.bell);
        setState(() => calmHint = '종이 천천히 흔들려요.');
      case CafeTarget.tea:
        unawaited(_refill('garden.cup'));
      default:
        return;
    }
  }

  Future<void> _reloadWritingSettings() async {
    final store = widget.spaceStore;
    if (store == null || !mounted) return;
    final latest = await store.load();
    if (!mounted) return;
    final selected =
        widget.books.any((book) => book.id == latest.selectedBookId)
        ? latest.selectedBookId
        : null;
    final enabled = latest.focusMusicEnabled;
    final library = widget.notebookLibrary;
    final selectedBook = library?.library.visibleBooks
        .where((b) => b.id == selected)
        .firstOrNull;
    final preset = library?.styleFor(selectedBook).penPreset;
    final pen =
        CafeDeskPen.values
            .where((p) => p.writingPreset == preset)
            .firstOrNull ??
        latest.deskPen;
    if (selected == bookId &&
        enabled == view.space.focusMusicEnabled &&
        pen == view.space.deskPen &&
        latest.hasNotebookChoice == view.space.hasNotebookChoice) {
      return;
    }
    CafeSpace updated(CafeSpace value) => value
        .copy(
          selectedBookId: selected,
          clearBook: selected == null,
          hasNotebookChoice: latest.hasNotebookChoice,
          focusMusicEnabled: enabled,
        )
        .withDeskPen(pen);
    view.applySpace(updated(view.space), validate: false, preserveCamera: true);
    savedRoom = updated(savedRoom);
    setState(() => bookId = selected);
    _refreshDeskInk();
  }

  Future<void> _write({CafeSeat? notebookSeat}) async {
    final roomRoute = ModalRoute.of(context);
    if (roomRoute?.isCurrent != true ||
        !await _putDown() ||
        !mounted ||
        roomRoute?.isCurrent != true) {
      return;
    }
    final seat = view.seat ?? notebookSeat;
    if (opening || widget.saveFailed || seat == null) return;
    final chosen = view.seat == null ? null : _sentenceToWrite;
    if (chosen != null) {
      await _startSentence(chosen);
      return;
    }
    setState(() {
      opening = true;
      error = null;
    });
    try {
      if (view.space.home.seat == null) {
        view.applySpace(
          view.space.copy(
            home: view.space.home.copy(
              seat: seat.name,
              chair: view.activeChairId,
            ),
          ),
          validate: false,
        );
      }
      if (roomDirty && !await _saveRoom()) return;
      final opened = await widget.onWrite(seat, bookId);
      if (opened) await _reloadWritingSettings();
      if (mounted && !opened) setState(() => error = '글을 열지 못했어요. 다시 눌러 주세요.');
    } catch (_) {
      if (mounted) setState(() => error = '글을 열지 못했어요. 다시 눌러 주세요.');
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  Future<void> _openDiary() async {
    final open = widget.onOpenCalendar;
    final route = ModalRoute.of(context);
    if (open == null ||
        dialogOpen ||
        opening ||
        route?.isCurrent != true ||
        !await _putDown() ||
        !mounted ||
        dialogOpen ||
        route?.isCurrent != true) {
      return;
    }
    setState(() => dialogOpen = true);
    try {
      await open(context);
      if (mounted && route?.isCurrent == true) await _reloadWritingSettings();
    } finally {
      if (mounted) setState(() => dialogOpen = false);
    }
  }

  Future<bool> _chooseBook({bool openNotebook = false}) async {
    if (dialogOpen ||
        opening ||
        roomLoading ||
        roomSaving ||
        roomLoadFailed ||
        widget.saveFailed) {
      return false;
    }
    if (roomDirty && !await _saveRoom()) return false;
    if (!mounted || !await _putDown() || !mounted) return false;
    setState(() => dialogOpen = true);
    try {
      final selected = await chooseCafeNotebook(
        context,
        books: widget.books,
        selectedId: bookId,
        library: widget.notebookLibrary,
        coverIndexFor:
            widget.coverIndexFor ??
            (book) =>
                book?.coverIndex ??
                (book == null ? 0 : widget.books.indexOf(book) % 3),
      );
      if (!mounted ||
          selected == null ||
          !(widget.notebookLibrary?.library.visibleBooks ?? widget.books).any(
            (book) => book.id == selected,
          )) {
        return false;
      }
      if (selected != bookId || !view.space.hasNotebookChoice) {
        view.applySpace(
          view.space.withNotebook(selected),
          validate: false,
          preserveCamera: true,
        );
        if (!await _saveRoom() || !mounted) return false;
        widget.onNotebookChanged?.call(bookId);
      }
      if (openNotebook) await _write(notebookSeat: _favoriteWritingSeat);
      return true;
    } finally {
      if (mounted) setState(() => dialogOpen = false);
    }
  }

  Future<void> _openTeaCounter() => _chooseTea(fromShelf: true);

  Future<void> _chooseTea({bool fromShelf = false}) async {
    final roomRoute = ModalRoute.of(context);
    if (!_deskReady || dialogOpen || roomRoute?.isCurrent != true) return;
    final teaAtDesk = view.space.deskTea;
    final route = paperPanelRoute<CafeTea>(
      (_) => CafeTeaCounter(
        initial: teaAtDesk.leaves ?? teaAtDesk.cupTea,
        atDesk: !fromShelf,
        hasBrewedTea: teaAtDesk.remaining > 0,
        teaSetIndex: view.space.teaSetIndex,
      ),
    );
    setState(() {
      dialogOpen = true;
      _readingAtCafe = true;
      calmHint = null;
    });
    CafeTea? tea;
    try {
      tea = await Navigator.of(context).push(route);
      await route.completed;
    } finally {
      if (mounted) {
        setState(() {
          dialogOpen = false;
          _readingAtCafe = false;
        });
      }
    }
    if (tea == null || !mounted || roomRoute?.isCurrent != true) return;
    final atDesk =
        !fromShelf || await _goToSeat(CafeSeat.window, viaWalkways: true);
    if (!mounted || roomRoute?.isCurrent != true) return;
    if (atDesk) {
      await _prepareTea(view, CafeTeaAction.leaves, tea);
    } else {
      await _storeUse(
        view.space.copy(deskTea: view.space.deskTea.withLeaves(tea)),
      );
    }
  }

  Future<void> _recommendations({
    CafeRecommendedBook? book,
    bool? preferOriginal,
  }) async {
    final roomContext = context;
    final roomRoute = ModalRoute.of(roomContext);
    if (dialogOpen || roomRoute?.isCurrent != true || !await _putDown()) {
      return;
    }
    if (!roomContext.mounted) return;
    if (dialogOpen || roomRoute?.isCurrent != true) return;
    final fromReadingChair = view.seat == CafeSeat.shared;
    view.inspect(null);
    setState(() {
      dialogOpen = true;
      _readingAtCafe = true;
    });
    CafeBookChoice? chosen;
    try {
      if (!roomContext.mounted) return;
      final save = widget.onSavePassage;
      final onSavePassage = save == null
          ? null
          : (String text, String citation) => save(bookId, text, citation);
      final reading = book == null && widget.onBrowseWorks != null
          ? widget.onBrowseWorks!(roomContext, bookId)
          : book == null
          ? showCafeRecommendationShelf(
              roomContext,
              dailyBook: _dailyBook,
              forWindow: fromReadingChair,
              onSavePassage: onSavePassage,
              onReading: _rememberReading,
              shelfLibrary: widget.notebookLibrary,
            )
          : openCafeRecommendedBook(
              roomContext,
              book,
              backLabel: fromReadingChair
                  ? '읽는 자리로 돌아가기'
                  : view.atWindowDesk
                  ? '책상'
                  : '카페로 돌아가기',
              forWindow: fromReadingChair,
              preferOriginal: preferOriginal,
              sharedReader: widget.onBrowseWorks != null,
              onSavePassage: onSavePassage,
              onReading: _rememberReading,
              shelfLibrary: widget.notebookLibrary,
            );
      chosen = await reading;
      if (chosen == null || !mounted || roomRoute?.isCurrent != true) return;
      setState(() {
        _deskSentence = chosen!.sentence;
        _showPreparedDeskSource = true;
        _dailySeat = null;
        calmHint = null;
      });
      _queueVisit();
    } finally {
      if (mounted) {
        setState(() {
          dialogOpen = false;
          _readingAtCafe = false;
        });
      }
    }
    if (!mounted || roomRoute?.isCurrent != true) return;
    if (fromReadingChair &&
        !await _goToSeat(CafeSeat.window, viaWalkways: true)) {
      return;
    }
    if (!mounted || roomRoute?.isCurrent != true) return;
    if (chosen.write) {
      await _startSentence(chosen.sentence, viaWalkways: true);
    } else if (view.seat != null ||
        await _goToSeat(
          _favoriteWritingSeat,
          chair: view.space.home.chair,
          viaWalkways: true,
        )) {
      if (mounted && roomRoute?.isCurrent == true) {
        setState(() => calmHint = '고른 구절을 책상에 펼쳤어요.');
      }
    }
  }

  bool get _canChooseCharacter =>
      !widget.deskOnly &&
      !roomLoading &&
      !roomLoadFailed &&
      !roomSaving &&
      !roomSaveFailed &&
      !editing &&
      !dialogOpen;

  Future<void> _chooseCharacter() async {
    if (!_canChooseCharacter) return;
    setState(() => dialogOpen = true);
    try {
      final route = paperPanelRoute<void>(
        (_) => CafeCharacterPicker(
          current: view.space.character,
          models: view.world.models,
          onSave: (character) => _saveRoom(character: character),
        ),
      );
      await Navigator.of(context).push(route);
      await route.completed;
    } finally {
      if (mounted) setState(() => dialogOpen = false);
    }
  }

  List<CafeGuideAction> _nearbyGuideActions() {
    const windowLamp = 'lamp.desk.window';
    const windowPen = 'desk.window.pen';
    final eye = view.camera.position;
    final held = view.heldId;
    final reachable =
        view.world.objects.values
            .where(
              (object) =>
                  const {
                    CafeItemType.cup,
                    CafeItemType.volume,
                    CafeItemType.pencil,
                    CafeItemType.notebook,
                    CafeItemType.lamp,
                    CafeItemType.plant,
                    CafeItemType.vase,
                    CafeItemType.frame,
                    CafeItemType.stoneStack,
                  }.contains(object.type) &&
                  object.canUseFrom(eye, heldId: held),
            )
            .toList()
          ..sort(
            (a, b) => (a.pivot - eye).length.compareTo((b.pivot - eye).length),
          );
    final ids = reachable.map((object) => object.id).toSet();
    final primary = <CafeGuideAction>[
      if (view.atWindowDesk) ...[
        if (ids.contains(windowLamp))
          CafeGuideAction(
            windowLamp,
            view.space.state(windowLamp) ? '스탠드 끄기' : '스탠드 켜기',
            icon: Icons.lightbulb_outline,
          ),
        if (ids.contains(windowPen) && widget.onChooseDeskPen != null)
          const CafeGuideAction(windowPen, '펜 고르기', icon: Icons.edit_outlined),
        if (ids.contains('desk.window.book'))
          const CafeGuideAction(
            'desk-notebook',
            '쓰는 책 고르기',
            icon: Icons.book_outlined,
          ),
      ],
      if (ids.contains(CafeWorld.stoneStackId))
        CafeGuideAction(
          CafeWorld.stoneStackId,
          view.space.stackedStones == CafeSpace.stoneStackLimit
              ? '완성한 돌탑'
              : '돌탑 쌓기',
          icon: Icons.layers_outlined,
        ),
      if (ids.contains(CafeWorld.stoneLanternId))
        CafeGuideAction(
          CafeWorld.stoneLanternId,
          view.world.objects[CafeWorld.stoneLanternId]!.useLabel(view.space),
          icon: Icons.lightbulb_outline,
        ),
    ];
    final featured = primary.map((action) => action.id).toSet();
    return [
      ...primary,
      for (final object in reachable)
        if (!featured.contains(object.id) &&
            (!view.atWindowDesk || object.id != 'desk.window.cup') &&
            object.id != CafeWorld.dailyBookId)
          CafeGuideAction(
            object.id,
            object.type == CafeItemType.lamp
                ? '${object.label} ${view.space.state(object.id) ? '끄기' : '켜기'}'
                : object.label,
          ),
    ];
  }

  Future<bool> _enterGuideSpace({required bool courtyard}) async {
    if (courtyard == view.inCourtyard) return true;
    final roomRoute = ModalRoute.of(context);
    if (!await _putDown() || !mounted || roomRoute?.isCurrent != true) {
      return false;
    }
    pending = null;
    final crossing = courtyard ? CafeTarget.courtyard : CafeTarget.cafeReturn;
    if (!view.visit(crossing, viaWalkways: true)) {
      setState(() => error = '그곳까지 걸어갈 수 없어요. 가까운 빈 바닥을 눌러 주세요.');
      return false;
    }
    final arrived = await view.travelFinished;
    return arrived && mounted && roomRoute?.isCurrent == true;
  }

  Future<void> _guide() async {
    if (dialogOpen ||
        opening ||
        widget.saveFailed ||
        view.travelling ||
        view.using) {
      return;
    }
    final navigation = PaperNavigationScope.maybeOf(context);
    final roomRoute = ModalRoute.of(context);
    const roomEdit = CafeGuideAction(
      'desk-edit',
      '공간 꾸미기',
      icon: _roomDecorationIcon,
    );
    final settings = [
      const CafeGuideAction('home:arrival', '나의 자리'),
      const CafeGuideAction('home:mood', '공간의 시간'),
      const CafeGuideAction('home:ambience', '빛과 날씨'),
      if (!view.atWindowDesk) roomEdit,
      if (_canChooseCharacter) const CafeGuideAction('character', '캐릭터 고르기'),
    ];
    final route = paperPanelRoute<Object>(
      (_) => CafeGuide(
        inCourtyard: view.inCourtyard,
        barefoot: view.barefoot,
        resumeTrail: _pausedTrail != null,
        nearby: _nearbyGuideActions(),
        onChoose: _prepareYardTarget,
        settings: settings,
        roomAction: view.atWindowDesk && _canEditRoom ? roomEdit : null,
        reading: [
          CafeGuideAction('desk-daily-book', '오늘의 한 권 · ${_dailyBook.title}'),
          if (_recentReading case final visit?)
            if (_recommendedBook(visit.key) case final book?)
              CafeGuideAction('desk-recent-book', '읽던 책 · ${book.title}'),
        ],
        deskActions: [
          const CafeGuideAction('desk-notebook', '쓰는 책 고르기'),
          if (view.atWindowDesk)
            const CafeGuideAction('desk-tea-notes', '차 알아보기'),
          const CafeGuideAction('home:today', '기분별 문장'),
          const CafeGuideAction('home:memory', '내가 남긴 문장'),
          const CafeGuideAction('home:letter', '쓰는 인간의 쪽지'),
          if (view.atWindowDesk && view.space.home.lineBookmark != null)
            const CafeGuideAction('desk-line', '남긴 한 줄의 원문 펼치기'),
          if (view.seat != null && _preparedOriginal != null)
            CafeGuideAction(
              'desk-source',
              view.space.home.lineBookmark == null ? '원문 보기' : '책상 원문 보기',
            ),
          if (widget.onTranscribe != null &&
              _preparedOriginal?.text != _daily.text)
            const CafeGuideAction('desk-today', '오늘의 문장 쓰기'),
          if (view.atWindowDesk) ...[
            if (widget.showWritingReturn && navigation != null)
              const CafeGuideAction('desk-resume', '쓰던 쪽'),
          ],
        ],
      ),
    );
    setState(() {
      dialogOpen = true;
      _readingAtCafe = true;
    });
    Object? target;
    try {
      target = await Navigator.of(context).push(route);
      await route.completed;
    } finally {
      if (mounted) {
        setState(() {
          dialogOpen = false;
          _readingAtCafe = false;
        });
      }
    }
    if (!mounted || roomRoute?.isCurrent != true) return;
    if (target is CafeTarget) {
      if (await _enterGuideSpace(courtyard: target.inCourtyard) && mounted) {
        _activate(target, viaWalkways: true);
      }
      return;
    }
    if (target is! String) return;
    switch (target) {
      case 'character':
        await _chooseCharacter();
      case 'desk-source':
        await _readDeskSource();
      case 'desk-line':
        await _readDeskLine();
      case 'desk-notebook':
        await _chooseBook(openNotebook: true);
      case 'desk-daily-book':
        await _recommendations(book: _dailyBook);
      case 'desk-recent-book':
        if (_recentReading case final visit?) {
          await _resumeRecommendedBook(visit);
        }
      case 'desk-today':
        await _openDailyCard();
      case 'desk-edit':
        await _editRoom();
      case 'desk-resume':
        await navigation?.returnToWriting();
      case 'desk-tea-notes':
        await _chooseTea();
      case 'window-tea':
        if (view.seat != CafeSeat.window &&
            !await _goToSeat(CafeSeat.window, viaWalkways: true)) {
          return;
        }
        if (!mounted ||
            roomRoute?.isCurrent != true ||
            !await _putDown() ||
            !mounted) {
          return;
        }
        if (roomRoute?.isCurrent != true) return;
        view.inspect(null);
        await _handleDeskTeaObject(CafeDeskTea.cupId, viaWalkways: true);
      case CafeWorld.stoneStackId:
        if (await _enterGuideSpace(courtyard: true) && mounted) {
          _activateItem(target, viaWalkways: true);
        }
      default:
        if (target.startsWith('home:')) {
          await _openRitual(target.substring(5), viaWalkways: true);
        } else {
          _activateItem(target, viaWalkways: true);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    PaperNavigationScope.maybeOf(context)?.name(context, '카페');
    PaperNavigationScope.maybeOf(context)?.markCafeReturnDestination(context);
    if (_view == null) {
      return PopScope<void>(
        canPop: false,
        child: PaperPanel(
          child: Column(
            children: [
              PaperPanelHeader(
                '필사 카페',
                backLabel: '카페 나가기',
                onBack: widget.onLeave,
                allowWritingReturn: false,
              ),
              Expanded(
                child: Center(
                  child: Semantics(
                    liveRegion: true,
                    child: const Text('카페 여는 중'),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final compactDesk = view.atWindowDesk && !editing;
    final line = compactDesk ? _deskLine : null;
    final canReadDesk = compactDesk && _showArrival && _deskReady;
    final VoidCallback? readDesk = canReadDesk
        ? !widget.deskOnly && line != null
              ? _readDeskLine
              : _preparedOriginal != null
              ? _readDeskSource
              : null
        : null;
    final VoidCallback? readBookmark =
        canReadDesk && widget.deskOnly && view.space.home.lineBookmark != null
        ? _readDeskLine
        : null;
    final size = MediaQuery.sizeOf(context);
    final narrowDeskMenu = size.width < 360;
    final largeDeskLabels = MediaQuery.textScalerOf(context).scale(14) > 18;
    final dockHeight = editing
        ? math.min(size.height * .51, (size.height * .30).clamp(180.0, 248.0)) +
              MediaQuery.paddingOf(context).bottom
        : 0.0;
    final showStand =
        (view.seat != null || view.resting) && !view.travelling && !view.using;
    final canGuide =
        !editing &&
        !opening &&
        !widget.saveFailed &&
        !view.travelling &&
        !view.using;
    final savedOriginals = view.seat != null && widget.onSavedOriginals != null
        ? TextButton(
            key: const ValueKey('cafe-saved-originals'),
            onPressed: opening || roomLoading || roomSaving
                ? null
                : () => widget.onSavedOriginals!(view.seat!, bookId),
            child: const Text('담은 원문', textAlign: TextAlign.center),
          )
        : null;
    final quickActions = _arrivalActions();
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && editing) unawaited(_requestClose());
      },
      child: ColoredBox(
        color: const Color(0xff392e25),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              bottom: dockHeight,
              child: TickerMode(
                enabled: !dialogOpen,
                child: CafeScene(
                  controller: view,
                  deskOnly: widget.deskOnly,
                  moment: widget.moment,
                  deskSource: compactDesk ? _preparedOriginal : null,
                  deskLine: line,
                  deskWriting: widget.deskWriting,
                  deskAction: compactDesk && _showArrival && !widget.deskOnly
                      ? _preparedWrite(atDesk: true)
                      : null,
                  onReadDeskSource: widget.deskOnly ? null : readDesk,
                  showWritingMarker:
                      widget.preparedOriginal == null &&
                      view.seat != CafeSeat.shared,
                  interactive:
                      !dialogOpen &&
                      !opening &&
                      !widget.saveFailed &&
                      !roomLoading &&
                      !roomSaving,
                  editing: editing,
                  placingId: placing ? selectedObject : null,
                  previewObjectId: _previewDecoration && !placing
                      ? selectedObject
                      : null,
                  onObjectSelected: (id) async {
                    if (view.using ||
                        (widget.deskOnly &&
                            view.world.objects[id]?.isWindowDeskProp != true)) {
                      return;
                    }
                    final object = id == CafeWorld.lineBookmarkId
                        ? view.world.objects[id]!.parent!
                        : view.world.deskPenFor(id) == null
                        ? id
                        : CafeWorld.penTrayId;
                    if (!editing) await _editRoom();
                    if (mounted) _selectDecoration(object);
                  },
                  onWalk: _walk,
                  onPutDown: () {
                    unawaited(_putDown(audible: true));
                  },
                  onObjectPlaced: (point) {
                    if (selectedObject != null) {
                      _changeRoom(view.world.placed(selectedObject!, point));
                    }
                  },
                  onItemActivated: _activateItem,
                  onTargetSelected: _activate,
                  onWrite: _write,
                ),
              ),
            ),
            if (!_readingAtCafe)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: PaperLayout.headerInsets(context, top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (compactDesk)
                          _CafeDeskHeader(
                            deskOnly: widget.deskOnly,
                            onCalendar:
                                !dialogOpen &&
                                    _deskReady &&
                                    widget.onOpenCalendar != null
                                ? _openDiary
                                : null,
                            onCharacter:
                                _canChooseCharacter && _deskReady && !view.using
                                ? _chooseCharacter
                                : null,
                            onTeaSet: !dialogOpen && _deskReady
                                ? () => _chooseDeskAppearance(teaSet: true)
                                : null,
                            onPenHolder: !dialogOpen && _deskReady
                                ? () => _chooseDeskAppearance(teaSet: false)
                                : null,
                            onTryPen:
                                !dialogOpen &&
                                    _deskReady &&
                                    widget.onChooseDeskPen != null
                                ? _tryDeskPen
                                : null,
                            onBack: opening || widget.saveFailed
                                ? null
                                : () => _requestClose(leaving: true),
                            onGuide: canGuide ? _guide : null,
                            onBrowse: showStand && !opening ? _standUp : null,
                            savedOriginals: savedOriginals,
                            readDesk: readDesk,
                            readBookmark: readBookmark,
                            searchWorks:
                                widget.onChooseDeskBook == null ||
                                    !canGuide ||
                                    !_deskReady ||
                                    dialogOpen
                                ? null
                                : () => _chooseDeskItem(book: true),
                            openShelf:
                                !widget.deskOnly &&
                                    widget.onChooseDeskBook == null
                                ? null
                                : TextButton(
                                    key: const ValueKey('cafe-desk-open-shelf'),
                                    onPressed:
                                        canGuide && _deskReady && !dialogOpen
                                        ? widget.deskOnly
                                              ? _recommendations
                                              : () =>
                                                    _chooseDeskItem(book: true)
                                        : null,
                                    style: TextButton.styleFrom(
                                      backgroundColor: panelSelectedColor(
                                        paper,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (!narrowDeskMenu &&
                                            !largeDeskLabels) ...[
                                          const Icon(
                                            Icons.menu_book_outlined,
                                            size: 14,
                                          ),
                                          const SizedBox(width: 4),
                                        ],
                                        Flexible(
                                          child: Text(
                                            widget.deskOnly
                                                ? '책 고르기'
                                                : narrowDeskMenu &&
                                                      largeDeskLabels
                                                ? '카페\n서가'
                                                : '카페 서가',
                                            semanticsLabel: widget.deskOnly
                                                ? '책 고르기'
                                                : '카페 서가',
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                            chooseNotebook: TextButton(
                              key: const ValueKey('cafe-desk-choose-notebook'),
                              onPressed: canGuide && _deskReady
                                  ? () => _chooseBook(openNotebook: true)
                                  : null,
                              child: const Text(
                                '쓰는 책 고르기',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        else ...[
                          PaperMenuSurface(
                            color: _seatMenuPaper,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: PaperHeaderRow(
                                actionExtent:
                                    PaperLayout.minTarget * (editing ? 1 : 2),
                                children: [
                                  IconButton(
                                    tooltip: editing ? '꾸미기에서 뒤로' : '카페 나가기',
                                    key: const ValueKey('paper-back'),
                                    onPressed: opening || widget.saveFailed
                                        ? null
                                        : () =>
                                              _requestClose(leaving: !editing),
                                    icon: Icon(
                                      editing
                                          ? Icons.arrow_back
                                          : Icons.exit_to_app,
                                      color: brandInk,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      editing
                                          ? '공간 꾸미기'
                                          : view.inCourtyard
                                          ? '고요한 뜰'
                                          : '필사 카페',
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: brandInk,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  if (!editing && !view.travelling)
                                    IconButton(
                                      key: const ValueKey('room-edit'),
                                      tooltip: '공간 꾸미기',
                                      onPressed: _canEditRoom
                                          ? _editRoom
                                          : null,
                                      color: brandInk,
                                      icon: const Icon(_roomDecorationIcon),
                                    ),
                                  if (!editing)
                                    IconButton(
                                      tooltip: '공간 안내',
                                      onPressed: canGuide ? _guide : null,
                                      icon: const Icon(
                                        Icons.explore_outlined,
                                        color: brandInk,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (!editing &&
                              !view.travelling &&
                              (savedOriginals != null || showStand)) ...[
                            const SizedBox(height: PaperLayout.actionGap),
                            PaperMenuGroup(
                              key: const ValueKey('cafe-seat-quick-actions'),
                              color: _seatMenuPaper,
                              children: [
                                ?savedOriginals,
                                if (showStand)
                                  TextButton(
                                    key: const ValueKey('cafe-stand'),
                                    onPressed: opening ? null : _standUp,
                                    child: const Text(
                                      '일어나기',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                        if (!editing &&
                            ((!compactDesk && showIntro && view.seat == null) ||
                                opening ||
                                view.travelling ||
                                view.resting))
                          IgnorePointer(
                            child: ColoredBox(
                              color: const Color(0xccfaf5eb),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                child: Text(
                                  opening
                                      ? '글 여는 중'
                                      : view.travelling
                                      ? (view.strolling
                                            ? '황토길을 천천히 걷는 중'
                                            : '걸어가는 중')
                                      : view.resting
                                      ? (view.meditating
                                            ? '명상 자리 · 편하게 숨을 쉬어요.'
                                            : '잠시 머물러도 좋아요.')
                                      : switch (Theme.of(context).platform) {
                                          TargetPlatform.iOS ||
                                          TargetPlatform.android =>
                                            '왼쪽 아래를 밀어 걷고, 오른쪽을 끌어 둘러봐요',
                                          _ => '바닥을 눌러 걷고, 끌어 둘러봐요',
                                        },
                                  style: const TextStyle(
                                    color: Color(0xff62503f),
                                    fontSize: 14,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (view.strolling)
                          TextButton(
                            key: const ValueKey('cafe-stroll-stop'),
                            onPressed: () {
                              pending = null;
                              view.look(0, 0);
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: brandInk,
                              backgroundColor: const Color(0xccfaf5eb),
                            ),
                            child: const Text('산책 멈추기'),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            if (!editing && roomError == null)
              Positioned(
                bottom: 12,
                left: 12,
                right: 12,
                child: SafeArea(
                  top: false,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 300),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (calmHint case final hint?)
                                  IgnorePointer(
                                    child: Card(
                                      margin: const EdgeInsets.only(bottom: 4),
                                      color: const Color(0xeefaf5eb),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        child: Text(
                                          hint,
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      ),
                                    ),
                                  ),
                                if (_nearPond &&
                                    !view.using &&
                                    view.heldId == null)
                                  ValueListenableBuilder<bool>(
                                    valueListenable: _yardAudio.listening,
                                    builder: (context, listening, child) =>
                                        TextButton(
                                          key: const ValueKey(
                                            'cafe-pond-audio',
                                          ),
                                          onPressed: !_canPlayYard
                                              ? null
                                              : listening
                                              ? () => _yardAudio.stop(
                                                  fadePond: true,
                                                )
                                              : () {
                                                  _yardAudio.prepare(
                                                    CafeYardCue.pond,
                                                  );
                                                  _yardAudio.play(
                                                    CafeYardCue.pond,
                                                  );
                                                },
                                          style: TextButton.styleFrom(
                                            foregroundColor: brandInk,
                                            backgroundColor: const Color(
                                              0xeefaf5eb,
                                            ),
                                            minimumSize: const Size(48, 48),
                                          ),
                                          child: Text(
                                            listening ? '물소리 끄기' : '물소리 듣기',
                                          ),
                                        ),
                                  ),
                                if (_showArrival &&
                                    view.inCourtyard &&
                                    view.seat == null &&
                                    !view.resting &&
                                    _pausedTrail != null &&
                                    !_nearPond)
                                  TextButton(
                                    key: const ValueKey('cafe-stroll-resume'),
                                    onPressed: () =>
                                        _activate(CafeTarget.trail),
                                    style: _sceneActionStyle,
                                    child: const Text('산책 이어가기'),
                                  ),
                                if (compactDesk) _deskTeaAction(),
                                _useControls(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (compactDesk && widget.deskOnly && _showArrival) ...[
                        const SizedBox(width: 8),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: size.width * .42,
                          ),
                          child: _preparedWrite(atDesk: true),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            if (quickActions.isNotEmpty && roomError == null)
              Positioned(
                right: 12,
                bottom: 12,
                child: SafeArea(
                  top: false,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: size.width - 24),
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 6,
                      children: quickActions,
                    ),
                  ),
                ),
              ),
            if (editing && roomError != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: dockHeight + 6,
                child: IgnorePointer(
                  child: Semantics(
                    liveRegion: true,
                    child: Card(
                      color: const Color(0xfff4eddf),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          roomError!,
                          key: const ValueKey('room-error'),
                          style: const TextStyle(color: burgundy),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (editing)
              _roomControls(
                dockHeight,
                Size(size.width, size.height - dockHeight),
              ),
            if (!editing && (roomLoading || roomError != null))
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Card(
                  color: const Color(0xfff3eadb),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          roomLoading
                              ? '\uACF5\uAC04 \uBD88\uB7EC\uC624\uB294 \uC911'
                              : roomError!,
                          key: const ValueKey('room-error'),
                        ),
                        if (!roomLoading)
                          TextButton(
                            onPressed: roomLoadFailed
                                ? _startRoomLoad
                                : _saveRoom,
                            child: Text(
                              roomLoadFailed
                                  ? '\uB2E4\uC2DC \uBD88\uB7EC\uC624\uAE30'
                                  : '\uB2E4\uC2DC \uC800\uC7A5',
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            if (widget.saveFailed || error != null)
              Center(
                child: Card(
                  color: const Color(0xfff3eadb),
                  margin: const EdgeInsets.all(24),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            widget.saveFailed
                                ? '글을 저장하지 못했어요.\n앱을 닫기 전에 ‘다시 저장’을 눌러 주세요.'
                                : error!,
                            style: const TextStyle(
                              height: 1.6,
                              color: burgundy,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: widget.saveFailed
                              ? widget.onRetry
                              : () => setState(() {
                                  error = null;
                                  retrySentence = null;
                                }),
                          child: Text(widget.saveFailed ? '다시 저장' : '둘러보기'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CafeDeskHeader extends StatelessWidget {
  const _CafeDeskHeader({
    required this.deskOnly,
    required this.onBack,
    required this.onGuide,
    required this.onBrowse,
    this.onCharacter,
    this.onCalendar,
    this.onTeaSet,
    this.onPenHolder,
    this.onTryPen,
    required this.savedOriginals,
    required this.chooseNotebook,
    required this.searchWorks,
    required this.readDesk,
    required this.readBookmark,
    required this.openShelf,
  });

  final bool deskOnly;
  final VoidCallback? onBack, onGuide, onBrowse, searchWorks, readDesk;
  final VoidCallback? readBookmark;
  final VoidCallback? onTeaSet, onPenHolder, onTryPen, onCharacter, onCalendar;
  final TextButton? savedOriginals, openShelf;
  final TextButton chooseNotebook;

  @override
  Widget build(BuildContext context) => TextButtonTheme(
    data: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: brandInk,
        minimumSize: const Size(PaperLayout.minTarget, PaperLayout.minTarget),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PaperMenuSurface(
          color: _seatMenuPaper,
          child: PaperHeaderRow(
            actionExtent: 2 * PaperLayout.minTarget,
            children: [
              IconButton(
                key: const ValueKey('paper-back'),
                tooltip: '카페 나가기',
                onPressed: onBack,
                icon: const Icon(Icons.exit_to_app, color: brandInk),
              ),
              if (deskOnly)
                PopupMenuButton<VoidCallback>(
                  tooltip: '책상 메뉴',
                  icon: const Icon(Icons.more_horiz, color: brandInk),
                  onSelected: (open) => open(),
                  itemBuilder: (_) => [
                    if (readDesk case final open?)
                      PopupMenuItem(value: open, child: const Text('원문 읽기')),
                    if (readBookmark case final open?)
                      PopupMenuItem(
                        value: open,
                        child: const Text('남긴 한 줄의 원문 펼치기'),
                      ),
                    if (searchWorks case final open?)
                      PopupMenuItem(value: open, child: const Text('작품 검색')),
                    if (savedOriginals?.onPressed case final open?)
                      PopupMenuItem(value: open, child: const Text('담은 원문')),
                    if (chooseNotebook.onPressed case final open?)
                      PopupMenuItem(value: open, child: const Text('쓰는 책 고르기')),
                    if (onCalendar case final open?)
                      PopupMenuItem(value: open, child: const Text('달력')),
                    if (onCharacter case final open?)
                      PopupMenuItem(value: open, child: const Text('캐릭터 고르기')),
                    if (onTeaSet case final open?)
                      PopupMenuItem(value: open, child: const Text('차 세트 고르기')),
                    if (onPenHolder case final open?)
                      PopupMenuItem(value: open, child: const Text('펜통 고르기')),
                    if (onTryPen case final open?)
                      PopupMenuItem(value: open, child: const Text('필기구 시필')),
                  ],
                )
              else
                IconButton(
                  tooltip: '공간 안내',
                  onPressed: onGuide,
                  constraints: const BoxConstraints.tightFor(
                    width: PaperLayout.minTarget,
                    height: PaperLayout.minTarget,
                  ),
                  icon: const Icon(Icons.more_horiz, color: brandInk),
                ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: const Text(
                    '필사 카페',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: brandInk, fontSize: 16),
                  ),
                ),
              ),
              if (deskOnly)
                ?openShelf
              else
                TextButton(
                  key: const ValueKey('cafe-stand'),
                  onPressed: onBrowse,
                  child: const Text('둘러보기', textAlign: TextAlign.center),
                ),
            ],
          ),
        ),
        if (!deskOnly) ...[
          const SizedBox(height: PaperLayout.actionGap),
          PaperMenuGroup(
            key: const ValueKey('cafe-desk-quick-actions'),
            color: _seatMenuPaper,
            children: [?savedOriginals, chooseNotebook, ?openShelf],
          ),
        ],
      ],
    ),
  );
}
