import 'package:flutter/material.dart';

import 'paper.dart';
import 'paper_word_text.dart';
import 'work_illustration.dart';

class CatalogPassagePage extends StatelessWidget {
  const CatalogPassagePage({
    super.key,
    required this.scrollKey,
    required this.title,
    required this.author,
    required this.text,
    required this.attribution,
    this.readingLines,
    this.passageTitle,
    this.scene,
    this.illustration,
    this.passageChooser,
  });

  final Key scrollKey;
  final String title, author, text;
  final List<String>? readingLines;
  final String? passageTitle, scene, illustration;
  final Widget attribution;
  final Widget? passageChooser;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _ReadingGrid(),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final theme = Theme.of(context).textTheme;
        final margin = (bounds.maxWidth * .09).clamp(22.0, 48.0);
        final illustrationSize = (bounds.maxWidth * .24).clamp(76.0, 128.0);
        final quote = readingLines?.join('\n') ?? text;
        final quoteStyle = theme.bodyLarge?.copyWith(
          color: ink,
          fontSize: (bounds.maxWidth * .063).clamp(20.0, 27.0),
          height: 1.7,
        );
        final displayedQuote = wrapReadingWords(
          context,
          quote,
          quoteStyle,
          bounds.maxWidth - 2 * margin,
        );
        return ListView(
          key: scrollKey,
          padding: EdgeInsets.fromLTRB(margin, 16, margin, 20),
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: theme.headlineSmall?.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w700,
                  height: 1.22,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(author, style: theme.bodyMedium?.copyWith(color: muted)),
            ?passageChooser,
            if (passageTitle case final label?) ...[
              const SizedBox(height: 16),
              Text(label, style: theme.titleSmall),
            ],
            if (scene case final description?) ...[
              const SizedBox(height: 12),
              Text(
                description,
                style: theme.bodyMedium?.copyWith(
                  color: brandInk,
                  height: 1.55,
                ),
              ),
            ],
            SizedBox(height: (bounds.maxHeight * .12).clamp(28.0, 82.0)),
            Text(
              displayedQuote,
              key: const ValueKey('catalog-reading-quote'),
              semanticsLabel: readingLines != null || displayedQuote != quote
                  ? text
                  : null,
              style: quoteStyle,
            ),
            if (illustration case final asset?)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: WorkIllustration(
                    asset,
                    key: const ValueKey('catalog-reading-artwork'),
                    width: illustrationSize,
                    height: illustrationSize,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            attribution,
          ],
        );
      },
    ),
  );
}

class _ReadingGrid extends CustomPainter {
  const _ReadingGrid();

  @override
  void paint(Canvas canvas, Size size) {
    const step = 22.0;
    final paint = Paint()
      ..color = brandInk.withValues(alpha: .075)
      ..strokeWidth = .5;
    for (var x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_ReadingGrid oldDelegate) => false;
}
