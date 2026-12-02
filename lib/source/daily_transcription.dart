import '../cafe/cafe_home.dart';
import '../data/model.dart';
import 'page_originals.dart';

class DailyTranscription {
  const DailyTranscription(
    this.original, {
    this.pageId,
    this.hasAnother = false,
  });

  final RegisteredOriginal original;
  final String? pageId;
  final bool hasAnother;

  static const _idPrefix = 'writing-daily-';

  static String idFor(DateTime day) =>
      '$_idPrefix${day.toIso8601String().substring(0, 10)}';

  static bool isOriginalId(String id) => id.startsWith(_idPrefix);

  static DailyTranscription forDay(Library library, DateTime day, int choice) {
    final id = idFor(day);
    final written = <String>{};
    for (final page in library.pages.reversed) {
      final passages = pageOriginals(page, const []);
      for (final passage in passages) {
        final source = passageOriginal(passage);
        if (source == null) continue;
        if (source.id == id && !passage.referenceOnly) {
          return DailyTranscription(source, pageId: page.id);
        }
        final start = passage.start.clamp(0, page.text.length);
        final end = passageEnd(passages, passage, page.text.length);
        if (!passage.referenceOnly &&
            end > start &&
            page.text.substring(start, end).trim().isNotEmpty) {
          written.add(source.text);
        }
      }
    }
    final lines = CafeEditorial.dailyLines;
    final start = CafeEditorial.day(day) % lines.length;
    final ordered = [...lines.skip(start), ...lines.take(start)];
    final unused = ordered.where((line) => !written.contains(line)).toList();
    final pool = unused.isEmpty ? ordered : unused;
    return DailyTranscription(
      RegisteredOriginal(
        id,
        pool[choice % pool.length],
        citation: '오늘의 필사 · 쓰는 인간',
      ),
      hasAnother: pool.length > 1,
    );
  }
}
