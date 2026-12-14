import 'package:flutter/material.dart';

import '../data/book_detail_style.dart';
import 'paper.dart';
import 'paper_layout.dart';
import 'paper_navigation.dart';

export 'paper_layout.dart';
export 'paper_navigation.dart';

MaterialPageRoute<T> paperPanelRoute<T>(
  WidgetBuilder builder, {
  Color color = paper,
  bool fullscreenDialog = false,
}) => MaterialPageRoute<T>(
  fullscreenDialog: fullscreenDialog,
  builder: (context) => Scaffold(
    key: const ValueKey('paper-panel-page'),
    backgroundColor: color,
    body: builder(context),
  ),
);

/// Paint behind the safe areas and reserve them only for the controls.
class PaperPanel extends StatelessWidget {
  const PaperPanel({
    super.key,
    required this.child,
    this.header,
    this.color = paper,
    this.grainOpacity = panelGrainOpacity,
  });

  final Widget child;
  final Widget? header;
  final Color color;
  final double grainOpacity;

  @override
  Widget build(BuildContext context) => PaperBackdrop(
    color: color,
    outsideColor: color,
    grainOpacity: grainOpacity,
    binding: const BookDetailChoice(enabled: false),
    child: SafeArea(
      child: SizedBox.expand(
        child: Center(
          child: SizedBox(
            width: PaperLayout.contentWidth,
            child: SizedBox.expand(
              child: header == null
                  ? child
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        header!,
                        Expanded(child: child),
                      ],
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}

typedef PaperHeaderAction = ({
  String label,
  IconData icon,
  VoidCallback? onPressed,
  Key key,
});

class PaperPanelHeader extends StatelessWidget {
  const PaperPanelHeader(
    this.title, {
    super.key,
    this.subtitle,
    this.canClose = true,
    this.showBackButton = true,
    this.backLabel,
    this.onBack,
    this.allowWritingReturn = true,
    this.action,
  }) : assert(action == null || !allowWritingReturn);
  final String title;
  final String? subtitle;
  final bool canClose;
  final bool showBackButton, allowWritingReturn;
  final String? backLabel;
  final VoidCallback? onBack;
  final PaperHeaderAction? action;

  @override
  Widget build(BuildContext context) {
    PaperNavigationScope.maybeOf(context)?.name(context, title);
    final leading = showBackButton
        ? PaperBackButton(
            label: backLabel,
            onPressed: onBack,
            enabled: canClose,
          )
        : const SizedBox(width: PaperLayout.minTarget);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (action case final action?)
          PaperTitledActionHeader(
            title: title,
            leading: leading,
            actionLabel: action.label,
            actionName: action.label,
            actionIcon: action.icon,
            actionKey: action.key,
            onPressed: canClose ? action.onPressed : null,
            inline: true,
          )
        else
          PaperHeaderRow(
            compactActions: true,
            children: [
              leading,
              Expanded(
                child: PaperPanelTitle(
                  title,
                  fontSize: PaperLayout.screenTitleSize,
                ),
              ),
              if (allowWritingReturn) PaperWritingReturn(enabled: canClose),
            ],
          ),
        if (subtitle case final label?)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PaperLayout.minTarget,
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: muted, fontSize: 13),
            ),
          ),
        const SizedBox(height: 12),
        const Divider(height: 1, color: line),
        const SizedBox(height: 8),
      ],
    );
  }
}

class PaperPanelTitle extends StatelessWidget {
  const PaperPanelTitle(
    this.title, {
    super.key,
    this.fontSize = 25,
    this.reserveMarkSpace = true,
  });
  final String title;
  final double fontSize;
  final bool reserveMarkSpace;

  TextStyle get _style => TextStyle(
    fontSize: fontSize,
    color: brandInk,
    height: 1.3,
    letterSpacing: -.5,
  );

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: InkMarkedLabel(
      reserveSpace: reserveMarkSpace,
      child: Text(
        title,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: _style,
      ),
    ),
  );
}

/// A centered list title with one labeled action. Keep the action intact below
/// the title when the two cannot fit, including at larger accessibility sizes.
class PaperTitledActionHeader extends StatelessWidget {
  const PaperTitledActionHeader({
    super.key,
    required this.title,
    required this.leading,
    required this.actionLabel,
    required this.actionName,
    required this.actionIcon,
    required this.onPressed,
    this.actionKey,
    this.inline = false,
  });

  final String title, actionLabel, actionName;
  final Widget leading;
  final IconData actionIcon;
  final VoidCallback? onPressed;
  final Key? actionKey;
  final bool inline;

  static const _iconSize = 14.0;
  static const _iconGap = 4.0;
  static const _padding = EdgeInsets.symmetric(horizontal: 6, vertical: 4);

