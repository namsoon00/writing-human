import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/source/catalog_bookmark.dart';
import 'package:writing_human/source/wikisource_preview.dart';
import 'package:writing_human/ui/cafe_reading.dart';

class _ReadingBookmarks extends CatalogBookmarkStore {
  final preferences = <Uri, bool>{};
  bool failSave = false;

  @override
  Future<bool> loadHangulReading(Uri edition) async =>
      preferences[edition] ?? false;

  @override
  Future<void> saveHangulReading(Uri edition, bool showReading) async {
    if (failSave) throw StateError('Cannot write preference');
    preferences[edition] = showReading;
  }
}

void main() {
  const original = '季節이 지나가는 하늘에는';
  const reading = '계절이 지나가는 하늘에는';
  final work = WikisourceWork.reviewed[1866]!;

  testWidgets('The last reading choice follows the edition across readers', (
    tester,
  ) async {
    final bookmarks = _ReadingBookmarks();

    Future<void> open(String citation) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CafeEditionText(original, citation, bookmarks: bookmarks),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open(work.citation);
    expect(find.text(original), findsOneWidget);
    await tester.tap(find.text('한글 독음'));
    await tester.pumpAndSettle();
    expect(find.text(reading), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final excerptCitation = '${work.citation} · 발췌';
    await open(excerptCitation);
    expect(find.text(reading), findsOneWidget);

    bookmarks.failSave = true;
    await tester.tap(find.text('원래 표기'));
    await tester.pumpAndSettle();
    expect(find.text(reading), findsOneWidget);
    expect(find.text('표기를 저장하지 못했어요. 다시 눌러 주세요.'), findsOneWidget);

    bookmarks.failSave = false;
    await tester.tap(find.text('원래 표기'));
    await tester.pumpAndSettle();
    expect(find.text(original), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await open(work.citation);
    expect(find.text(original), findsOneWidget);
    expect(find.text('한글 독음'), findsOneWidget);
  });
}
