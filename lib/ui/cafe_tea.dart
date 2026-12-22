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
  static const _featured = [CafeTea.saejak, CafeTea.hojicha, CafeTea.dongDing];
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
          onPressed: () async {
            final choose = await showCafeTeaInfo(
              context,
              _tea,
              teaSetIndex: widget.teaSetIndex,
              canChoose: true,
              hasBrewedTea: widget.hasBrewedTea,
            );
            if (choose &&
                context.mounted &&
                ModalRoute.isCurrentOf(context) == true) {
              Navigator.of(context).pop(_tea);
            }
          },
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
                        teaPreview: _tea,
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

Future<bool> showCafeTeaInfo(
  BuildContext context,
  CafeTea tea, {
  int teaSetIndex = 0,
  bool canChoose = false,
  bool hasBrewedTea = false,
}) async {
  if (ModalRoute.isCurrentOf(context) != true) return false;
  final route = paperPanelRoute<bool>(
    (_) => _TeaInfoPage(
      tea: tea,
      teaSetIndex: teaSetIndex,
      canChoose: canChoose,
      hasBrewedTea: hasBrewedTea,
    ),
  );
  final chosen = await Navigator.of(context).push(route);
  await route.completed;
  return chosen ?? false;
}

class _TeaInfoPage extends StatelessWidget {
  const _TeaInfoPage({
    required this.tea,
    required this.teaSetIndex,
    required this.canChoose,
    required this.hasBrewedTea,
  });
  final CafeTea tea;
  final int teaSetIndex;
  final bool canChoose, hasBrewedTea;

  @override
  Widget build(BuildContext context) => PaperPanel(
    header: PaperPanelHeader(
      tea.label,
      backLabel: '차로 돌아가기',
      allowWritingReturn: false,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            children: [
              _TeaTastingTray(tea: tea, teaSetIndex: teaSetIndex),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xfff7f0e1),
                  border: Border.all(color: line),
                ),
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 84,
                        child: _TeaOriginIllustration(tea: tea),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tea.origin,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            tea.family.label,
                            style: const TextStyle(color: muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _TeaNote('향과 맛', tea.aroma),
              _TeaNote('우리는 법', tea.brew),
              const Divider(height: 20),
              _TeaNote('찻잎 이야기', tea.story),
              _TeaNote('맛보는 법', tea.tip),
              _TeaNote(
                '카페인',
                tea.family.caffeinated
                    ? '찻잎에 들어 있어요. 잎의 양과 우리는 조건에 따라 달라져요.'
                    : '원료인 루이보스에는 자연적으로 들어 있지 않아요.',
              ),
              Text(
                '온도·시간은 집에서 첫 잔을 우리기 위한 기준이에요. 카페에서는 잠깐 기다리면 차가 우러나요.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: muted),
              ),
              const SizedBox(height: 8),
              Text(
                '참고 · ${tea.reference}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ),
        ),
        if (canChoose)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton(
              key: const ValueKey('cafe-tea-info-choose'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(hasBrewedTea ? '다관 비우고 이 차 우리기' : '이 차 우리기'),
            ),
          ),
      ],
    ),
  );
}

class _TeaOriginIllustration extends StatelessWidget {
  const _TeaOriginIllustration({required this.tea});
  final CafeTea tea;

  @override
  Widget build(BuildContext context) {
    final index = tea.index;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: 400,
          height: 300,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment(
                (index % 3) - 1.0,
                -1 + (index ~/ 3) * 2 / 3,
              ),
              minWidth: 1200,
              maxWidth: 1200,
              minHeight: 1200,
              maxHeight: 1200,
              child: Image.asset(
                'assets/images/cafe-tea-origin-atlas.webp',
                width: 1200,
                height: 1200,
                fit: BoxFit.fill,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TeaTastingTray extends StatelessWidget {
  const _TeaTastingTray({required this.tea, required this.teaSetIndex});
  final CafeTea tea;
  final int teaSetIndex;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Color(0xff997b59),
      image: DecorationImage(
        image: AssetImage('assets/images/cafe-walnut-longgrain.jpg'),
        fit: BoxFit.cover,
        colorFilter: ColorFilter.mode(Color(0x38715a3f), BlendMode.multiply),
      ),
    ),
    child: SizedBox(
      height: (MediaQuery.sizeOf(context).height * .28).clamp(136.0, 230.0),
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 330,
          height: 222,
          child: Stack(
            children: [
              Positioned(
                top: 6,
                right: 98,
                width: 134,
                height: 116,
                child: _specimen(
                  CafeTeaCupPreview(tea: tea, teaSetIndex: teaSetIndex),
                  '찻물',
                ),
              ),
              Positioned(
                left: 4,
                bottom: 7,
                width: 152,
                height: 118,
                child: _specimen(
                  CafeTeaLeafPreview(tea: tea, teaSetIndex: teaSetIndex),
                  '마른 찻잎',
                ),
              ),
              Positioned(
                right: 4,
                bottom: 7,
                width: 152,
                height: 118,
                child: _specimen(
                  CafeTeaLeafPreview(
                    tea: tea,
                    teaSetIndex: teaSetIndex,
                    wet: true,
                  ),
                  '우린 찻잎',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _specimen(Widget model, String label) => Column(
    children: [
      Expanded(
        child: FittedBox(fit: BoxFit.contain, child: model),
      ),
      Text(
        label,
        style: const TextStyle(color: Color(0xfffff5df), fontSize: 13),
      ),
    ],
  );
}

class _TeaNote extends StatelessWidget {
  const _TeaNote(this.label, this.body);
  final String label, body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: brandInk, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(body, style: const TextStyle(height: 1.6)),
      ],
    ),
  );
}
