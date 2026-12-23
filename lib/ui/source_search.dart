import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:html/parser.dart' as html;
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../data/library_search.dart';
import '../data/library_controller.dart';
import '../data/model.dart';

import '../source/catalog_full_work.dart';
import '../source/catalog_bookmark.dart';
import '../source/source_intake.dart';
import '../source/source_recommendations.dart';
import '../source/novel_passages.dart';
import '../source/representative_shelf.dart';
import '../source/restored_catalog.dart';
import '../source/shelf_source_catalog.dart';
import '../source/wikisource_preview.dart';
import '../source/work_illustrations.dart';
import 'cafe_reading.dart';
import 'catalog_bookshelf.dart';
import 'catalog_full_work_page.dart';
import 'catalog_passage_page.dart';
import 'catalog_shelf_organizer.dart';
import 'catalog_work_row.dart';
import 'paper.dart';
import 'source_browser.dart';
import 'paper_panel.dart';
import 'paper_search_field.dart';
import 'paper_keyboard.dart';
import 'search_completions.dart';
import 'shelf_drag.dart';
import 'shelf_move.dart';
import 'work_illustration.dart';

enum _Collection {
  works('위키문헌', 'ko.wikisource.org'),
  quotes('위키인용집', 'ko.wikiquote.org');

  const _Collection(this.label, this.host);
  final String label, host;

