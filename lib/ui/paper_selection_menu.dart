import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'paper_palette.dart';

const _slip = Color(0xfffff5df);
const _edge = Color(0xffcbb088);

class PaperSelectionActions {
  const PaperSelectionActions(this.edit, this.writing, this.other);
  final List<ContextMenuButtonItem> edit, writing, other;
}

/// The editable owns the selection toolbar's lifetime. Its footer can display
/// the very same actions without creating another selection or modifying IME.
class PaperSelectionDock extends ValueNotifier<PaperSelectionActions?> {
  PaperSelectionDock() : super(null);
  Object? _owner;
  bool _disposed = false;

  void show(Object owner, PaperSelectionActions actions) {
    if (_disposed) return;
    _owner = owner;
    value = actions;
  }

  void hide(Object owner) {
    if (_disposed || !identical(owner, _owner)) return;
    _owner = null;
    value = null;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Both the floating slip and keyboard accessory use a single horizontal row.
/// Extra actions replace the primary row instead of opening a second line.
class PaperSelectionActionRow extends StatefulWidget {
  const PaperSelectionActionRow({
    super.key,
    required this.actions,
    this.docked = false,
    this.onKeyboardDismiss,
  });
  final PaperSelectionActions actions;
  final bool docked;
  final VoidCallback? onKeyboardDismiss;

  @override
  State<PaperSelectionActionRow> createState() =>
      _PaperSelectionActionRowState();
}

class _PaperSelectionActionRowState extends State<PaperSelectionActionRow> {
  bool expanded = false;

  @override
  void didUpdateWidget(PaperSelectionActionRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.actions.other.isEmpty) expanded = false;
  }

  Widget _action(ContextMenuButtonItem item) {
    final label =
        item.label ??
        switch (item.type) {
          ContextMenuButtonType.copy => '복사',
          ContextMenuButtonType.cut => '잘라내기',
          ContextMenuButtonType.paste => '붙여넣기',
          ContextMenuButtonType.selectAll => '전체 선택',
          _ => throw StateError('Missing selection action label'),
        };
    final compact = widget.docked && label == '밑칠하기';
    return TextButton(
      onPressed: item.onPressed,
      style: TextButton.styleFrom(
        foregroundColor: brandInk,
        minimumSize: const Size.square(kMinInteractiveDimension),
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        textStyle: const TextStyle(
          fontSize: 14,
          fontFamily: appFontFamily,
          fontFamilyFallback: appFontFallback,
        ),
      ),
      child: Text(
        compact ? '밑칠' : label,
        semanticsLabel: compact ? label : null,
        softWrap: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final actions = widget.actions;
    return TextFieldTapRegion(
      child: Row(
        mainAxisSize: widget.docked ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            fit: widget.docked ? FlexFit.tight : FlexFit.loose,
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              child: SingleChildScrollView(
                key: ValueKey(expanded),
                scrollDirection: Axis.horizontal,
                primary: false,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: expanded
                      ? actions.other.map(_action).toList()
                      : [
                          ...actions.edit.map(_action),
                          if (actions.edit.isNotEmpty &&
                              actions.writing.isNotEmpty &&
                              !widget.docked)
                            const SizedBox(
                              height: 21,
                              width: 1,
                              child: ColoredBox(color: _edge),
                            ),
                          ...actions.writing.map(_action),
                        ],
                ),
              ),
            ),
          ),
          if (actions.other.isNotEmpty)
            IconButton(
              tooltip: expanded ? '편집 메뉴 접기' : '편집 메뉴 더 보기',
              onPressed: () => setState(() => expanded = !expanded),
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              visualDensity: VisualDensity.standard,
              color: brandInk,
              icon: Icon(
                expanded ? CupertinoIcons.chevron_left : Icons.more_horiz,
                size: 19,
              ),
            ),
          if (widget.docked)
            Semantics(
              identifier: 'writing-keyboard-dismiss',
              container: true,
              child: IconButton(
                tooltip: '키보드 내리기',
                onPressed: widget.onKeyboardDismiss,
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
                icon: const Icon(
                  CupertinoIcons.keyboard_chevron_compact_down,
                  size: 22,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class PaperSelectionMenu extends StatefulWidget {
  const PaperSelectionMenu({
    super.key,
    required this.anchors,
    required this.editActions,
    required this.writingActions,
    required this.otherActions,
    this.onTapOutside,
    this.dock,
    this.keyboardActive = false,
  });

  final TextSelectionToolbarAnchors anchors;
  final TapRegionCallback? onTapOutside;
  final List<ContextMenuButtonItem> editActions, writingActions, otherActions;
  final PaperSelectionDock? dock;
  final bool keyboardActive;

  @override
  State<PaperSelectionMenu> createState() => _PaperSelectionMenuState();
}

class _PaperSelectionMenuState extends State<PaperSelectionMenu> {
  PaperSelectionMenu? _lastWidget;
  PaperSelectionDock? _publishedDock;
  bool _lastDocked = false;
  int _publication = 0;

  void _publish(PaperSelectionActions actions, bool docked) {
    if (identical(_lastWidget, widget) && _lastDocked == docked) return;
    _lastWidget = widget;
    _lastDocked = docked;
    final nextDock = docked ? widget.dock : null;
    final version = ++_publication;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || version != _publication) return;
      if (!identical(_publishedDock, nextDock)) _publishedDock?.hide(this);
      _publishedDock = nextDock;
      nextDock?.show(this, actions);
    });
  }

  @override
  void dispose() {
    _publication++;
    final dock = _publishedDock;
    WidgetsBinding.instance.addPostFrameCallback((_) => dock?.hide(this));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final view = MediaQuery.viewPaddingOf(context);
    final inset = MediaQuery.viewInsetsOf(context);
    final actions = PaperSelectionActions(
      widget.editActions,
      widget.writingActions,
      widget.otherActions,
    );
    final docked =
        widget.dock != null && (inset.bottom > 0 || widget.keyboardActive);
    _publish(actions, docked);
    if (docked) return const SizedBox.shrink();
    final padding = EdgeInsets.fromLTRB(
      view.left + 8,
      view.top + 8,
      view.right + 8,
      math.max(view.bottom, inset.bottom) + 8,
    );
    final origin = Offset(padding.left, padding.top);
    return Padding(
      padding: padding,
      child: CustomMultiChildLayout(
        delegate: _SlipLayout(
          widget.anchors.primaryAnchor - origin,
          (widget.anchors.secondaryAnchor ?? widget.anchors.primaryAnchor) -
              origin,
        ),
        children: [
          LayoutId(
            id: _SlipPart.point,
            child: IgnorePointer(
              child: Transform.rotate(
                angle: math.pi / 4,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: _slip,
                    border: Border.fromBorderSide(BorderSide(color: _edge)),
                  ),
                ),
              ),
            ),
          ),
          LayoutId(
            id: _SlipPart.menu,
            child: TapRegion(
              onTapOutside: widget.onTapOutside,
              child: Material(
                key: const ValueKey('paper-selection-menu'),
                color: _slip,
                elevation: 3,
                shadowColor: const Color(0x48493117),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                  side: const BorderSide(color: _edge),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: PaperSelectionActionRow(actions: actions),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _SlipPart { point, menu }

class _SlipLayout extends MultiChildLayoutDelegate {
  _SlipLayout(this.above, this.below);

  final Offset above, below;

  @override
  void performLayout(Size size) {
    final menu = layoutChild(_SlipPart.menu, BoxConstraints.loose(size));
    const gap = 10.0;
    final roomAbove = above.dy - gap;
    final roomBelow = size.height - below.dy - gap;
    final useAbove = roomAbove >= menu.height || roomAbove >= roomBelow;
    final anchor = useAbove ? above : below;
    final x = (anchor.dx - menu.width / 2).clamp(0.0, size.width - menu.width);
    final y = (useAbove ? anchor.dy - gap - menu.height : anchor.dy + gap)
        .clamp(0.0, size.height - menu.height);
    positionChild(_SlipPart.menu, Offset(x, y));
    layoutChild(
      _SlipPart.point,
      const BoxConstraints.tightFor(width: 8, height: 8),
    );
    final pointX = (anchor.dx - 4).clamp(
      x + 7,
      x + math.max(7, menu.width - 15),
    );
    final pointY = useAbove ? y + menu.height - 4 : y - 4;
    positionChild(_SlipPart.point, Offset(pointX, pointY));
  }

  @override
  bool shouldRelayout(_SlipLayout oldDelegate) =>
      above != oldDelegate.above || below != oldDelegate.below;
}
