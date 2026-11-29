import 'package:flutter/material.dart';

import 'paper.dart';
import 'paper_panel.dart';

class CafeDeskPenChoice extends StatelessWidget {
  const CafeDeskPenChoice({super.key, required this.selected});

  final int selected;

  @override
  Widget build(BuildContext context) => PaperPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: PaperPanelHeader(
            '만년필 고르기',
            backLabel: '카페',
            allowWritingReturn: false,
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
            itemCount: penColors.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) => ListTile(
              key: ValueKey('cafe-desk-pen-$index'),
              minTileHeight: 78,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              selected: index == selected,
              leading: Icon(Icons.draw_outlined, color: penColors[index]),
              title: Text(
                const ['먹빛', '갈색', '푸른빛'][index],
                style: TextStyle(fontSize: 21, color: penColors[index]),
              ),
              trailing: index == selected ? const Icon(Icons.check) : null,
              onTap: () => Navigator.of(context).pop(index),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The writing surface sits against the same quiet warm timber as the café.
class CafeDesk extends StatelessWidget {
  const CafeDesk({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    key: const ValueKey('cafe-desk-scene'),
    fit: StackFit.expand,
    children: [
      const IgnorePointer(
        child: RotatedBox(
          quarterTurns: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0xff805437),
              image: DecorationImage(
                image: AssetImage('assets/images/cafe-oak-longgrain.jpg'),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                colorFilter: ColorFilter.mode(
                  Color(0x66624c3b),
                  BlendMode.softLight,
                ),
              ),
            ),
          ),
        ),
      ),
      DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0, .49, 1],
            colors: [Color(0x2cffefcc), Color(0x00ffffff), Color(0x69442c21)],
          ),
        ),
        child: child,
      ),
    ],
  );
}

/// Projects the live page, its printed lines and its ink through one plane.
/// The far edge retreats in perspective while touches and selection stay in
/// the same coordinate space as the paper.
class CafeDeskBook extends StatelessWidget {
  const CafeDeskBook({
    super.key,
    required this.paper,
    required this.child,
    this.original = false,
    this.compact = false,
  });

  final Color paper;
  final Widget child;
  final bool original;
  final bool compact;

  static const _corner = BorderRadius.all(Radius.circular(5));

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxHeight < 1 || constraints.maxWidth < 1) {
        return const SizedBox.shrink();
      }
      final w = constraints.maxWidth, h = constraints.maxHeight;
      final depth = original || compact ? 0.0 : .032;
      final projection = Matrix4.identity()
        ..setEntry(0, 1, -depth * w / (2 * h))
        ..setEntry(0, 3, depth * w / 2)
        ..setEntry(3, 1, -depth / h)
        ..setEntry(3, 3, 1 + depth);
      return Transform(
        transform: projection,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: _corner,
            boxShadow: [
              BoxShadow(
                color: Color(0x62371c0c),
                offset: Offset(0, 3),
                blurRadius: 7,
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              if (!original)
                Positioned.fill(
                  child: Transform.translate(
                    offset: const Offset(0, 4),
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0xff4f5946),
                        borderRadius: _corner,
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: Transform.translate(
                  offset: Offset(0, original ? 1 : 2),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xffcfc1a6),
                      borderRadius: _corner,
                    ),
                  ),
                ),
              ),
              ClipRRect(
                borderRadius: _corner,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: paper,
                    image: paperGrain(paper, original ? .12 : .17),
                  ),
                  child: CustomPaint(painter: _Binding(notebook: !original)),
                ),
              ),
              child,
            ],
          ),
        ),
      );
    },
  );
}

class _Binding extends CustomPainter {
  const _Binding({required this.notebook});

  final bool notebook;

  @override
  void paint(Canvas canvas, Size size) {
    if (notebook) {
      final strip = Rect.fromLTWH(size.width - 9, 0, 9, size.height);
      canvas.drawRect(
        strip,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x00a68a60), Color(0x39a68a60)],
          ).createShader(strip),
      );
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x22fffdfa), Color(0x00ffffff), Color(0x0f996f48)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_Binding oldDelegate) => oldDelegate.notebook != notebook;
}