  Future<List<String>> complete(
    http.Client client,
    String query,
    _SearchMode mode,
  ) async {
    final authors = mode == _SearchMode.author;
    final phrase = mode == _SearchMode.phrase;
    final module = authors ? 'prefixsearch' : 'search';
    final words = _words(query).split(' ');
    final titleTerms = RegExp(r'^[가-힣]+$').hasMatch(_compact(query))
        ? [_compact(query)]
        : words;
    final response = await client
        .get(
          Uri.https(host, '/w/api.php', {
            'action': 'query',
            'list': module,
            if (authors) ...{
              'pssearch': query,
              'psnamespace': '100',
              'pslimit': '6',
            } else ...{
              'srsearch': phrase
                  ? [
                      if (words.length > 1)
                        '"${words.take(words.length - 1).join(' ')}"',
                      '${words.last}*',
                    ].join(' ')
                  : [
                      ...titleTerms
                          .take(titleTerms.length - 1)
                          .map((term) => 'intitle:$term'),
                      'intitle:${titleTerms.last}*',
                    ].join(' '),
              'srnamespace': '0',
              'srlimit': '6',
              'srprop': phrase ? 'snippet' : '',
            },
            'format': 'json',
            'origin': '*',
          }),
        )
        .timeout(const Duration(seconds: 4));
    if (response.statusCode != 200) return const [];
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data case {'query': final Map results} when results[module] is List) {
      final rows = results[module] as List;
      if (phrase) {
        return [
          for (final row in rows)
            if (row case {'snippet': final String markup})
              (html.parseFragment(markup).text ?? '').replaceAll(
                RegExp(r'\s+'),
                ' ',
              ),
        ];
      }
      return [
        for (final row in rows)
          if (row case {'title': final String title})
            title.split('/').last.replaceFirst('저자:', '').trim(),
      ];
    }
    return const [];
  }

  Future<List<_SourceHit>> search(
    http.Client client,
    String query, {
    required _SearchMode mode,
  }) async {
    final authors = mode == _SearchMode.author;
    final module = authors ? 'prefixsearch' : 'search';
    final response = await client
        .get(
          Uri.https(host, '/w/api.php', {
            'action': 'query',
            'list': module,
            if (authors) ...{
              'pssearch': query,
              'psnamespace': '100',
              'pslimit': '8',
            } else ...{
              'srsearch': mode == _SearchMode.title
                  ? 'intitle:${_titleQuery(query)}'
                  : '"$query"',
              'srnamespace': '0',
              'srprop': '',
              'srlimit': mode == _SearchMode.title ? '30' : '8',
            },
            'format': 'json',
            'origin': '*',
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw http.ClientException('Search failed: ${response.statusCode}');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    final rows = switch (data) {
      {'query': final Map query} when query[module] is List =>
        query[module] as List,
      _ => throw const FormatException('Invalid search response'),
    };
    final hits = <_SourceHit>[];
    for (final row in rows) {
      if (row case {
        'title': final String title,
        'pageid': final int id,
      } when title.trim().isNotEmpty && id > 0) {
        hits.add(_SourceHit(this, title, id));
      }
    }
    if (mode != _SearchMode.title) return hits;

    final compact = _compact(query);
    final listed = hits.map((hit) => hit.id).toSet();
    for (final work in WikisourceWork.reviewed.values) {
      if (!listed.contains(work.pageId) && _compact(work.title) == compact) {
        hits.add(_SourceHit(this, work.title, work.pageId));
      }
    }
    // Use the individual work title when the page is inside a collection.
    final exact = <_SourceHit>[];
    final prefixes = <_SourceHit>[];
    for (final hit in hits) {
      final title = _workTitle(hit.title);
      if (title == compact) {
        exact.add(hit);
      } else if (compact.length >= 3 && title.startsWith(compact)) {
        prefixes.add(hit);
      }
    }
    return [
      for (final matches in [exact, prefixes]) ...[
        ...matches.where((hit) => hit.work != null),
        ...matches.where((hit) => hit.work == null),
      ],
    ].take(12).toList();
  }
}

enum _SearchMode {
  title('작품 제목', '작품 제목을 입력하세요', '위키문헌에서 작품의 제목을 찾아요.'),
  author('작가 이름', '작가 이름을 입력하세요', '위키문헌의 작가 페이지에서 작품 목록을 볼 수 있어요.'),
  phrase('기억나는 구절', '기억나는 구절을 입력하세요', '위키문헌과 위키인용집에서 같은 구절을 찾아요.');

  const _SearchMode(this.label, this.hint, this.help);

  final String label, hint, help;
}

String _workTitle(String title) {
  final leaf = title.split('/').last;
  return _compact(leaf.replaceFirst(RegExp(r'\s*\([^()]+\)$'), ''));
}

String _titleQuery(String query) {
  final compact = _compact(query);
  return RegExp(r'^[가-힣]+$').hasMatch(compact) ? compact : '"$query"';
}

String _compact(String value) => _words(value).replaceAll(' ', '');

String _words(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[^가-힣ㄱ-ㅎㅏ-ㅣᄀ-ᄒ一-龯a-z0-9]+'), ' ')
    .trim();

Iterable<String> _catalogCompletions(
  String query,
  Iterable<String> fields,
) sync* {
  final prefix = searchWordPrefix(query);
  if (!hasKoreanInitials(prefix)) {
    yield* searchCompletions(query, fields);
    return;
  }
  final previous = _words(query.substring(0, query.length - prefix.length));
  final earlier = previous.split(' ').map(koreanInitialSearchPattern).toList();
  final pattern = koreanInitialSearchPattern(_compact(prefix));
  final seen = <String>{};
  for (final field in fields) {
    final normalized = _compact(field);
    if (!earlier.every((term) => term.hasMatch(normalized))) continue;
    final candidates = previous.isEmpty ? [field] : field.split(RegExp(r'\s+'));
    for (final candidate in candidates) {
      if (pattern.hasMatch(_compact(candidate)) && seen.add(candidate)) {
        yield candidate;
      }
    }
  }
}

class SourceSearchChoice {
  const SourceSearchChoice({this.citation, this.text, this.photo});

  final String? citation, text;
  final SourcePhoto? photo;
}

class _SourceHit {
  const _SourceHit(this.collection, this.title, this.id);

  final _Collection collection;
  final String title;
  final int id;

  WikisourceWork? get work =>
      collection == _Collection.works ? WikisourceWork.reviewed[id] : null;

  Uri get url => Uri.https(collection.host, '/w/index.php', {'curid': '$id'});
  String get citation {
    final suffix = ' · ${collection.label} · $url';
    final limit = 500 - suffix.length;
    if (title.length <= limit) return '$title$suffix';
    final prefix = StringBuffer();
    for (final character in title.characters) {
      if (prefix.length + character.length >= limit) break;
      prefix.write(character);
    }
    return '$prefix…$suffix';
  }
}

/// Returns null if the user cancels replacement of an existing draft.
typedef CatalogTranscription =
    Future<bool?> Function(String text, String citation);

/// Keeps the catalog position while its parent bookshelf remains open.
class WorksShelfPosition {
  final _storage = PageStorageBucket();
  String _query = '';
  _ShelfGenre? _genre;
}

Future<SourceSearchChoice?> showSourceSearch(
  BuildContext context,
  WritingStyle style,
  SourceIntake intake, {
  CatalogTranscription? onCatalogTranscription,
  CatalogTranscription? onCatalogSave,
  WikisourceWork? initialWork,
  ShelfWorldWork? initialWorldWork,
  bool forDesk = false,
  bool showCafeRoom = false,
  bool stayInApp = false,
  bool readOnlyShelf = false,
  WorksShelfPosition? worksPosition,
  CatalogTranscription? onShelfPassage,
  LibraryController? shelfLibrary,
  List<SourceRecommendation> recommendations = const [],
  String? catalogSelectionLabel,
}) async {
  if (!dismissPaperKeyboard()) return null;
  Widget screen(BuildContext context) {
    final search = _SourceSearch(
      style: style,
      intake: intake,
      onCatalogTranscription: onCatalogTranscription,
      onCatalogSave: onCatalogSave,
      onShelfPassage: onShelfPassage,
      shelfLibrary: shelfLibrary,
      recommendations: recommendations,
      initialWork: initialWork,
      initialWorldWork: initialWorldWork,
      forDesk: forDesk,
      showCafeRoom: forDesk && showCafeRoom,
      stayInApp: forDesk || stayInApp,
      readOnlyShelf: readOnlyShelf || worksPosition != null,
      worksPosition: worksPosition,
      catalogSelectionLabel: catalogSelectionLabel,
    );
    return worksPosition == null
        ? search
        : PageStorage(bucket: worksPosition._storage, child: search);
  }

  final route = forDesk
      ? cafeReadingRoute<SourceSearchChoice>(screen, showRoom: showCafeRoom)
      : paperPanelRoute<SourceSearchChoice>(screen, color: originalPanelColor);
  final result = await Navigator.of(context).push(route);
  await route.completed;
  return result;
}

Future<SourceSearchChoice?> openShelfSourceBook(
  BuildContext context,
  ShelfSourceBook book,
  LibraryController owner, {
  required CatalogTranscription onCollect,
}) async {
  if (!dismissPaperKeyboard()) return null;
  final shelf = (owner: owner, book: book);
  final editions = shelfSourceEditions(book.key);
  final route = paperPanelRoute<SourceSearchChoice>((readerContext) {
    if (editions == null) {
      return PaperPanel(
        header: PaperPanelHeader(
          book.title,
          backLabel: '책장',
          allowWritingReturn: false,
        ),
        child: Center(
          child: TextButton(
            onPressed: () async {
              final removed = await owner.setShelfSourceBook(
                book,
                saved: false,
              );
              if (!readerContext.mounted) return;
              if (removed) {
                Navigator.of(readerContext).pop();
              } else {
                ScaffoldMessenger.of(readerContext).showSnackBar(
                  const SnackBar(content: Text('책장에서 빼지 못했어요. 다시 눌러 주세요.')),
                );
              }
            },
            child: const Text('책장에서 빼기'),
          ),
        ),
      );
    }

    Future<bool?> transcribe(String text, String citation) async {
      if (!readerContext.mounted ||
          ModalRoute.isCurrentOf(readerContext) != true) {
        return null;
      }
      Navigator.of(
        readerContext,
      ).pop(SourceSearchChoice(text: text, citation: citation));
      return true;
    }

    return catalogEditionReader(
      initial: editions.initial,
      alternate: editions.alternate,
      shelf: shelf,
      reader: (work, controls) => CatalogFullWorkPage(
        title: book.title,
        author: book.author,
        work: work,
        editionControls: controls,
        shelf: shelf,
        backLabel: '책장',
        allowUnderline: true,
        onCollect: onCollect,
        collectLabel: '원문 담기',
        onTranscribe: transcribe,
      ),
    );
  }, color: originalPanelColor);
  final result = await Navigator.of(context).push(route);
  await route.completed;
  return result;
}

class _SourceSearch extends StatefulWidget {
  const _SourceSearch({
    required this.style,
    required this.intake,
    this.onCatalogTranscription,
    this.onCatalogSave,
    this.onShelfPassage,
    this.shelfLibrary,
    required this.recommendations,
    this.initialWork,
    this.initialWorldWork,
    required this.forDesk,
    required this.showCafeRoom,
    required this.stayInApp,
    required this.readOnlyShelf,
    this.worksPosition,
    this.catalogSelectionLabel,
  });

  final WritingStyle style;
  final SourceIntake intake;
  final CatalogTranscription? onCatalogTranscription,
      onCatalogSave,
      onShelfPassage;
  final WikisourceWork? initialWork;
  final ShelfWorldWork? initialWorldWork;
  final bool forDesk, showCafeRoom, stayInApp, readOnlyShelf;
  final WorksShelfPosition? worksPosition;
  final LibraryController? shelfLibrary;
  final List<SourceRecommendation> recommendations;
  bool get isWorksShelf => worksPosition != null;
  final String? catalogSelectionLabel;

  @override
  State<_SourceSearch> createState() => _SourceSearchState();
}

typedef _CatalogNovel = ({
  String key,
  String title,
  String author,
  String citation,
  Future<List<NovelPassage>> Function() load,
  CatalogFullWork? fullWork,
  CatalogFullWork? alternate,
  Uri? outsideFullText,
  ShelfExternalEditions? externalEditions,
});

final _chisukEdition = Uri.https(
  'gongu.copyright.or.kr',
  '/gongu/wrt/wrt/view.do',
  {'wrtSn': '9001399', 'menuNo': '200150'},
);

enum _ShelfGenre {
  poem('시'),
  fiction('소설'),
  world('세계문학');

  const _ShelfGenre(this.label);
  final String label;
}

class _SourceSearchState extends State<_SourceSearch>
    with ShelfDragInteraction<_SourceSearch> {
  final _query = TextEditingController();
  final _client = http.Client();
  final _focus = FocusNode();
  late final _catalogQuery = TextEditingController(
    text: widget.worksPosition?._query,
  );
  final _catalogFocus = FocusNode();
  late String _catalogText;
  final _catalogScroll = ScrollController();
  @override
  ScrollController get shelfDragScroll => _catalogScroll;

  @override
  bool get shelfDragVertical => widget.isWorksShelf;

  @override
  bool get shelfPlacementEnabled {
    final controller = widget.shelfLibrary;
    return widget.isWorksShelf &&
        controller != null &&
        !controller.composing &&
        !controller.saving &&
        controller.saveError == null &&
        !_importing &&
        !_webSearch &&
        _novel == null &&
        _selected == null;
  }

  ({String workKey, String edition})? _recentWork;

  Future<void> _refreshRecentWork() async {
    if (!widget.isWorksShelf) return;
    try {
      final recent = await const CatalogBookmarkStore().loadRecentWork();
      if (mounted) setState(() => _recentWork = recent);
    } on Object {
      // Keep browsing available even if the reading history cannot be opened.
    }
  }

  String? _searched, _linkError;
  bool _loading = false, _importing = false;
  bool _webSearch = false;
  bool get _choosingCatalog => widget.catalogSelectionLabel != null;
  bool get _readingCatalog =>
      (_choosingCatalog ||
          widget.readOnlyShelf ||
          widget.onCatalogSave != null) &&
      !_webSearch;
  ({WikisourceWork work, String? text, String error})? _catalogRetry;
  late _ShelfGenre? _catalogGenre = widget.worksPosition?._genre;
  _SearchMode _mode = _SearchMode.title;
  _SourceHit? _selected;
  _CatalogNovel? _novel;
  Future<List<NovelPassage>>? _passages;
  int _passageIndex = 0;
  bool _passageSaveFailed = false;
  String? _workSaveError;
  Future<List<String>?>? _preview;
  List<(_Collection, List<_SourceHit>?)> _results = const [];

  Timer? _completionDelay;
  (_SearchMode, String)? _completionQuery;
  int _completionVersion = 0;
  List<String> _remoteSearchText = const [];

  @override
  void initState() {
    super.initState();
    _query.addListener(_queueCompletions);
    _focus.addListener(_queueCompletions);
    _catalogText = _catalogQuery.text;
    _catalogQuery.addListener(_catalogChanged);
    unawaited(_refreshRecentWork());
    if (widget.initialWork case final work?) {
      _openCatalogWork(work);
    } else if (widget.initialWorldWork case final work?) {
      _openWorldWork(work);
    }
  }

  void _queueCompletions() {
    final query = searchQueryThroughCaret(_query.value)?.trimLeft();
    final next =
        _webSearch &&
            _focus.hasFocus &&
            !_loading &&
            query != null &&
            _words(query).characters.length >= 2
        ? (_mode, query)
        : null;
    if (_completionQuery == next) return;
    _completionDelay?.cancel();
    _completionQuery = next;
    final version = ++_completionVersion;
    if (_remoteSearchText.isNotEmpty) {
      setState(() => _remoteSearchText = const []);
    }
    if (next != null) {
      _completionDelay = Timer(const Duration(milliseconds: 350), () async {
        final (mode, text) = next;
        final collections = mode == _SearchMode.phrase
            ? _Collection.values
            : [_Collection.works];
        final results = await Future.wait(
          collections.map((collection) async {
            try {
              return await collection.complete(_client, text, mode);
            } on Exception {
              return const <String>[];
            }
          }),
        );
        if (mounted && _completionVersion == version) {
          setState(
            () => _remoteSearchText = results.expand((rows) => rows).toList(),
          );
        }
      });
    }
  }

  Iterable<String> _completions(String query) {
    final terms = switch (_mode) {
      _SearchMode.title => WikisourceWork.reviewed.values.map(
        (work) => work.title,
      ),
      _SearchMode.author => WikisourceWork.reviewed.values.map(
        (work) => work.author,
      ),
      _SearchMode.phrase => const <String>[],
    };
    return searchCompletions(query, [...terms, ..._remoteSearchText]);
  }

  Future<void> _search() async {
    final value = _query.value;
    final query = value.text
        .replaceAll(RegExp(r'["“”«»]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (_loading ||
        _words(query).isEmpty ||
        (value.isComposingRangeValid && !value.composing.isCollapsed)) {
      return;
    }
    if (!_dismissWebKeyboard()) return;
    setState(() {
      _searched = query;
      _linkError = null;
      _results = const [];
      _loading = true;
    });
    final mode = _mode;
    final collections = mode == _SearchMode.phrase
        ? _Collection.values
        : [_Collection.works];
    final results = await Future.wait(
      collections.map((collection) async {
        try {
          return (
            collection,
            await collection.search(_client, query, mode: mode),
          );
        } on Exception {
          return (collection, null);
        }
      }),
    );
    if (!mounted) return;
    setState(() {
      _results = results;
      _loading = false;
    });
  }

  Future<SourcePhoto?> _pickScreenshot() =>
      widget.intake.pickPhoto(camera: false);

  Future<void> _open(Uri url, {required String title, String? citation}) async {
    final choice = await openSourceBrowser(
      context,
      url: url,
      title: title,
      hasCitation: citation != null,
      launchLabel: kIsWeb ? '새 탭에서 열기' : '웹페이지 열기',
      pickScreenshot: _pickScreenshot,
    );
    if (mounted && ModalRoute.isCurrentOf(context) == true && choice != null) {
      Navigator.pop(
        context,
        SourceSearchChoice(
          citation: citation,
          text: choice.text,
          photo: choice.photo,
        ),
      );
    }
  }

  Future<void> _collect(
    Future<SourceSearchChoice?> Function() read, {
    required String failure,
  }) async {
    if (_importing) return;
    setState(() {
      _importing = true;
      _linkError = null;
    });
    String? error;
    try {
      final choice = await read();
      if (mounted &&
          ModalRoute.isCurrentOf(context) == true &&
          choice != null) {
        Navigator.pop(context, choice);
      }
    } on FormatException catch (exception) {
      error = exception.message;
    } on SourceIntakeException catch (exception) {
      error = exception.message;
    } on Exception {
      error = failure;
    } finally {
      if (mounted) {
        setState(() {
          _importing = false;
          _linkError = error;
        });
      }
    }
  }

  Future<List<String>?> _loadPreview(WikisourceWork work) async {
    if (work.pageId == featuredSourcePageId) return featuredSourceStanzas;
    try {
      return await work.load(_client);
    } on Exception {
      return null;
    }
  }

  void _showNovel(_CatalogNovel novel) {
    if (!_dismissCatalogKeyboard()) return;
    setState(() {
      _novel = novel;
      _passages = novel.externalEditions == null ? novel.load() : null;
      _passageIndex = 0;
      _passageSaveFailed = false;
      _workSaveError = null;
      _linkError = null;
    });
  }

  Future<void> _selectPassage(
    _CatalogNovel novel,
    NovelPassage passage, {
    bool startWriting = true,
  }) async {
    if (_importing) return;
    final citation = shelfPassageCitation(novel.citation, passage);
    final save = startWriting
        ? widget.onCatalogTranscription
        : widget.onCatalogSave;
    if (save == null) {
      Navigator.pop(
        context,
        SourceSearchChoice(text: passage.text, citation: citation),
      );
      return;
    }
    setState(() {
      _importing = true;
      _passageSaveFailed = false;
      _workSaveError = null;
    });
    bool? saved;
    try {
      saved = await save(passage.text, citation);
      if (mounted && saved == true && ModalRoute.isCurrentOf(context) == true) {
        Navigator.pop(context);
      }
    } on Exception {
      saved = false;
    } finally {
      if (mounted) {
        setState(() {
          _importing = false;
          _passageSaveFailed = saved == false;
          if (saved == false && widget.onCatalogSave != null) {
            _workSaveError = _saveError(startWriting: startWriting);
          }
        });
      }
    }
  }

  // A direct full-text entry already owns this route. Keep back navigation
  // on its actual parent and avoid pushing a second route during initState.
  WidgetBuilder? _initialReader;

  WidgetBuilder _fullReader(
    _CatalogNovel novel,
    CatalogFullWork work, [
    NovelPassage? passage,
  ]) {
    final save = widget.onCatalogSave;
    final owner = widget.shelfLibrary;
    final shelf = owner == null
        ? null
        : (
            owner: owner,
            book: ShelfSourceBook(
              key: novel.key,
              title: novel.title,
              author: novel.author,
            ),
          );
    return (BuildContext readerContext) {
      Future<bool?> choose(String text, String citation) async {
        if (!readerContext.mounted ||
            ModalRoute.isCurrentOf(readerContext) != true) {
          return null;
        }
        Navigator.of(
          readerContext,
        ).pop(SourceSearchChoice(text: text, citation: citation));
        return true;
      }

      Widget reader(
        CatalogFullWork edition, [
        CatalogEditionControls? controls,
      ]) => CatalogFullWorkPage(
        title: novel.title,
        author: novel.author,
        work: edition,
        catalogKey: novel.key,
        openingPassage: passage == null
            ? null
            : (
                text: passage.text,
                citation: shelfPassageCitation(novel.citation, passage),
              ),
        editionControls: controls,
        shelf: shelf,
        allowUnderline: widget.readOnlyShelf,
        cafeCover: widget.forDesk ? 1 : null,
        backLabel:
            widget.initialWorldWork != null && widget.onCatalogSave != null
            ? '원문 담기'
            : widget.readOnlyShelf ||
                  novel.key == CatalogWorkEdition.koreanDemianWorkKey
            ? '작품'
            : '읽던 대목으로 돌아가기',
        onCollect: widget.readOnlyShelf
            ? widget.onShelfPassage
            : save ?? choose,
        onTranscribe: widget.onShelfPassage != null ? choose : null,
        collectLabel: widget.onShelfPassage != null
            ? '원문 담기'
            : save != null
            ? '원문만 담기'
            : widget.forDesk
            ? '책상에 펼치기'
            : widget.catalogSelectionLabel ?? '구절 가져오기',
      );
      final recent = _recentWork;
      final alternate = novel.alternate;
      final resumeAlternate =
          alternate != null &&
          recent?.workKey == novel.key &&
          alternate.bookmarkKey.toString() == recent?.edition;
      return catalogEditionReader(
        initial: resumeAlternate ? alternate : work,
        alternate: resumeAlternate ? work : alternate,
        reader: reader,
        shelf: shelf,
        useShelfEdition: recent?.workKey != novel.key,
      );
    };
  }

  Future<void> _openFullWork(
    _CatalogNovel novel,
    CatalogFullWork work, [
    NovelPassage? passage,
  ]) async {
    if (ModalRoute.isCurrentOf(context) != true) return;
    final parent = ModalRoute.of(context);
    final buildReader = _fullReader(novel, work, passage);
    final route = widget.forDesk
        ? cafeReadingRoute<SourceSearchChoice>(buildReader, showRoom: false)
        : paperPanelRoute<SourceSearchChoice>(
            buildReader,
            color: originalPanelColor,
          );
    final choice = await Navigator.of(context).push(route);
    await route.completed;
    if (mounted) unawaited(_refreshRecentWork());
    if (choice != null && mounted && parent?.isCurrent == true) {
      Navigator.pop(context, choice);
    }
  }

  Widget _fullWorkButton(
    _CatalogNovel novel,
    CatalogFullWork work, [
    NovelPassage? passage,
  ]) => TextButton(
    onPressed: _importing ? null : () => _openFullWork(novel, work, passage),
    child: Text(switch (work.language) {
      final language? => '$language 원문 전체 보기',
      null => '작품 전체 보기',
    }),
  );

  Widget _editionDisclosure(String citation, {Uri? copyLink}) => ExpansionTile(
    title: const Text('판본과 출처'),
    tilePadding: EdgeInsets.zero,
    expandedCrossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: SelectableText(citation, style: const TextStyle(color: muted)),
      ),
      if (copyLink != null)
        TextButton(
          onPressed: () => _openEditionLink(copyLink),
          child: const Text('출처 링크 복사'),
        ),
    ],
  );

  Widget _outsideFullTextButton(Uri url) => TextButton(
    onPressed: _importing ? null : () => _openEditionLink(url),
    child: Text(widget.stayInApp ? '전문 링크 복사' : '공유마당에서 전문 보기'),
  );

  Widget _novelReading(
    _CatalogNovel novel,
  ) => FutureBuilder<List<NovelPassage>>(
    future: _passages,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      final passages = snapshot.data;
      if (passages == null || passages.isEmpty) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('구절을 불러오지 못했어요.'),
              TextButton(
                onPressed: () => _showNovel(novel),
                child: const Text('다시 불러오기'),
              ),
              if (novel.fullWork case final work?)
                _fullWorkButton(novel, work)
              else if (novel.outsideFullText case final url?)
                _outsideFullTextButton(url),
            ],
          ),
        );
      }
      final passage = passages[_passageIndex];
      final chooser = passages.length > 1
          ? _CatalogPassageChooser(
              passages: passages,
              selected: _passageIndex,
              enabled: !_importing,
              onSelected: (index) => setState(() {
                _passageIndex = index;
                _passageSaveFailed = false;
                _workSaveError = null;
              }),
            )
          : null;
      final theme = Theme.of(context);
      final citation = shelfPassageCitation(novel.citation, passage);
      final artwork = passageIllustration(passage.text, citation);
      return Column(
        key: const ValueKey('catalog-passage-1'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: KeyedSubtree(
              key: ValueKey(_passageIndex),
              child: !widget.forDesk
                  ? CatalogPassagePage(
                      scrollKey: const ValueKey('catalog-novel-passages'),
                      title: novel.title,
                      author: novel.author,
                      passageChooser: chooser,
                      passageTitle: passage.readingLines == null
                          ? passage.label
                          : null,
                      scene: passage.scene,
                      text: passage.text,
                      readingLines: passage.readingLines,
                      illustration: artwork,
                      attribution: _editionDisclosure(
                        citation,
                        copyLink: widget.stayInApp
                            ? citation
                                  .split(' · ')
                                  .map(RegisteredOriginal.webLink)
                                  .nonNulls
                                  .firstOrNull
                            : null,
                      ),
                    )
                  : ListView(
                      key: const ValueKey('catalog-novel-passages'),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      children: [
                        if (widget.onCatalogSave == null)
                          Text(novel.title, style: theme.textTheme.titleLarge),
                        Text(
                          novel.author,
                          style: const TextStyle(color: muted),
                        ),
                        ?chooser,
                        const SizedBox(height: 14),
                        Text(passage.label, style: theme.textTheme.titleSmall),
                        if (passage.scene case final scene?)
                          Padding(
                            padding: const EdgeInsets.only(top: 6, bottom: 10),
                            child: Text(
                              scene,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: muted,
                              ),
                            ),
                          ),
                        if (artwork != null) _readingArtwork(artwork),
                        Text(passage.text, style: cafeReadingText),
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: _editionDisclosure(
                            citation,
                            copyLink: citation
                                .split(' · ')
                                .map(RegisteredOriginal.webLink)
                                .nonNulls
                                .firstOrNull,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_passageSaveFailed)
                  Semantics(
                    liveRegion: true,
                    child: Text(_workSaveError ?? '원문과 필사 쪽을 저장하지 못했어요.'),
                  ),
                Wrap(
                  alignment: WrapAlignment.end,
                  children: [
                    if (novel.fullWork case final work?)
                      _fullWorkButton(novel, work, passage)
                    else if (novel.outsideFullText case final url?)
                      _outsideFullTextButton(url),
                    if (widget.onCatalogSave != null)
                      TextButton(
                        onPressed: _importing
                            ? null
                            : () => _selectPassage(
                                novel,
                                passage,
                                startWriting: false,
                              ),
                        child: const Text('원문만 담기'),
                      ),
                    if (!widget.readOnlyShelf || widget.onShelfPassage != null)
                      TextButton(
                        onPressed: _importing
                            ? null
                            : () => _selectPassage(novel, passage),
                        child: Text(
                          _passageSaveFailed && widget.onCatalogSave == null
                              ? '다시 저장'
                              : widget.forDesk
                              ? '책상에 펼치기'
                              : widget.onCatalogTranscription == null &&
                                    widget.onShelfPassage == null
                              ? widget.catalogSelectionLabel ?? '구절 가져오기'
                              : '필사하기',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  void _openWorldWork(ShelfWorldWork work) {
    final translation = CatalogFullWork.translation(work.key);
    final hasDemianTranslation =
        work.key == CatalogWorkEdition.koreanDemianWorkKey &&
        translation != null;
    final original = CatalogFullWork.original(work.key);
    final _CatalogNovel novel = (
      key: work.key,
      title: work.title,
      author: work.author,
      citation: work.citation,
      load: () async => curatedWorldShelfPassages(work),
      fullWork: translation ?? original,
      alternate: translation == null ? null : original,
      outsideFullText: null,
      externalEditions: hasDemianTranslation ? null : work.externalEditions,
    );
    if (novel.fullWork case final fullWork?
        when widget.readOnlyShelf ||
            (hasDemianTranslation && !widget.isWorksShelf)) {
      if (!_dismissCatalogKeyboard()) return;
      if (widget.initialWorldWork != null) {
        _initialReader = _fullReader(novel, fullWork);
      } else {
        unawaited(_openFullWork(novel, fullWork));
      }
    } else if (widget.isWorksShelf) {
      if (!_dismissCatalogKeyboard()) return;
      unawaited(_openShelfDetails(world: work));
    } else {
      _showNovel(novel);
    }
  }

  Future<void> _openShelfDetails({
    WikisourceWork? korean,
    ShelfWorldWork? world,
  }) async {
    final choice = await showSourceSearch(
      context,
      widget.style,
      widget.intake,
      initialWork: korean,
      initialWorldWork: world,
      readOnlyShelf: true,
      stayInApp: widget.stayInApp,
      onShelfPassage: widget.onShelfPassage,
      shelfLibrary: widget.shelfLibrary,
    );
    if (choice != null && mounted && ModalRoute.isCurrentOf(context) == true) {
      Navigator.pop(context, choice);
    }
  }

  Widget _externalReading(
    _CatalogNovel novel,
    ShelfExternalEditions editions,
  ) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
    children: [
      Text(novel.author, style: const TextStyle(color: muted)),
      const SizedBox(height: 16),
      for (final link in editions.links)
        CatalogWorkRow(
          title: widget.stayInApp
              ? link.copyLabel ?? '${link.label} 링크 복사'
              : link.label,
          subtitle: link.credit,
          onTap: () => _openEditionLink(Uri.parse(link.url)),
        ),
    ],
  );

  void _openCatalogWork(WikisourceWork work) {
    if (curatedKoreanPreview(work.pageId) != null ||
        (widget.readOnlyShelf && !work.prose)) {
      Future<List<String>?>? pending;
      Future<List<String>?> loadParagraphs() =>
          pending ??= _loadPreview(work).then((result) {
            if (result == null) pending = null;
            return result;
          });
      final _CatalogNovel novel = (
        key: koreanShelfSourceKey(work.pageId),
        title: work.title,
        author: work.author,
        citation: '${work.citation} · 발췌',
        fullWork: switch (work.pageId) {
          1515 || featuredSourcePageId => shelfSourceEditions(
            koreanShelfSourceKey(work.pageId),
          )?.initial,
          _ => CatalogFullWork.korean(work, loadParagraphs),
        },
        alternate: null,
        outsideFullText: work.pageId == 17185 ? _chisukEdition : null,
        externalEditions: null,
        load: () async {
          final paragraphs = await loadParagraphs();
          return paragraphs == null
              ? const []
              : curatedKoreanPassages(work.pageId, paragraphs);
        },
      );
      if (novel.fullWork case final fullWork? when widget.readOnlyShelf) {
        if (!_dismissCatalogKeyboard()) return;
        if (widget.initialWork != null) {
          _initialReader = _fullReader(novel, fullWork);
        } else {
          unawaited(_openFullWork(novel, fullWork));
        }
      } else if (widget.isWorksShelf) {
        if (!_dismissCatalogKeyboard()) return;
        unawaited(_openShelfDetails(korean: work));
      } else {
        _showNovel(novel);
      }
      return;
    }
    _showHit(_SourceHit(_Collection.works, work.title, work.pageId));
  }

  Future<void> _selectCatalogWork(WikisourceWork work, {String? text}) async {
    if (_importing) return;
    if (curatedKoreanPreview(work.pageId) != null || _readingCatalog) {
      _openCatalogWork(work);
      return;
    }
    final transcribe = widget.onCatalogTranscription;
    if (transcribe == null) {
      _showHit(_SourceHit(_Collection.works, work.title, work.pageId));
      return;
    }
    if (!_dismissCatalogKeyboard()) return;
    setState(() {
      _importing = true;
      _catalogRetry = null;
      _linkError = null;
    });
    String? error;
    try {
      final body = text ?? (await _loadPreview(work))?.join('\n\n');
      if (!mounted) return;
      if (body == null) {
        error = '원문을 불러오지 못했어요.';
      } else {
        text = body;
        final saved = await transcribe(body, work.citation);
        if (!mounted) return;
        if (saved == true && ModalRoute.isCurrentOf(context) == true) {
          Navigator.pop(context);
          return;
        }
        if (saved == false) error = '원문과 필사 쪽을 저장하지 못했어요.';
      }
    } on Exception {
      error = '원문과 필사 쪽을 저장하지 못했어요.';
    } finally {
      if (mounted) {
        if (error != null) _resetCatalogScroll();
        setState(() {
          _importing = false;
          _catalogRetry = error == null
              ? null
              : (work: work, text: text, error: error);
        });
      }
    }
  }

  void _showHit(_SourceHit hit) {
    if (!_dismissCatalogKeyboard()) return;
    final work = hit.work;
    setState(() {
      _selected = hit;
      _linkError = null;
      _preview = work == null ? null : _loadPreview(work);
    });
  }

  Future<void> _savePreview(
    WikisourceWork work,
    String text, {
    required bool startWriting,
  }) async {
    if (_importing) return;
    final save = startWriting
        ? widget.onCatalogTranscription
        : widget.onCatalogSave;
    if (save == null) {
      if (_choosingCatalog) {
        Navigator.pop(
          context,
          SourceSearchChoice(text: text, citation: work.citation),
        );
      }
      return;
    }
    setState(() {
      _importing = true;
      _workSaveError = null;
    });
    bool? saved;
    try {
      saved = await save(text, work.citation);
      if (mounted && saved == true && ModalRoute.isCurrentOf(context) == true) {
        Navigator.pop(context);
      }
    } on Exception {
      saved = false;
    } finally {
      if (mounted) {
        setState(() {
          _importing = false;
          if (saved == false) {
            _workSaveError = _saveError(startWriting: startWriting);
          }
        });
      }
    }
  }

  String _saveError({required bool startWriting}) =>
      startWriting ? '필사 쪽을 저장하지 못했어요. 다시 눌러 주세요.' : '원문을 담지 못했어요. 다시 눌러 주세요.';

  Future<void> _openEdition(WikisourceWork work) => _openEditionLink(work.url);

  Future<void> _openEditionLink(Uri url) async {
    if (widget.stayInApp) {
      await copyCafeReadingLink(context, url);
      return;
    }
    var opened = false;
    try {
      opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    } on Exception {
      // Leave the current work open when the system cannot launch its source.
    }
    if (opened || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('출처를 열지 못했어요. 다시 눌러 주세요.')));
  }

  Widget _previewBody(
    _SourceHit hit,
    WikisourceWork work,
    Future<List<String>?> preview,
  ) => FutureBuilder<List<String>?>(
    future: preview,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      final stanzas = snapshot.data;
      final artwork = stanzas == null
          ? null
          : passageIllustration(stanzas.join('\n\n'), work.citation);
      if (_readingCatalog) {
        if (stanzas == null) {
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text('원문을 불러오지 못했어요. 다시 불러와 주세요.'),
              TextButton(
                onPressed: () => _showHit(hit),
                child: const Text('다시 불러오기'),
              ),
            ],
          );
        }
        final text = stanzas.join('\n\n');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: CatalogPassagePage(
                scrollKey: const ValueKey('intake-work-reading'),
                title: work.title,
                author: work.author,
                text: text,
                illustration: artwork,
                scene: representativeKoreanScene(
                  text,
                  work.citation,
                )?.description,
                attribution: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _importing ? null : () => _openEdition(work),
                    icon: Icon(
                      widget.stayInApp
                          ? Icons.link
                          : CupertinoIcons.arrow_up_right,
                      size: 14,
                    ),
                    label: Text(widget.stayInApp ? '출처 링크 복사' : '판본과 출처'),
                  ),
                ),
              ),
            ),
            if (!widget.readOnlyShelf)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_workSaveError case final error?)
                      Semantics(liveRegion: true, child: Text(error)),
                    if (_importing)
                      const LinearProgressIndicator(
                        semanticsLabel: '원문을 담고 있어요',
                      ),
                    if (widget.onCatalogTranscription != null)
                      FilledButton(
                        onPressed: _importing
                            ? null
                            : () =>
                                  _savePreview(work, text, startWriting: true),
                        child: const Text('필사하기'),
                      ),
                    TextButton(
                      onPressed: _importing
                          ? null
                          : () => _savePreview(work, text, startWriting: false),
                      child: Text(widget.catalogSelectionLabel ?? '원문만 담기'),
                    ),
                  ],
                ),
              ),
          ],
        );
      }
      if (stanzas == null) {
        return _details(hit, previewFailed: true);
      }
      return Column(
        children: [
          Expanded(
            child: ListView(
              padding: widget.forDesk
                  ? const EdgeInsets.fromLTRB(26, 20, 22, 24)
                  : const EdgeInsets.symmetric(horizontal: 16),
              children: [
                if (!widget.forDesk)
                  Text(
                    work.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                Text('${_workDetails(work)} · 위키문헌'),
                const SizedBox(height: 8),
                if (artwork != null) _readingArtwork(artwork),
                if (widget.forDesk)
                  CafeEditionText(stanzas.join('\n\n'), work.citation)
                else
                  Text(stanzas.join('\n\n')),
                if (widget.forDesk)
                  _editionDisclosure(work.citation, copyLink: work.url)
                else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => _open(
                        work.url,
                        title: work.title,
                        citation: work.citation,
                      ),
                      child: const Text('위키문헌에서 원문 보기'),
                    ),
                  ),
                if (_linkError case final error?)
                  Semantics(liveRegion: true, child: Text(error)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: FilledButton(
              onPressed: () => Navigator.pop(
                context,
                SourceSearchChoice(
                  citation: work.citation,
                  text: stanzas.join('\n\n'),
                ),
              ),
              child: Text(
                widget.catalogSelectionLabel ??
                    (widget.forDesk ? '책상에 펼치기' : '원문 가져오기'),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _readingArtwork(String asset) => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: WorkIllustration(asset, width: 84, height: 60),
    ),
  );

  Widget _details(_SourceHit hit, {bool previewFailed = false}) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(hit.title, style: Theme.of(context).textTheme.titleMedium),
      Text(hit.collection.label),
      if (previewFailed) ...[
        const Text('원문 미리보기를 불러오지 못했어요.'),
        TextButton(
          onPressed: _importing ? null : () => _showHit(hit),
          child: const Text('다시 시도'),
        ),
      ],
      if (!widget.forDesk && _mode != _SearchMode.author) ...[
        const SizedBox(height: 12),
        const Text('원문을 복사하거나 화면을 캡처한 뒤 가져오세요.'),
      ],
      const SizedBox(height: 12),
      if (!widget.forDesk)
        OutlinedButton.icon(
          onPressed: _importing
              ? null
              : () => _open(
                  hit.url,
                  title: hit.title,
                  citation: _mode == _SearchMode.author ? null : hit.citation,
                ),
          icon: const Icon(CupertinoIcons.globe, size: 16),
          label: Text(_mode == _SearchMode.author ? '작품 목록 열기' : '원문 열기'),
        ),
      if (!widget.forDesk && _mode != _SearchMode.author) ...[
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _importing
              ? null
              : () => _collect(
                  () async => SourceSearchChoice(
                    citation: hit.citation,
                    text: await readSourceExcerpt(),
                  ),
                  failure: '붙여넣지 못했어요. 글을 다시 복사해 주세요.',
                ),
          child: const Text('복사한 글 가져오기'),
        ),
        if (!widget.forDesk)
          OutlinedButton.icon(
            onPressed: _importing
                ? null
                : () => _collect(() async {
                    final photo = await _pickScreenshot();
                    return photo == null
                        ? null
                        : SourceSearchChoice(
                            citation: hit.citation,
                            photo: photo,
                          );
                  }, failure: '캡처를 가져오지 못했어요. 다시 골라 주세요.'),
            icon: const Icon(CupertinoIcons.photo, size: 17),
            label: const Text('캡처 가져오기'),
          ),
        if (!widget.forDesk)
          TextButton(
            onPressed: _importing
                ? null
                : () => Navigator.pop(
                    context,
                    SourceSearchChoice(citation: hit.citation),
                  ),
            child: const Text('출처만 넣기'),
          ),
      ],
      if (_linkError case final error?)
        Semantics(liveRegion: true, child: Text(error)),
    ],
  );

  String _workDetails(WikisourceWork work) {
    final info = work.catalogInfo;
    if (info == null) return work.author;
    final unit = info.characters < 1000 ? 10 : 100;
    final rounded = (info.characters / unit).round() * unit;
    final count = rounded.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+$)'),
      (_) => ',',
    );
    return '${work.author} · ${info.genre.label} · 약 $count자';
  }

  void _resetCatalogScroll() {
    if (_catalogScroll.hasClients) _catalogScroll.jumpTo(0);
  }

  void _catalogChanged() {
    final text = _catalogQuery.text;
    if (text == _catalogText) return;
    clearShelfDrag();
    widget.worksPosition?._query = text;
    _resetCatalogScroll();
    setState(() => _catalogText = text);
  }

  static const _shelfTitle = '카페 서가';

  bool _dismissCatalogKeyboard() =>
      dismissPaperKeyboard(focusNode: _catalogFocus, controller: _catalogQuery);

  bool _dismissWebKeyboard() =>
      dismissPaperKeyboard(focusNode: _focus, controller: _query);

  Widget _catalogSearch() => PaperSearchField(
    fieldKey: const ValueKey('source-catalog-query'),
    enabled: !_importing,
    controller: _catalogQuery,
    focusNode: _catalogFocus,
    hint: '작품 제목이나 작가',
    maxLength: 160,
    dismissOnOutside: true,
    onSubmitted: (_) => _dismissCatalogKeyboard(),
  );

  Future<void> _toggleShelf(
    LibraryController owner,
    ShelfSourceBook book,
    bool saved,
  ) async {
    if (_importing || owner.saving) return;
    setState(() => _importing = true);
    final success = await owner.setShelfSourceBook(book, saved: saved);
    if (!mounted) return;
    setState(() => _importing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (saved ? '책장에 꽂았어요.' : '책장에서 뺐어요.')
              : '책장에 저장하지 못했어요. 다시 눌러 주세요.',
        ),
      ),
    );
  }

  Widget _catalog() {
    final owner = widget.shelfLibrary;
    if (owner == null) return _catalogContents(const {});
    return ListenableBuilder(
      listenable: owner,
      builder: (_, _) => _catalogContents({
        for (final book in owner.library.sourceBooks) book.key,
      }),
    );
  }

  CatalogShelfBook _coverEntry(Object entry, Set<String> pinned) {
    final order = _orderEntry(entry);
    return (
      id: order.key,
      key: ValueKey(
        entry is WikisourceWork ? 'wikisource-work-${entry.pageId}' : order.key,
      ),
      title: order.title,
      author: order.author,
      editions: '',
      onShelf: pinned.contains(order.key),
      artwork: sourceBookArtwork(order.key, cover: true),
      coverIndex: sourceBookCover(order.key),
      onTap: _importing
          ? null
          : () {
              if (entry is ShelfWorldWork) {
                _openWorldWork(entry);
              } else {
                _selectCatalogWork(entry as WikisourceWork);
              }
            },
    );
  }

  Widget _catalogRow(CatalogShelfBook book, {bool resume = false}) =>
      CatalogWorkRow(
        key: resume ? const ValueKey('resume-catalog-work') : book.key,
        title: book.title,
        subtitle: book.author,
        statusLabel: resume ? '이어 읽기' : null,
        leading: CatalogCover(book: book, width: 44),
        onShelf: book.onShelf,
        onTap: book.onTap,
      );

  Widget _catalogContents(Set<String> pinned) {
    final query = _words(_catalogText);
    final terms = query.split(' ').map(koreanInitialSearchPattern).toList();
    final genre = _catalogGenre;
    bool matches(
      String title,
      String author, [
      List<String> aliases = const [],
    ]) {
      final searchableTitle = _compact(title);
      final searchableAuthor = _compact(author);
      return terms.every(
        (term) =>
            term.hasMatch(searchableTitle) ||
            term.hasMatch(searchableAuthor) ||
            aliases.any((alias) => term.hasMatch(_compact(alias))),
      );
    }

    final koreanWorks = <WikisourceWork>[
      if (genre != _ShelfGenre.world)
        for (final work in koreanCatalogWorks)
          if (genre == null ||
              (genre == _ShelfGenre.poem ? !work.prose : work.prose))
            work,
    ];
    final worldWorks = <ShelfWorldWork>[
      for (final work in representativeWorldWorks)
        if (genre == null ||
            genre ==
                (work.key == 'world-heosaeng'
                    ? _ShelfGenre.fiction
                    : _ShelfGenre.world))
          work,
    ];
    final entries = <Object>[
      ...koreanWorks.where((work) => matches(work.title, work.author)),
      ...worldWorks.where(
        (work) => matches(
          work.title,
          work.author,
          restoredBooks[work.key]?.searchTerms ?? const [],
        ),
      ),
    ];
    final savedOrder = widget.isWorksShelf
        ? widget.shelfLibrary?.library.worksShelfOrder ?? const <String>[]
        : const <String>[];
    final shelfEntries =
        widget.readOnlyShelf &&
            (savedOrder.isNotEmpty || (genre == null && query.isEmpty))
        ? _bookshelfOrder(entries, savedOrder: savedOrder)
        : entries;

    final showDiscovery = widget.isWorksShelf && query.isEmpty && genre == null;
    final recommendations = widget.isWorksShelf && widget.shelfLibrary != null
        ? recommendedOriginalWorks(
            widget.shelfLibrary!.library,
            today: DateTime.now(),
          )
        : widget.recommendations;
    final resumeEntry = shelfEntries
        .where((entry) => _orderEntry(entry).key == _recentWork?.workKey)
        .firstOrNull;
    final coverEntries = widget.isWorksShelf
        ? shelfEntries.map((entry) => _coverEntry(entry, pinned)).toList()
        : const <CatalogShelfBook>[];
    if (widget.isWorksShelf) {
      shelfDragRows = [
        for (final book in coverEntries) [book.id],
      ];
    }
    final scrollView = CustomScrollView(
      key: const PageStorageKey('source-catalog-list'),
      controller: _catalogScroll,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!widget.isWorksShelf) _catalogSearch(),
                SearchCompletions(
                  controller: _catalogQuery,
                  focusNode: _catalogFocus,
                  options: (query) => _catalogCompletions(query, [
                    for (final work in koreanWorks) ...[
                      work.title,
                      work.author,
                    ],
                    for (final work in worldWorks) ...[work.title, work.author],
                  ]),
                ),
                const SizedBox(height: 6),
                TextFieldTapRegion(
                  child: PaperActionBar(
                    children: [
                      for (final filter in [null, ..._ShelfGenre.values])
                        ChoiceChip(
                          label: widget.isWorksShelf
                              ? InkMarkedLabel(
                                  visible: genre == filter,
                                  emphasized: true,
                                  child: Text(
                                    filter == _ShelfGenre.fiction
                                        ? '한국 소설'
                                        : filter?.label ?? '전체',
                                  ),
                                )
                              : Text(filter?.label ?? '전체'),
                          selected: genre == filter,
                          showCheckmark: false,
                          color: widget.isWorksShelf
                              ? const WidgetStatePropertyAll(Colors.transparent)
                              : null,
                          selectedColor: widget.isWorksShelf
                              ? Colors.transparent
                              : brandInk,
                          backgroundColor: Colors.transparent,
                          shape: widget.isWorksShelf
                              ? const RoundedRectangleBorder()
                              : null,
                          side: widget.isWorksShelf
                              ? BorderSide.none
                              : BorderSide(
                                  color: genre == filter ? brandInk : line,
                                ),
                          padding: widget.isWorksShelf ? EdgeInsets.zero : null,
                          labelPadding: EdgeInsets.symmetric(
                            horizontal: widget.isWorksShelf ? 1 : 5,
                          ),
                          labelStyle: TextStyle(
                            color: genre == filter && !widget.isWorksShelf
                                ? Colors.white
                                : brandInk,
                          ),
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onSelected: _importing
                              ? null
                              : (_) {
                                  if (!_dismissCatalogKeyboard()) return;
                                  clearShelfDrag();
                                  _resetCatalogScroll();
                                  widget.worksPosition?._genre = filter;
                                  setState(() => _catalogGenre = filter);
                                },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showDiscovery)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (resumeEntry != null) ...[
                    _catalogRow(_coverEntry(resumeEntry, pinned), resume: true),
                    const SizedBox(height: 16),
                  ],
                  if (recommendations.isNotEmpty) ...[
                    Semantics(
                      header: true,
                      child: Text(
                        '이번 주 추천 작품',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    CatalogRecommendedShelf(
                      books: [
                        for (final work in recommendations)
                          _coverEntry(work.world ?? work.korean!, pinned),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                  Semantics(
                    header: true,
                    child: Text(
                      '모든 작품',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const Divider(height: 12, color: line),
                ],
              ),
            ),
          ),
        if (!widget.isWorksShelf &&
            query.isEmpty &&
            genre == null &&
            widget.recommendations.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      '추천 작품',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  for (final work in widget.recommendations)
                    CatalogWorkRow(
                      key: ValueKey('intake-work-${work.key}'),
                      title: work.title,
                      subtitle: work.author,
                      illustration: work.illustration,
                      onShelf: pinned.contains(work.shelfKey),
                      onTap: _importing
                          ? null
                          : () {
                              if (work.world case final world?) {
                                _openWorldWork(world);
                              } else {
                                _selectCatalogWork(work.korean!);
                              }
                            },
                    ),
                  const SizedBox(height: 18),
                  Semantics(
                    header: true,
                    child: Text(
                      '전체 작품',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (_catalogRetry case final retry?)
          SliverToBoxAdapter(
            child: ListTile(
              title: Semantics(liveRegion: true, child: Text(retry.error)),
              trailing: TextButton(
                onPressed: () =>
                    _selectCatalogWork(retry.work, text: retry.text),
                child: const Text('다시 시도'),
              ),
            ),
          ),
        if (entries.isEmpty)
          SliverToBoxAdapter(
            child: ListTile(
              title: Text(
                genre == null
                    ? '다른 제목이나 작가로 찾아보세요.'
                    : '다른 제목이나 작가로 찾거나 갈래를 바꿔 보세요.',
              ),
            ),
          )
        else if (widget.isWorksShelf)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            sliver: SliverList.builder(
              itemCount: coverEntries.length,
              itemBuilder: (context, index) {
                final book = coverEntries[index];
                final face = _catalogRow(book);
                if (!shelfPlacementEnabled) return face;
                return KeyedSubtree(
                  key: shelfDragRowKey(index),
                  child: KeyedSubtree(
                    key: shelfDragBookKey(book.id),
                    child: holdShelfBook(
                      book.id,
                      _catalogRow((
                        id: book.id,
                        key: ValueKey('held-${book.id}'),
                        title: book.title,
                        author: book.author,
                        editions: book.editions,
                        onShelf: book.onShelf,
                        artwork: book.artwork,
                        coverIndex: book.coverIndex,
                        onTap: null,
                      )),
                      Opacity(
                        opacity: heldShelfBook == book.id ? .25 : 1,
                        child: face,
                      ),
                    ),
                  ),
                );
              },
            ),
          )
        else if (widget.readOnlyShelf)
          CatalogBookshelf(
            placement: shelfPlacementEnabled ? this : null,
            books: [
              for (final entry in shelfEntries)
                switch (entry) {
                  final ShelfWorldWork work => (
                    id: work.key,
                    key: ValueKey(work.key),
                    onShelf: pinned.contains(work.key),
                    title: work.title,
                    author: work.author,
                    editions: _worldShelfEditions(work),
                    artwork: sourceBookArtwork(work.key),
                    coverIndex: representativeWorldWorks.indexOf(work),
                    onTap: _importing ? null : () => _openWorldWork(work),
                  ),
                  final WikisourceWork work => (
                    id: koreanShelfSourceKey(work.pageId),
                    key: ValueKey('wikisource-work-${work.pageId}'),
                    onShelf: pinned.contains(koreanShelfSourceKey(work.pageId)),
                    title: work.title,
                    author: work.author,
                    editions: '한국어 원문',
                    artwork: sourceBookArtwork(
                      koreanShelfSourceKey(work.pageId),
                    ),
                    coverIndex: koreanCatalogWorks.indexOf(work),
                    onTap: _importing ? null : () => _selectCatalogWork(work),
                  ),
                  _ => throw StateError('Unknown catalog work'),
                },
            ],
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            sliver: SliverList.builder(
              itemCount: entries.length,
              itemBuilder: (_, index) {
                final entry = entries[index];
                if (entry is ShelfWorldWork) {
                  final external = entry.externalEditions;
                  final featured = featuredWorldPassage(entry);
                  final language = CatalogFullWork.originalLanguage(entry.key);
                  final hasTranslation =
                      CatalogFullWork.translation(entry.key) != null;
                  return _workTile(
                    onShelf: pinned.contains(entry.key),
                    key: ValueKey(entry.key),
                    title: entry.title,
                    excerpt: entry.readingNote ? null : featured.text,
                    illustration:
                        passageIllustration(
                          featured.text,
                          shelfPassageCitation(entry.citation, featured),
                        ) ??
                        passageIllustration(
                          entry.passage.text,
                          entry.passageCitation,
                        ),
                    subtitle: external != null
                        ? '${entry.author} · ${external.label}'
                        : '${entry.author} · ${hasTranslation && language != null
                              ? '원어 · 한국어 전문'
                              : language == null
                              ? hasTranslation
                                    ? '한국어 전문'
                                    : '세계문학'
                              : '$language 전문 · 한국어 구절'}',
                    onTap: _importing ? null : () => _openWorldWork(entry),
                  );
                }
                final work = entry as WikisourceWork;
                final scene = curatedKoreanPreview(work.pageId);
                return _workTile(
                  onShelf: pinned.contains(koreanShelfSourceKey(work.pageId)),
                  key: ValueKey('wikisource-work-${work.pageId}'),
                  title: work.title,
                  excerpt: scene ?? work.catalogInfo?.excerpt,
                  illustration: reviewedWorkIllustration(work),
                  subtitle: scene == null
                      ? _workDetails(work)
                      : '${work.author} · 소설 · 대표 구절',
                  onTap: _importing ? null : () => _selectCatalogWork(work),
                );
              },
            ),
          ),
      ],
    );
    return NotificationListener<ScrollStartNotification>(
      onNotification: (notification) {
        if (notification.dragDetails != null) _dismissCatalogKeyboard();
        return false;
      },
      child: widget.isWorksShelf
          ? Stack(
              key: shelfDragStage,
              fit: StackFit.expand,
              children: [scrollView, ...shelfDragLayers],
            )
          : scrollView,
    );
  }

  CatalogOrderEntry _orderEntry(Object entry) => switch (entry) {
    final WikisourceWork work => (
      key: koreanShelfSourceKey(work.pageId),
      title: work.title,
      author: work.author,
    ),
    final ShelfWorldWork work => (
      key: work.key,
      title: work.title,
      author: work.author,
    ),
    _ => throw StateError('Unknown catalog work'),
  };

  Future<void> _organizeWorks() async {
    final controller = widget.shelfLibrary;
    if (controller == null || _importing || controller.saving) return;
    if (!_dismissCatalogKeyboard()) return;
    clearShelfDrag();
    final entries = _bookshelfOrder([
      ...koreanCatalogWorks,
      ...representativeWorldWorks,
    ], savedOrder: controller.library.worksShelfOrder);
    await showCatalogShelfOrganizer(
      context,
      controller,
      entries.map(_orderEntry).toList(),
    );
  }

  @override
  void onShelfDrop(String id, ShelfDrop drop) {
    unawaited(_saveWorksDrop(id, drop));
  }

  Future<void> _saveWorksDrop(String id, ShelfDrop drop) async {
    if (!shelfPlacementEnabled || ModalRoute.isCurrentOf(context) == false) {
      return;
    }
    final controller = widget.shelfLibrary!;
    final previous = controller.library.worksShelfOrder;
    final order = _bookshelfOrder([
      ...koreanCatalogWorks,
      ...representativeWorldWorks,
    ], savedOrder: previous).map((entry) => _orderEntry(entry).key).toList();
    final from = order.indexOf(id);
    if (from < 0) return;
    order.removeAt(from);
    final neighbor = order.indexOf(drop.neighbor);
    if (neighbor < 0) return;
    final target = neighbor + (drop.after ? 1 : 0);
    if (target == from) return;
    order.insert(target, id);
    final visibleKeys = order.toSet();
    order.addAll(previous.where((key) => !visibleKeys.contains(key)));
    final saved = await controller.saveWorksShelfOrder(order);
    if (!mounted || ModalRoute.isCurrentOf(context) == false) return;
    if (!saved) {
      _showWorksMoveFailure();
      return;
    }
    if (!listEquals(order, controller.library.worksShelfOrder)) return;
    showShelfUndo(context, '작품을 옮겼어요', () async {
      if (!mounted ||
          !shelfPlacementEnabled ||
          ModalRoute.isCurrentOf(context) == false ||
          !listEquals(order, controller.library.worksShelfOrder)) {
        return;
      }
      if (!await controller.saveWorksShelfOrder(previous) &&
          mounted &&
          ModalRoute.isCurrentOf(context) != false) {
        _showWorksMoveFailure();
      }
    });
  }

  void _showWorksMoveFailure() {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('작품 순서를 저장하지 못했어요. 다시 옮겨 주세요.')),
    );
  }

  List<Object> _bookshelfOrder(
    List<Object> entries, {
    List<String> savedOrder = const [],
  }) {
    const firstShelves = <Object>[
      1515,
      1866,
      1861,
      1508,
      1879,
      3669,
      1923,
      2036,
      1370,
      2370,
      2369,
      2584,
      'world-happy-prince',
      'shorts-novel-secret-garden',
      'world-last-leaf',
      'world-treasure-island',
      'world-jane-eyre',
      'world-the-little-prince',
    ];
    final remaining = {
      for (final entry in entries) _orderEntry(entry).key: entry,
    };
    return [
      for (final key in savedOrder) ?remaining.remove(key),
      for (final key in firstShelves)
        ?remaining.remove(
          key is int ? koreanShelfSourceKey(key) : key as String,
        ),
      ...remaining.values,
    ];
  }

  String _worldShelfEditions(ShelfWorldWork work) {
    if (work.externalEditions case final editions?) return editions.label;
    final language = CatalogFullWork.originalLanguage(work.key);
    final translation = CatalogFullWork.translation(work.key);
    if (language != null && translation == null) {
      return '$language 전문 · 한국어 구절';
    }
    return [
      if (language != null) '$language 원문',
      if (translation != null) translation.editionLabel,
    ].join(' · ');
  }

  Widget _workTile({
    required bool onShelf,
    required Key key,
    required String title,
    required String subtitle,
    required String? excerpt,
    required String? illustration,
    required VoidCallback? onTap,
  }) => widget.forDesk
      ? CafeShelfWork(
          key: key,
          title: title,
          subtitle: subtitle,
          excerpt: excerpt,
          illustration: illustration,
          onTap: onTap,
        )
      : CatalogWorkRow(
          key: key,
          onShelf: onShelf,
          title: title,
          subtitle: subtitle,
          illustration: illustration,
          onTap: onTap,
        );

  @override
  void dispose() {
    _completionDelay?.cancel();
    _query.removeListener(_queueCompletions);
    _focus.removeListener(_queueCompletions);
    _client.close();
    _query.dispose();
    _focus.dispose();
    _catalogQuery.removeListener(_catalogChanged);
    _catalogQuery.dispose();
    _catalogFocus.dispose();
    _catalogScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_initialReader case final reader?) return reader(context);
    final searched = _searched;
    final selected = _selected;
    final novel = _novel;
    final preview = _preview;
    final hasHits = _results.any((entry) => entry.$2?.isNotEmpty ?? false);
    final atDetails = selected != null || novel != null;
    final externalEditions = novel?.externalEditions;
    final externalEdition = externalEditions != null;
    final passagePage =
        !widget.forDesk &&
        ((novel != null && !externalEdition) ||
            (_readingCatalog && preview != null));
    final hasResultsParent =
        atDetails &&
        widget.initialWork == null &&
        widget.initialWorldWork == null;
    final title = novel != null
        ? (externalEdition || _readingCatalog ? novel.title : '필사할 구절')
        : selected == null
        ? (widget.forDesk
              ? _shelfTitle
              : widget.readOnlyShelf
              ? '작품'
              : _choosingCatalog
              ? '작품 둘러보기'
              : '원문 찾기')
        : widget.forDesk || _readingCatalog
        ? selected.title
        : preview != null
        ? '원문 미리보기'
        : '자료 가져오기';
    PaperNavigationScope.maybeOf(context)?.name(context, title);
    void backToResults() => setState(() {
      _selected = null;
      _preview = null;
      _novel = null;
      _passages = null;
      _passageSaveFailed = false;
      _linkError = null;
      _workSaveError = null;
    });
    final poem = selected?.work;
    final shelfBook = novel?.fullWork != null
        ? ShelfSourceBook(
            key: novel!.key,
            title: novel.title,
            author: novel.author,
          )
        : poem != null && !poem.prose && !_webSearch
        ? ShelfSourceBook(
            key: koreanShelfSourceKey(poem.pageId),
            title: poem.title,
            author: poem.author,
          )
        : null;
    final header = Padding(
      padding: PaperLayout.headerInsets(context, top: 4),
      child: PaperHeaderRow(
        compactActions: true,
        children: [
          PaperBackButton(
            label: hasResultsParent
                ? (_webSearch
                      ? '검색 결과'
                      : widget.forDesk
                      ? _shelfTitle
                      : widget.readOnlyShelf
                      ? '작품'
                      : '작품 목록')
                : widget.readOnlyShelf && !widget.isWorksShelf
                ? '작품'
                : null,
            enabled: !_importing,
            onPressed: hasResultsParent ? backToResults : null,
          ),
          Expanded(
            child: passagePage
                ? const SizedBox.shrink()
                : PaperPanelTitle(
                    title,
                    fontSize: widget.forDesk ? 19 : PaperLayout.screenTitleSize,
                  ),
          ),
          if (widget.isWorksShelf && widget.shelfLibrary != null && !atDetails)
            IconButton(
              tooltip: '작품 순서 바꾸기',
              onPressed: _importing ? null : () => _organizeWorks(),
              icon: const Icon(CupertinoIcons.slider_horizontal_3, size: 19),
            ),
          if (widget.shelfLibrary case final owner?
              when widget.onCatalogSave != null && shelfBook != null)
            ListenableBuilder(
              listenable: owner,
              builder: (context, _) {
                final pinned = owner.library.sourceBooks.any(
                  (book) => book.key == shelfBook.key,
                );
                return IconButton(
                  tooltip: pinned ? '책장에서 빼기' : '책장에 꽂기',
                  onPressed: _importing || owner.saving
                      ? null
                      : () => _toggleShelf(owner, shelfBook, !pinned),
                  icon: Icon(
                    pinned
                        ? CupertinoIcons.bookmark_fill
                        : CupertinoIcons.bookmark,
                    size: 20,
                  ),
                );
              },
            ),
          if (!widget.forDesk &&
              !_choosingCatalog &&
              !widget.readOnlyShelf &&
              widget.onCatalogSave == null)
            PaperWritingReturn(enabled: !_importing, force: atDetails),
        ],
      ),
    );
    return PopScope(
      canPop: !_importing && !hasResultsParent,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_importing && hasResultsParent) backToResults();
      },
      child: PaperInternalBack(
        enabled: hasResultsParent,
        onBack: () {
          if (!_importing) backToResults();
        },
        child: _sourceSurface(
          header: header,
          atDetails: atDetails,
          child: Column(
            children: [
              if (!widget.forDesk) header,
              if (widget.isWorksShelf)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: PaperLayout.minTarget,
                    ),
                    child: _catalogSearch(),
                  ),
                ),
              if (novel != null)
                Expanded(
                  child: externalEditions == null
                      ? _novelReading(novel)
                      : _externalReading(novel, externalEditions),
                )
              else if (selected != null)
                Expanded(
                  child: preview == null
                      ? _details(selected)
                      : _previewBody(selected, selected.work!, preview),
                )
              else ...[
                if (!widget.forDesk &&
                    !_choosingCatalog &&
                    !widget.readOnlyShelf)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: PaperActionBar(
                      children: [
                        for (final web in [false, true])
                          ChoiceChip(
                            label: InkMarkedLabel(
                              visible: _webSearch == web,
                              emphasized: true,
                              child: Text(web ? '웹 검색' : '작품 둘러보기'),
                            ),
                            selected: _webSearch == web,
                            shape: const RoundedRectangleBorder(),
                            side: BorderSide.none,
                            backgroundColor: Colors.transparent,
                            selectedColor: Colors.transparent,
                            showCheckmark: false,
                            labelStyle: TextStyle(
                              color: _webSearch == web ? brandInk : muted,
                              decoration: _webSearch == web
                                  ? TextDecoration.underline
                                  : null,
                            ),
                            onSelected: _importing
                                ? null
                                : (_) {
                                    if (!_dismissWebKeyboard() ||
                                        !_dismissCatalogKeyboard()) {
                                      return;
                                    }
                                    setState(() => _webSearch = web);
                                    _queueCompletions();
                                  },
                          ),
                      ],
                    ),
                  ),
                if (_webSearch) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: PaperSearchField(
                            controller: _query,
                            focusNode: _focus,
                            enabled: !_loading,
                            maxLength: 160,
                            hint: _mode.hint,
                            label: '검색어',
                            showIcon: false,
                            dismissOnOutside: true,
                            onSubmitted: (_) => _search(),
                          ),
                        ),
                        IconButton(
                          tooltip: '자료 검색',
                          onPressed: _loading ? null : _search,
                          icon: const Icon(CupertinoIcons.search, size: 19),
                        ),
                      ],
                    ),
                  ),
                  PaperActionBar(
                    alignment: WrapAlignment.center,
                    children: [
                      for (final mode in _SearchMode.values)
                        ChoiceChip(
                          label: Text(mode.label),
                          selected: _mode == mode,
                          onSelected: _loading
                              ? null
                              : (_) {
                                  setState(() {
                                    _mode = mode;
                                    _searched = null;
                                    _linkError = null;
                                    _results = const [];
                                  });
                                  _queueCompletions();
                                },
                        ),
                    ],
                  ),
                  if (_loading) const LinearProgressIndicator(),
                  Flexible(
                    child: SearchCompletions(
                      controller: _query,
                      focusNode: _focus,
                      options: _completions,
                      onSelected: (_) => _search(),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(8),
                          child: Text('웹 원문은 본문을 복사하거나 화면을 캡처해서 가져올 수 있어요.'),
                        ),
                        if (searched == null)
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(_mode.help),
                          )
                        else if (!_loading &&
                            !hasHits &&
                            _results.every((entry) => entry.$2 != null))
                          const ListTile(title: Text('이 자료에서 찾지 못했어요.')),
                        if (_linkError case final error?)
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(error),
                            ),
                          ),
                        for (final (collection, hits) in _results)
                          if (hits == null || hits.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                              child: Semantics(
                                header: true,
                                child: Text(
                                  collection.label,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                            ),
                            if (hits == null)
                              const ListTile(title: Text('검색 결과를 가져오지 못했어요.'))
                            else
                              for (final hit in hits)
                                CatalogWorkRow(
                                  title: hit.title,
                                  illustration: hit.work == null
                                      ? null
                                      : reviewedWorkIllustration(hit.work!),
                                  subtitle: switch (hit.work) {
                                    final work? =>
                                      '원문 미리보기 · ${_workDetails(work)}',
                                    null when _mode == _SearchMode.author =>
                                      null,
                                    null => '웹 원문 · 복사 또는 캡처',
                                  },
                                  onTap: () => _showHit(hit),
                                ),
                          ],
                        if (searched != null && !_loading) ...[
                          TextButton.icon(
                            onPressed: () => _open(
                              Uri.https('search.naver.com', '/search.naver', {
                                'query': switch (_mode) {
                                  _SearchMode.title => '$searched 원문',
                                  _SearchMode.author => '$searched 작품',
                                  _SearchMode.phrase => '$searched 구절 출처',
                                },
                              }),
                              title: '네이버 검색',
                            ),
                            icon: const Icon(CupertinoIcons.globe, size: 16),
                            label: const Text('네이버에서 더 찾기'),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text('네이버에서 글을 복사하거나 캡처한 뒤 가져오세요.'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ] else ...[
                  if (_importing && ModalRoute.isCurrentOf(context) == true)
                    const LinearProgressIndicator(semanticsLabel: '원문을 담고 있어요'),
                  Expanded(child: _catalog()),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _sourceSurface({
    required Widget header,
    required bool atDetails,
    required Widget child,
  }) => widget.forDesk
      ? CafeReadingTable(
          key: ValueKey(
            atDetails ? 'cafe-reading-preview' : 'cafe-reading-shelf',
          ),
          showRoom: widget.showCafeRoom,
          shelf: !atDetails,
          header: header,
          child: child,
        )
      : PaperPanel(color: originalPanelColor, child: child);
}

class _CatalogPassageChooser extends StatelessWidget {
  const _CatalogPassageChooser({
    required this.passages,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  final List<NovelPassage> passages;
  final int selected;
  final bool enabled;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: const ValueKey('catalog-passage-chooser'),
    title: const Text('필사할 대목'),
    subtitle: Text('${selected + 1} / ${passages.length}'),
    tilePadding: EdgeInsets.zero,
    enabled: enabled,
    children: [
      for (final (index, passage) in passages.indexed)
        ListTile(
          title: Text(passage.label),
          contentPadding: const EdgeInsetsDirectional.only(start: 8, end: 4),
          trailing: index == selected
              ? const Icon(Icons.check, size: 18)
              : null,
          selected: index == selected,
          enabled: enabled,
          onTap: () => onSelected(index),
        ),
    ],
  );
}
