import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../data/library_controller.dart';
import 'paper_panel.dart';

typedef CatalogOrderEntry = ({String key, String title, String author});

Future<void> showCatalogShelfOrganizer(
  BuildContext context,
  LibraryController controller,
  List<CatalogOrderEntry> entries, {
  String? selected,
}) => Navigator.of(context).push<void>(
  paperPanelRoute(
    (_) => _CatalogShelfOrganizer(
      controller: controller,
      entries: entries,
      selected: selected,
    ),
  ),
);

class _CatalogShelfOrganizer extends StatefulWidget {
  const _CatalogShelfOrganizer({
    required this.controller,
    required this.entries,
    required this.selected,
  });

  final LibraryController controller;
  final List<CatalogOrderEntry> entries;
  final String? selected;

  @override
  State<_CatalogShelfOrganizer> createState() => _CatalogShelfOrganizerState();
}

class _CatalogShelfOrganizerState extends State<_CatalogShelfOrganizer> {
  late final _entries = [...widget.entries];
  late String? _selected = widget.selected;
  bool _saving = false, _failed = false;

  void _move(int from, int to) {
    setState(() {
      final entry = _entries.removeAt(from);
      _entries.insert(to, entry);
      _selected = entry.key;
      _failed = false;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    // Keep IDs for works that are temporarily unavailable on this platform.
    final currentKeys = _entries.map((entry) => entry.key).toSet();
    final order = [
      for (final entry in _entries) entry.key,
      for (final key in widget.controller.library.worksShelfOrder)
        if (!currentKeys.contains(key)) key,
    ];
    final saved = await widget.controller.saveWorksShelfOrder(order);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _failed = !saved;
    });
    if (saved) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _entries.indexWhere(
      (entry) => entry.key == _selected,
    );
    return PopScope<void>(
      canPop: !_saving,
      child: PaperPanel(
        header: PaperPanelHeader(
          '작품 순서',
          backLabel: '작품',
          allowWritingReturn: false,
          canClose: !_saving,
        ),
        child: Column(
          children: [
            if (selectedIndex >= 0)
              ListTile(
                title: Text(_entries[selectedIndex].title),
                trailing: TextButton(
                  onPressed: _saving || selectedIndex == 0
                      ? null
                      : () => _move(selectedIndex, 0),
                  child: const Text('맨 앞으로'),
                ),
              ),
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                buildDefaultDragHandles: false,
                itemCount: _entries.length,
                onReorder: (from, to) {
                  final index = to > from ? to - 1 : to;
                  if (!_saving && from != index) _move(from, index);
                },
                itemBuilder: (context, index) {
                  final entry = _entries[index];
                  return ListTile(
                    key: ValueKey('works-order-${entry.key}'),
                    selected: _selected == entry.key,
                    onTap: _saving
                        ? null
                        : () => setState(() => _selected = entry.key),
                    title: Text(entry.title),
                    subtitle: Text(entry.author),
                    trailing: ReorderableDragStartListener(
                      index: index,
                      enabled: !_saving,
                      child: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(
                          CupertinoIcons.line_horizontal_3,
                          semanticLabel: '끌어서 순서 바꾸기',
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            PaperActionFooter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_failed)
                      Semantics(
                        liveRegion: true,
                        child: const Text('작품 순서를 저장하지 못했어요. 다시 시도해 주세요.'),
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed:
                            _saving || listEquals(_entries, widget.entries)
                            ? null
                            : _save,
                        child: Text(
                          _saving
                              ? '저장 중'
                              : _failed
                              ? '다시 저장'
                              : '완료',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
