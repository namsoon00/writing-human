import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../data/model.dart';
import 'paper.dart';
import 'paper_panel.dart';
import 'book_details.dart';
import 'pencil_marks.dart';

typedef PageChoice = ({
  String? pageId,
  bool append,
  bool cover,
  bool backCover,
});

class PagesSheet extends StatelessWidget {
  const PagesSheet({
    super.key,
    required this.pages,
    required this.currentId,
    required this.style,
    required this.coverTitle,
    required this.coverVariant,
    required this.onChoose,
    this.onReadAloud,
    required this.onBind,
    required this.draftId,
    required this.canAppend,
    required this.onDiscardDraft,
    this.inCafe = false,
    required this.onTrash,
    required this.onMove,
  });
  final List<WritingPage> pages;
  final String currentId;
  final WritingStyle style;
  final String? coverTitle;
  final int coverVariant;
  final ValueChanged<PageChoice> onChoose;
  final VoidCallback? onReadAloud;
  final VoidCallback? onBind;
  final bool inCafe;
  final String? draftId;
  final bool canAppend;
  final ValueChanged<WritingPage> onDiscardDraft;
  final Future<bool> Function(WritingPage) onTrash;
  final ValueChanged<WritingPage> onMove;

  Future<void> _confirmRemoval(
    BuildContext context,
    WritingPage page,
    String label,
    bool isDraft,
  ) async {
    final removed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RemovePageDialog(
        page: page,
        label: label,
        onTrash: isDraft ? null : () => onTrash(page),
      ),
    );
    if (isDraft && removed == true && context.mounted) onDiscardDraft(page);
  }

  @override
  Widget build(BuildContext context) {
    final title = coverTitle;
    final coverOffset = title == null ? 0 : 1;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            PaperLayout.pageGutter,
            0,
            PaperLayout.pageGutter,
            12,
          ),
          child: PaperPanelHeader('쪽 목록', allowWritingReturn: !inCafe),
        ),
        if (onReadAloud != null || onBind != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              PaperLayout.pageGutter,
              0,
              PaperLayout.pageGutter,
              12,
            ),
            child: PaperActionBar(
              children: [
                if (onReadAloud != null)
                  TextButton.icon(
                    onPressed: onReadAloud,
                    icon: const Icon(CupertinoIcons.speaker_2, size: 17),
                    label: const Text('이 쪽 낭독'),
                  ),
                if (onBind != null)
                  TextButton.icon(
                    onPressed: onBind,
                    icon: const Icon(CupertinoIcons.book, size: 17),
                    label: Text(title == null ? '책에 넣기' : '다른 책으로 옮기기'),
                  ),
              ],
            ),
          ),
        Expanded(
          child: _PageOverviewGrid(
            currentIndex:
                pages.indexWhere((page) => page.id == currentId) + coverOffset,
            itemCount: pages.length + coverOffset * 2 + (canAppend ? 1 : 0),
            itemBuilder: (context, index) {
              if (title != null && (index == 0 || index == pages.length + 1)) {
                final back = index != 0;
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onChoose((
                    pageId: null,
                    append: false,
                    cover: true,
                    backCover: back,
                  )),
                  child: LayoutBuilder(
                    builder: (context, box) => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Center(
                            child: FittedBox(
                              child: ExcludeSemantics(
                                child: MediaQuery.withNoTextScaling(
                                  child: BookCover(
                                    title: title,
                                    width: box.maxWidth * .72,
                                    variant: coverVariant,
                                    pageCount: pages.length,
                                    details: style.bookDetails,
                                    back: back,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          back ? '뒷표지' : '표지',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                );
              }
              if (index == pages.length + coverOffset * 2) {
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onChoose((
                    pageId: null,
                    append: true,
                    cover: false,
                    backCover: false,
                  )),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: line),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(CupertinoIcons.plus, color: brandInk, size: 25),
                        SizedBox(height: 12),
                        Text(
                          '한 쪽 더',
                          style: TextStyle(color: brandInk, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final pageIndex = index - coverOffset;
              final page = pages[pageIndex];
              final selected = page.id == currentId;
              final isDraft = page.id == draftId;
              final number = draftId == null ? pageIndex + 1 : pageIndex;
              final label = isDraft ? '새 쪽' : '$number쪽';
              final ribbon = style.bookDetails.ribbon;
              final showRibbon = selected && ribbon.enabled;
              const ribbonHeight = 25.0;
              final excerpt =
                  page.notebookPhoto != null && page.text.trim().isEmpty
                  ? '사진 기록'
                  : String.fromCharCodes(page.text.runes.take(360));
              return Stack(
                fit: StackFit.expand,
                children: [
                  Semantics(
                    selected: selected,
                    label: '$label${selected ? ', 현재 쪽' : ''}',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onChoose((
                        pageId: page.id,
                        append: false,
                        cover: false,
                        backCover: false,
                      )),
                      child: ExcludeSemantics(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: paperColors[style.paperIndex],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected ? brandInk : line,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  12,
                                  PaperLayout.minTarget,
                                  12,
                                  12,
                                ),
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: ClipRect(
                                        child: Align(
                                          alignment: Alignment.topLeft,
                                          child: Text.rich(
                                            pencilTextSpan(
                                              choice: style.bookDetails.pencil,
                                              value: TextEditingValue(
                                                text: excerpt.isEmpty
                                                    ? '빈 종이'
                                                    : excerpt,
                                              ),
                                              marks: page.pencilMarks,
                                              inkRuns: page.inkRuns,
                                              inkSize: 12,
                                            ),
                                            maxLines: 8,
                                            overflow: TextOverflow.clip,
                                            style: excerpt.isEmpty
                                                ? writingTextStyle(
                                                    style.fontIndex,
                                                    size: 12,
                                                    color: muted,
                                                  )
                                                : writingInkStyle(
                                                    style,
                                                    size: 12,
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    PageOrnament(
                                      choice: style.bookDetails.ornament,
                                      child: InkMarkedLabel(
                                        visible: selected,
                                        emphasized: true,
                                        child: Text(
                                          '$label${selected ? ' 현재' : ''}',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: brandInk,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (showRibbon)
                                Positioned(
                                  right: PaperLayout.minTarget,
                                  top: 0,
                                  child: RibbonBookmark(
                                    width: 10,
                                    height: ribbonHeight,
                                    choice: ribbon,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    width: PaperLayout.minTarget,
                    height: PaperLayout.minTarget,
                    child: PopupMenuButton<_PageAction>(
                      tooltip: '$label 메뉴',
                      icon: const Icon(
                        CupertinoIcons.ellipsis,
                        color: brandInk,
                      ),
                      itemBuilder: (_) => [
                        if (!isDraft)
                          const PopupMenuItem(
                            value: _PageAction.move,
                            child: Text('이 쪽 옮기기'),
                          ),
                        PopupMenuItem(
                          value: _PageAction.remove,
                          child: Text(isDraft ? '이 쪽 지우기' : '휴지통으로 이동'),
                        ),
                      ],
                      onSelected: (action) {
                        if (action == _PageAction.move) {
                          onMove(page);
                        } else {
                          _confirmRemoval(context, page, label, isDraft);
                        }
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

enum _PageAction { move, remove }

class _PageOverviewGrid extends StatefulWidget {
  const _PageOverviewGrid({
    required this.currentIndex,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int currentIndex, itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<_PageOverviewGrid> createState() => _PageOverviewGridState();
}

class _PageOverviewGridState extends State<_PageOverviewGrid> {
  ScrollController? _scroll;
  Size? _viewport;
  bool _userScrolled = false;
  bool _settling = false;

  void _settleInitialOffset(Size viewport, double offset) {
    if (_scroll == null) {
      _scroll = ScrollController(initialScrollOffset: offset);
    } else if (!_userScrolled && _viewport != viewport) {
      // The keyboard may still be closing when the list is first laid out.
      // Settle against the new dimensions once the scroll extent is available.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _userScrolled || _viewport != viewport) return;
        final scroll = _scroll!;
        if (!scroll.hasClients) return;
        final position = scroll.position;
        final target = offset
            .clamp(position.minScrollExtent, position.maxScrollExtent)
            .toDouble();
        if ((position.pixels - target).abs() < .01) return;
        _settling = true;
        scroll.jumpTo(target);
        _settling = false;
      });
    }
    _viewport = viewport;
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const padding = EdgeInsets.fromLTRB(24, 0, 24, 24);
      const gap = 16.0, rowGap = 18.0, aspect = .72;
      final width = math.max(0.0, box.maxWidth - padding.horizontal);
      final columns = math.max(1, (width / (200 + gap)).ceil());
      final tileHeight =
          math.max(0.0, width - gap * (columns - 1)) / columns / aspect;
      final rowStride = tileHeight + rowGap;
      final rows = (widget.itemCount / columns).ceil();
      final maxOffset = math.max(
        0.0,
        rows * rowStride - rowGap + padding.vertical - box.maxHeight,
      );
      final currentTop =
          math.max(0, widget.currentIndex) ~/ columns * rowStride;
      final initialOffset =
          (currentTop + tileHeight <= box.maxHeight ? 0.0 : currentTop)
              .clamp(0.0, maxOffset)
              .toDouble();
      _settleInitialOffset(box.biggest, initialOffset);
      return NotificationListener<ScrollStartNotification>(
        onNotification: (notification) {
          if (notification.depth == 0 && !_settling) _userScrolled = true;
          return false;
        },
        child: GridView.builder(
          key: const PageStorageKey('page-overview'),
          controller: _scroll,
          padding: padding,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            childAspectRatio: aspect,
            mainAxisSpacing: rowGap,
            crossAxisSpacing: gap,
          ),
          itemCount: widget.itemCount,
          itemBuilder: widget.itemBuilder,
        ),
      );
    },
  );
}

class _RemovePageDialog extends StatefulWidget {
  const _RemovePageDialog({
    required this.page,
    required this.label,
    required this.onTrash,
  });

  final WritingPage page;
  final String label;
  final Future<bool> Function()? onTrash;

  @override
  State<_RemovePageDialog> createState() => _RemovePageDialogState();
}

class _RemovePageDialogState extends State<_RemovePageDialog> {
  bool saving = false;
  bool failed = false;

  Future<void> _move() async {
    final move = widget.onTrash;
    if (move == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() => saving = true);
    final saved = await move();
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        saving = false;
        failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.page.text.trimLeft();
    final end = text.indexOf('\n');
    final firstLine = end < 0 ? text : text.substring(0, end);
    final excerpt = firstLine.isEmpty
        ? (widget.page.notebookPhoto != null ? '사진 기록' : '빈 종이')
        : firstLine;
    final isDraft = widget.onTrash == null;
    return PopScope(
      canPop: !saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(isDraft ? '새 쪽을 지울까요?' : '${widget.label}을 휴지통으로 옮길까요?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(excerpt, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 12),
            Text(
              isDraft
                  ? '아직 저장되지 않은 쪽이에요.'
                  : failed
                  ? '옮기지 못했어요. 쪽은 목록에 남아 있어요.'
                  : '기록 관리의 휴지통에서 이 쪽을 복원할 수 있어요.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: saving ? null : _move,
            child: Text(
              isDraft
                  ? '지우기'
                  : saving
                  ? '옮기는 중'
                  : failed
                  ? '다시 시도'
                  : '이동',
            ),
          ),
        ],
      ),
    );
  }
}
