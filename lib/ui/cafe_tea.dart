import 'package:flutter/material.dart';

import '../cafe/cafe_tea.dart';
import 'cafe_product_mesh.dart';
import 'paper.dart';
import 'paper_panel.dart';

class CafeTeaCounter extends StatefulWidget {
  const CafeTeaCounter({
    super.key,
    this.initial,
    this.atDesk = true,
    this.hasBrewedTea = false,
    this.teaSetIndex = 0,
    this.backLabel,
  });

  final CafeTea? initial;
  final bool atDesk, hasBrewedTea;
  final int teaSetIndex;
  final String? backLabel;

  @override
  State<CafeTeaCounter> createState() => _CafeTeaCounterState();
}

class _CafeTeaCounterState extends State<CafeTeaCounter> {
  late CafeTea _tea = widget.initial ?? CafeTea.saejak;

  @override
  Widget build(BuildContext context) => PaperPanel(
    header: PaperPanelHeader(
      '찻잎 고르기',
      backLabel:
          widget.backLabel ?? (widget.atDesk ? '책상으로 돌아가기' : '차 선반으로 돌아가기'),
      allowWritingReturn: false,
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 16),
              children: [
                Wrap(
                  spacing: 7,
                  runSpacing: 5,
                  children: [
                    for (final family in CafeTeaFamily.values)
                      ChoiceChip(
                        label: Text(family.label),
                        selected: _tea.family == family,
                        onSelected: (_) {
                          if (_tea.family != family) {
                            setState(
                              () => _tea = CafeTea.values.firstWhere(
                                (tea) => tea.family == family,
                              ),
                            );
                          }
                        },
                      ),
                  ],
                ),
                if (CafeTea.values
                        .where((tea) => tea.family == _tea.family)
                        .length >
                    1) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 5,
                    children: [
                      for (final tea in CafeTea.values.where(
                        (tea) => tea.family == _tea.family,
                      ))
                        ChoiceChip(
                          key: ValueKey('cafe-tea-${tea.name}'),
                          label: Text(tea.label),
                          selected: tea == _tea,
                          onSelected: (_) => setState(() => _tea = tea),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _tea.label,
                            key: const ValueKey('cafe-tea-name'),
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(color: brandInk),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _tea.origin,
                            style: const TextStyle(color: muted),
                          ),
                        ],
                      ),
                    ),
                    RepaintBoundary(
                      child: CafeTeaLeafPreview(
                        tea: _tea,
                        teaSetIndex: widget.teaSetIndex,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _TeaNote(
                  '향과 맛',
                  _tea.aroma,
                  leading: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _tea.color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: brandInk.withValues(alpha: .18),
                      ),
                    ),
                    child: const SizedBox.square(dimension: 13),
                  ),
                ),
                _TeaNote('찻잎 이야기', _tea.story),
                _TeaNote(
                  '집에서 첫 잔 우리기',
                  '${_tea.brew}\n${_tea.tip}\n'
                      '찻잎 양과 온도·시간은 제품 안내와 입맛에 맞춰 조절해요. '
                      '카페에서는 잠깐 기다리면 차가 우러나요.',
                ),
                _TeaNote(
                  '카페인',
                  _tea.family.caffeinated
                      ? '찻잎에 들어 있어요. 잎의 양과 우리는 조건에 따라 달라져요.'
                      : '원료인 루이보스에는 자연적으로 들어 있지 않아요.',
                ),
                Text(
                  '참고 · ${_tea.reference}',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.hasBrewedTea)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 5),
                    child: Text(
                      '다관에 남은 차를 비우고 새 찻잎을 담아요.',
                      style: TextStyle(fontSize: 13, color: muted),
                      textAlign: TextAlign.center,
                    ),
                  ),
                FilledButton(
                  key: const ValueKey('cafe-tea-select'),
                  onPressed: () {
                    if (ModalRoute.isCurrentOf(context) == true) {
                      Navigator.of(context).pop(_tea);
                    }
                  },
                  child: Text(
                    widget.hasBrewedTea
                        ? '다관 비우고 찻잎 바꾸기'
                        : widget.atDesk
                        ? '다관에 찻잎 넣기'
                        : '찻잎을 책상으로 가져가기',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _TeaNote extends StatelessWidget {
  const _TeaNote(this.label, this.body, {this.leading});
  final String label, body;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 7)],
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: brandInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(body, style: const TextStyle(height: 1.6)),
      ],
    ),
  );
}
