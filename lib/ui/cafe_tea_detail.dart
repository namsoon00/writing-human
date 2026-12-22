import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../cafe/cafe_tea.dart';
import '../cafe/cafe_view_controller.dart';
import 'cafe_scene.dart';
import 'cafe_tea.dart';
import 'paper.dart';
import 'paper_panel.dart';

enum CafeTeaAction { leaves, water, pour, sip, emptyCup, emptyPot }

/// One tea session, seen close up. Each completed action saves back to the
/// same desk before the next action becomes available.
class CafeTeaDetail extends StatefulWidget {
  const CafeTeaDetail({
    super.key,
    required this.atDesk,
    required this.onAction,
    required this.onRetry,
    required this.saveFailed,
    this.fromCup = false,
    this.moment,
  });

  final CafeViewController atDesk;
  final Future<bool> Function(CafeViewController, CafeTeaAction, CafeTea?)
  onAction;
  final Future<bool> Function() onRetry;
  final bool Function() saveFailed;
  final bool fromCup;
  final DateTime? moment;

  @override
  State<CafeTeaDetail> createState() => _CafeTeaDetailState();
}

class _CafeTeaDetailState extends State<CafeTeaDetail> {
  late final CafeViewController _view = CafeViewController(
    seat: widget.atDesk.seat,
    focusWindowDesk: true,
    writingDesk: true,
    preparingDeskTea: true,
    deskBookmark: widget.atDesk.deskBookmark,
    reducedDetail: widget.atDesk.reducedDetail,
    deskInk: widget.atDesk.world.deskInk,
    deskCover: widget.atDesk.deskCover,
    deskPaper: widget.atDesk.deskPaper,
    space: widget.atDesk.space,
    season: widget.atDesk.world.season,
    dailyBookIndex: widget.atDesk.world.dailyBookIndex,
    recentBookIndex: widget.atDesk.recentBookIndex,
  )..useModels(widget.atDesk.world.models);

  bool _busy = false, _saveFailed = false, _selectingLeaves = false;
  bool _resting = false;
  CafeTeaAction? _activeAction;
  CafeTea? _pendingLeaves;
  late bool _showCupTea = widget.fromCup;
  Timer? _readyTimer;

  @override
  void initState() {
    super.initState();
    _scheduleReady();
  }

  void _scheduleReady() {
    _readyTimer?.cancel();
    final readyAt = _view.space.deskTea.readyAt;
    final delay = readyAt?.difference(DateTime.now());
    if (delay != null && delay > Duration.zero) {
      _readyTimer = Timer(
        delay < const Duration(seconds: 1)
            ? delay + const Duration(milliseconds: 1)
            : const Duration(seconds: 1),
        () {
          if (!mounted) return;
          setState(() {});
          _scheduleReady();
        },
      );
    }
  }

  @override
  void dispose() {
    _readyTimer?.cancel();
    _view.dispose();
    super.dispose();
  }

  Future<bool> _action(CafeTeaAction action, [CafeTea? tea]) async {
    if (_busy || _saveFailed) return false;
    setState(() {
      _busy = true;
      _activeAction = action;
      _pendingLeaves = action == CafeTeaAction.leaves ? tea : null;
    });
    final saved = await widget.onAction(_view, action, tea);
    if (!mounted) return false;
    setState(() {
      _busy = false;
      _activeAction = null;
      _pendingLeaves = null;
      _saveFailed = !saved && widget.saveFailed();
      if (action == CafeTeaAction.sip || action == CafeTeaAction.pour) {
        _showCupTea = true;
      } else if (action == CafeTeaAction.leaves ||
          action == CafeTeaAction.water ||
          action == CafeTeaAction.emptyCup) {
        _showCupTea = false;
      }
    });
    _scheduleReady();
    return saved;
  }

  Future<void> _selectLeaves() async {
    if (_busy || _saveFailed || _selectingLeaves) return;
    setState(() => _selectingLeaves = true);
    final tea = _view.space.deskTea;
    final route = paperPanelRoute<CafeTea>(
      (_) => CafeTeaCounter(
        initial: tea.leaves ?? tea.cupTea,
        hasBrewedTea: tea.remaining > 0,
        teaSetIndex: _view.space.teaSetIndex,
        backLabel: '차 우리기로 돌아가기',
        previewView: _view,
        moment: widget.moment,
      ),
    );
    final chosen = await Navigator.of(context).push(route);
    await route.completed;
    if (!mounted) return;
    setState(() => _selectingLeaves = false);
    if (chosen == null) return;
    if (_view.space.deskTea.remaining > 0 &&
        !await _action(CafeTeaAction.emptyPot)) {
      return;
    }
    if (mounted) await _action(CafeTeaAction.leaves, chosen);
  }

