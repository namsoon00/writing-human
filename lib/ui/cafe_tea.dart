import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'paper.dart';
import 'paper_panel.dart';

// Western infusion guide from TeaSource, credited in docs/architecture.md.
enum CafeTea {
  green('녹차', '풀잎처럼 산뜻한 향 · 산지 예시 스리랑카', '79–85℃ · 2–3분', 2, Color(0xffb3a66a)),
  black('홍차', '구운 곡물처럼 구수한 향 · 산지 예시 윈난', '100℃ · 3–4분', 0, Color(0xffa46b36)),
  puer('숙보이차', '윈난에서 온 깊은 나무 향', '100℃ · 2–3분', 1, Color(0xff795443));

  const CafeTea(this.label, this.note, this.brew, this.cupAccent, this.color);
  final String label, note, brew;
  final int cupAccent;
  final Color color;
}

enum _BrewStep { choose, leaves, water, ready }

class CafeTeaCounter extends StatefulWidget {
  const CafeTeaCounter({super.key});

  @override
  State<CafeTeaCounter> createState() => _CafeTeaCounterState();
}

class _CafeTeaCounterState extends State<CafeTeaCounter> {
  CafeTea _tea = CafeTea.green;
  _BrewStep _step = _BrewStep.choose;

  void _advance() {
    switch (_step) {
      case _BrewStep.choose:
        setState(() => _step = _BrewStep.leaves);
      case _BrewStep.leaves:
        setState(() => _step = _BrewStep.water);
      case _BrewStep.water:
        setState(() => _step = _BrewStep.ready);
      case _BrewStep.ready:
        if (ModalRoute.isCurrentOf(context) == true) {
          Navigator.of(context).pop(_tea);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final action = switch (_step) {
      _BrewStep.choose => '찻잎 넣기',
      _BrewStep.leaves => '물 붓기',
      _BrewStep.water => '잔에 따르기',
      _BrewStep.ready => '창가로 가져가기',
    };
    return PaperPanel(
      header: const PaperPanelHeader(
        '차 우리기',
        backLabel: '카페로 돌아가기',
        allowWritingReturn: false,
      ),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 14),
              children: [
                Align(
                  child: Material(
                    color: Colors.transparent,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tea in CafeTea.values)
                          ChoiceChip(
                            label: Text(tea.label),
                            selected: tea == _tea,
                            onSelected: _step == _BrewStep.choose
                                ? (_) => setState(() => _tea = tea)
                                : null,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 19),
                Text(_tea.note, textAlign: TextAlign.center),
                const SizedBox(height: 5),
                Text(
                  '실물 기준 ${_tea.brew}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: brandInk),
                ),
                const SizedBox(height: 22),
                AspectRatio(
                  aspectRatio: 1.42,
                  child: ExcludeSemantics(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: _step.index.toDouble()),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 1850),
                      curve: Curves.easeInOut,
                      builder: (_, stage, _) =>
                          CustomPaint(painter: _TeaService(stage, _tea.color)),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  switch (_step) {
                    _BrewStep.choose => '마시고 싶은 차를 골라요.',
                    _BrewStep.leaves => '다관에 찻잎을 담았어요.',
                    _BrewStep.water => '찻잎이 풀리며 물빛이 바뀌어요.',
                    _BrewStep.ready => '한 잔을 우렸어요.',
                  },
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: muted),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: _advance, child: Text(action)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeaService extends CustomPainter {
  const _TeaService(this.stage, this.color);
  final double stage;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 320, size.height / 225);
    final fill = Paint()..isAntiAlias = true;
    void oval(Rect bounds, Color color) =>
        canvas.drawOval(bounds, fill..color = color);
    final table = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 320, 225),
      const Radius.circular(16),
    );
    canvas.drawRRect(table, fill..color = const Color(0xffa98160));
    canvas.clipRRect(table);
    for (var i = 0; i < 24; i++) {
      final y = 6.0 + i * 9;
      canvas.drawLine(
        Offset(0, y),
        Offset(320, y + math.sin(i) * 6),
        fill..color = const Color(0x24714731),
      );
    }
    oval(const Rect.fromLTWH(31, 154, 153, 35), const Color(0x4f523721));
    oval(const Rect.fromLTWH(206, 157, 88, 30), const Color(0x4f523721));
    // The open gaiwan lets the visitor see the colour spreading through the water.
    oval(const Rect.fromLTWH(34, 94, 146, 81), const Color(0xffcbcbb0));
    oval(const Rect.fromLTWH(34, 82, 146, 68), const Color(0xffe5dfc7));
    final brew = (stage - 1).clamp(0.0, 1.0);
    final drain = (stage - 2).clamp(0.0, 1.0);
    oval(
      const Rect.fromLTWH(49, 90, 116, 48),
      Color.lerp(const Color(0xffbfbc9c), color, brew * (1 - drain * .7))!,
    );
    for (var i = 0; i < 8; i++) {
      if (stage < (i + 2) / 11) break;
      final angle = i * 2.4;
      final drift = 15 + brew * (i % 3 + 2) * 5;
      canvas.save();
      canvas.translate(
        106 + math.cos(angle) * drift,
        112 + math.sin(angle) * drift * .31,
      );
      canvas.rotate(angle + brew * .75);
      oval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 7 + 10 * brew,
          height: 2 + 4 * brew,
        ),
        const Color(0xff616746),
      );
      canvas.restore();
    }
    oval(const Rect.fromLTWH(207, 139, 86, 43), const Color(0xffede3cc));
    oval(const Rect.fromLTWH(218, 118, 64, 52), const Color(0xffcfc5ad));
    oval(const Rect.fromLTWH(218, 111, 64, 30), const Color(0xfff5eedb));
    oval(
      const Rect.fromLTWH(225, 116, 50, 21),
      Color.lerp(const Color(0xffd5c7aa), color, drain)!,
    );
    if (brew > 0 && brew < 1) {
      canvas.drawLine(
        const Offset(117, 40),
        Offset(109, 108 - 17 * (1 - brew)),
        fill
          ..color = Color.fromARGB(
            (165 * math.sin(math.pi * brew)).round(),
            241,
            229,
            193,
          )
          ..strokeWidth = 3,
      );
    }
    if (drain > 0 && drain < 1) {
      final stream = Path()
        ..moveTo(151, 100)
        ..quadraticBezierTo(211, 71, 248, 124);
      canvas.drawPath(
        stream,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.9
          ..color = color.withValues(alpha: math.sin(math.pi * drain)),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TeaService oldDelegate) =>
      stage != oldDelegate.stage || color != oldDelegate.color;
}
