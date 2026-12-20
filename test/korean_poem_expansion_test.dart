import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:writing_human/source/representative_shelf.dart';
import 'package:writing_human/source/shelf_source_catalog.dart';
import 'package:writing_human/source/wikisource_preview.dart';
import 'package:writing_human/source/work_illustrations.dart';

import 'source_intake_test.dart'
    show
        FakeIntake,
        open,
        openRegistration,
        openSourceSearch,
        settleSourceSheets;
import 'widget_test.dart' show MemoryStore;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'All expanded Korean poems have offline full editions and credits',
    () async {
      final poems = WikisourceWork.expandedPoems;
      expect(poems, hasLength(67));
      final client = MockClient((request) async {
        fail('Bundled poems should not request ${request.url}');
      });
      addTearDown(client.close);
      final seen = <(String, String)>{};
      final illustrations = <String>{};
      for (final entry in poems.entries) {
        final poem = entry.value;
        expect(entry.key, poem.pageId);
        expect(WikisourceWork.reviewed[entry.key], same(poem));
        expect(seen.add((poem.author, poem.title)), isTrue);
        expect(koreanCatalogWorks, contains(poem));
        expect(poem.catalogInfo?.genre, WikisourceGenre.poem);
        expect(poem.prose, isFalse);
        expect(poem.url.scheme, 'https');
        expect(poem.bundledSource?.credit, isNotEmpty);
        final paragraphs = await poem.load(client);
        expect(paragraphs, isNotEmpty);
        expect(paragraphs.every((part) => part.trim().isNotEmpty), isTrue);
        final edition = shelfSourceEditions(
          koreanShelfSourceKey(poem.pageId),
        )!.initial;
        expect(edition.isPoem, isTrue);
        expect(edition.citation, poem.citation);
        final chapter = (await edition.load()).single;
        expect(chapter.paragraphs, paragraphs);
        final artwork = reviewedWorkIllustration(poem);
        expect(artwork, isNotNull, reason: poem.title);
        expect(illustrations.add(artwork!), isTrue, reason: poem.title);
        expect(sourceBookArtwork(koreanShelfSourceKey(poem.pageId)), artwork);
        expect((await rootBundle.load(artwork)).lengthInBytes, greaterThan(0));
        expect(chapter.illustrations, {paragraphs.length - 1: artwork});
        final body = paragraphs.join('\n\n');
        expect(passageIllustration(body, poem.citation), artwork);
        expect(passageIllustration('$body 다른 글', poem.citation), isNull);
        expect(passageIllustration(body, '다른 출처'), isNull);
      }
      expect(poems[1516]!.bundledStanzas, hasLength(5));
      expect(poems[-161]!.bundledStanzas!.single.split('\n'), hasLength(4));
      expect(poems[-164]!.bundledStanzas!.single.split('\n'), hasLength(6));
      expect(poems[-153]!.bundledStanzas!.join('\n'), isNot(contains('詩第二號')));
    },
  );

  testWidgets(
    'New poems can be found by author and prepared for transcription',
    (tester) async {
      final client = MockClient((request) async {
        fail('Bundled poems should not request ${request.url}');
      });
      await http.runWithClient(() async {
        final store = MemoryStore();
        await open(tester, store, FakeIntake());
        await openRegistration(tester);
        await openSourceSearch(tester);
        await tester.tap(find.widgetWithText(ChoiceChip, '시'));
        final field = find.byKey(const ValueKey('source-catalog-query'));
        await tester.enterText(field, '심훈 봄비');
        await tester.pumpAndSettle();
        final row = find.byKey(const ValueKey('wikisource-work--161'));
        expect(row, findsOneWidget);
        await tester.ensureVisible(row);
        await tester.tap(row);
        await settleSourceSheets(tester);
        expect(store.data.records, isEmpty);
        await tester.tap(find.widgetWithText(FilledButton, '필사하기'));
        await settleSourceSheets(tester);
        final original = store.data.activeRecord!.originals.single;
        final poem = WikisourceWork.expandedPoems[-161]!;
        expect(original.text, poem.bundledStanzas!.join('\n\n'));
        expect(original.citation, poem.citation);
        expect(originalIllustration(original), reviewedWorkIllustration(poem));
        expect(store.data.activePage!.guidedOriginalId, original.id);
      }, () => client);
    },
  );
}
