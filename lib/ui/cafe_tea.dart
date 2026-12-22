import 'package:flutter/material.dart';

import '../cafe/cafe_tea.dart';
import '../cafe/cafe_view_controller.dart';
import 'cafe_product_mesh.dart';
import 'cafe_scene.dart';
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
    this.previewView,
    this.moment,
  });

  final CafeTea? initial;
  final bool atDesk, hasBrewedTea;
  final int teaSetIndex;
  final String? backLabel;
  final CafeViewController? previewView;
  final DateTime? moment;

  @override
  State<CafeTeaCounter> createState() => _CafeTeaCounterState();
}

class _CafeTeaCounterState extends State<CafeTeaCounter> {
  static const _featured = [CafeTea.saejak, CafeTea.hojicha, CafeTea.rooibos];
  static final _all = [
    ..._featured,
    ...CafeTea.values.where((tea) => !_featured.contains(tea)),
  ];
  late CafeTea _tea = widget.initial ?? CafeTea.saejak;
  CafeTeaFamily? _family;
  final _tray = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.initial != null && !_featured.contains(_tea)) {
      _family = _tea.family;
    }
  }

  @override
  void dispose() {
    _tray.dispose();
    super.dispose();
  }

  void _chooseFamily(CafeTeaFamily? family) {
    setState(() {
      _family = family;
      if (family != null && _tea.family != family) {
        _tea = CafeTea.values.firstWhere((tea) => tea.family == family);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_tray.hasClients) return;
      final index = family == null ? _all.indexOf(_tea) : 0;
      final offset = index * _tray.position.viewportDimension / 3;
      _tray.jumpTo(offset.clamp(0.0, _tray.position.maxScrollExtent));
    });
  }

  @override
  Widget build(BuildContext context) {
    final teas = _family == null
        ? _all
        : CafeTea.values.where((tea) => tea.family == _family).toList();
    return PaperPanel(
      header: PaperPanelHeader(
        '찻잎 고르기',
        backLabel:
            widget.backLabel ?? (widget.atDesk ? '책상으로 돌아가기' : '차 선반으로 돌아가기'),
        allowWritingReturn: false,
        action: (
          label: '차 정보',
          icon: Icons.info_outline,
          key: const ValueKey('cafe-tea-info'),
          onPressed: () => showCafeTeaInfo(context, _tea),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final trayHeight = (bounds.maxWidth * .38).clamp(112.0, 180.0);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.previewView case final preview?)
                  Expanded(
                    child: ClipRect(
                      child: CafeScene(
                        controller: preview,
                        deskOnly: true,
                        interactive: false,
                        showWritingMarker: false,
                        moment: widget.moment,
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: CafeTeaLeafPreview(
                          tea: _tea,
                          teaSetIndex: widget.teaSetIndex,
                        ),
                      ),
                    ),
                  ),
                Container(
                  height: trayHeight,
                  decoration: const BoxDecoration(
                    color: Color(0xffa77b50),
                    image: DecorationImage(
                      image: AssetImage(
                        'assets/images/cafe-walnut-longgrain.jpg',
                      ),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                        Color(0x38715a3f),
                        BlendMode.multiply,
                      ),
                    ),
                  ),
                  child: ListView.separated(
                    key: const ValueKey('cafe-tea-dishes'),
                    controller: _tray,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    itemCount: teas.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 5),
                    itemBuilder: (context, index) {
                      final tea = teas[index];
                      final selected = tea == _tea;
                      return Semantics(
                        button: true,
                        selected: selected,
                        child: InkWell(
                          key: ValueKey('cafe-tea-${tea.name}'),
                          onTap: () => setState(() => _tea = tea),
                          borderRadius: BorderRadius.circular(9),
                          child: AnimatedContainer(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 150),
                            width: ((bounds.maxWidth - 26) / 3).clamp(
                              90.0,
                              152.0,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0x32fff3d9)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: selected
                                    ? const Color(0xfff3d8a1)
                                    : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              children: [
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: CafeTeaLeafPreview(
                                      tea: tea,
                                      teaSetIndex: widget.teaSetIndex,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    4,
                                    0,
                                    4,
                                    4,
                                  ),
                                  child: Text(
                                    tea.label,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xfffff5e0),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('전체'),
                          selected: _family == null,
                          onSelected: (_) => _chooseFamily(null),
                        ),
                        for (final family in CafeTeaFamily.values) ...[
                          const SizedBox(width: 6),
                          ChoiceChip(
                            label: Text(family.label),
                            selected: _family == family,
                            onSelected: (_) => _chooseFamily(family),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.hasBrewedTea)
                        const Text(
                          '다관에 남은 차를 비우고 새 찻잎을 담아요.',
                          style: TextStyle(fontSize: 13, color: muted),
                          textAlign: TextAlign.center,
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
                              ? '${_tea.label} 담기'
                              : '찻잎을 책상으로 가져가기',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

Future<void> showCafeTeaInfo(BuildContext context, CafeTea tea) async {
  if (ModalRoute.isCurrentOf(context) != true) return;
  await Navigator.of(context).push(
    paperPanelRoute<void>(
      (_) => PaperPanel(
        header: PaperPanelHeader(
          tea.label,
          backLabel: '차로 돌아가기',
          allowWritingReturn: false,
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 16),
          children: [
            Text(tea.origin, style: const TextStyle(color: muted)),
            const SizedBox(height: 16),
            _TeaNote(
              '향과 맛',
              tea.aroma,
              leading: DecoratedBox(
                decoration: BoxDecoration(
                  color: tea.color,
                  shape: BoxShape.circle,
                  border: Border.all(color: line),
                ),
                child: const SizedBox.square(dimension: 13),
              ),
            ),
            _TeaNote('찻잎 이야기', tea.story),
            _TeaNote(
              '집에서 첫 잔 우리기',
              '${tea.brew}\n${tea.tip}\n찻잎 양과 온도·시간은 제품 안내와 입맛에 맞춰 조절해요. 카페에서는 잠깐 기다리면 차가 우러나요.',
            ),
            _TeaNote(
              '카페인',
              tea.family.caffeinated
                  ? '찻잎에 들어 있어요. 잎의 양과 우리는 조건에 따라 달라져요.'
                  : '원료인 루이보스에는 자연적으로 들어 있지 않아요.',
            ),
            Text(
              '참고 · ${tea.reference}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
        ),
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
        const SizedBox(height: 6),
        Text(body, style: const TextStyle(height: 1.6)),
      ],
    ),
  );
}
