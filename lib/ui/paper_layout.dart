import 'package:flutter/material.dart';

abstract final class PaperLayout {
  static const contentWidth = 600.0;
  static const screenTitleSize = 22.0;
  static const pageGutter = 20.0;
  static const actionGap = 8.0;
  static const minTarget = kMinInteractiveDimension;

  static EdgeInsets headerInsets(
    BuildContext context, {
    double top = 0,
    double bottom = 0,
  }) {
    // Preserve room for the centered title and two icon targets on small phones.
    final gutter = MediaQuery.sizeOf(context).width < 360 ? 10.0 : pageGutter;
    return EdgeInsets.fromLTRB(gutter, top, gutter, bottom);
  }
}

/// A group under a screen title. Additional actions may wrap. The primary
/// action stays at the trailing edge and gets its own row when space is tight.
class PaperActionBar extends StatelessWidget {
  const PaperActionBar({
    super.key,
    required this.children,
    this.primary,
    this.alignment = WrapAlignment.start,
  });

  final List<Widget> children;
  final Widget? primary;
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final group = Wrap(
      alignment: alignment,
      spacing: PaperLayout.actionGap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
    final action = primary;
    if (action == null) return SizedBox(width: double.infinity, child: group);

    return LayoutBuilder(
      builder: (context, box) {
        final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
        if (box.maxWidth < 320 || largeText) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              group,
              Align(alignment: AlignmentDirectional.centerEnd, child: action),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: group),
            const SizedBox(width: PaperLayout.actionGap),
            action,
          ],
        );
      },
    );
  }
}

class PaperActionFooter extends StatelessWidget {
  const PaperActionFooter({super.key, required this.child});

  static const insets = EdgeInsets.only(top: 10, bottom: 12);

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(padding: insets, child: child);
}
