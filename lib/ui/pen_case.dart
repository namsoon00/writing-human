import 'package:flutter/material.dart';

import '../data/model.dart';
import 'ink_mark.dart';
import 'paper_palette.dart';
import 'paper_tool.dart';
import 'pen_specimen.dart';
import 'stationery_tool.dart';

/// The six writing instruments rest in one open case. The active instrument
/// slides out of its loop without moving the hit targets or the paper sample.
class PenCase extends StatelessWidget {
  const PenCase({
    super.key,
    required this.selected,
    required this.color,
    required this.panel,
    required this.onSelected,
  });

  final WritingPenPreset selected;
  final Color color, panel;
  final ValueChanged<WritingPenPreset>? onSelected;

  @override
  Widget build(BuildContext context) {
    final cloth = Color.lerp(panel, const Color(0xffbea78d), .32)!;
    final seam = Color.lerp(cloth, brandInk, .27)!;
    final loop = Color.lerp(cloth, brandInk, .09)!;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return CustomPaint(
      key: const ValueKey('writing-pen-case'),
      painter: _CasePainter(cloth, seam),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 22, 10, 8),
        child: Column(
          children: [
            for (final pen in WritingPenPreset.values)
              Semantics(
                button: true,
                selected: selected == pen,
                enabled: onSelected != null,
                label: PenSpecimen.of(pen).label,
                onTap: onSelected == null ? null : () => onSelected!(pen),
                excludeSemantics: true,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: ValueKey('writing-pen-${pen.name}'),
                    onTap: onSelected == null ? null : () => onSelected!(pen),
                    borderRadius: BorderRadius.circular(8),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 6,
                            child: Center(
                              child: SizedBox(
                                width: 144,
                                height: 44,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned.fill(
                                      child: AnimatedSlide(
                                        key: ValueKey('pen-draw-${pen.name}'),
                                        offset: selected == pen
                                            ? const Offset(-.22, 0)
                                            : Offset.zero,
                                        curve: Curves.easeOutCubic,
                                        duration: duration,
                                        child: Center(
                                          child: StationeryTool(
                                            size: const Size(144, 38),
                                            horizontal: true,
                                            tool: PaperTool.writing,
                                            penPreset: pen,
                                            color: color,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      right: 12,
                                      top: 9,
                                      bottom: 9,
                                      child: IgnorePointer(
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: loop,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            border: Border.all(
                                              color: seam,
                                              width: .6,
                                            ),
                                          ),
                                          child: const SizedBox(width: 13),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 5,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: InkMarkedLabel(
                                visible: selected == pen,
                                emphasized: true,
                                color: brandInk,
                                child: Text(
                                  PenSpecimen.of(pen).label,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: selected == pen ? brandInk : ink,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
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
}

/// A restrained drawn cloth pouch with an open lid and stitched rim.
class _CasePainter extends CustomPainter {
  const _CasePainter(this.cloth, this.seam);

  final Color cloth, seam;

  @override
  void paint(Canvas canvas, Size size) {
    final lid = RRect.fromRectAndRadius(
      Rect.fromLTRB(10, 1, size.width - 6, 30),
      const Radius.circular(13),
    );
    final body = RRect.fromRectAndRadius(
      Rect.fromLTRB(10, 17, size.width - 1, size.height - 1),
      const Radius.circular(15),
    );
    final edge = Paint()
      ..color = seam
      ..style = PaintingStyle.stroke
      ..strokeWidth = .9;
    canvas.drawRRect(lid, Paint()..color = Color.lerp(cloth, seam, .18)!);
    canvas.drawRRect(lid, edge);
    canvas.drawRRect(lid.deflate(4), edge..strokeWidth = .5);
    canvas.drawRRect(body, Paint()..color = cloth);
    canvas.drawRRect(body, edge);
    canvas.drawRRect(body.deflate(4), edge..strokeWidth = .5);
    final pull = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width - 13, 8, 6, 12),
      const Radius.circular(2),
    );
    canvas.drawRRect(pull, Paint()..color = Color.lerp(cloth, seam, .35)!);
    canvas.drawRRect(pull, edge..strokeWidth = .7);
  }

  @override
  bool shouldRepaint(_CasePainter oldDelegate) =>
      cloth != oldDelegate.cloth || seam != oldDelegate.seam;
}
