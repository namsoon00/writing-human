import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../cafe/cafe_visit.dart';
import '../cafe/cafe_world.dart';
import 'paper.dart';
import 'paper_panel.dart';

class CafeGuideAction {
  const CafeGuideAction(this.id, this.label, {this.icon});

  final Object id;
  final String label;
  final IconData? icon;

  Key get key => ValueKey(switch (id) {
    CafeTarget(:final seat) when seat != null => 'cafe-seat-${seat.name}',
    CafeTarget(:final name) => 'cafe-guide-$name',
    CafeWorld.stoneStackId => 'cafe-guide-stone-stack',
    'character' => 'cafe-pick-character',
    String name when name.startsWith('home:') =>
      'cafe-ritual-${name.substring(5)}',
    _ => 'cafe-guide-$id',
  });
}

class CafeGuide extends StatefulWidget {
  const CafeGuide({
    super.key,
    required this.inCourtyard,
    required this.barefoot,
    this.resumeTrail = false,
    required this.nearby,
    required this.deskActions,
    this.reading = const [],
    required this.settings,
    this.roomAction,
    this.onChoose,
  });

  final bool inCourtyard, barefoot, resumeTrail;
  final List<CafeGuideAction> nearby, deskActions, settings, reading;
  final CafeGuideAction? roomAction;
  final ValueChanged<Object>? onChoose;

  @override
  State<CafeGuide> createState() => _CafeGuideState();
}

class _CafeGuideState extends State<CafeGuide> {
  late bool _yard = widget.inCourtyard;
  bool _showNearby = false;
  static const _tea = CafeGuideAction('window-tea', '차 한 잔');
  static const _notebook = 'desk-notebook';
  static const _recommendation = CafeGuideAction(
    CafeTarget.recommendations,
    '추천 서가',
  );
  CafeGuideAction get _trail => CafeGuideAction(
    CafeTarget.trail,
    widget.resumeTrail ? '산책 이어가기' : '황토길 산책',
  );
  static const _brewing = CafeGuideAction(CafeTarget.brew, '차 우리기');
  static const _readingSeat = CafeGuideAction(CafeTarget.shared, '작은 읽기 자리');
  static const _writing = CafeGuideAction(CafeTarget.window, '창가에서 쓰기');
  static const _pond = CafeGuideAction(CafeTarget.pond, '연못 바라보기');
  static const _meditation = CafeGuideAction(CafeTarget.meditation, '명상 자리');

  void _choose(CafeGuideAction action) {
    widget.onChoose?.call(action.id);
    Navigator.of(context).pop(action.id);
  }

  Future<void> _openSettings() async {
    final route = paperPanelRoute<Object>(
      (_) => _CafeGuideSettings(widget.settings),
    );
    final action = await Navigator.of(context).push(route);
    await route.completed;
    if (action != null && mounted && ModalRoute.isCurrentOf(context) == true) {
      Navigator.of(context).pop(action);
    }
  }

