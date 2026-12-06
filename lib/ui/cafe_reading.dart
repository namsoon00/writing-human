import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/model.dart';
import '../source/original_scene.dart';
import '../source/original_readings.dart';
import 'cafe_desk.dart';
import 'paper.dart';
import 'paper_panel.dart';
import 'transcription_scene_note.dart';
import 'work_illustration.dart';

PageRoute<T> cafeReadingRoute<T>(
  WidgetBuilder builder, {
  required bool showRoom,
}) => PageRouteBuilder<T>(
  opaque: !showRoom,
  transitionDuration: const Duration(milliseconds: 190),
  reverseTransitionDuration: const Duration(milliseconds: 150),
  pageBuilder: (context, _, _) => Scaffold(
    backgroundColor: showRoom ? Colors.transparent : const Color(0xff553c2c),
    body: builder(context),
  ),
  transitionsBuilder: (context, animation, _, child) =>
      MediaQuery.disableAnimationsOf(context)
      ? child
      : FadeTransition(opacity: animation, child: child),
);

Future<void> copyCafeReadingLink(BuildContext context, Uri url) async {
  String message;
  try {
    await Clipboard.setData(ClipboardData(text: url.toString()));
    message = '링크를 복사했어요.';
  } on Object {
    message = '링크를 복사하지 못했어요. 다시 눌러 주세요.';
  }
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

/// A book on the same table as the writer, with the live room visible around it.
class CafeReadingTable extends StatelessWidget {
  const CafeReadingTable({
    super.key,
    required this.showRoom,
    required this.header,
    required this.child,
    this.shelf = false,
    this.fromNotebook = false,
    this.compactReader = false,
    this.deskCoverIndex,
    this.maxHeight,
  });

  final bool showRoom, shelf, fromNotebook, compactReader;
  final Widget header, child;
  final double? maxHeight;
  final int? deskCoverIndex;

  @override
  Widget build(BuildContext context) {
    final cover = deskCoverIndex;
    if (fromNotebook) {
      return PaperPanel(
        header: header,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final shortView = constraints.maxHeight < 400;
            final margins = cafePageWritingPadding(
              Size(constraints.maxWidth - 24, constraints.maxHeight),
              closeUp: shortView,
            );
            return PaperBackdrop(
              key: const ValueKey('cafe-original-book'),
              atDesk: true,
              deskCloseUp: shortView,
              coverIndex: cover ?? 1,
              color: const Color(0xffede1c9),
              grainOpacity: .24,
              child: Padding(padding: margins, child: child),
            );
          },
        ),
      );
    }
    final openSpread = !shelf;
    final view = LayoutBuilder(
      builder: (context, bounds) => SafeArea(
        minimum: EdgeInsets.fromLTRB(
          14,
          showRoom && openSpread && bounds.maxHeight >= 730
              ? (bounds.maxHeight * .10).clamp(60.0, 92.0)
              : showRoom && !openSpread && bounds.maxHeight >= 560
              ? 66
              : 10,
          14,
          14,
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 620,
              maxHeight: maxHeight ?? double.infinity,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!compactReader) ...[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xfff6edde),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: header,
                  ),
                  const SizedBox(height: 10),
                ],
                Expanded(
                  child: CafeDeskBook(
                    key: const ValueKey('cafe-original-book'),
                    original: true,
                    clothCover: true,
                    openSpread: openSpread,
                    coverColor: cover == null ? null : bookCoverColor(cover),
                    paper: shelf
                        ? const Color(0xfff4e7d4)
                        : const Color(0xfffbf3e4),
                    child: compactReader
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              header,
                              Expanded(child: child),
                            ],
                          )
                        : child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!showRoom) return CafeDesk(child: view);
    if (!openSpread) {
      return ColoredBox(color: const Color(0x7040281b), child: view);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0x2b39251a)),
        FractionallySizedBox(
          heightFactor: .88,
          alignment: Alignment.bottomCenter,
          child: const IgnorePointer(
            child: CafeDesk(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xffb8875e))),
                ),
              ),
            ),
          ),
        ),
        view,
      ],
    );
  }
}

