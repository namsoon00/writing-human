import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'paper.dart';
import 'paper_swipe.dart';
import 'paper_tool.dart';
import 'book_details.dart';
import '../data/book_detail_style.dart';

const _menuFontSize = 16.0;

/// Small, native controls over the same paper as the editor. Decorative
/// materials never replace editable text or accessible button labels.
class WritingHeader extends StatelessWidget {
  const WritingHeader({
    super.key,
    required this.onCollection,
    this.onAdd,
    this.onContents,
    this.bookTitle,
    this.loosePage = false,
    this.compact = false,
    this.editing = false,
    this.useDevelopmentTypeface = true,
    this.bookmarked = false,
    this.ribbon = const BookDetailChoice(),
  });
  final VoidCallback onCollection;
  final VoidCallback? onAdd, onContents;
  final String? bookTitle;
  final bool compact, editing, useDevelopmentTypeface;
  final bool bookmarked, loosePage;
  final BookDetailChoice ribbon;

  @override
  Widget build(BuildContext context) {
    final titleLabel = bookTitle ?? (loosePage ? '낱장' : '쓰는 인간');
    final title = InkMarkedLabel(
      emphasized: editing,
      child: Text(
        titleLabel,
        key: const ValueKey('writing-title'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontFamily: appFontFamily,
          fontFamilyFallback: appFontFallback,
          fontSize: 20,
          color: brandInk,
          height: 1.3,
          letterSpacing: .4,
        ),
      ),
    );
    return SizedBox(
      height:
          (compact ? 68 : 98) +
          (MediaQuery.textScalerOf(context).scale(20) - 20) * 1.3,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (bookmarked)
            Positioned(
              right: 64,
              top: 0,
              child: RibbonBookmark(height: compact ? 23 : 38, choice: ribbon),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 88),
            child: onContents == null
                ? Semantics(header: true, child: title)
                : Tooltip(
                    message: '목차',
                    excludeFromSemantics: true,
                    child: TextButton(
                      key: const ValueKey('open-book-contents'),
                      onPressed: onContents,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: EdgeInsets.zero,
                      ),
                      child: Semantics(
                        label: '$titleLabel 목차',
                        excludeSemantics: true,
                        child: title,
                      ),
                    ),
                  ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 88),
              child: TextButton(
                key: const ValueKey('open-bookshelf'),
                onPressed: onCollection,
                style: TextButton.styleFrom(
                  minimumSize: const Size(68, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const _PaperActionLabel(
                  '책장',
                  CupertinoIcons.book,
                  menuLabel: true,
                ),
              ),
            ),
          ),
          if (onAdd != null)
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: onAdd,
                tooltip: '한 쪽 더',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(CupertinoIcons.plus, size: 25),
              ),
            ),
        ],
      ),
    );
  }
}

class WritingFooter extends StatelessWidget {
  const WritingFooter({
    super.key,
    required this.status,
    required this.onMenu,
    this.paperTool = PaperTool.writing,
    this.onResumeWriting,
    this.pageLabel,
    this.pageCount = 1,
    this.onPages,
    this.onSource,
    this.onThought,
    this.thoughtOpen = false,
    this.showKeyboardDismiss = false,
    this.onKeyboardDismiss,
    this.onPrevious,
    this.onNext,
    this.onTurnStart,
    this.onTurnUpdate,
    this.onTurnEnd,
    this.onTurnCancel,
    this.failed = false,
    this.ornament = const BookDetailChoice(),
  });
  final String status;
  final VoidCallback onMenu;
  final PaperTool paperTool;
  final VoidCallback? onResumeWriting;
  bool get _marking => paperTool != PaperTool.writing;
  final VoidCallback? onPages, onPrevious, onNext, onSource;
  final VoidCallback? onThought;
  final bool thoughtOpen;
  final bool showKeyboardDismiss;
  final VoidCallback? onKeyboardDismiss;
  final String? pageLabel;
  final int pageCount;
  final VoidCallback? onTurnStart, onTurnCancel;
  final ValueChanged<double>? onTurnUpdate;
  final void Function(double distance, double velocity)? onTurnEnd;
  final bool failed;
  final BookDetailChoice ornament;

  static const _pageSideInset = 104.0;
  static const _keyboardToolsWidth = 88.0;

  @override
  Widget build(BuildContext context) => PaperSwipe(
    key: const ValueKey('page-number-swipe'),
    onTurnStart: onTurnStart,
    onTurnUpdate: onTurnUpdate,
    onTurnEnd: onTurnEnd,
    onTurnCancel: onTurnCancel,
    onPrevious: onPrevious,
    onNext: onNext,
    child: LayoutBuilder(builder: _buildFooter),
  );

