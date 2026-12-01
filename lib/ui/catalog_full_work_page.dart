import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../source/catalog_full_work.dart';
import 'paper.dart';
import 'paper_panel.dart';

class CatalogFullWorkPage extends StatefulWidget {
  const CatalogFullWorkPage({
    super.key,
    required this.title,
    required this.author,
    required this.work,
  });

  final String title, author;
  final CatalogFullWork work;

  @override
  State<CatalogFullWorkPage> createState() => _CatalogFullWorkPageState();
}

class _CatalogFullWorkPageState extends State<CatalogFullWorkPage> {
  late var _edition = widget.work.load();
  var _chapter = 0;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _showChapter(int chapter) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() => _chapter = chapter);
  }

  Future<void> _openSource(Uri url) async {
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } on Exception {
      // The platform may not have a handler for this link.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('링크를 열지 못했어요. 다시 눌러 주세요.')));
  }

  @override
  Widget build(BuildContext context) => PaperPanel(
    header: PaperPanelHeader(
      widget.title,
      backLabel: '읽던 대목으로 돌아가기',
      allowWritingReturn: false,
    ),
    child: FutureBuilder<List<FullWorkChapter>>(
      future: _edition,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final chapters = snapshot.data;
        if (chapters == null || chapters.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('작품 전체를 불러오지 못했어요.'),
                TextButton(
                  onPressed: () =>
                      setState(() => _edition = widget.work.load()),
                  child: const Text('다시 불러오기'),
                ),
              ],
            ),
          );
        }
        final chapter = chapters[_chapter];
        final theme = Theme.of(context).textTheme;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (chapters.length > 1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Semantics(
                  label: '목차',
                  child: DropdownButton<int>(
                    key: const ValueKey('full-work-chapters'),
                    value: _chapter,
                    isExpanded: true,
                    menuMaxHeight: 320,
                    items: [
                      for (var i = 0; i < chapters.length; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text(
                            chapters[i].title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (chapter) {
                      if (chapter != null) _showChapter(chapter);
                    },
                  ),
                ),
              ),
            Expanded(
              child: ListView.builder(
                key: const ValueKey('full-work-scroll'),
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                itemCount: chapter.paragraphs.length + 2,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.author,
                            style: const TextStyle(color: muted),
                          ),
                          ExpansionTile(
                            title: const Text('판본과 출처'),
                            tilePadding: EdgeInsets.zero,
                            expandedCrossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              SelectableText(widget.work.citation),
                              Wrap(
                                children: [
                                  TextButton(
                                    onPressed: () =>
                                        _openSource(widget.work.source),
                                    child: const Text('출처 열기'),
                                  ),
                                  if (widget.work.license case final license?)
                                    TextButton(
                                      onPressed: () => _openSource(license),
                                      child: const Text('라이선스 보기'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }
                  if (index > chapter.paragraphs.length) {
                    return chapter == chapters.last
                        ? const SizedBox.shrink()
                        : Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                              onPressed: () => _showChapter(_chapter + 1),
                              child: const Text('다음 장'),
                            ),
                          );
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      chapter.paragraphs[index - 1],
                      style: theme.bodyLarge?.copyWith(
                        color: ink,
                        fontSize: 18,
                        height: 1.75,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    ),
  );
}
