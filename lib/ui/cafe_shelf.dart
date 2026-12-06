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
        colors: [Color(0xff5d4c3c), Color(0xff2e271f)],
      ),
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 530),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Color(0xff4b3628),
            image: DecorationImage(
              image: AssetImage('assets/images/cafe-walnut-longgrain.jpg'),
              fit: BoxFit.cover,
              opacity: .68,
            ),
            boxShadow: [BoxShadow(color: Color(0x7822140d), blurRadius: 16)],
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                stops: [0, .07, .26, .76, .95, 1],
                colors: [
                  Color(0xad1d100b),
                  Color(0x6a1d100b),
                  Color(0x16513722),
                  Color(0x16513722),
                  Color(0x531d100b),
                  Color(0xad1d100b),
                ],
              ),
              border: Border.symmetric(
                vertical: BorderSide(color: Color(0xff513b2d), width: 8),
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
                        Color(0x1fd4b892),
                        Color(0x00513722),
                        Color(0x7a271710),
                      ],
                    ),
                  ),
                ),
                child,
              ],
            ),
          ),
        ),
      ),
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Color(0xfff7ecdc),
                  ),
                ),
                if (byline case final author?)
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Text(
                      author,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xffe0ccb0),
                      ),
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
