import 'package:flutter/material.dart';

import '../cafe/cafe_space.dart';
import '../data/library_controller.dart';
import '../data/model.dart';
import 'bookshelf.dart';
import 'cafe_shelf.dart';
import 'new_book_dialog.dart';
import 'paper.dart';
import 'paper_panel.dart';

PageRoute<T> cafeDeskRoute<T>(
  WidgetBuilder builder, {
  bool approachingNotebook = false,
}) => PageRouteBuilder<T>(
  transitionDuration: Duration(milliseconds: approachingNotebook ? 300 : 220),
  reverseTransitionDuration: Duration(
    milliseconds: approachingNotebook ? 240 : 180,
  ),
  pageBuilder: (context, _, _) => Scaffold(
    backgroundColor: appPaper,
    resizeToAvoidBottomInset: false,
    body: builder(context),
  ),
  transitionsBuilder: (context, animation, _, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final arrival = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: arrival,
      child: ScaleTransition(
        alignment: approachingNotebook
            ? const Alignment(0, .64)
            : Alignment.center,
        scale: Tween(
          begin: approachingNotebook ? .82 : .98,
          end: 1.0,
        ).animate(arrival),
        child: child,
      ),
    );
  },
);

Future<String?> chooseCafeNotebook(
  BuildContext context, {
  required List<Book> books,
  required String? selectedId,
  required int Function(Book?) coverIndexFor,
  LibraryController? library,
}) async {
  final route = cafeDeskRoute<String>(
    (_) => _CafeNotebookChoice(
      books: books,
      selectedId: selectedId,
      coverIndexFor: coverIndexFor,
      library: library,
    ),
  );
  final choice = await Navigator.of(context).push(route);
  await route.completed;
  return choice;
}

Future<Book?> _askForCafeBook(
  BuildContext context,
  LibraryController library,
) async {
  if (library.saving || library.saveError != null) return null;
  final parent = ModalRoute.of(context);
  final entry = await showDialog<(String, String)>(
    context: context,
    builder: (_) => const NewBookDialog(),
  );
  if (entry == null ||
      !context.mounted ||
      parent?.isCurrent != true ||
      library.saveError != null) {
    return null;
  }
  return library.addBook(entry.$1, entry.$2);
}

class _CafeNotebookChoice extends StatefulWidget {
  const _CafeNotebookChoice({
    required this.books,
    required this.selectedId,
    required this.coverIndexFor,
    required this.library,
  });

  final List<Book> books;
  final String? selectedId;
  final int Function(Book?) coverIndexFor;
  final LibraryController? library;

  @override
  State<_CafeNotebookChoice> createState() => _CafeNotebookChoiceState();
}

class _CafeNotebookChoiceState extends State<_CafeNotebookChoice> {
  bool _creating = false;

