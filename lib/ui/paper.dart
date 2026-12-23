import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'book_details.dart';
import 'reading_details.dart';
import 'paper_palette.dart';
import 'cafe_product_mesh.dart';
import '../data/book_detail_style.dart';
import '../data/model.dart' show WritingInk, WritingStyle;
import 'pen_specimen.dart';
import 'paper_word_text.dart';
export 'paper_palette.dart';
export 'ink_mark.dart';

const writingSurfaceMaxWidth = 760.0;
const writingCaretWidth = 1.2;

/// The default writing size grows on a tablet, without persisting a device's
/// presentation choice into the book or overriding an explicitly chosen size.
WritingStyle writingStyleForViewport(
  WritingStyle style,
  Size viewport, {
  required bool inheritsFontSize,
}) =>
    viewport.shortestSide >= 600 &&
        inheritsFontSize &&
        style.fontSize == const WritingStyle().fontSize &&
        !style.fontSizeExplicit
    ? style.copy(fontSize: 23)
    : style;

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
      final cover = coverIndex;
      final material = cover == null
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                image: paperGrain(color, grainOpacity),
              ),
            )
          : CafeNotebookModelSurface(
              cover: cover,
              paper: math.max(0, paperColors.indexOf(color)),
              color: color,
              closeUp: deskCloseUp,
            );
      return Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: IgnorePointer(child: RepaintBoundary(child: material)),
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

/// The writing layer stays flat even when the view crops to the active sheet.
EdgeInsets cafePageWritingPadding(Size size, {required bool closeUp}) =>
    EdgeInsets.fromLTRB(
      size.width < 350 ? 20 : 26,
      closeUp ? 14 : 28,
      size.width < 350 ? 18 : 24,
      closeUp ? 12 : 18,
    );

/// The controls and model stay fixed while the writing layer turns inside
/// the visible right-hand leaf. This outline is in editor coordinates.
class CafeNotebookLeafClipper extends CustomClipper<Path> {
  const CafeNotebookLeafClipper({required this.bound, required this.closeUp});

  final bool bound, closeUp;

  @override
  Path getClip(Size size) {
    final bounds = Rect.fromLTRB(
      0,
      1,
      size.width,
      math.max(1, size.height - 1),
    );
    return Path()..addRRect(
      RRect.fromRectAndRadius(
        bounds,
        Radius.circular(bound && !closeUp ? 3 : 0),
      ),
    );
  }

  @override
  bool shouldReclip(CafeNotebookLeafClipper old) =>
      bound != old.bound || closeUp != old.closeUp;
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
            face.left + face.width * (title.isEmpty ? .12 : .17),
            face.top + face.height * (title.isEmpty ? .27 : .51),
            face.right - face.width * (title.isEmpty ? .12 : .14),
            face.bottom - face.height * (title.isEmpty ? .27 : .10),
          ),
          child: _coverIllustration(width, light),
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

  Widget _coverIllustration(double width, bool light) {
    final art = illustration!;
    if (light || art is! Image) return art;
    // Reuse the image's alpha contour underneath the original artwork. The
    // cloth remains visible outside the contour and the foreground is unfiltered.
    final blur = (width * .012).clamp(.45, .75);
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        ExcludeSemantics(
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: Transform.scale(
              scale: 1 + 2 / width,
              child: Image(
                key: const ValueKey('cover-illustration-outline'),
                image: art.image,
                fit: art.fit,
                alignment: art.alignment,
                repeat: art.repeat,
                centerSlice: art.centerSlice,
                matchTextDirection: art.matchTextDirection,
                filterQuality: art.filterQuality,
                color: const Color(0xffddcba6),
                colorBlendMode: BlendMode.srcIn,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
        art,
      ],
    );
  }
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
