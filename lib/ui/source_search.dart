import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:html/parser.dart' as html;
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../data/library_search.dart';
import '../data/model.dart';

import '../source/source_intake.dart';
import '../source/novel_passages.dart';
import '../source/shorts_excerpts.dart';
import '../source/wikisource_preview.dart';
import '../source/work_illustrations.dart';
import 'cafe_reading.dart';
import 'original_list_item.dart';
import 'paper.dart';
import 'source_browser.dart';
import 'paper_panel.dart';
import 'paper_search_field.dart';
import 'search_completions.dart';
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
    .replaceAll(RegExp(r'[^가-힣ㄱ-ㅎㅏ-ㅣ一-龯a-z0-9]+'), ' ')
    .trim();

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

Future<SourceSearchChoice?> showSourceSearch(
  BuildContext context,
  WritingStyle style,
  SourceIntake intake, {
  CatalogTranscription? onCatalogTranscription,
  CatalogTranscription? onCatalogSave,
  WikisourceWork? initialWork,
  bool forDesk = false,
  bool showCafeRoom = false,
  bool cafeRecommendations = false,
}) async {
  Widget screen(BuildContext context) => _SourceSearch(
    style: style,
    intake: intake,
    onCatalogTranscription: onCatalogTranscription,
    onCatalogSave: onCatalogSave,
    initialWork: initialWork,
    forDesk: forDesk,
    showCafeRoom: forDesk && showCafeRoom,
    cafeRecommendations: forDesk && cafeRecommendations,
  );
  final route = forDesk
      ? cafeReadingRoute<SourceSearchChoice>(screen, showRoom: showCafeRoom)
      : paperPanelRoute<SourceSearchChoice>(screen, color: originalPanelColor);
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
    this.initialWork,
    required this.forDesk,
    required this.showCafeRoom,
    required this.cafeRecommendations,
  });

  final WritingStyle style;
  final SourceIntake intake;
  final CatalogTranscription? onCatalogTranscription, onCatalogSave;
  final WikisourceWork? initialWork;
  final bool forDesk, showCafeRoom, cafeRecommendations;

  @override
  State<_SourceSearch> createState() => _SourceSearchState();
}

typedef _CatalogNovel = ({
  String title,
  String author,
  String citation,
  Future<List<NovelPassage>?> Function() load,
});

typedef _BundledNovel = ({
  String key,
  String title,
  String author,
  String citation,
  List<NovelPassage> passages,
  String details,
});

class _SourceSearchState extends State<_SourceSearch> {
  final _query = TextEditingController();
  final _client = http.Client();
  final _focus = FocusNode();
  final _catalogQuery = TextEditingController();
  final _catalogFocus = FocusNode();
  final _catalogScroll = ScrollController();
  String? _searched, _linkError;
  bool _loading = false, _importing = false;
  bool _webSearch = false;
  bool get _readingCatalog => widget.onCatalogSave != null && !_webSearch;
  ({WikisourceWork work, String? text, String error})? _catalogRetry;
  WikisourceGenre? _catalogGenre;
  bool _catalogShort = true;
  _SearchMode _mode = _SearchMode.title;
  _SourceHit? _selected;
  _CatalogNovel? _novel;
  Future<List<NovelPassage>?>? _passages;
  int? _failedPassage;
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
    if (widget.initialWork case final work?) {
      _openCatalogWork(work);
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
    _focus.unfocus();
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
    _catalogFocus.unfocus();
    final short = _catalogShort || _readingCatalog;
    setState(() {
      _novel = novel;
      _passages = novel.load().then(
        (passages) => passages == null || !short
            ? passages
            : shortNovelPassages(passages),
      );
      _failedPassage = null;
      _linkError = null;
    });
  }

  String _passageCitation(String citation, NovelPassage passage, int index) =>
      '$citation · ${passage.label.isEmpty ? '구절 ${index + 1}' : passage.label}';

