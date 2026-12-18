import 'package:flutter/material.dart';
import 'paper.dart';
import 'paper_panel.dart';

/// A small gallery of rendered models, with one selection per family.
class CafeDeskAppearance extends StatelessWidget {
  const CafeDeskAppearance({
    super.key,
    required this.teaSet,
    required this.current,
  });

  final bool teaSet;
  final int current;

  @override
  Widget build(BuildContext context) {
    final names = teaSet
        ? const ['아이보리 도자기', '청자', '갈색 유약']
        : const ['아이보리 도자기', '원목', '청자'];
    final assets = teaSet
        ? const [
            'cafe-tea-set-ivory',
            'cafe-tea-set-celadon',
            'cafe-tea-set-chestnut',
          ]
        : const [
            'cafe-pen-holder-ivory',
            'cafe-pen-holder-oak',
            'cafe-pen-holder-celadon',
          ];
    return PaperPanel(
      header: PaperPanelHeader(
        teaSet ? '차 세트 고르기' : '펜통 고르기',
        backLabel: '책상으로 돌아가기',
        allowWritingReturn: false,
      ),
      child: ListView.separated(
        padding: const EdgeInsets.all(18),
        itemCount: names.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) => Semantics(
          button: true,
          selected: i == current,
          child: InkWell(
            key: ValueKey('cafe-desk-appearance-$i'),
            onTap: () => Navigator.of(context).pop(i),
            borderRadius: BorderRadius.circular(6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: AspectRatio(
                    aspectRatio: 1.65,
                    child: Image.asset(
                      'assets/images/${assets[i]}.webp',
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Expanded(child: Text(names[i])),
                      if (i == current)
                        const Icon(Icons.check, color: brandInk),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
