import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../source/daily_transcription.dart';
import '../source/original_scene.dart';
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
  Widget build(BuildContext context) {
    final scene = OriginalScene.forOriginal(entry.original);
    final illustration = scene?.illustration;
    return PaperPanel(
      key: const ValueKey('daily-transcription-preview'),
      header: const PaperPanelHeader(
        '오늘의 필사',
        backLabel: '책장',
        allowWritingReturn: false,
      ),
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final compact = box.maxHeight < 470;
                final margin = box.maxWidth < 350 ? 18.0 : 24.0;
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
                              entry.original.text,
                              key: const ValueKey('daily-preview-passage'),
                              textAlign: TextAlign.center,
                              style: writingTextStyle(
                                0,
                                size: box.maxWidth < 350 ? 18 : 20,
                              ).copyWith(height: 1.8),
                            ),
                            if (entry.attribution.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              PaperWordText(
                                entry.attribution,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: muted,
                                ),
                              ),
                            ],
                            if (illustration != null) ...[
                              SizedBox(height: compact ? 10 : 20),
                              WorkIllustration(
                                illustration,
                                width: compact ? 100 : 128,
                                height: compact ? 84 : 128,
                              ),
                            ],
                            if (scene?.hasContext == true) ...[
                              SizedBox(height: compact ? 10 : 18),
                              const Text(
                                '글의 상황',
                                style: TextStyle(color: muted, fontSize: 12),
                              ),
                              const SizedBox(height: 6),
                              PaperWordText(
                                scene!.preview,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.6,
                                  color: ink,
                                ),
                              ),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: PaperActionFooter(
              child: Row(
                children: [
                  if (onAnother != null)
                    Expanded(
                      child: TextButton(
                        key: const ValueKey('daily-preview-another'),
                        onPressed: onAnother,
                        child: const PaperWordText(
                          '다른 구절',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  if (onAnother == null) const Spacer(),
                  Expanded(
                    child: TextButton(
                      key: const ValueKey('daily-preview-write'),
                      onPressed: onWrite,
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
