import 'package:flutter/material.dart';
import '../data/model.dart';
import 'paper.dart';
import 'paper_word_text.dart';
import 'pencil_marks.dart';
import 'notebook_photo_panel.dart';

/// A painted neighbour, never another editor or a source of save events.
class PageReadPreview extends StatefulWidget {
  const PageReadPreview({
    super.key,
    required this.page,
    required this.style,
    this.fromTop = false,
    this.cafe = false,
  });
  final WritingPage page;
  final WritingStyle style;
  final bool fromTop, cafe;
  @override
  State<PageReadPreview> createState() => _PageReadPreviewState();
}

class _PageReadPreviewState extends State<PageReadPreview> {
  double get _offset => widget.fromTop ? 0 : widget.page.scroll;
  late final scroll = ScrollController(initialScrollOffset: _offset);
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final padding = widget.cafe
          ? cafePageWritingPadding(constraints.biggest, closeUp: false)
          : writingPagePadding(constraints.biggest);
      final style = widget.style;
      final bodyStyle = writingInkStyle(style);
      return ClipRect(
        child: Stack(
          children: [
            if (style.guides)
              Positioned.fill(
                child: CustomPaint(
                  painter: WritingGuides(
                    enabled: true,
                    top: padding.top,
                    left: padding.left,
                    right: padding.right,
                    lineHeight:
                        MediaQuery.textScalerOf(context).scale(style.fontSize) *
                        1.8,
                    scroll: _offset,
                  ),
                ),
              ),
            SingleChildScrollView(
              controller: scroll,
              physics: const NeverScrollableScrollPhysics(),
              padding: padding.add(
                const EdgeInsetsDirectional.only(end: writingCaretGutter),
              ),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text.rich(
                      pencilTextSpan(
                        value: TextEditingValue(text: widget.page.text),
                        displayText: wrapReadingWords(
                          context,
                          widget.page.text,
                          bodyStyle,
                          constraints.maxWidth -
                              padding.horizontal -
                              writingCaretGutter,
                        ),
                        marks: widget.page.pencilMarks,
                        inkRuns: widget.page.inkRuns,
                        inkSize: style.fontSize,
                        choice: style.bookDetails.pencil,
                      ),
                      key: ValueKey('page-preview-text:${widget.page.id}'),
                      style: bodyStyle,
                      strutStyle: writingStrutStyle(bodyStyle),
                    ),
                    if (widget.page.notebookPhoto case final photo?)
                      NotebookPhotoPanel(
                        photo: photo,
                        height:
                            (constraints.maxHeight *
                                    (widget.page.text.trim().isEmpty
                                        ? .6
                                        : .35))
                                .clamp(90.0, 360.0),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