  Widget _chip(CafeGuideAction action) => OutlinedButton(
    key: action.key,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, PaperLayout.minTarget),
      backgroundColor: _yard
          ? const Color(0xffedf0e6)
          : const Color(0xfff3ebdc),
      side: BorderSide(
        color: _yard ? const Color(0xffcbd4c3) : const Color(0xffdcd0bd),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: action.icon == null ? 11 : 8,
        vertical: 8,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      foregroundColor: _yard ? const Color(0xff354d3b) : brandInk,
    ),
    onPressed: () => _choose(action),
    child: Wrap(
      spacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (action.icon case final icon?) Icon(icon, size: 17),
        Text(
          action.label,
          style: TextStyle(fontSize: action.icon == null ? 14 : 13),
        ),
      ],
    ),
  );

  Widget _group(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 1, color: line),
        const SizedBox(height: 13),
        Text(title, style: const TextStyle(fontSize: 17, color: muted)),
        const SizedBox(height: 7),
        PaperActionBar(children: children),
      ],
    ),
  );

  Widget _tab(String label, {required bool yard}) => Expanded(
    child: Semantics(
      selected: _yard == yard,
      child: TextButton(
        key: ValueKey(yard ? 'cafe-guide-yard-tab' : 'cafe-guide-room-tab'),
        onPressed: () => setState(() => _yard = yard),
        style: TextButton.styleFrom(
          foregroundColor: _yard == yard
              ? (yard ? const Color(0xff45604a) : brandInk)
              : muted,
          padding: EdgeInsets.zero,
          minimumSize: const Size(48, PaperLayout.minTarget),
          shape: const RoundedRectangleBorder(),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 7),
            Container(
              width: 48,
              height: 2,
              color: _yard != yard
                  ? Colors.transparent
                  : (yard ? const Color(0xff45604a) : brandInk),
            ),
          ],
        ),
      ),
    ),
  );

  List<CafeGuideAction> _moreIn(bool currentRoom) {
    const featured = {
      CafeTarget.recommendations,
      CafeTarget.window,
      CafeTarget.brew,
      CafeTarget.shared,
      CafeTarget.trail,
      CafeTarget.pond,
      CafeTarget.meditation,
    };
    return [
      for (final target in CafeTarget.values)
        if (target.inCourtyard == _yard &&
            target.seat?.availableSeat == target.seat &&
            !featured.contains(target) &&
            (currentRoom ||
                (target != CafeTarget.courtyard &&
                    target != CafeTarget.cafeReturn)))
          CafeGuideAction(target, switch (target) {
            CafeTarget.courtyard => '뜰로 걷기',
            CafeTarget.cafeReturn => '카페로 돌아가기',
            CafeTarget.tea => '뜰에서 차 따르기',
            CafeTarget.barefoot => widget.barefoot ? '신발 신기' : '신발 벗기',
            CafeTarget.bell => '종 울리기',
            _ => target.label,
          }),
      if (_yard &&
          !widget.nearby.any(
            (action) => currentRoom && action.id == CafeWorld.stoneStackId,
          ))
        const CafeGuideAction(CafeWorld.stoneStackId, '돌탑 쌓기'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final currentRoom = _yard == widget.inCourtyard;
    final nearby = currentRoom ? widget.nearby : const <CafeGuideAction>[];
    final desk = [
      for (final action in widget.deskActions)
        if ((currentRoom ||
                action.id == _notebook ||
                action.id.toString().startsWith('home:')) &&
            !nearby.any((item) => item.id == action.id))
          action,
    ];
    final shortCards = _yard
        ? [(_pond, 'pond'), (_meditation, 'meditation')]
        : [(_writing, 'writing'), (_tea, 'tea')];
    PaperNavigationScope.maybeOf(context)?.name(context, '공간 둘러보기');
    return PaperPanel(
      color: const Color(0xfff8f3e9),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
        child: PaperHeaderRow(
          compactActions: true,
          children: [
            PaperBackButton(label: widget.inCourtyard ? '뜰로 돌아가기' : '카페로 돌아가기'),
            const Expanded(
              child: PaperPanelTitle(
                '공간 둘러보기',
                fontSize: PaperLayout.screenTitleSize,
              ),
            ),
            IconButton(
              key: const ValueKey('cafe-guide-settings'),
              tooltip: '공간 설정',
              onPressed: _openSettings,
              icon: const Icon(Icons.tune_outlined, color: brandInk),
            ),
          ],
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Row(children: [_tab('카페', yard: false), _tab('뜰', yard: true)]),
                const Divider(height: 1, color: line),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey(_yard),
              padding: const EdgeInsets.fromLTRB(20, 15, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if ((currentRoom ? widget.roomAction : null)
                      case final action?) ...[
                    PaperActionBar(children: [_chip(action)]),
                    const SizedBox(height: 12),
                  ],
                  _GuideCard(
                    action: _yard ? _trail : _recommendation,
                    picture: _yard ? 'trail' : 'shelf',
                    subtitle: _yard
                        ? widget.resumeTrail
                              ? '멈춘 자리부터 걷기'
                              : '천천히 한 바퀴 걷기'
                        : '책을 펼쳐 전문 읽기',
                    yard: _yard,
                    onTap: () => _choose(_yard ? _trail : _recommendation),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, bounds) {
                      final shareRow =
                          bounds.maxWidth >= 300 &&
                          MediaQuery.textScalerOf(context).scale(15) <= 21;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final (action, picture) in shortCards)
                            SizedBox(
                              width: shareRow
                                  ? (bounds.maxWidth - 10) / 2
                                  : bounds.maxWidth,
                              child: _GuideCard(
                                action: action,
                                picture: picture,
                                onTap: () => _choose(action),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  if (!_yard)
                    _group('책과 차', [
                      _chip(_readingSeat),
                      _chip(_brewing),
                      for (final action in widget.reading) _chip(action),
                    ]),
                  if (nearby.isNotEmpty)
                    _group('손이 닿는 곳', [
                      for (final action
                          in _showNearby ? nearby : nearby.take(3))
                        _chip(action),
                      if (nearby.length > 3)
                        TextButton(
                          key: const ValueKey('cafe-guide-more-nearby'),
                          onPressed: () => setState(() {
                            _showNearby = !_showNearby;
                          }),
                          child: Text(_showNearby ? '접기' : '물건 더 보기'),
                        ),
                    ]),
                  _group('다른 자리와 행동', [
                    for (final action in _moreIn(currentRoom)) _chip(action),
                  ]),
                  if (desk.isNotEmpty)
                    _group('책상과 기록', [
                      for (final action in desk) _chip(action),
                    ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.action,
    required this.picture,
    required this.onTap,
    this.subtitle,
    this.yard = false,
  });

  final CafeGuideAction action;
  final String picture;
  final VoidCallback onTap;
  final String? subtitle;
  final bool yard;

  @override
  Widget build(BuildContext context) {
    final featured = subtitle != null;
    final thumbnail = Image.asset(
      'assets/images/cafe-guide-$picture.webp',
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );
    return Material(
      color: const Color(0xfffffaf1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: const BorderSide(color: Color(0xffe5d8c6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: action.key,
        onTap: onTap,
        child: featured
            ? ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 208),
                child: Stack(
                  fit: StackFit.passthrough,
                  children: [
                    Positioned.fill(child: thumbnail),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [.20, .55, 1],
                            colors: [
                              Colors.transparent,
                              const Color(0x3033241b),
                              yard
                                  ? const Color(0xff242a1d)
                                  : const Color(0xff2c1f15),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Container(
                      alignment: Alignment.bottomCenter,
                      constraints: const BoxConstraints(minHeight: 220),
                      padding: const EdgeInsets.fromLTRB(16, 40, 16, 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  action.label,
                                  style: const TextStyle(
                                    fontSize: 26,
                                    color: Color(0xfffff8eb),
                                  ),
                                ),
                                Text(
                                  subtitle!,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xfffff1de),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const CircleAvatar(
                            radius: 20,
                            backgroundColor: Color(0xffecdbba),
                            foregroundColor: brandInk,
                            child: Icon(Icons.arrow_forward, size: 21),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 108, child: thumbnail),
                  Container(
                    constraints: const BoxConstraints(
                      minHeight: PaperLayout.minTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    child: Row(
                      children: [
                        Expanded(child: Text(action.label)),
                        const Icon(Icons.chevron_right, size: 18, color: muted),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CafeGuideSettings extends StatelessWidget {
  const _CafeGuideSettings(this.actions);

  final List<CafeGuideAction> actions;

  @override
  Widget build(BuildContext context) => PaperPanel(
    header: const PaperPanelHeader(
      '공간 설정',
      backLabel: '공간 둘러보기',
      allowWritingReturn: false,
    ),
    child: ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        for (final action in actions)
          ListTile(
            key: action.key,
            title: Text(action.label),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => Navigator.of(context).pop(action.id),
          ),
        const Divider(color: line),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Text(
            '보행 데이터 · ACCAD / The Ohio State University\n'
            'Open Motion Project의 동작을 카페 아바타에 맞췄어요.',
            style: TextStyle(fontSize: 13, height: 1.5),
          ),
        ),
        PaperActionBar(
          children: [
            for (final entry in const {
              '원본 자료':
                  'https://accad.osu.edu/research/motion-lab/mocap-system-and-data',
              'CC BY 3.0': 'https://creativecommons.org/licenses/by/3.0/',
            }.entries)
              TextButton(
                onPressed: () => launchUrl(
                  Uri.parse(entry.value),
                  mode: LaunchMode.externalApplication,
                ),
                child: Text(entry.key),
              ),
          ],
        ),
      ],
    ),
  );
}
