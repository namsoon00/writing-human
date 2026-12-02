import 'dart:ui';

abstract final class CafeSignAtlas {
  static const width = 768, rowHeight = 336, wallRows = 5;
  static const rows = wallRows + 1;
  static const height = rowHeight * rows;

  static Rect bookLabel(int index) {
    const labelWidth = width / 5;
    const labelHeight = rowHeight / 4;
    return Rect.fromLTWH(
      (index % 5) * labelWidth,
      wallRows * rowHeight + (index ~/ 5) * labelHeight,
      labelWidth,
      labelHeight,
    );
  }
}
