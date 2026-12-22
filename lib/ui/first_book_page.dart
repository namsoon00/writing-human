import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'paper.dart';
import 'paper_panel.dart';

/// The first book is a real writing book. Only its title and cover are
/// needed before opening the selected passage.
class FirstBookPage extends StatefulWidget {
  const FirstBookPage({super.key, required this.onSave});

  final Future<bool> Function(String title, int cover) onSave;

  @override
  State<FirstBookPage> createState() => _FirstBookPageState();
}

class _FirstBookPageState extends State<FirstBookPage> {
  final _title = TextEditingController(text: '마음에 남은 문장들');
  final _form = GlobalKey<FormState>();
  int _cover = 0;
  bool _saving = false, _failed = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving ||
        !_title.value.composing.isCollapsed ||
        !_form.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _failed = false;
    });
    final saved = await widget.onSave(_title.text.trim(), _cover);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _failed = !saved;
    });
    if (saved) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: PaperPanel(
      header: PaperPanelHeader(
        '첫 책 만들기',
        backLabel: '첫 필사',
        canClose: !_saving,
        allowWritingReturn: false,
      ),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Form(
                key: _form,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final sampleWidth = math.min(78.0, (box.maxWidth - 24) / 3);
                    final title = _title.text.trim();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: BookCover(
                            title: title,
                            variant: _cover,
                            width: math.min(172.0, box.maxWidth * .54),
                          ),
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          key: const ValueKey('first-book-title'),
                          controller: _title,
                          enabled: !_saving,
                          maxLength: 80,
                          decoration: const InputDecoration(
                            labelText: '책 이름',
                            counterText: '',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? '책 이름을 입력해 주세요.'
                              : null,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 24),
                        const Text('표지', style: TextStyle(color: muted)),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final (index, name) in coverNames.indexed)
                              Semantics(
                                button: true,
                                selected: _cover == index,
                                label: name,
                                child: InkWell(
                                  key: ValueKey('first-book-cover-$index'),
                                  onTap: _saving
                                      ? null
                                      : () => setState(() => _cover = index),
                                  child: Padding(
                                    padding: const EdgeInsets.all(3),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: _cover == index
                                                  ? brandInk
                                                  : Colors.transparent,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              3,
                                            ),
                                          ),
                                          child: BookCover(
                                            title: '',
                                            width: sampleWidth - 6,
                                            variant: index,
                                            materialPreview: true,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        SizedBox(
                                          width: sampleWidth,
                                          child: Text(
                                            const ['밤색', '아이보리', '푸른색'][index],
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: muted,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: PaperActionFooter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_failed)
                    const Text(
                      '책을 저장하지 못했어요. 다시 시도해 주세요.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: burgundy, fontSize: 13),
                    ),
                  FilledButton(
                    key: const ValueKey('first-book-confirm'),
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? '저장 중' : '책 만들고 쓰기'),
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
