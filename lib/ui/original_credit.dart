import 'package:flutter/material.dart';

import 'paper.dart';
import 'paper_panel.dart';

/// Saved catalog citations begin with the title and author. Preserve the
/// complete citation, including edition notes and links, for the detail view.
String originalCredit(String citation) {
  final firstLine = citation.trim().split('\n').first;
  return firstLine
      .split(RegExp(r'https?://', caseSensitive: false))
      .first
      .replaceFirst(RegExp(r'[\s·]+$'), '')
      .split(' · ')
      .take(2)
      .join(' · ')
      .trim();
}

Future<void> showOriginalCredit(BuildContext context, String citation) =>
    Navigator.of(context).push<void>(
      paperPanelRoute<void>(
        (_) => PaperPanel(
          color: originalPanelColor,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 16),
            child: Column(
              children: [
                const PaperPanelHeader('출처 정보', allowWritingReturn: false),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    children: [
                      SelectableText(
                        citation,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.75,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        color: originalPanelColor,
      ),
    );

class OriginalCreditButton extends StatelessWidget {
  const OriginalCreditButton(this.citation, {super.key});
  final String citation;

  @override
  Widget build(BuildContext context) {
    final brief = originalCredit(citation);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        onPressed: () => showOriginalCredit(context, citation),
        child: Text(
          brief.isEmpty ? '출처 정보' : brief,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: muted, fontSize: 14),
        ),
      ),
    );
  }
}