  Future<void> _selectPassage(
    _CatalogNovel novel,
    NovelPassage passage,
    int index, {
    bool startWriting = true,
  }) async {
    if (_importing) return;
    final citation = _passageCitation(novel.citation, passage, index);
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
      _failedPassage = null;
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
          _failedPassage = saved == false ? index : null;
          if (saved == false && widget.onCatalogSave != null) {
            _workSaveError = _saveError(startWriting: startWriting);
          }
        });
      }
    }
  }

  Widget _novelPassageList(
    _CatalogNovel novel,
  ) => FutureBuilder<List<NovelPassage>?>(
    future: _passages,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      final passages = snapshot.data;
      if (passages?.isEmpty == true && (_readingCatalog || _catalogShort)) {
        return const Center(child: Text('이 작품에는 짧게 옮길 구절이 없어요.'));
      }
      if (passages == null) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('구절을 불러오지 못했어요.'),
              TextButton(
                onPressed: () => _showNovel(novel),
                child: const Text('다시 불러오기'),
              ),
            ],
          ),
        );
      }
      final theme = Theme.of(context);
      return ListView.builder(
        key: const ValueKey('catalog-novel-passages'),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        itemCount: passages.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.onCatalogSave == null)
                  Text(novel.title, style: theme.textTheme.titleLarge),
                Text(novel.author, style: const TextStyle(color: muted)),
                const SizedBox(height: 14),
              ],
            );
          }
          if (index > passages.length) {
            return Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(novel.citation, style: const TextStyle(color: muted)),
            );
          }
          final passage = passages[index - 1];
          final artwork = passageIllustration(
            passage.text,
            _passageCitation(novel.citation, passage, index - 1),
          );
          final failed = _failedPassage == index - 1;
          return Column(
            key: ValueKey('catalog-passage-$index'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (passage.label.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(passage.label, style: theme.textTheme.titleSmall),
                ),
              if (widget.onCatalogSave != null && passage.scene != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    passage.scene!,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ),
              if (artwork != null) _readingArtwork(artwork),
              Text(
                passage.text,
                style: widget.forDesk
                    ? cafeReadingText
                    : theme.textTheme.bodyLarge?.copyWith(height: 1.75),
              ),
              if (failed)
                Semantics(
                  liveRegion: true,
                  child: Text(_workSaveError ?? '원문과 필사 쪽을 저장하지 못했어요.'),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  children: [
                    if (widget.onCatalogSave != null)
                      TextButton(
                        onPressed: _importing
                            ? null
                            : () => _selectPassage(
                                novel,
                                passage,
                                index - 1,
                                startWriting: false,
                              ),
                        child: const Text('원문만 담기'),
                      ),
                    TextButton(
                      onPressed: _importing
                          ? null
                          : () => _selectPassage(novel, passage, index - 1),
                      child: Text(
                        failed && widget.onCatalogSave == null
                            ? '다시 저장'
                            : widget.forDesk
                            ? '책상에 펼치기'
                            : widget.onCatalogTranscription == null
                            ? '구절 가져오기'
                            : '필사하기',
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 22),
            ],
          );
        },
      );
    },
  );

  bool _usesPassages(WikisourceWorkInfo? info) =>
      info != null &&
      (info.genre == WikisourceGenre.fiction ||
          (_readingCatalog &&
              info.genre == WikisourceGenre.essay &&
              info.characters > shortTranscriptionLimit));

  void _openCatalogWork(WikisourceWork work) {
    if (_usesPassages(work.catalogInfo)) {
      _showNovel((
        title: work.title,
        author: work.author,
        citation: '${work.citation} · 발췌',
        load: () async {
          final paragraphs = await _loadPreview(work);
          return paragraphs == null
              ? null
              : novelPassages(work.pageId, paragraphs);
        },
      ));
      return;
    }
    _showHit(_SourceHit(_Collection.works, work.title, work.pageId));
  }

  Future<void> _selectCatalogWork(WikisourceWork work, {String? text}) async {
    if (_importing) return;
    if (_usesPassages(work.catalogInfo) || widget.onCatalogSave != null) {
      _openCatalogWork(work);
      return;
    }
    final transcribe = widget.onCatalogTranscription;
    if (transcribe == null) {
      _showHit(_SourceHit(_Collection.works, work.title, work.pageId));
      return;
    }
    _catalogFocus.unfocus();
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
    _catalogFocus.unfocus();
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
    if (save == null) return;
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

  Future<void> _openEdition(WikisourceWork work) async {
    var opened = false;
    try {
      opened = await launchUrl(work.url, mode: LaunchMode.externalApplication);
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
              child: ListView(
                key: const ValueKey('intake-work-reading'),
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
                children: [
                  Text(work.author, style: const TextStyle(color: muted)),
                  const SizedBox(height: 18),
                  if (artwork != null) _readingArtwork(artwork),
                  Text(
                    text,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontSize: 19,
                      height: 1.55,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Divider(height: 1, color: line),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: _importing ? null : () => _openEdition(work),
                      icon: const Icon(CupertinoIcons.arrow_up_right, size: 14),
                      label: const Text('판본과 출처'),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_workSaveError case final error?)
                    Semantics(liveRegion: true, child: Text(error)),
                  if (_importing)
                    const LinearProgressIndicator(semanticsLabel: '원문을 담고 있어요'),
                  if (widget.onCatalogTranscription != null)
                    FilledButton(
                      onPressed: _importing
                          ? null
                          : () => _savePreview(work, text, startWriting: true),
                      child: const Text('필사하기'),
                    ),
                  TextButton(
                    onPressed: _importing
                        ? null
                        : () => _savePreview(work, text, startWriting: false),
                    child: const Text('원문만 담기'),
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
                Text(
                  stanzas.join('\n\n'),
                  style: widget.forDesk ? cafeReadingText : null,
                ),
                if (!widget.forDesk)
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
              child: Text(widget.forDesk ? '책상에 펼치기' : '원문 가져오기'),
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

  String _workDetails(WikisourceWork work, {bool excerpts = false}) {
    final info = work.catalogInfo;
    if (info == null) return work.author;
    if (excerpts && _usesPassages(info)) {
      return '${work.author} · ${info.genre.label} · 필사할 구절';
    }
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

  String get _shelfTitle => widget.cafeRecommendations ? '추천 서가' : '카페 서가';

  Widget _catalog() {
    final query = _compact(_catalogQuery.text);
    final genre = _catalogGenre;
    bool matches(String title, String author) =>
        _compact(title).contains(query) || _compact(author).contains(query);
    final reviewed = WikisourceWork.reviewed;
    final works =
        (widget.cafeRecommendations
                ? [reviewed[1515]!, reviewed[1508]!]
                : reviewed.values)
            .where((work) {
              final info = work.catalogInfo;
              return (genre == null || info?.genre == genre) &&
                  (!_catalogShort ||
                      (info != null &&
                          (_usesPassages(info) ||
                              info.characters <= shortTranscriptionLimit))) &&
                  matches(work.title, work.author);
            })
            .toList();
    final translations = <_BundledNovel>[
      if (!widget.cafeRecommendations &&
          (genre == null || genre == WikisourceGenre.fiction)) ...[
        for (final excerpt in shortsExcerpts)
          if (matches(excerpt.title, excerpt.author))
            (
              key: 'shorts-novel-${excerpt.id}',
              title: excerpt.title,
              author: excerpt.author,
              citation: excerpt.citation,
              passages: [NovelPassage(excerpt.label, excerpt.text)],
              details: '하루 한 줄 필사',
            ),
        for (final novel in translatedNovels)
          if (matches(novel.title, novel.author) &&
              (!(_catalogShort || _readingCatalog) ||
                  shortNovelPassages(novel.passages).isNotEmpty))
            (
              key: 'translated-novel-${novel.id}',
              title: novel.title,
              author: novel.author,
              citation: novel.citation,
              passages: novel.passages,
              details: '소설',
            ),
      ],
    ];
    final featured = _catalogShort && genre == null
        ? works.where((work) => work.catalogInfo?.genre == WikisourceGenre.poem)
        : works;
    final firstWorks = featured.take(3).toList();
    final entries = [
      ...firstWorks,
      ...translations,
      ...works.where((work) => !firstWorks.contains(work)),
    ];

    return CustomScrollView(
      key: const PageStorageKey('source-catalog-list'),
      controller: _catalogScroll,
      slivers: [
        if (!widget.cafeRecommendations)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PaperSearchField(
                    fieldKey: const ValueKey('source-catalog-query'),
                    enabled: !_importing,
                    controller: _catalogQuery,
                    focusNode: _catalogFocus,
                    hint: '작품 제목이나 작가',
                    maxLength: 160,
                    onChanged: (_) {
                      _resetCatalogScroll();
                      setState(() {});
                    },
                    onSubmitted: (_) => _catalogFocus.unfocus(),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final filter in [null, ...WikisourceGenre.values])
                        ChoiceChip(
                          label: Text(filter?.label ?? '전체'),
                          selected: genre == filter,
                          showCheckmark: false,
                          selectedColor: brandInk,
                          backgroundColor: Colors.transparent,
                          side: BorderSide(
                            color: genre == filter ? brandInk : line,
                          ),
                          labelPadding: const EdgeInsets.symmetric(
                            horizontal: 5,
                          ),
                          labelStyle: TextStyle(
                            color: genre == filter ? Colors.white : brandInk,
                          ),
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onSelected: _importing
                              ? null
                              : (_) {
                                  _catalogFocus.unfocus();
                                  _resetCatalogScroll();
                                  setState(() => _catalogGenre = filter);
                                },
                        ),
                      FilterChip(
                        key: const ValueKey('source-catalog-short'),
                        label: const Text('짧게 필사'),
                        selected: _catalogShort,
                        onSelected: _importing
                            ? null
                            : (short) {
                                _catalogFocus.unfocus();
                                _resetCatalogScroll();
                                setState(() => _catalogShort = short);
                              },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        if (widget.onCatalogTranscription != null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Text(
                _readingCatalog
                    ? '소설과 긴 수필은 짧은 구절로 보여요.'
                    : '소설은 작품을 열고 필사할 구절을 골라요.',
                style: const TextStyle(color: muted, fontSize: 13),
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
                _catalogShort
                    ? '짧은 작품이 없어요. 갈래를 바꾸거나 짧게 필사 선택을 풀어 보세요.'
                    : genre == null
                    ? '다른 제목이나 작가로 찾아보세요.'
                    : '다른 제목이나 작가로 찾거나 갈래를 바꿔 보세요.',
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              16,
              widget.cafeRecommendations ? 14 : 0,
              16,
              12,
            ),
            sliver: SliverList.builder(
              itemCount: entries.length,
              itemBuilder: (_, index) {
                final entry = entries[index];
                if (entry is _BundledNovel) {
                  final passages = (_catalogShort || _readingCatalog)
                      ? shortNovelPassages(entry.passages)
                      : entry.passages;
                  return _workTile(
                    key: ValueKey(entry.key),
                    title: entry.title,
                    excerpt: passages.first.text,
                    illustration: passageIllustration(
                      passages.first.text,
                      _passageCitation(entry.citation, passages.first, 0),
                    ),
                    subtitle:
                        '${entry.author} · ${entry.details} · 구절 ${passages.length}개',
                    showDivider: index > 0,
                    onTap: _importing
                        ? null
                        : () => _showNovel((
                            title: entry.title,
                            author: entry.author,
                            citation: entry.citation,
                            load: () async => entry.passages,
                          )),
                  );
                }
                final work = entry as WikisourceWork;
                return _workTile(
                  key: ValueKey('wikisource-work-${work.pageId}'),
                  title: work.title,
                  excerpt: work.catalogInfo?.excerpt,
                  illustration: reviewedWorkIllustration(work),
                  subtitle: _workDetails(work, excerpts: true),
                  showDivider: index > 0,
                  onTap: _importing ? null : () => _selectCatalogWork(work),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _workTile({
    required Key key,
    required String title,
    required String subtitle,
    required String? excerpt,
    required String? illustration,
    required bool showDivider,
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
      : OriginalListItem(
          key: key,
          style: widget.style,
          title: title,
          subtitle: subtitle,
          preview: excerpt,
          illustration: illustration,
          indexCard: true,
          showDivider: showDivider,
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
    _catalogQuery.dispose();
    _catalogFocus.dispose();
    _catalogScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searched = _searched;
    final selected = _selected;
    final novel = _novel;
    final preview = _preview;
    final hasHits = _results.any((entry) => entry.$2?.isNotEmpty ?? false);
    final atDetails = selected != null || novel != null;
    final hasResultsParent = atDetails && widget.initialWork == null;
    final title = novel != null
        ? (widget.onCatalogSave == null ? '필사할 구절' : novel.title)
        : selected == null
        ? (widget.forDesk ? _shelfTitle : '새 원문 찾기')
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
      _failedPassage = null;
      _linkError = null;
      _workSaveError = null;
    });
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: PaperHeaderRow(
        children: [
          PaperBackButton(
            label: hasResultsParent
                ? (_webSearch
                      ? '검색 결과'
                      : widget.forDesk
                      ? _shelfTitle
                      : '작품 목록')
                : null,
            enabled: !_importing,
            onPressed: hasResultsParent ? backToResults : null,
          ),
          Expanded(
            child: PaperPanelTitle(title, fontSize: widget.forDesk ? 19 : 22),
          ),
          if (!widget.forDesk && widget.onCatalogSave == null)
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
              if (novel != null)
                Expanded(child: _novelPassageList(novel))
              else if (selected != null)
                Expanded(
                  child: preview == null
                      ? _details(selected)
                      : _previewBody(selected, selected.work!, preview),
                )
              else ...[
                if (!widget.forDesk)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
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
                                      _focus.unfocus();
                                      _catalogFocus.unfocus();
                                      setState(() => _webSearch = web);
                                      _queueCompletions();
                                    },
                            ),
                        ],
                      ),
                    ),
                  ),
                if (_webSearch) ...[
                  Wrap(
                    spacing: 8,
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
                                ListTile(
                                  title: Text(hit.title),
                                  trailing: const Icon(
                                    CupertinoIcons.chevron_right,
                                    size: 15,
                                  ),
                                  subtitle: switch (hit.work) {
                                    final work? => Text(
                                      '원문 미리보기 · ${_workDetails(work)}',
                                    ),
                                    null when _mode == _SearchMode.author =>
                                      null,
                                    null => const Text('웹 원문 · 복사 또는 캡처'),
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