  Future<void> _retry() async {
    setState(() => _busy = true);
    final saved = await widget.onRetry();
    if (mounted) {
      setState(() {
        _busy = false;
        _saveFailed = !saved;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final space = _view.space;
    final tea = space.deskTea;
    final amount = space.amount(CafeDeskTea.cupId, fallback: 0);
    final now = DateTime.now();
    final steeping = tea.steeping(now);
    final shown =
        _pendingLeaves ??
        (_showCupTea ? tea.cupTea : tea.leaves) ??
        tea.leaves ??
        tea.cupTea ??
        CafeTea.saejak;
    final canPour =
        tea.canPour(now) &&
        amount < CafeDeskTea.cupCapacity &&
        (amount == 0 || tea.cupTea == tea.leaves);
    final (label, action) = switch ((amount > 0, canPour, tea.leaves != null)) {
      (true, _, _) => ('한 모금 마시기', () => _action(CafeTeaAction.sip)),
      (_, true, _) => ('잔에 차 따르기', () => _action(CafeTeaAction.pour)),
      (_, _, true) => ('다관에 물 붓기', () => _action(CafeTeaAction.water)),
      _ => ('찻잎 고르기', _selectLeaves),
    };
    final stage = _busy
        ? switch (_activeAction) {
            CafeTeaAction.leaves => '찻잎 담는 중',
            CafeTeaAction.water => '다관에 물 붓는 중',
            CafeTeaAction.pour => '잔에 차 따르는 중',
            CafeTeaAction.sip => '차를 마시는 중',
            CafeTeaAction.emptyCup => '잔 비우는 중',
            CafeTeaAction.emptyPot => '다관 비우는 중',
            null => '저장 중',
          }
        : steeping
        ? '차 우리는 중'
        : amount > 0
        ? '${tea.cupTea?.label ?? '차'} · $amount모금'
        : tea.remaining > 0
        ? '차가 우러났어요. 잔에 따라 보세요.'
        : tea.leaves != null
        ? '찻잎을 담았어요. 물을 부어 보세요.'
        : '찻잎부터 골라 볼까요?';
    final enabled = !_busy && !_saveFailed && !_selectingLeaves;
    bool activateTeaObject(String id) {
      if (!enabled) return false;
      if (id == CafeDeskTea.leafDishId ||
          (id == CafeDeskTea.potId && tea.leaves == null)) {
        unawaited(_selectLeaves());
      } else if (id == CafeDeskTea.kettleId && tea.canAddWater(now)) {
        unawaited(_action(CafeTeaAction.water));
      } else if (id == CafeDeskTea.cupId && amount > 0) {
        unawaited(_action(CafeTeaAction.sip));
      } else if ((id == CafeDeskTea.potId || id == CafeDeskTea.cupId) &&
          canPour) {
        unawaited(_action(CafeTeaAction.pour));
      } else if (id == CafeDeskTea.wasteId &&
          (amount > 0 || tea.remaining > 0)) {
        unawaited(
          _action(amount > 0 ? CafeTeaAction.emptyCup : CafeTeaAction.emptyPot),
        );
      } else if (id == CafeDeskTea.potId && tea.canAddWater(now)) {
        unawaited(_action(CafeTeaAction.water));
      } else {
        return false;
      }
      return true;
    }

    final remainingSeconds = steeping
        ? math.max(
            1,
            (tea.readyAt!.difference(now).inMilliseconds / 1000).ceil(),
          )
        : 0;
    if (_resting) {
      return PaperPanel(
        header: const PaperPanelHeader(
          '잠시 쉬기',
          backLabel: '카페 책상으로',
          allowWritingReturn: false,
        ),
        child: CafeScene(
          key: const ValueKey('cafe-tea-rest'),
          controller: widget.atDesk,
          deskOnly: true,
          interactive: false,
          showWritingMarker: false,
          moment: widget.moment,
          teaRest: true,
        ),
      );
    }
    return PopScope(
      canPop: enabled,
      child: PaperPanel(
        header: PaperPanelHeader(
          switch (_activeAction) {
            CafeTeaAction.leaves => '찻잎 담기',
            CafeTeaAction.water => '물 붓기',
            CafeTeaAction.pour => '잔에 따르기',
            CafeTeaAction.sip => '차 마시기',
            _ => '차 우리기',
          },
          backLabel: '카페 책상으로',
          canClose: enabled,
          allowWritingReturn: false,
          action: (
            label: '차 정보',
            icon: Icons.info_outline,
            key: const ValueKey('cafe-tea-info'),
            onPressed: enabled
                ? () => showCafeTeaInfo(
                    context,
                    shown,
                    teaSetIndex: space.teaSetIndex,
                  )
                : null,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, bounds) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRect(
                  child: CafeScene(
                    key: const ValueKey('cafe-tea-closeup'),
                    controller: _view,
                    deskOnly: true,
                    interactive: enabled,
                    onItemActivated: activateTeaObject,
                    showWritingMarker: false,
                    moment: widget.moment,
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.min(152.0, bounds.maxHeight * .50),
                  maxHeight: bounds.maxHeight * .50,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!_busy && !_saveFailed && (amount == 0 || steeping))
                        Text(
                          tea.leaves == null && tea.cupTea == null
                              ? '추천 차 · ${shown.label}'
                              : shown.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: brandInk,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          stage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: muted),
                        ),
                      ),
                      if (!_busy &&
                          tea.cupTea != null &&
                          tea.leaves != null &&
                          tea.cupTea != tea.leaves)
                        Text(
                          '잔에는 ${tea.cupTea!.label}, 다관에는 ${tea.leaves!.label}가 있어요.',
                          style: const TextStyle(color: muted),
                          textAlign: TextAlign.center,
                        ),
                      if (steeping)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: tea.infusionProgress(now),
                                  minHeight: 3,
                                  backgroundColor: line,
                                  color: shown.color,
                                  semanticsLabel: '차 우리는 시간',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '$remainingSeconds초',
                                style: const TextStyle(color: muted),
                              ),
                            ],
                          ),
                        ),
                      if (_saveFailed) ...[
                        const Text(
                          '차 상태를 저장하지 못했어요. 다시 저장을 눌러 주세요.',
                          textAlign: TextAlign.center,
                        ),
                        FilledButton(
                          onPressed: _busy ? null : _retry,
                          child: const Text('다시 저장'),
                        ),
                      ] else if (!_busy) ...[
                        if (!steeping || amount > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: FilledButton(
                              key: const ValueKey('cafe-tea-detail-action'),
                              onPressed: enabled ? action : null,
                              child: Text(label),
                            ),
                          ),
                        if (tea.leaves != null || amount > 0)
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (amount > 0 || steeping)
                                TextButton(
                                  onPressed: enabled
                                      ? () => setState(() => _resting = true)
                                      : null,
                                  child: const Text('잠시 쉬기'),
                                ),
                              if (amount > 0 || steeping)
                                TextButton(
                                  key: const ValueKey(
                                    'cafe-tea-return-to-writing',
                                  ),
                                  onPressed: enabled
                                      ? () => Navigator.of(context).pop(true)
                                      : null,
                                  child: const Text('필사하기'),
                                ),
                              PopupMenuButton<CafeTeaAction>(
                                key: const ValueKey('cafe-tea-tools'),
                                tooltip: '차 도구',
                                icon: const Icon(
                                  Icons.more_horiz,
                                  color: brandInk,
                                ),
                                enabled: enabled,
                                itemBuilder: (_) => [
                                  if (amount > 0 && tea.canAddWater(now))
                                    const PopupMenuItem(
                                      value: CafeTeaAction.water,
                                      child: Text('다관에 물 붓기'),
                                    ),
                                  if (amount > 0 && canPour)
                                    const PopupMenuItem(
                                      value: CafeTeaAction.pour,
                                      child: Text('잔에 차 따르기'),
                                    ),
                                  if (amount > 0 || tea.remaining > 0)
                                    PopupMenuItem(
                                      value: amount > 0
                                          ? CafeTeaAction.emptyCup
                                          : CafeTeaAction.emptyPot,
                                      child: Text(
                                        amount > 0 ? '잔 비우기' : '다관 비우기',
                                      ),
                                    ),
                                  const PopupMenuItem(
                                    value: CafeTeaAction.leaves,
                                    child: Text('찻잎 바꾸기'),
                                  ),
                                ],
                                onSelected: (selected) {
                                  if (selected == CafeTeaAction.leaves) {
                                    unawaited(_selectLeaves());
                                  } else {
                                    unawaited(_action(selected));
                                  }
                                },
                              ),
                            ],
                          ),
                      ],
                    ],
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
