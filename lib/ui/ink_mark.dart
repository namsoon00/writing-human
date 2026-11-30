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
    this.color,
  });

  final Widget child;
  final bool visible, emphasized;
  final Color? color;

  static const _markSize = 10.0;
  static const _sideWidth = _markSize + 2;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: _sideWidth,
        child: visible
            ? Align(
                alignment: AlignmentDirectional.centerStart,
                child: Opacity(
                  opacity: emphasized ? 1 : .58,
                  child: InkMark(size: _markSize, color: color),
                ),
              )
            : null,
      ),
      Flexible(child: child),
      const SizedBox(width: _sideWidth),
    ],
  );
}
