import 'package:flutter/material.dart';

import '../cafe/cafe_view_controller.dart';
import 'cafe_scene.dart';
import 'paper_panel.dart';

/// Allows the visitor to choose a pen on a close view of the same 3D desk.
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
  );

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff392e25),
    child: Stack(
      fit: StackFit.expand,
      children: [
        CafeScene(
          key: const ValueKey('cafe-3d-pen-choice'),
          controller: _view,
          deskOnly: true,
          moment: widget.moment,
          showWritingMarker: false,
          onItemActivated: (id) {
            final pen = _view.world.deskPenFor(id);
            if (pen == null || ModalRoute.isCurrentOf(context) != true) {
              return false;
            }
            Navigator.of(context).pop(pen);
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
                child: const PaperPanelHeader(
                  '필기구 고르기',
                  backLabel: '카페 책상으로',
                  allowWritingReturn: false,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