  double _textWidth(BuildContext context, String text, TextStyle style) {
    var inherited = DefaultTextStyle.of(context).style.merge(style);
    if (MediaQuery.boldTextOf(context)) {
      inherited = inherited.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final painter = TextPainter(
      text: TextSpan(text: text, style: inherited),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final header = LayoutBuilder(
      builder: (context, constraints) {
        final baseLabel = Theme.of(context).textTheme.labelLarge!;
        final labelStyle = inline
            ? baseLabel.copyWith(fontSize: 13)
            : baseLabel;
        final iconSize = inline ? 15.0 : _iconSize;
        final iconGap = inline ? 8.0 : _iconGap;
        final padding = inline
            ? const EdgeInsets.symmetric(horizontal: 4)
            : _padding;
        final actionWidth =
            (_textWidth(context, actionLabel, labelStyle) +
                    iconSize +
                    iconGap +
                    padding.horizontal)
                .ceilToDouble()
                .clamp(PaperLayout.minTarget, double.infinity);
        final compactTitle = PaperPanelTitle(
          title,
          fontSize: PaperLayout.screenTitleSize,
          reserveMarkSpace: false,
        );
        final fits =
            constraints.maxWidth >=
            2 * actionWidth +
                _textWidth(context, title, compactTitle._style) +
                PaperLayout.actionGap;
        final content = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(actionIcon, size: iconSize),
            SizedBox(width: iconGap),
            Flexible(child: Text(actionLabel, semanticsLabel: actionName)),
          ],
        );
        final button = inline
            ? TextButton(
                key: actionKey,
                onPressed: onPressed,
                style: TextButton.styleFrom(
                  textStyle: labelStyle,
                  foregroundColor: brandInk,
                  minimumSize: const Size.square(PaperLayout.minTarget),
                  padding: padding,
                  visualDensity: VisualDensity.standard,
                ),
                child: content,
              )
            : OutlinedButton(
                key: actionKey,
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  textStyle: labelStyle,
                  foregroundColor: brandInk,
                  backgroundColor: panelSelectedColor(paper),
                  minimumSize: const Size(PaperLayout.minTarget, 34),
                  padding: padding,
                  visualDensity: VisualDensity.standard,
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                child: content,
              );
        final action = Tooltip(
          message: actionName,
          excludeFromSemantics: true,
          child: button,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PaperHeaderRow(
              compactActions: !fits,
              actionExtent: fits ? actionWidth : null,
              children: [
                leading,
                Expanded(
                  child: fits
                      ? compactTitle
                      : PaperPanelTitle(
                          title,
                          fontSize: PaperLayout.screenTitleSize,
                        ),
                ),
                if (fits) action,
              ],
            ),
            if (!fits)
              Align(alignment: AlignmentDirectional.centerEnd, child: action),
          ],
        );
      },
    );
    return inline
        ? header
        : Padding(
            padding: PaperLayout.headerInsets(context, top: 12),
            child: header,
          );
  }
}

class PaperSettingsSaveNotice extends StatelessWidget {
  const PaperSettingsSaveNotice({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              liveRegion: true,
              child: const Text(
                '설정을 저장하지 못했어요.',
                style: TextStyle(color: burgundy),
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('다시 저장')),
          ],
        ),
      ],
    ),
  );
}

/// Compatibility entry point for callers that used a temporary sheet. The
/// destination now occupies a normal full screen and follows page navigation.
MaterialPageRoute<T> paperSheetRoute<T>(WidgetBuilder builder) =>
    paperPanelRoute<T>(builder);

/// Equal side columns keep the title at the screen's center even when the
/// actions are asymmetric. Actions wrap within their own column at large type.
/// Use compact actions when both sides contain at most one icon button.
class PaperHeaderRow extends StatelessWidget {
  const PaperHeaderRow({
    super.key,
    required this.children,
    this.compactActions = false,
    this.actionExtent,
  });
  final List<Widget> children;
  final bool compactActions;
  final double? actionExtent;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final middle = children.indexWhere((child) => child is Flexible);
      if (middle < 0) return Row(children: children);
      final title = (children[middle] as Flexible).child;
      final sideWidth =
          actionExtent ??
          (compactActions
              ? PaperLayout.minTarget
              : (box.maxWidth / 3).clamp(PaperLayout.minTarget, 144.0));
      Widget side(Iterable<Widget> items, WrapAlignment alignment) => SizedBox(
        width: sideWidth,
        child: Wrap(
          alignment: alignment,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final child in items.where((child) => child is! Spacer))
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: sideWidth),
                child: child,
              ),
          ],
        ),
      );
      return Row(
        children: [
          side(children.take(middle), WrapAlignment.start),
          Expanded(child: Center(child: title)),
          side(children.skip(middle + 1), WrapAlignment.end),
        ],
      );
    },
  );
}

/// The shared paper surface for controls over a café scene.
class PaperMenuSurface extends StatelessWidget {
  const PaperMenuSurface({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: const BorderRadius.all(Radius.circular(8)),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

/// Related actions share the surface and keep separate tap targets. Labels can
/// wrap inside a segment when the screen is narrow or text is enlarged.
class PaperMenuGroup extends StatelessWidget {
  const PaperMenuGroup({
    super.key,
    required this.children,
    required this.color,
  });

  final List<Widget> children;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final buttons = TextButton.styleFrom(
      foregroundColor: brandInk,
      minimumSize: const Size.square(PaperLayout.minTarget),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      visualDensity: VisualDensity.standard,
      tapTargetSize: MaterialTapTargetSize.padded,
      shape: const RoundedRectangleBorder(),
    );
    return PaperMenuSurface(
      color: color,
      child: TextButtonTheme(
        data: TextButtonThemeData(
          style: TextButtonTheme.of(context).style?.merge(buttons) ?? buttons,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0)
                SizedBox(
                  width: 1,
                  height: 20,
                  child: ColoredBox(color: brandInk.withValues(alpha: .22)),
                ),
              Flexible(child: child),
            ],
          ],
        ),
      ),
    );
  }
}
