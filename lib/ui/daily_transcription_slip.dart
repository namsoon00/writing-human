import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../source/daily_transcription.dart';
import 'book_details.dart';
import 'paper.dart';

class DailyTranscriptionSlip extends StatelessWidget {
  const DailyTranscriptionSlip({
    super.key,
    required this.entry,
    required this.onWrite,
    this.destinationLabel,
    this.onAnother,
    this.onBrowse,
  });

  final DailyTranscription entry;
  final String? destinationLabel;
  final VoidCallback? onWrite, onAnother, onBrowse;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    child: SourceSlip(
      key: const ValueKey('daily-transcription-shelf'),
      compact: true,
      showCaption: false,
      panelColor: const Color(0xffeee0c8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '오늘의 필사',
                  style: TextStyle(color: brandInk, fontSize: 12),
                ),
              ),
              if (onAnother != null || onBrowse != null)
                PopupMenuButton<VoidCallback>(
                  key: const ValueKey('daily-transcription-options'),
                  tooltip: '오늘의 필사 더 보기',
                  icon: const Icon(
                    CupertinoIcons.ellipsis,
                    color: brandInk,
                    size: 17,
                  ),
                  onSelected: (action) => action(),
                  itemBuilder: (_) => [
                    if (onAnother != null)
                      PopupMenuItem(
                        value: onAnother,
                        child: const Text('다른 구절'),
                      ),
                    if (onBrowse != null)
                      PopupMenuItem(
                        value: onBrowse,
                        child: const Text('작품 둘러보기'),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            entry.original.text,
            key: const ValueKey('daily-shelf-passage'),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: ink, height: 1.48, fontSize: 13),
          ),
          if (entry.attribution.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              entry.attribution,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: muted, fontSize: 11),
            ),
          ],
          if (destinationLabel != null) ...[
            const SizedBox(height: 10),
            const Text('이어 쓸 곳', style: TextStyle(color: muted, fontSize: 11)),
            const SizedBox(height: 3),
            Text(
              destinationLabel!,
              key: const ValueKey('daily-shelf-destination'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: brandInk, fontSize: 13),
            ),
          ],
          const SizedBox(height: 3),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              key: const ValueKey('daily-transcription-write'),
              iconAlignment: IconAlignment.end,
              icon: const Icon(CupertinoIcons.arrow_right, size: 13),
              onPressed: onWrite,
              style: TextButton.styleFrom(
                foregroundColor: brandInk,
                padding: const EdgeInsets.symmetric(horizontal: 3),
                minimumSize: const Size(48, 48),
              ),
              label: Text(
                entry.pageId == null ? '필사하기' : '이어서 쓰기',
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
