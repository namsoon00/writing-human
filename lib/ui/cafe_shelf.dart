import 'package:flutter/material.dart';

import 'bookshelf.dart';

/// Cabinet finish shared by the two shelves inside the café.
class CafeShelfCabinet extends StatelessWidget {
  const CafeShelfCabinet({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Color(0xff35261e),
      gradient: RadialGradient(
        center: Alignment(0, -.64),
        radius: .83,
        colors: [Color(0xff886b51), Color(0xff35261e)],
      ),
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 530),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Color(0xff68432d),
            image: DecorationImage(
              image: AssetImage('assets/images/cafe-walnut-longgrain.jpg'),
              fit: BoxFit.cover,
              opacity: .8,
            ),
            boxShadow: [BoxShadow(color: Color(0x7822140d), blurRadius: 16)],
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                stops: [0, .07, .26, .76, .95, 1],
                colors: [
                  Color(0x9c1d100b),
                  Color(0x591d100b),
                  Color(0x16513722),
                  Color(0x16513722),
                  Color(0x531d100b),
                  Color(0x9c1d100b),
                ],
              ),
              border: Border.symmetric(
                vertical: BorderSide(color: Color(0xff795139), width: 8),
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0, .16, .54, 1],
                      colors: [
                        Color(0x99402010),
                        Color(0x32ffd999),
                        Color(0x00513722),
                        Color(0x7a271710),
                      ],
                    ),
                  ),
                ),
                child,
                const Positioned(
                  top: 4,
                  left: 76,
                  right: 76,
                  child: IgnorePointer(child: _ShelfLight()),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _ShelfLight extends StatelessWidget {
  const _ShelfLight();

  @override
  Widget build(BuildContext context) => Container(
    height: 3,
    decoration: BoxDecoration(
      color: const Color(0xffffd6a0),
      borderRadius: BorderRadius.circular(3),
      boxShadow: const [
        BoxShadow(
          color: Color(0xffc08851),
          blurRadius: 7,
          spreadRadius: 1,
          offset: Offset(0, 2),
        ),
        BoxShadow(
          color: Color(0x9cecb876),
          blurRadius: 22,
          spreadRadius: 5,
          offset: Offset(0, 11),
        ),
      ],
    ),
  );
}

class CafeShelfDisplay extends StatelessWidget {
  const CafeShelfDisplay({
    super.key,
    required this.cover,
    required this.label,
    this.byline,
  });

  final Widget cover;
  final String label;
  final String? byline;

  @override
  Widget build(BuildContext context) => WalnutShelf(
    minimumHeight: 0,
    inCabinet: true,
    sidePadding: 14,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(3, 4, 3, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ExcludeSemantics(child: RepaintBoundary(child: cover)),
          const SizedBox(width: 14),
          Flexible(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xfff0dfc3),
                border: Border.all(color: const Color(0xffbb946b)),
                borderRadius: BorderRadius.circular(3),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x852d170f),
                    offset: Offset(1, 3),
                    blurRadius: 5,
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xff4e3122),
                      ),
                    ),
                    if (byline case final author?)
                      Text(
                        author,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xff6c5240),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
