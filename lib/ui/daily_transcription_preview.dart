import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/model.dart';
import '../source/daily_transcription.dart';
import '../source/original_scene.dart';
import '../source/source_recommendations.dart';
import 'paper.dart';
import 'paper_panel.dart';
import 'paper_word_text.dart';
import 'work_illustration.dart';

class DailyTranscriptionPreview extends StatelessWidget {
  const DailyTranscriptionPreview({
    super.key,
    required this.entry,
    required this.onWrite,
    this.onAnother,
  });

  final DailyTranscription entry;
  final VoidCallback onWrite;
  final VoidCallback? onAnother;

  @override
  Widget build(BuildContext context) => TranscriptionPassagePreview(
    key: const ValueKey('daily-transcription-preview'),
    original: entry.original,
    attribution: entry.attribution,
    title: '오늘의 필사',
    backLabel: '책장',
    keyPrefix: 'daily-preview',
    secondaryLabel: '다른 구절',
    secondaryKey: const ValueKey('daily-preview-another'),
    onSecondary: onAnother,
    onWrite: onWrite,
  );
}

/// The same quiet reading surface for a daily passage and an intake excerpt.
class TranscriptionPassagePreview extends StatelessWidget {
  const TranscriptionPassagePreview({
    super.key,
    required this.original,
    required this.attribution,
    required this.title,
    required this.backLabel,
    required this.keyPrefix,
    required this.secondaryLabel,
    required this.secondaryKey,
    this.onSecondary,
    this.onWrite,
    this.busy = false,
    this.error,
  });

  final RegisteredOriginal original;
  final String attribution, title, backLabel, keyPrefix, secondaryLabel;
  final Key secondaryKey;
  final VoidCallback? onSecondary, onWrite;
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final scene = OriginalScene.forOriginal(original);
    final artwork = previewPassageArtwork(original);
    final hasContext = scene?.hasContext == true;
    return PopScope(
      canPop: !busy,
      child: PaperPanel(
        header: PaperPanelHeader(
          title,
          backLabel: backLabel,
          canClose: !busy,
          allowWritingReturn: false,
        ),
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final compact = box.maxHeight < 470;
                  final margin = box.maxWidth < 350 ? 18.0 : 24.0;
                  final illustration = artwork == null
                      ? null
                      : Semantics(
                          label: artwork.matchesPassage ? '구절의 삽화' : '작품 삽화',
                          child: WorkIllustration(
                            artwork.asset,
                            key: ValueKey('$keyPrefix-artwork'),
                            width: compact ? 100 : 128,
                            height: compact ? 80 : 100,
                          ),
                        );
                  final contextNote = !hasContext
                      ? null
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              '글의 상황',
                              style: TextStyle(color: muted, fontSize: 12),
                            ),
                            const SizedBox(height: 6),
                            PaperWordText(
                              scene!.preview,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.6,
                                color: ink,
                              ),
                            ),
                          ],
                        );
                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: margin,
                      vertical: 12,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: math.max(0, box.maxHeight - 24),
                      ),
                      child: Align(
                        alignment: const Alignment(0, -.25),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PaperWordText(
                                original.text,
                                key: ValueKey('$keyPrefix-passage'),
                                textAlign: TextAlign.center,
                                style: writingTextStyle(
                                  0,
                                  size: box.maxWidth < 350 ? 18 : 20,
                                ).copyWith(height: 1.8),
                              ),
                              if (attribution.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                PaperWordText(
                                  attribution,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: muted,
                                  ),
                                ),
                              ],
                              if (contextNote != null ||
                                  illustration != null) ...[
                                SizedBox(height: compact ? 14 : 24),
                                if (contextNote != null &&
                                    illustration != null &&
                                    box.maxWidth - 2 * margin >= 250 &&
                                    MediaQuery.textScalerOf(
                                          context,
                                        ).scale(14) <=
                                        19)
                                  Row(
                                    children: [
                                      Expanded(child: contextNote),
                                      const SizedBox(width: 10),
                                      illustration,
                                    ],
                                  )
                                else ...[
                                  ?illustration,
                                  if (contextNote != null &&
                                      illustration != null)
                                    const SizedBox(height: 10),
                                  ?contextNote,
                                ],
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 4,
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Text(error!, style: const TextStyle(color: burgundy)),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: PaperActionFooter(
                child: Row(
                  children: [
                    if (onSecondary != null)
                      Expanded(
                        child: TextButton(
                          key: secondaryKey,
                          onPressed: busy ? null : onSecondary,
                          child: PaperWordText(
                            secondaryLabel,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    if (onSecondary == null && onWrite != null) const Spacer(),
                    if (onWrite != null)
                      Expanded(
                        child: TextButton(
                          key: ValueKey('$keyPrefix-write'),
                          onPressed: busy ? null : onWrite,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: PaperWordText(
                                  '필사하기',
                                  style: TextStyle(fontSize: 17),
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(CupertinoIcons.chevron_right, size: 13),
                            ],
                          ),
                        ),
                      ),
                    if (busy)
                      const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