  Future<void> _createBook(LibraryController library) async {
    if (_creating || library.saving || library.saveError != null) return;
    setState(() => _creating = true);
    try {
      final book = await _askForCafeBook(context, library);
      if (book == null || !mounted) return;
      await library.settled;
      if (mounted &&
          library.saveError == null &&
          ModalRoute.isCurrentOf(context) == true) {
        Navigator.of(context).pop(book.id);
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    PaperNavigationScope.maybeOf(context)?.name(context, '내 책장');
    final library = widget.library;
    return library == null
        ? _picker(context)
        : ListenableBuilder(
            listenable: library,
            builder: (context, _) => _picker(context),
          );
  }

  Widget _picker(BuildContext context) {
    final library = widget.library;
    final books = library?.library.visibleBooks ?? widget.books;
    final blocked =
        _creating || library?.saving == true || library?.saveError != null;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: PaperLayout.headerInsets(context),
            child: const PaperPanelHeader('내 책장', allowWritingReturn: false),
          ),
          Expanded(
            child: CafeShelfCabinet(
              child: books.isEmpty && library != null
                  ? const Center(
                      child: Text(
                        '필사를 담을 책을 만들어 주세요.',
                        style: TextStyle(color: paper),
                      ),
                    )
                  : Bookshelf.forSelection(
                      controller: library,
                      fallbackBooks: books,
                      fallbackCoverIndex: widget.coverIndexFor,
                      selectedBookId: widget.selectedId,
                      selectionDisplay: (context, cover, title) =>
                          CafeShelfDisplay(cover: cover, label: title),
                      onOpen: (book) {
                        if (!blocked &&
                            ModalRoute.isCurrentOf(context) == true) {
                          Navigator.of(context).pop(book.id);
                        }
                      },
                    ),
            ),
          ),
          if ((books.isEmpty && library != null) || library?.saveError != null)
            PaperActionFooter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PaperLayout.pageGutter,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 370),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (library?.saveError != null) ...[
                          const Text(
                            '책을 저장하지 못했어요.',
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: library!.saving
                                ? null
                                : library.retrySave,
                            child: const Text('다시 저장'),
                          ),
                        ],
                        if (books.isEmpty && library != null)
                          FilledButton(
                            key: const ValueKey('cafe-confirm-notebook'),
                            onPressed: blocked
                                ? null
                                : () => _createBook(library),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              backgroundColor: brandInk,
                              foregroundColor: appPaper,
                            ),
                            child: const Text('새 책 만들기'),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CafeDeskPenChoice extends StatefulWidget {
  const CafeDeskPenChoice({super.key, required this.pen, required this.ink});

  final CafeDeskPen pen;
  final int ink;

  @override
  State<CafeDeskPenChoice> createState() => _CafeDeskPenChoiceState();
}

class _CafeDeskPenChoiceState extends State<CafeDeskPenChoice> {
  late CafeDeskPen pen = widget.pen;
  late int ink = widget.ink;

  @override
  Widget build(BuildContext context) => PaperPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: PaperPanelHeader(
            '필기구 고르기',
            backLabel: '카페',
            allowWritingReturn: false,
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            children: [
              const Text('종류', style: TextStyle(color: muted)),
              for (final kind in CafeDeskPen.values)
                ListTile(
                  key: ValueKey('cafe-desk-kind-${kind.name}'),
                  leading: Icon(switch (kind) {
                    CafeDeskPen.fountain => Icons.draw_outlined,
                    CafeDeskPen.pencil => Icons.create_outlined,
                    _ => Icons.edit_outlined,
                  }),
                  title: Text(kind.label),
                  selected: kind == pen,
                  trailing: kind == pen ? const Icon(Icons.check) : null,
                  onTap: () => setState(() => pen = kind),
                ),
              const Divider(height: 24),
              const Text('글씨 색', style: TextStyle(color: muted)),
              for (var i = 0; i < penColors.length; i++)
                ListTile(
                  key: ValueKey('cafe-desk-pen-$i'),
                  leading: Icon(Icons.circle, size: 18, color: penColors[i]),
                  title: Text(const ['먹빛', '갈색', '푸른빛'][i]),
                  selected: i == ink,
                  trailing: i == ink ? const Icon(Icons.check) : null,
                  onTap: () => setState(() => ink = i),
                ),
              const SizedBox(height: 12),
              _CafePenSample(pen: pen, ink: penColors[ink]),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: FilledButton(
            key: const ValueKey('cafe-desk-pen-confirm'),
            onPressed: () => Navigator.of(context).pop((pen: pen, ink: ink)),
            child: const Text('책상에 놓기'),
          ),
        ),
      ],
    ),
  );
}

// This scrap paper is scoped to the picker, so trying a pen never makes a
// library page or edits the reader's current Korean composition.
class _CafePenSample extends StatefulWidget {
  const _CafePenSample({required this.pen, required this.ink});
  final CafeDeskPen pen;
  final Color ink;

  @override
  State<_CafePenSample> createState() => _CafePenSampleState();
}

class _CafePenSampleState extends State<_CafePenSample> {
  final _marks = <_CafePenStroke>[];
  _CafePenStroke? _active;

  void _start(Offset point) {
    if (_marks.length >= 24) return;
    setState(() {
      final stroke = _CafePenStroke(widget.pen, widget.ink, [point]);
      _active = stroke;
      _marks.add(stroke);
    });
  }

  void _extend(Offset point) {
    final stroke = _active;
    if (stroke == null || stroke.points.length >= 160) return;
    setState(() => stroke.points.add(point));
  }

  void _finish() => _active = null;

