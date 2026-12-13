part 'restored_east.dart';
part 'restored_west.dart';
part 'restored_korea.dart';
part 'restored_classics.dart';

typedef RestoredPassage = ({
  String label,
  String text,
  String scene,
  String location,
});

class RestoredBook {
  const RestoredBook({
    required this.id,
    required this.title,
    required this.author,
    required this.language,
    required this.source,
    required this.credit,
    required this.koreanSource,
    required this.koreanCredit,
    this.license,
    this.originalLicense,
    this.translatedByWritingHuman = false,
    this.links = const [],
    this.searchTerms = const [],
    required this.passages,
  });

  final String id, title, author, source, credit, koreanSource, koreanCredit;
  final String? language, license, originalLicense;
  final bool translatedByWritingHuman;
  final List<RestoredPassage> passages;
  final List<(String, String)> links;
  final List<String> searchTerms;
  String get key => 'world-$id';
}

final restoredBooks = {
  for (final book in [
    ..._eastBooks,
    ..._westBooks,
    ..._koreaBooks,
    ..._classicsBooks,
  ])
    book.key: book,
};
