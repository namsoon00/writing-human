import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'book_details.dart';
import 'reading_details.dart';
import 'paper_palette.dart';
import '../data/book_detail_style.dart';
import '../data/model.dart' show WritingInk, WritingStyle;
import 'pen_specimen.dart';
import 'paper_word_text.dart';
export 'paper_palette.dart';
export 'ink_mark.dart';

const writingSurfaceMaxWidth = 760.0;
const writingCaretWidth = 1.2;
// RenderEditable reserves the cursor width plus a logical pixel for its gap.
const writingCaretGutter = writingCaretWidth + 1;

StrutStyle writingStrutStyle(TextStyle style) =>
    StrutStyle.fromTextStyle(style, forceStrutHeight: true);

EdgeInsets writingPagePadding(Size size) => EdgeInsets.fromLTRB(
  size.width < 500 ? 30 : 64,
  size.height < 400 ? 24 : 54,
  size.width < 500 ? 30 : 64,
  44,
);

TextStyle writingTextStyle(
  int font, {
  double size = 20,
  Color color = ink,
  bool useDevelopmentTypeface = true,
}) => TextStyle(
  fontFamily: useDevelopmentTypeface
      ? developmentSerif
      : font == 2
      ? 'NanumGothic'
      : serif,
  fontFamilyFallback: useDevelopmentTypeface
      ? appFontFallback
      : bundledReadingFallback,
  fontWeight: !useDevelopmentTypeface && font == 1
      ? FontWeight.w700
      : FontWeight.w400,
  fontSize: size,
  height: 1.8,
  color: color,
  letterSpacing: useDevelopmentTypeface ? -.40 : .15,
);

/// The pen changes the ink without changing the letter layout.
TextStyle writingInkDecoration(WritingInk ink, double size) {
  final spec = PenSpecimen.of(ink.pen);
  final color = penColors[ink.color].withValues(alpha: spec.opacity);
  final stroke = spec.spread * size / 20;
  return TextStyle(
    color: color,
    shadows: stroke == 0
        ? const []
        : [
            Shadow(color: color, offset: Offset(-stroke, 0)),
            Shadow(
              color: color,
              offset: Offset(stroke, spec.downstroke * stroke),
            ),
          ],
  );
}

/// Reuse the same ink treatment in editable text, paged previews and samples.
TextStyle writingInkStyle(WritingStyle style, {double? size}) {
  final fontSize = size ?? style.fontSize;
  return writingTextStyle(
    style.fontIndex,
    size: fontSize,
    useDevelopmentTypeface: style.useDevelopmentTypeface,
  ).merge(writingInkDecoration(style.ink, fontSize));
}

/// A continuous interior page behind header, editable text and footer.
/// The material is static and never participates in hit testing or semantics.
class PaperBackdrop extends StatelessWidget {
  const PaperBackdrop({
    super.key,
    required this.child,
    this.color = paper,
    this.binding = const BookDetailChoice(),
    this.coverIndex,
    this.pagesBefore = 0,
    this.pagesAfter = 0,
    this.grainOpacity = .24,
    this.outsideColor = appPaper,
    this.atDesk = false,
    this.deskCloseUp = false,
  });
  final Widget child;
  final Color color, outsideColor;
  final BookDetailChoice binding;
  final int? coverIndex;
  final int pagesBefore, pagesAfter;
  final double grainOpacity;
  final bool atDesk, deskCloseUp;

  @override
  Widget build(BuildContext context) {
    if (atDesk) {
      final material = _DeskPaper(
        color: color,
        grainOpacity: grainOpacity,
        coverIndex: coverIndex,
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: RepaintBoundary(
              child: deskCloseUp
                  ? LayoutBuilder(
                      builder: (context, constraints) {
                        final height = constraints.maxHeight + _deskCrop * 2;
                        return ClipRect(
                          child: OverflowBox(
                            minHeight: height,
                            maxHeight: height,
                            child: material,
                          ),
                        );
                      },
                    )
                  : material,
            ),
          ),
          child,
        ],
      );
    }
    return _flatPage();
  }

  Widget _flatPage() => ColoredBox(
    color: outsideColor,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: writingSurfaceMaxWidth),
        child: Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        image: paperGrain(color, grainOpacity),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: !binding.enabled
                              ? null
                              : LinearGradient(
                                  colors: [
                                    const Color(
                                      0xff92816a,
                                    ).withValues(alpha: .10),
                                    color.withValues(alpha: 0),
                                    const Color(0x12ffffff),
                                  ],
                                  stops: const [0, .045, 1],
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (coverIndex case final index? when binding.enabled)
              Positioned(
                top: 0,
                bottom: 0,
                left: 0,
                width: 5,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _coverColors[index],
                      image: DecorationImage(
                        image: AssetImage(_coverAssets[index]),
                        fit: BoxFit.cover,
                        opacity: .44,
                      ),
                      border: Border(
                        right: BorderSide(
                          color: Colors.black.withValues(alpha: .23),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned.fill(child: BookBinding(choice: binding)),
            if (coverIndex case final index?)
              Positioned.fill(
                child: _BookPageEdges(
                  color: color,
                  coverIndex: index,
                  before: pagesBefore,
                  after: math.max(1, pagesAfter),
                ),
              ),
            child,
          ],
        ),
      ),
    ),
  );
}