  void _clear() {
    setState(() {
      _finish();
      _marks.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final hint = switch (widget.pen) {
      CafeDeskPen.fountain => '가장자리가 부드럽게 스며들어요.',
      CafeDeskPen.pencil => '연한 흑연 자국이 남아요.',
      CafeDeskPen.gel => '잉크가 조금 더 도톰하게 남아요.',
      CafeDeskPen.light => '옅고 가는 선이 남아요.',
      _ => '가는 선이 또렷하게 남아요.',
    };
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xfff7edd6),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('시험지', style: TextStyle(color: brandInk)),
                ),
              ),
              TextButton(
                onPressed: _marks.isEmpty ? null : _clear,
                child: const Text('지우기'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(hint, style: const TextStyle(color: muted)),
          ),
          Semantics(
            key: const ValueKey('cafe-pen-sample-paper'),
            label: '선을 그려 필기구를 시험할 수 있는 종이',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (details) => _start(details.localPosition),
              onPanUpdate: (details) => _extend(details.localPosition),
              onPanEnd: (_) => _finish(),
              onPanCancel: _finish,
              child: SizedBox(
                height: 90,
                child: CustomPaint(
                  painter: _CafePenMarkPainter(List.of(_marks)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CafePenStroke {
  const _CafePenStroke(this.pen, this.ink, this.points);

  final CafeDeskPen pen;
  final Color ink;
  final List<Offset> points;
}

class _CafePenMarkPainter extends CustomPainter {
  const _CafePenMarkPainter(this.marks);

  final List<_CafePenStroke> marks;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final guides = Paint()..color = const Color(0x2e9d8668);
    for (final y in [28.0, 55.0, 82.0]) {
      canvas.drawLine(Offset(12, y), Offset(size.width - 12, y), guides);
    }
    for (final mark in marks) {
      if (mark.points.length < 2) continue;
      final path = Path()..addPolygon(mark.points, false);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = switch (mark.pen) {
          CafeDeskPen.fountain => 2.9,
          CafeDeskPen.pencil => 2.1,
          CafeDeskPen.gel => 1.85,
          _ => 1.45,
        }
        ..color = mark.ink.withValues(
          alpha: switch (mark.pen) {
            CafeDeskPen.pencil => .56,
            CafeDeskPen.light => .74,
            _ => .92,
          },
        );
      if (mark.pen == CafeDeskPen.fountain) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.9
            ..strokeCap = StrokeCap.round
            ..color = mark.ink.withValues(alpha: .19)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .8),
        );
      }
      canvas.drawPath(path, stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CafePenMarkPainter oldDelegate) =>
      marks != oldDelegate.marks;
}

/// The writing surface sits against the same quiet warm timber as the café.
class CafeDesk extends StatelessWidget {
  const CafeDesk({super.key, required this.child, this.light = false});

  final Widget child;
  final bool light;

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
      if (light) const ColoredBox(color: Color(0x72f7ead6)),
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

/// The live notebook and its paper finish share a fixed writing plane.
class CafeDeskBook extends StatelessWidget {
  const CafeDeskBook({
    super.key,
    required this.paper,
    required this.child,
    this.original = false,
    this.clothCover = false,
    this.coverColor,
    this.openSpread = false,
  });

  final Color paper;
  final Color? coverColor;
  final Widget child;
  final bool original, clothCover, openSpread;

  static const _corner = BorderRadius.all(Radius.circular(5));

  @override
  Widget build(BuildContext context) {
    if (openSpread) {
      return DecoratedBox(
        decoration: BoxDecoration(color: paper, image: paperGrain(paper, .14)),
        child: CustomPaint(
          painter: _ReadingPaperEdges(
            cover: coverColor ?? const Color(0xff534837),
          ),
          child: child,
        ),
      );
    }
    final tone = Color.alphaBlend(const Color(0x22ac8457), paper);
    return DecoratedBox(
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
          if (!original || clothCover)
            Positioned.fill(
              child: Transform.translate(
                offset: Offset(0, original ? 4 : 6),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: coverColor ?? const Color(0xff4f5946),
                    borderRadius: _corner,
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: Transform.translate(
              offset: Offset(0, original && !clothCover ? 1 : 3),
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
                color: tone,
                image: paperGrain(tone, original ? .12 : .17),
              ),
              child: CustomPaint(
                painter: _Binding(notebook: !original, left: clothCover),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _Binding extends CustomPainter {
  const _Binding({required this.notebook, required this.left});

  final bool notebook, left;

  @override
  void paint(Canvas canvas, Size size) {
    if (notebook || left) {
      final strip = Rect.fromLTWH(
        left ? 0 : size.width - 15,
        0,
        left ? 14 : 15,
        size.height,
      );
      canvas.drawRect(
        strip,
        Paint()
          ..shader = LinearGradient(
            colors: left
                ? const [Color(0x4d785132), Color(0x00a68a60)]
                : const [Color(0x00a68a60), Color(0x39a68a60)],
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
  bool shouldRepaint(_Binding oldDelegate) =>
      oldDelegate.notebook != notebook || oldDelegate.left != left;
}

/// Shallow binding and fore edge at the viewport, below the live text.
class _ReadingPaperEdges extends CustomPainter {
  const _ReadingPaperEdges({required this.cover});

  final Color cover;

  @override
  void paint(Canvas canvas, Size size) {
    final spine = Rect.fromLTWH(0, 0, 19, size.height);
    canvas.drawRect(
      spine,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0x625b412c),
            Color(0x22714f35),
            Color(0x1bffffff),
            Color(0x00ffffff),
          ],
          stops: [0, .36, .66, 1],
        ).createShader(spine),
    );
    final edge = size.width - 4;
    canvas.drawRect(
      Rect.fromLTWH(edge, 0, 4, size.height),
      Paint()..color = cover.withValues(alpha: .18),
    );
    canvas.drawRect(
      Rect.fromLTWH(edge, 0, 1, size.height),
      Paint()..color = const Color(0x9afffdf5),
    );
  }

  @override
  bool shouldRepaint(_ReadingPaperEdges oldDelegate) =>
      cover != oldDelegate.cover;
}