  Widget _buildFooter(BuildContext context, BoxConstraints constraints) {
    final hasThought = onThought != null;
    final leftActions = hasThought ? 120.0 : _pageSideInset;
    final minimumLeft = hasThought
        ? kMinInteractiveDimension * 2
        : kMinInteractiveDimension;
    final rightInset = showKeyboardDismiss
        ? _keyboardToolsWidth + kMinInteractiveDimension
        : leftActions;
    // Keep the page controls centered when they have room. Give the labeled
    // tools and the keyboard button their own space on narrower screens.
    final leftInset = showKeyboardDismiss
        ? (constraints.maxWidth - rightInset - 84).clamp(
            minimumLeft,
            rightInset,
          )
        : leftActions;
    final leftStyle = TextButton.styleFrom(
      minimumSize: const Size.square(kMinInteractiveDimension),
      visualDensity: VisualDensity.standard,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
    final source = TextButton(
      key: const ValueKey('writing-originals'),
      onPressed: onSource,
      style: leftStyle,
      child: hasThought
          ? Semantics(
              label: '원문 목록',
              excludeSemantics: true,
              child: const Text('원문', textAlign: TextAlign.center),
            )
          : const _PaperActionLabel(
              '원문 목록',
              CupertinoIcons.doc_plaintext,
              menuLabel: true,
            ),
    );
    return SizedBox(
      height:
          68 +
          (MediaQuery.textScalerOf(context).scale(_menuFontSize) -
                  _menuFontSize) *
              2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: leftInset.clamp(minimumLeft, leftActions),
              ),
              child: TextFieldTapRegion(
                child: hasThought
                    ? Row(
                        children: [
                          Expanded(child: source),
                          Expanded(
                            child: Semantics(
                              expanded: thoughtOpen,
                              child: TextButton(
                                key: const ValueKey('writing-thought'),
                                onPressed: onThought,
                                style: leftStyle,
                                child: Text(
                                  '내 생각',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    decoration: thoughtOpen
                                        ? TextDecoration.underline
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : source,
              ),
            ),
          ),
          Positioned(
            left: leftInset,
            right: rightInset,
            top: 0,
            bottom: 0,
            child: Semantics(
              label: _marking ? '선택한 도구' : '$pageLabel쪽, 전체 $pageCount쪽',
              onIncrease: onNext,
              onDecrease: onPrevious,
              child: Tooltip(
                message: _marking ? '쓰기 도구' : '쪽 목록',
                child: TextButton(
                  key: ValueKey(_marking ? 'active-paper-tool' : 'page-number'),
                  onPressed: _marking ? onMenu : onPages,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: muted,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_marking)
                        _PaperActionLabel(paperTool.label, paperTool.icon)
                      else
                        PageOrnament(
                          choice: ornament,
                          child: Text(
                            pageLabel ?? '',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      const SizedBox(height: 3),
                      Semantics(
                        liveRegion: failed,
                        child: Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            color: failed ? burgundy : muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: showKeyboardDismiss
                ? TextFieldTapRegion(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: _keyboardToolsWidth,
                          child: _toolButton(),
                        ),
                        SizedBox(
                          width: kMinInteractiveDimension,
                          child: Semantics(
                            identifier: 'writing-keyboard-dismiss',
                            container: true,
                            child: IconButton(
                              tooltip: '키보드 내리기',
                              onPressed: onKeyboardDismiss,
                              icon: const Icon(
                                CupertinoIcons.keyboard_chevron_compact_down,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _pageSideInset),
                    child: _toolButton(resumeWriting: _marking),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _toolButton({bool resumeWriting = false}) {
    final label = resumeWriting ? '글쓰기로' : '쓰기 도구';
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: TextButton(
        onPressed: resumeWriting ? onResumeWriting : onMenu,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 4),
        ),
        child: _PaperActionLabel(
          label,
          resumeWriting
              ? Icons.edit_outlined
              : CupertinoIcons.slider_horizontal_3,
          menuLabel: true,
        ),
      ),
    );
  }
}

class _PaperActionLabel extends StatelessWidget {
  const _PaperActionLabel(this.label, this.icon, {this.menuLabel = false});

  final String label;
  final IconData icon;
  final bool menuLabel;

  @override
  Widget build(BuildContext context) {
    const iconSize = 16.0;
    const gap = 5.0;
    final scaler = MediaQuery.textScalerOf(context);
    final style = TextStyle(fontSize: menuLabel ? _menuFontSize : 12);
    return LayoutBuilder(
      builder: (context, constraints) {
        // When space is tight, keep the menu name in preference to its icon.
        final labelWidth = menuLabel
            ? TextPainter.computeWidth(
                text: TextSpan(
                  text: label,
                  style: DefaultTextStyle.of(context).style.merge(style),
                ),
                textDirection: Directionality.of(context),
                textScaler: scaler,
                maxLines: 1,
              )
            : 0.0;
        final showIcon =
            scaler.scale(13) <= 17 &&
            labelWidth + iconSize + gap <= constraints.maxWidth;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcon) ...[
              Icon(icon, size: iconSize),
              const SizedBox(width: gap),
            ],
            Flexible(
              child: Text(label, textAlign: TextAlign.center, style: style),
            ),
          ],
        );
      },
    );
  }
}