/// The notebook photo keeps its edges at a stable scale while the writing area
/// stretches. The actual editor and its touch coordinates remain independent.
class _DeskPaper extends StatelessWidget {
  const _DeskPaper({
    required this.color,
    required this.grainOpacity,
    required this.coverIndex,
  });
  final Color color;
  final double grainOpacity;
  final int? coverIndex;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final layout = _DeskPhotoLayout(constraints.biggest);
      final cover = coverIndex;
      if (cover == null) {
        return DecoratedBox(
          decoration: const BoxDecoration(
            color: Color(0xff654831),
            image: DecorationImage(
              image: AssetImage('assets/images/cafe-walnut-longgrain.jpg'),
              fit: BoxFit.cover,
              opacity: .76,
            ),
          ),
          child: Padding(
            padding: layout.looseSheetMargins,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                image: paperGrain(color, grainOpacity),
                border: Border.all(color: const Color(0xffbaab94), width: .5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x801e130e),
                    blurRadius: 8,
                    offset: Offset(1, 4),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xff624638),
              image: layout.photo(),
            ),
          ),
          ClipPath(
            clipper: _DeskMaterialClipper(layout, cover: true),
            child: DecoratedBox(
              decoration: BoxDecoration(
                image: layout.photo(_materialTone(_coverColors[cover], 70)),
              ),
            ),
          ),
          ClipPath(
            clipper: _DeskMaterialClipper(layout),
            child: DecoratedBox(
              decoration: BoxDecoration(
                image: layout.photo(
                  _materialTone(
                    Color.lerp(color, const Color(0xff99826c), .06)!,
                    212,
                  ),
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  image: paperGrain(color, grainOpacity * .40),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

ColorFilter _materialTone(Color color, double reference) {
  // Map the photograph's local brightness to the chosen material's color.
  const red = .228, green = .478, blue = .124;
  final neutral = reference * (red + green + blue);
  return ColorFilter.matrix([
    red,
    green,
    blue,
    0,
    color.r * 255 - neutral,
    red,
    green,
    blue,
    0,
    color.g * 255 - neutral,
    red,
    green,
    blue,
    0,
    color.b * 255 - neutral,
    0,
    0,
    0,
    1,
    0,
  ]);
}

// Crop the desk above and below the paper instead of scaling the page into the
// space left by the keyboard. The two side edges stay at their writing scale.
const _deskCrop = 84.0;

EdgeInsets cafePageWritingPadding(Size size, {required bool closeUp}) {
  final height = size.height + (closeUp ? _deskCrop * 2 : 0);
  final margins = _DeskPhotoLayout(
    Size(size.width + 24, height),
  ).writingMargins;
  return closeUp ? margins.copyWith(top: 14, bottom: 12) : margins;
}

class _DeskPhotoLayout {
  _DeskPhotoLayout(this.size)
    : scale = math.max(
        2.48,
        math.max(941 / math.max(1, size.width), 590 / math.max(1, size.height)),
      );
  final Size size;
  final double scale;
  static const _imageSize = Size(941, 1672);
  static const _stretch = Rect.fromLTRB(56, 195, 813, 1455);

  DecorationImage photo([ColorFilter? filter]) => DecorationImage(
    image: const AssetImage('assets/images/cafe-open-notebook.webp'),
    fit: BoxFit.fill,
    scale: scale,
    centerSlice: Rect.fromLTRB(
      _stretch.left / scale,
      _stretch.top / scale,
      _stretch.right / scale,
      _stretch.bottom / scale,
    ),
    colorFilter: filter,
    filterQuality: FilterQuality.medium,
  );

  double _position(
    double value,
    double start,
    double end,
    double image,
    double target,
  ) {
    if (value <= start) return value / scale;
    if (value >= end) return target - (image - value) / scale;
    final stretchWidth = target - (image + start - end) / scale;
    return start / scale + (value - start) / (end - start) * stretchWidth;
  }

  double x(double value) => _position(
    value,
    _stretch.left,
    _stretch.right,
    _imageSize.width,
    size.width,
  );
  double y(double value) => _position(
    value,
    _stretch.top,
    _stretch.bottom,
    _imageSize.height,
    size.height,
  );

  EdgeInsets get looseSheetMargins {
    final margins = writingMargins;
    return EdgeInsets.fromLTRB(15, margins.top - 18, 15, margins.bottom - 17);
  }

  EdgeInsets get writingMargins => EdgeInsets.fromLTRB(
    size.width < 350 ? 25 : 32,
    y(161) + (size.height < 350 ? 12 : 18),
    size.width - x(866) + 9,
    size.height - y(1480) + 10,
  );
}

/// The photographed sheet in the editor's coordinates. The desk and cover
/// stay behind this outline while the writing layer turns.
class CafeNotebookLeafClipper extends CustomClipper<Path> {
  const CafeNotebookLeafClipper({required this.bound, required this.closeUp});

  final bool bound, closeUp;

  @override
  Path getClip(Size size) {
    final crop = closeUp ? _deskCrop : 0.0;
    final deskSize = Size(size.width + 24, size.height + crop * 2);
    final layout = _DeskPhotoLayout(deskSize);
    final leaf = bound
        ? _DeskMaterialClipper(layout).getClip(deskSize)
        : (Path()..addRect(
            layout.looseSheetMargins.deflateRect(Offset.zero & deskSize),
          ));
    return leaf.shift(Offset(-12, -crop));
  }

  @override
  bool shouldReclip(CafeNotebookLeafClipper old) =>
      bound != old.bound || closeUp != old.closeUp;
}

class _DeskMaterialClipper extends CustomClipper<Path> {
  const _DeskMaterialClipper(this.layout, {this.cover = false});
  final _DeskPhotoLayout layout;
  final bool cover;

  @override
  Path getClip(Size size) {
    final x = layout.x, y = layout.y;
    // Trace the photographed materials in source coordinates so the seams and
    // highlights stay attached to each material at each aspect ratio.
    if (cover) {
      return Path()
        ..moveTo(x(0), y(145))
        ..cubicTo(x(176), y(135), x(605), y(129), x(846), y(139))
        ..quadraticBezierTo(x(900), y(139), x(903), y(171))
        ..cubicTo(x(900), y(535), x(919), y(1190), x(911), y(1485))
        ..quadraticBezierTo(x(912), y(1530), x(865), y(1527))
        ..lineTo(x(0), y(1527))
        ..close();
    }
    return Path()
      ..moveTo(x(0), y(144))
      ..lineTo(x(23), y(159))
      ..cubicTo(x(111), y(136), x(626), y(139), x(826), y(146))
      ..quadraticBezierTo(x(882), y(149), x(887), y(184))
      ..cubicTo(x(883), y(536), x(901), y(1200), x(899), y(1480))
      ..quadraticBezierTo(x(894), y(1512), x(859), y(1515))
      ..cubicTo(x(634), y(1511), x(194), y(1509), x(25), y(1508))
      ..lineTo(x(0), y(1501))
      ..close();
  }

  @override
  bool shouldReclip(_DeskMaterialClipper old) =>
      cover != old.cover || old.layout.size != layout.size;
}

DecorationImage paperGrain(Color color, double opacity) => DecorationImage(
  image: const AssetImage('assets/images/cotton-paper.jpg'),
  repeat: ImageRepeat.repeat,
  scale: 2,
  opacity: opacity,
  colorFilter: ColorFilter.mode(color, BlendMode.modulate),
);

/// Guides follow the actual text padding, line height and scroll without
/// changing the editor controller, selection or composing range.
class WritingGuides extends CustomPainter {
  WritingGuides({
    required this.top,
    required this.left,
    required this.right,
    required this.lineHeight,
    required this.scroll,
    required this.enabled,
    this.controller,
  }) : super(repaint: controller);
  final double top, left, right, lineHeight, scroll;
  final bool enabled;
  final ScrollController? controller;
  @override
  void paint(Canvas canvas, Size size) {
    if (!enabled) return;
    final paint = Paint()
      ..color = const Color(0x188c765d)
      ..strokeWidth = .6;
    final position = controller;
    final offset = position?.hasClients == true ? position!.offset : scroll;
    final first = top + lineHeight * .83 - offset;
    final start = first < 0
        ? first + ((-first / lineHeight).ceil() * lineHeight)
        : first;
    for (var y = start; y < size.height; y += lineHeight) {
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), paint);
    }
  }

  @override
  bool shouldRepaint(WritingGuides old) =>
      old.top != top ||
      old.left != left ||
      old.right != right ||
      old.lineHeight != lineHeight ||
      old.scroll != scroll ||
      old.enabled != enabled ||
      old.controller != controller;
}

const coverNames = ['밤색 리넨', '아이보리 리넨', '푸른 리넨'];
const _coverColors = [Color(0xff715344), Color(0xffa38b6f), Color(0xff454d64)];
Color bookCoverColor(int index) =>
    _coverColors[index.clamp(0, _coverColors.length - 1)];
const _coverAssets = [
  'assets/images/linen-cover.webp',
  'assets/images/ivory-linen-cover.webp',
  'assets/images/blue-linen-cover.webp',
];
// The PNGs have transparent margins. Keep the decorations on the linen face.
const _coverFaceBounds = [
  Rect.fromLTRB(22 / 682, 37 / 1024, 659 / 682, 986 / 1024),
  Rect.fromLTRB(21 / 738, 22 / 1024, 713 / 738, 1001 / 1024),
  Rect.fromLTRB(27 / 738, 19 / 1024, 708 / 738, 1001 / 1024),
];

/// Aligns the actual cloth face to the viewport edges, excluding the PNG's
/// transparent margins. Wide covers crop vertically to retain their spine.
class BookCoverMaterial extends StatelessWidget {
  const BookCoverMaterial({
    super.key,
    required this.variant,
    required this.back,
    required this.binding,
  });
  final int variant;
  final bool back;
  final BookDetailChoice binding;

  @override
  Widget build(BuildContext context) {
    final index = variant % _coverAssets.length;
    final face = _coverFaceBounds[index];
    return Transform.flip(
      flipX: back,
      child: LayoutBuilder(
        builder: (context, box) {
          final faceHeight = math.max(box.maxHeight, box.maxWidth / .88);
          final width = box.maxWidth / face.width;
          final height = faceHeight / face.height;
          final top = (box.maxHeight - faceHeight) / 2;
          return Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: const [
                  Color(0xff41432d),
                  Color(0xffe8d8bc),
                  Color(0xff3f4a59),
                ][index],
              ),
              Positioned(
                left: -face.left * width,
                top: top - face.top * height,
                width: width,
                height: height,
                child: Image.asset(_coverAssets[index], fit: BoxFit.fill),
              ),
              BookBinding(choice: binding, cover: true),
            ],
          );
        },
      ),
    );
  }
}

