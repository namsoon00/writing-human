import 'package:flutter/material.dart';

class InkMark extends StatelessWidget {
  const InkMark({super.key, this.size = 20, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: Image.asset(
        'assets/images/ink-mark-bleed.png',
        width: size,
        height: size,
        filterQuality: FilterQuality.medium,
        color: color,
        colorBlendMode: color == null ? null : BlendMode.srcIn,
      ),
    ),
  );
}

/// Keeps the label centered and its width stable as the mark changes.
class InkMarkedLabel extends StatelessWidget {
  const InkMarkedLabel({
    super.key,
    required this.child,
    this.visible = true,
    this.emphasized = false,
    this.reserveSpace = true,
    this.color,
  });

  final Widget child;
  final bool visible, emphasized, reserveSpace;
  final Color? color;

  static const _markSize = 10.0;
  static const _sideWidth = _markSize + 2;

  @override
  Widget build(BuildContext context) {
    final mark = visible
        ? Align(
            alignment: AlignmentDirectional.centerStart,
            child: Opacity(
              opacity: emphasized ? 1 : .58,
              child: InkMark(size: _markSize, color: color),
            ),
          )
        : null;
    if (!reserveSpace) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          if (mark != null)
            PositionedDirectional(
              start: -_sideWidth,
              top: 0,
              bottom: 0,
              width: _sideWidth,
              child: mark,
            ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: _sideWidth, child: mark),
        Flexible(child: child),
        const SizedBox(width: _sideWidth),
      ],
    );
  }
}
