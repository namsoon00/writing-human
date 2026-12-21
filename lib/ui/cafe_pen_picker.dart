import 'dart:async';

import 'package:flutter/material.dart';

import '../cafe/cafe_space.dart';
import '../cafe/cafe_view_controller.dart';
import '../cafe/cafe_world.dart';
import 'cafe_desk.dart';
import 'cafe_scene.dart';
import 'paper.dart';
import 'paper_panel.dart';

/// The selected pen is lifted out of the same physical holder. Trying it
/// is local to this view until the visitor places it on the writing desk.
class CafePenPicker extends StatefulWidget {
  const CafePenPicker({super.key, required this.atDesk, this.moment});

  final CafeViewController atDesk;
  final DateTime? moment;

  @override
  State<CafePenPicker> createState() => _CafePenPickerState();
}

class _CafePenPickerState extends State<CafePenPicker> {
  late final CafeViewController _view = CafeViewController(
    seat: widget.atDesk.seat,
    focusWindowDesk: true,
    writingDesk: true,
    selectingDeskPen: true,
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

  CafeDeskPen? _selected;
  bool _busy = false;

  Future<void> _lift(String id, CafeDeskPen pen) async {
    setState(() => _busy = true);
    final lifted = await _view.performUse(id, CafeUseKind.pickUp);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (lifted) _selected = pen;
    });
  }

  Future<void> _replace() async {
    final id = _view.heldId;
    if (_busy || id == null) return;
    setState(() => _busy = true);
    final replaced = await _view.performUse(id, CafeUseKind.putDown);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (replaced) _selected = null;
    });
  }

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: ColoredBox(
      color: const Color(0xff392e25),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CafeScene(
            key: const ValueKey('cafe-3d-pen-choice'),
            controller: _view,
            deskOnly: true,
            interactive: !_busy && _selected == null,
            moment: widget.moment,
            showWritingMarker: false,
            onItemActivated: (id) {
              final pen = _view.world.deskPenFor(id);
              if (pen == null ||
                  _busy ||
                  _selected != null ||
                  ModalRoute.isCurrentOf(context) != true) {
                return false;
              }
              unawaited(_lift(id, pen));
              return true;
            },
          ),
          Positioned(
            top: 0,
            left: 12,
            right: 12,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: PaperMenuSurface(
                  color: const Color(0xeefaf5eb),
                  child: PaperPanelHeader(
                    '필기구 고르기',
                    backLabel: '카페 책상으로',
                    canClose: !_busy,
                    allowWritingReturn: false,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PaperMenuSurface(
                  color: const Color(0xfafaf5eb),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .48,
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: switch (_selected) {
                        final pen? => Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              pen.label,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 5),
                            CafePenSample(
                              key: ValueKey(pen),
                              pen: pen,
                              ink: penColors[widget.atDesk.world.deskInk],
                            ),
                            const SizedBox(height: 5),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                TextButton(
                                  onPressed: _busy ? null : _replace,
                                  child: const Text('다른 펜 고르기'),
                                ),
                                FilledButton(
                                  key: const ValueKey('cafe-pen-take-to-desk'),
                                  onPressed: _busy
                                      ? null
                                      : () => Navigator.of(context).pop(pen),
                                  child: const Text('책상에 놓기'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        null => Text(
                          _busy ? '펜을 꺼내는 중' : '펜통에 꽂힌 펜을 눌러 보세요.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: brandInk),
                        ),
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