class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.title,
    this.width = 132,
    this.variant = 0,
    this.bookmarked = false,
    this.pageCount = 0,
    this.back = false,
    this.materialPreview = false,
    this.details = const BookDetailsStyle(),
    this.illustration,
  });
  final String title;
  final double width;
  final int variant, pageCount;
  final bool bookmarked, back, materialPreview;
  final BookDetailsStyle details;
  final Widget? illustration;

  @override
  Widget build(BuildContext context) => Transform.flip(
    flipX: back,
    child: SizedBox(
      width: width,
      height: width * 1.36,
      child: LayoutBuilder(
        builder: (context, box) => _buildCover(box.maxWidth, box.maxHeight),
      ),
    ),
  );

  Widget _buildCover(double width, double height) {
    final index = variant % coverNames.length;
    final light = index == 1;
    final bounds = _coverFaceBounds[index];
    final face = Rect.fromLTRB(
      bounds.left * width,
      bounds.top * height,
      bounds.right * width,
      bounds.bottom * height,
    );
    final pageDepth = math.min(5.0, width * .022);
    final pages = Rect.fromLTRB(
      face.left + width * .025,
      face.top + height * .025,
      face.right + pageDepth,
      face.bottom + pageDepth * .45,
    );
    return Stack(
      children: [
        if (pageCount > 0)
          Positioned.fromRect(
            rect: pages,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(width * .022),
              child: ColoredBox(
                color: paper,
                child: _BookPageEdges(
                  color: paper,
                  coverIndex: index,
                  before: 0,
                  after: pageCount,
                  maxDepth: pageDepth,
                  bottomStart: 0,
                ),
              ),
            ),
          ),
        Positioned(
          left: 0,
          top: 0,
          width: width,
          height: height,
          child: _coverArtwork(width, face, index, light),
        ),
      ],
    );
  }

  Widget _coverArtwork(double width, Rect face, int index, bool light) => Stack(
    fit: StackFit.expand,
    children: [
      if (materialPreview)
        Positioned.fromRect(
          rect: face,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x38604937),
                  blurRadius: 12,
                  offset: Offset(3, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: BookCoverMaterial(
                variant: index,
                back: false,
                binding: details.binding,
              ),
            ),
          ),
        )
      else ...[
        Image.asset(_coverAssets[index], fit: BoxFit.fill),
        Positioned.fromRect(
          rect: face.deflate(width * .018),
          child: BookBinding(choice: details.binding, cover: true),
        ),
      ],
      if (bookmarked && !back)
        Positioned(
          right: width * .14,
          top: 0,
          child: RibbonBookmark(
            width: (width * .09).clamp(5.0, 13.0),
            height: (width * .25).clamp(14.0, 40.0),
            choice: details.ribbon,
          ),
        ),
      if (!back && title.isNotEmpty)
        Positioned.fromRect(
          rect: Rect.fromLTRB(
            face.left + face.width * .08,
            face.top + face.height * .20,
            face.right - face.width * .07,
            face.top + face.height * (illustration == null ? .65 : .48),
          ),
          child: LayoutBuilder(
            builder: (context, box) => Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: box.maxWidth,
                  child: PaperWordText(
                    title,
                    fitWords: true,
                    maxLines: 3,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: appFontFamily,
                      fontFamilyFallback: appFontFallback,
                      fontWeight: FontWeight.w700,
                      color: light ? ink : const Color(0xffefdbad),
                      fontSize: width * .125,
                      height: 1.34,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      if (!back && illustration != null)
        Positioned.fromRect(
          rect: Rect.fromLTRB(
            face.left + face.width * .17,
            face.top + face.height * .51,
            face.right - face.width * .14,
            face.bottom - face.height * .10,
          ),
          child: illustration!,
        )
      else if (!back && details.pressedFlower.enabled)
        Positioned.fromRect(
          rect: Rect.fromLTRB(
            face.left + face.width * .13,
            face.top + face.height * .70,
            face.right - face.width * .10,
            face.bottom - face.height * .08,
          ),
          child: CoverFlower(
            choice: details.pressedFlower,
            darkCloth: !light,
            maxSize: width * .24,
          ),
        ),
    ],
  );
}