const cafeReadingText = TextStyle(
  fontSize: 19,
  height: 1.8,
  color: Color(0xff3d2c21),
);

class CafeEditionText extends StatefulWidget {
  const CafeEditionText(this.text, this.citation, {super.key, this.textKey});

  final String text, citation;
  final Key? textKey;

  @override
  State<CafeEditionText> createState() => _CafeEditionTextState();
}

class _CafeEditionTextState extends State<CafeEditionText> {
  bool _showReading = false;

  @override
  Widget build(BuildContext context) {
    final reading = originalHangulReading(widget.text, widget.citation);
    final hasReading = reading != widget.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasReading)
          TextButton(
            onPressed: () => setState(() => _showReading = !_showReading),
            child: Text(_showReading ? '원래 표기' : '한글 독음'),
          ),
        Text(
          hasReading && _showReading ? reading : widget.text,
          key: widget.textKey,
          style: cafeReadingText,
        ),
      ],
    );
  }
}

Future<bool> showCafeOriginal(
  BuildContext context, {
  required String title,
  required RegisteredOriginal original,
  required bool showRoom,
  String backLabel = '책상',
  bool canWrite = false,
  String writeLabel = '필사하기',
  bool fromNotebook = false,
}) async {
  final text = original.text;
  final citation = original.citation;
  final scene = OriginalScene.forOriginal(original);
  final shortNote =
      text.characters.length <= 140 && '\n'.allMatches(text).length < 3;
  final route = cafeReadingRoute<bool>(
    (routeContext) => CafeReadingTable(
      key: const ValueKey('cafe-reading-original'),
      showRoom: showRoom,
      fromNotebook: fromNotebook,
      maxHeight: showRoom && shortNote ? 470 : null,
      header: PaperPanelHeader(
        title,
        backLabel: backLabel,
        allowWritingReturn: false,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SelectionArea(
              child: ListView(
                padding: fromNotebook
                    ? const EdgeInsets.fromLTRB(5, 12, 5, 14)
                    : const EdgeInsets.fromLTRB(16, 24, 17, 20),
                children: [
                  CafeEditionText(
                    text,
                    citation,
                    textKey: const ValueKey('cafe-desk-source'),
                  ),
                  if (citation.trim().isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(width: 48, child: Divider(color: line)),
                    ),
                    Text(
                      citation,
                      style: const TextStyle(color: muted, height: 1.55),
                    ),
                  ],
                  if (scene != null &&
                      (scene.hasContext || scene.illustration != null))
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: TranscriptionSceneNote(
                        scene: scene,
                        showHeading: scene.heading != title,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (canWrite)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 18, 14),
                child: FilledButton(
                  key: const ValueKey('cafe-reading-write'),
                  onPressed: () => Navigator.of(routeContext).pop(true),
                  child: Text(writeLabel),
                ),
              ),
            ),
        ],
      ),
    ),
    showRoom: showRoom,
  );
  final write = await Navigator.of(context).push(route);
  await route.completed;
  return write ?? false;
}

class CafeShelfWork extends StatelessWidget {
  const CafeShelfWork({
    super.key,
    required this.title,
    required this.subtitle,
    required this.illustration,
    this.excerpt,
    this.onTap,
  });

  final String title, subtitle;
  final String? excerpt, illustration;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: const Color(0xfffbf2e0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(5),
        side: const BorderSide(color: Color(0xffd4c1a5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            if (illustration case final artwork?)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: WorkIllustration(artwork, width: 42, height: 42),
              ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  illustration == null ? 12 : 0,
                  12,
                  12,
                  12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    Text(subtitle, style: const TextStyle(color: muted)),
                    if (excerpt case final preview?)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          preview,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: brandInk, height: 1.5),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
