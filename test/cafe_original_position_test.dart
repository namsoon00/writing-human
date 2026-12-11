import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/source/catalog_bookmark.dart';
import 'package:writing_human/ui/cafe_reading.dart';

class _OriginalBookmarks extends CatalogBookmarkStore {
  final offsets = <(String, String), int>{};

  @override
  Future<int?> loadCafeOriginalOffset(String text, String citation) async =>
      offsets[(text, citation)];

  @override
  Future<void> saveCafeOriginalOffset(
    String text,
    String citation,
    int offset,
  ) async {
    offsets[(text, citation)] = offset;
  }
}

void main() {
  testWidgets('The same original restores its reading line from either entry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final bookmarks = _OriginalBookmarks();
    final text = List.generate(
      32,
      (index) => '${index + 1}. 창가에서 책에 오래 머물던 오후였다.',
    ).join('\n\n');
    final original = RegisteredOriginal('desk', text, citation: '같은 원문');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                for (final entry in ['창가', '노트'])
                  TextButton(
                    onPressed: () => showCafeOriginal(
                      context,
                      title: entry,
                      original: entry == '창가'
                          ? original
                          : RegisteredOriginal(
                              'saved',
                              text,
                              citation: original.citation,
                            ),
                      bookmarks: bookmarks,
                    ),
                    child: Text(entry),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    final reader = find.byKey(const ValueKey('cafe-reading-original'));
    final scrolling = find
        .descendant(of: reader, matching: find.byType(Scrollable))
        .first;
    ScrollPosition position() =>
        tester.state<ScrollableState>(scrolling).position;

    await tester.tap(find.text('창가'));
    await tester.pumpAndSettle();
    expect(position().pixels, 0);
    position().jumpTo(700);
    await tester.pumpAndSettle();
    final offset = bookmarks.offsets[(text, original.citation)]!;
    expect(offset, greaterThan(0));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('노트'));
    await tester.pumpAndSettle();
    expect(position().pixels, closeTo(700, 40));
    expect(bookmarks.offsets[(text, original.citation)], offset);
    expect(tester.takeException(), isNull);
  });
}