class _BookPageEdges extends StatelessWidget {
  const _BookPageEdges({
    required this.color,
    required this.coverIndex,
    required this.before,
    required this.after,
    this.maxDepth = 7,
    this.bottomStart = .53,
  });
  final Color color;
  final int coverIndex, before, after;
  final double maxDepth, bottomStart;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: CustomPaint(
        painter: _PageEdgesPainter(
          color,
          _coverColors[coverIndex],
          before,
          after,
          maxDepth,
          bottomStart,
        ),
      ),
    ),
  );
}

class _PageEdgesPainter extends CustomPainter {
  const _PageEdgesPainter(
    this.paper,
    this.cover,
    this.before,
    this.after,
    this.maxDepth,
    this.bottomStart,
  );
  final Color paper, cover;
  final int before, after;
  final double maxDepth, bottomStart;

  @override
  void paint(Canvas canvas, Size size) {
    void stack(int count, {required bool right}) {
      if (count < 1 || size.shortestSide < 12) return;
      final layers = (1 + math.log(count) / math.ln2).floor().clamp(1, 7);
      final depth = math.min(maxDepth, 1 + layers * .8);
      canvas.save();
      if (!right) {
        canvas.translate(size.width, 0);
        canvas.scale(-1, 1);
      }
      for (var i = 0; i <= layers; i++) {
        final offset = depth * i / (layers + 1);
        final x = size.width - offset;
        final bottom = size.height - offset * .65;
        final foot = size.width * bottomStart;
        final stroke = Paint()
          ..color = i == 0
              ? cover.withValues(alpha: .76)
              : Color.lerp(paper, cover, i.isEven ? .35 : .16)!
          ..strokeWidth = i == 0 ? 1.8 : .7
          ..style = PaintingStyle.stroke;
        final edge = Path()
          ..moveTo(x, 0)
          ..lineTo(x, bottom - 5)
          ..quadraticBezierTo(x, bottom, x - 6, bottom)
          ..lineTo(foot, bottom);
        canvas.drawPath(edge, stroke);
      }
      canvas.restore();
    }

    stack(before, right: false);
    stack(after, right: true);
  }

  @override
  bool shouldRepaint(_PageEdgesPainter old) =>
      paper != old.paper ||
      cover != old.cover ||
      before != old.before ||
      after != old.after ||
      maxDepth != old.maxDepth ||
      bottomStart != old.bottomStart;
}
