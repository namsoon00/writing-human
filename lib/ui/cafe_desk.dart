import 'package:flutter/material.dart';

import 'paper.dart';

/// The seated desk fills the view. The two books are mounted separately so
/// their reading and writing surfaces remain interactive Flutter widgets.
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
                image: AssetImage('assets/images/cafe-walnut-longgrain.jpg'),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                colorFilter: ColorFilter.mode(
                  Color(0x647f3d16),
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
            colors: [Color(0x43ffdb9f), Color(0x00ffffff), Color(0x6e35190b)],
          ),
        ),
        child: child,
      ),
    ],
  );
}

/// While seated, the paper can be read and the writing action is a separate
/// control. Keep the editable mounted so the action can open the keyboard
/// from the original tap and preserve the manuscript's selection.
class CafeDeskNotebook extends StatelessWidget {
  const CafeDeskNotebook({
    super.key,
    required this.seated,
    required this.savedText,
    required this.onBegin,
    required this.child,
  });

  final bool seated;
  final String savedText;
  final VoidCallback? onBegin;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(
        bottom: seated ? 62 : 0,
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          descendantsAreTraversable: !seated,
          child: Semantics(
            label: seated && savedText.isNotEmpty ? savedText : null,
            child: ExcludeSemantics(
              excluding: seated,
              child: IgnorePointer(ignoring: seated, child: child),
            ),
          ),
        ),
      ),
      if (seated)
        Positioned(
          left: 20,
          right: 20,
          bottom: 10,
          child: Center(
            child: FilledButton(
              key: const ValueKey('cafe-desk-begin-writing'),
              onPressed: onBegin,
              style: FilledButton.styleFrom(
                minimumSize: const Size(132, 48),
                backgroundColor: const Color(0xff47523d),
                foregroundColor: const Color(0xfffff3db),
              ),
              child: const Text('필사하기'),
            ),
          ),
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
  });

  final Color paper;
  final Widget child;
  final bool original;

  static const _corner = BorderRadius.all(Radius.circular(6));

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxHeight < 1 || constraints.maxWidth < 1) {
        return const SizedBox.shrink();
      }
      final w = constraints.maxWidth, h = constraints.maxHeight;
      final depth = original ? .097 : .069;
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
                color: Color(0x92371c0c),
                offset: Offset(2, 7),
                blurRadius: 9,
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              for (final (rise, shade) in const [
                (8.0, Color(0xff62432d)),
                (6.5, Color(0xffa78056)),
                (5.0, Color(0xffd2b082)),
                (3.5, Color(0xffb69670)),
                (2.0, Color(0xffe6cda7)),
              ])
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(0, rise),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: shade,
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
                    image: paperGrain(paper, .19),
                  ),
                  child: CustomPaint(
                    painter: _Binding(spine: original ? .23 : .94),
                  ),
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
  const _Binding({required this.spine});

  final double spine;

  @override
  void paint(Canvas canvas, Size size) {
    final fold = size.width * spine;
    final strip = Rect.fromLTRB(fold - 15, 0, fold + 15, size.height);
    canvas.drawRect(
      strip,
      Paint()
        ..shader = const LinearGradient(
          stops: [0, .39, .48, .53, .63, 1],
          colors: [
            Color(0x00fff2d9),
            Color(0x45aa835a),
            Color(0x8370573d),
            Color(0x46fff8e7),
            Color(0x1b8b6242),
            Color(0x00a2754a),
          ],
        ).createShader(strip),
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x36fff9ee), Color(0x00ffffff), Color(0x13a3682e)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_Binding oldDelegate) => oldDelegate.spine != spine;
}
