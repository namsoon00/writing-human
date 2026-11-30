part 'translated_novel_passages.dart';

class NovelPassage {
  const NovelPassage(
    this.label,
    this.text, {
    this.scene,
    this.readingLines,
    this.citation,
  });

  final String label, text;
  final String? scene, citation;
  final List<String>? readingLines;
}

class TranslatedNovel {
  const TranslatedNovel(this.id, this.title, this.author, this.passages);

  final int id;
  final String title, author;
  final List<NovelPassage> passages;

  Uri get url => Uri.https('lib.txid.uk', '/book/$id');

  String get citation =>
      '$title · $author · Dao Consulting (lib.txid.uk) 한국어판 · 발췌 · $url · '
      'CC BY 4.0 https://creativecommons.org/licenses/by/4.0/';
}
