import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../source/daily_transcription.dart';
import 'book_details.dart';
import 'paper.dart';

class DailyTranscriptionTab extends StatelessWidget {
  const DailyTranscriptionTab({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: const ValueKey('daily-transcription-tab'),
    onPressed: onOpen,
    iconAlignment: IconAlignment.end,
    icon: const Icon(CupertinoIcons.chevron_down, size: 13),
    label: const Text('오늘의 필사'),
    style: TextButton.styleFrom(
      foregroundColor: brandInk,
      backgroundColor: const Color(0xffefe4d2),
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      side: const BorderSide(color: line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
  );
}

class DailyTranscriptionSlip extends StatelessWidget {
  const DailyTranscriptionSlip({
    super.key,
    required this.entry,
    required this.onWrite,
    this.onAnother,
    this.onBrowse,
    this.onFold,
    this.onShelf = false,
  });

  final DailyTranscription entry;
  final VoidCallback? onWrite, onAnother, onBrowse, onFold;
  final bool onShelf;

  @override
  Widget build(BuildContext context) {
    final compactNote =
        !onShelf &&
        (MediaQuery.sizeOf(context).width < 360 ||
            MediaQuery.textScalerOf(context).scale(14) > 18);
    final write = TextButton.icon(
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
        style: TextStyle(fontSize: onShelf ? 13 : 14),
      ),
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: SourceSlip(
        key: ValueKey(
          onShelf ? 'daily-transcription-shelf' : 'daily-transcription-note',
        ),
        compact: true,
        showCaption: false,
        panelColor: const Color(0xffeee0c8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onFold == null)
              const Text(
                '오늘의 필사',
                style: TextStyle(color: brandInk, fontSize: 12),
              )
            else
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '오늘의 필사',
                      style: TextStyle(color: brandInk, fontSize: 14),
                    ),
                  ),
                  IconButton(
                    onPressed: onFold,
                    tooltip: '오늘의 필사 접기',
                    icon: const Icon(CupertinoIcons.chevron_up, size: 15),
                  ),
                ],
              ),
            SizedBox(height: onShelf ? 8 : 2),
            Text(
              entry.original.text,
              key: ValueKey(
                onShelf ? 'daily-shelf-passage' : 'daily-note-passage',
              ),
              maxLines: onShelf || compactNote ? 3 : 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: ink,
                height: 1.48,
                fontSize: onShelf ? 13 : 17,
              ),
            ),
            if (entry.attribution.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                entry.attribution,
                maxLines: onShelf || compactNote ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: muted, fontSize: onShelf ? 11 : 12),
              ),
            ],
            const SizedBox(height: 3),
            Wrap(
              alignment: onAnother == null && onBrowse == null
                  ? WrapAlignment.end
                  : WrapAlignment.spaceBetween,
              children: [
                if (onAnother != null)
                  TextButton(onPressed: onAnother, child: const Text('다른 구절')),
                if (compactNote) write,
                if (onBrowse != null)
                  TextButton(onPressed: onBrowse, child: const Text('작품 둘러보기')),
                if (!compactNote) write,
              ],
            ),
          ],
        ),
      ),
    );
  }
}
