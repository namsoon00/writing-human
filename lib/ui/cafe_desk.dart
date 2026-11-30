import 'package:flutter/material.dart';

import '../cafe/cafe_atmosphere.dart';
import '../cafe/cafe_space.dart';
import '../data/model.dart';
import 'paper.dart';
import 'paper_panel.dart';

PageRoute<T> cafeDeskRoute<T>(WidgetBuilder builder) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 220),
  reverseTransitionDuration: const Duration(milliseconds: 180),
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
        scale: Tween(begin: .98, end: 1.0).animate(arrival),
        child: child,
      ),
    );
  },
);

/// The narrow view keeps the writing at the same window as the seated desk.
class CafeDeskWindow extends StatelessWidget {
  const CafeDeskWindow({super.key});

  @override
  Widget build(BuildContext context) {
    final light = CafeLightFrame(
      seconds: 0,
      flow: false,
      mood: 0,
      localTime: DateTime.now(),
    );
    return DecoratedBox(
      key: const ValueKey('cafe-notebook-window'),
      decoration: BoxDecoration(
        color: light.skyHorizon,
        image: DecorationImage(
          image: const AssetImage('assets/images/cafe-focus-desk.webp'),
          fit: BoxFit.fitWidth,
          alignment: const Alignment(0, -.65),
          filterQuality: FilterQuality.low,
          colorFilter: ColorFilter.mode(
            Color.lerp(Colors.white, const Color(0xff545d81), light.night)!,
            BlendMode.modulate,
          ),
        ),
      ),
      child: const SizedBox(height: 64, width: double.infinity),
    );
  }
}

typedef CafeNotebookSelection = ({String? bookId});

Future<CafeNotebookSelection?> chooseCafeNotebook(
  BuildContext context, {
  required List<Book> books,
  required String? selectedId,
  required int Function(Book?) coverIndexFor,
  String looseTitle = '제본 없는 노트',
}) async {
  final route = cafeDeskRoute<CafeNotebookSelection>(
    (_) => _CafeNotebookChoice(
      books: books,
      selectedId: selectedId,
      coverIndexFor: coverIndexFor,
      looseTitle: looseTitle,
    ),
  );
  final choice = await Navigator.of(context).push(route);
  await route.completed;
  return choice;
}

class _CafeNotebookChoice extends StatefulWidget {
  const _CafeNotebookChoice({
    required this.books,
    required this.selectedId,
    required this.coverIndexFor,
    required this.looseTitle,
  });

  final List<Book> books;
  final String? selectedId;
  final int Function(Book?) coverIndexFor;
  final String looseTitle;

  @override
  State<_CafeNotebookChoice> createState() => _CafeNotebookChoiceState();
}

class _CafeNotebookChoiceState extends State<_CafeNotebookChoice> {
  late String? _selectedId = widget.selectedId;

  @override
  Widget build(BuildContext context) {
    PaperNavigationScope.maybeOf(context)?.name(context, '노트 고르기');
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: PaperLayout.headerInsets(context),
            child: const PaperPanelHeader('노트 고르기', allowWritingReturn: false),
          ),
          const CafeDeskWindow(),
          Expanded(
            child: CafeDesk(
              light: true,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 204,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 16,
                          childAspectRatio: .78,
                        ),
                    itemCount: widget.books.length + 1,
                    itemBuilder: (context, index) {
                      final book = index < widget.books.length
                          ? widget.books[index]
                          : null;
                      final title = book?.title ?? widget.looseTitle;
                      final selected = _selectedId == book?.id;
                      void select() => setState(() => _selectedId = book?.id);
                      return Semantics(
                        selected: selected,
                        button: true,
                        label: title,
                        onTap: select,
                        child: ExcludeSemantics(
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              key: ValueKey(
                                book == null
                                    ? 'cafe-current-writing'
                                    : 'cafe-book-${book.id}',
                              ),
                              borderRadius: BorderRadius.circular(8),
                              onTap: select,
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Stack(
                                      alignment: Alignment.topRight,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.all(4),
                                          child: FittedBox(
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                border: Border.all(
                                                  color: selected
                                                      ? const Color(0xfffff4d8)
                                                      : Colors.transparent,
                                                  width: 2,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: book == null
                                                  ? const SizedBox(
                                                      width: 132,
                                                      height: 180,
                                                      child: PaperBackdrop(
                                                        child:
                                                            SizedBox.expand(),
                                                      ),
                                                    )
                                                  : BookCover(
                                                      title: title,
                                                      variant: widget
                                                          .coverIndexFor(book),
                                                    ),
                                            ),
                                          ),
                                        ),
                                        if (selected)
                                          const Icon(
                                            Icons.check_circle,
                                            color: Color(0xff4e604a),
                                            size: 22,
                                          ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 5),
                                    child: Text(
                                      title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(color: ink),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          PaperActionFooter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PaperLayout.pageGutter,
              ),
              child: Center(
                child: SizedBox(
                  width: 370,
                  child: FilledButton(
                    key: const ValueKey('cafe-confirm-notebook'),
                    onPressed: () =>
                        Navigator.of(context).pop((bookId: _selectedId)),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      backgroundColor: const Color(0xff4e604a),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('책상에 펼치기'),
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
                    CafeDeskPen.ballpoint => Icons.edit_outlined,
                    CafeDeskPen.pencil => Icons.create_outlined,
                  }),
                  title: Text(const ['만년필', '볼펜', '연필'][kind.index]),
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
  });

  final Color paper;
  final Widget child;
  final bool original, clothCover;

  static const _corner = BorderRadius.all(Radius.circular(5));

  @override
  Widget build(BuildContext context) {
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
