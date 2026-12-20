import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/library_controller.dart';
import '../data/model.dart';
import '../data/shelf_placements.dart';
import 'bookshelf.dart';
import 'paper_panel.dart';

Future<void> showShelfOrganizer(
  BuildContext context,
  LibraryController controller,
) => Navigator.of(
  context,
).push<void>(paperPanelRoute((_) => _ShelfOrganizer(controller: controller)));

class _ShelfOrganizer extends StatefulWidget {
  const _ShelfOrganizer({required this.controller});
  final LibraryController controller;

  @override
  State<_ShelfOrganizer> createState() => _ShelfOrganizerState();
}

class _ShelfOrganizerState extends State<_ShelfOrganizer> {
  String? _selected;
  bool _choosingPlace = false;
  LibraryController get _controller => widget.controller;

  void _changeDisplay(
    Map<String, ShelfPlacement> placements,
    ShelfDisplay display,
  ) {
    final id = _selected!;
    final placement = placements[id]!;
    if (display == placement.display) return;
    placements[id] = (
      row: placement.row,
      order: placement.order,
      display: display,
    );
    _controller.saveShelfPlacements(placements);
  }

  void _moveToShelf(Map<String, ShelfPlacement> placements, int row) {
    final id = _selected!;
    final placement = placements[id]!;
    if (row == placement.row) return;
    final last = placements.values
        .where((item) => item.row == row)
        .fold(-1, (order, item) => math.max(order, item.order));
    placements[id] = (row: row, order: last + 1, display: placement.display);
    _controller.saveShelfPlacements(placements);
  }

  void _reorder(
    Map<String, ShelfPlacement> placements,
    List<String> ids,
    int index,
    int offset,
  ) {
    final id = ids.removeAt(index);
    ids.insert(index + offset, id);
    for (var i = 0; i < ids.length; i++) {
      final placement = placements[ids[i]]!;
      placements[ids[i]] = (
        row: placement.row,
        order: i,
        display: placement.display,
      );
    }
    _controller.saveShelfPlacements(placements);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final placements = resolveShelfPlacements(_controller.library);
      final placement = placements[_selected];
      final locked = _controller.saving || _controller.saveError != null;
      final source = _controller.library.sourceBooks
          .where((book) => book.id == _selected)
          .firstOrNull;
      final title =
          source?.title ??
          _controller.library.visibleBooks
              .where((book) => book.id == _selected)
              .firstOrNull
              ?.title;
      final rows = placements.values.map((item) => item.row).toSet().toList()
        ..sort();
      final rowBooks = placement == null
          ? <String>[]
          : shelfBooksInOrder(placements, placement.row);
      final choosing = _choosingPlace && placement != null && !locked;
      final position = rowBooks.indexOf(_selected ?? '');
      return PopScope<void>(
        canPop: !locked,
        child: PaperPanel(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: PaperPanelHeader(
                  '책장 정리',
                  canClose: !locked,
                  backLabel: '책장',
                  allowWritingReturn: false,
                  action: !choosing && placement != null && !locked
                      ? (
                          label: '놓을 자리 고르기',
                          icon: CupertinoIcons.arrow_right,
                          key: const ValueKey('shelf-choose-position'),
                          onPressed: () =>
                              setState(() => _choosingPlace = true),
                        )
                      : null,
                ),
              ),
              Expanded(
                flex: 3,
                child: Bookshelf(
                  controller: _controller,
                  query: '',
                  organizing: true,
                  allowPlacement: true,
                  placingBookId: choosing ? _selected : null,
                  onPlaced: () {
                    if (_choosingPlace) setState(() => _choosingPlace = false);
                  },
                  selectedBookId: _selected,
                  onOpen: (_) {},
                  onShelfBookId: (id) => setState(() => _selected = id),
                ),
              ),
              if (_controller.saveError != null)
                Column(
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: const Text('책장 배치를 저장하지 못했어요.'),
                    ),
                    TextButton(
                      onPressed: _controller.retrySave,
                      child: const Text('다시 저장'),
                    ),
                  ],
                )
              else if (choosing)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: Column(
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: const Text('책 사이 또는 선반 끝을 눌러 주세요.'),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _choosingPlace = false),
                        child: const Text('취소'),
                      ),
                    ],
                  ),
                )
              else if (title == null || placement == null)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 10, 16, 18),
                  child: Text('정리할 책을 눌러 주세요.'),
                )
              else
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Column(
                      children: [
                        Text(
                          source == null ? '쓰는 책' : '읽는 책',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          children: [
                            for (final (display, label) in const [
                              (ShelfDisplay.cover, '표지로 세우기'),
                              (ShelfDisplay.spine, '책등으로 꽂기'),
                              (ShelfDisplay.stack, '눕혀 놓기'),
                            ])
                              ChoiceChip(
                                selected: placement.display == display,
                                label: Text(label),
                                onSelected: locked
                                    ? null
                                    : (_) =>
                                          _changeDisplay(placements, display),
                              ),
                          ],
                        ),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            IconButton(
                              tooltip: '앞으로 옮기기',
                              onPressed: locked || position <= 0
                                  ? null
                                  : () => _reorder(
                                      placements,
                                      rowBooks,
                                      position,
                                      -1,
                                    ),
                              icon: const Icon(CupertinoIcons.chevron_left),
                            ),
                            PopupMenuButton<int>(
                              key: const ValueKey('shelf-destination'),
                              enabled: !locked,
                              tooltip: '선반 옮기기',
                              onSelected: (row) =>
                                  _moveToShelf(placements, row),
                              itemBuilder: (_) => [
                                for (var i = 0; i < rows.length; i++)
                                  CheckedPopupMenuItem(
                                    value: rows[i],
                                    checked: rows[i] == placement.row,
                                    child: Text('${i + 1}번째 선반'),
                                  ),
                                PopupMenuItem(
                                  value: rows.last + 1,
                                  child: const Text('새 선반'),
                                ),
                              ],
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${rows.indexOf(placement.row) + 1}번째 선반',
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(
                                        CupertinoIcons.chevron_down,
                                        size: 13,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: '뒤로 옮기기',
                              onPressed:
                                  locked ||
                                      position < 0 ||
                                      position >= rowBooks.length - 1
                                  ? null
                                  : () => _reorder(
                                      placements,
                                      rowBooks,
                                      position,
                                      1,
                                    ),
                              icon: const Icon(CupertinoIcons.chevron_right),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
