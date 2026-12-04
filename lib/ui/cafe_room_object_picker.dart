import 'package:flutter/material.dart';

import '../cafe/cafe_world.dart';
import 'paper.dart';
import 'paper_panel.dart';
import 'paper_search_field.dart';

class CafeRoomObjectPicker extends StatefulWidget {
  const CafeRoomObjectPicker({super.key, required this.objects, this.selected});

  final List<CafeObject> objects;
  final String? selected;

  @override
  State<CafeRoomObjectPicker> createState() => _CafeRoomObjectPickerState();
}

class _CafeRoomObjectPickerState extends State<CafeRoomObjectPicker> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  String? _category;

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim();
    final categories = {
      for (final object in widget.objects) object.type.category,
    };
    final matching = widget.objects
        .where(
          (o) =>
              (_category == null || o.type.category == _category) &&
              (query.isEmpty || o.label.contains(query)),
        )
        .toList();
    return PaperPanel(
      header: const PaperPanelHeader(
        '꾸밀 물건',
        backLabel: '공간 꾸미기',
        allowWritingReturn: false,
      ),
      child: Padding(
        padding: PaperLayout.headerInsets(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PaperSearchField(
              fieldKey: const ValueKey('room-object-search'),
              controller: _search,
              focusNode: _focus,
              hint: '물건 이름 검색',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                for (final category in [null, ...categories])
                  ChoiceChip(
                    label: Text(category ?? '전체'),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            const Divider(height: 1),
            Expanded(
              child: matching.isEmpty
                  ? const Center(child: Text('검색 조건에 맞는 물건이 없어요.'))
                  : ListView.builder(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: matching.length,
                      itemBuilder: (context, index) {
                        final object = matching[index];
                        return ListTile(
                          key: ValueKey('room-object-${object.id}'),
                          contentPadding: EdgeInsets.zero,
                          title: Text(object.label),
                          trailing: Icon(
                            object.id == widget.selected
                                ? Icons.check
                                : Icons.chevron_right,
                            color: brandInk,
                          ),
                          selected: object.id == widget.selected,
                          onTap: () => Navigator.pop(context, object.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
