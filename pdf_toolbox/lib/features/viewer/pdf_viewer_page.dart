import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../l10n/app_localizations.dart';

class PdfViewerPage extends StatefulWidget {
  const PdfViewerPage({required this.file, super.key});

  final File file;

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  final _controller = PdfViewerController();
  final _searchController = TextEditingController();
  late final PdfTextSearcher _textSearcher;
  List<PdfOutlineNode> _outline = const [];
  bool _searchVisible = false;
  bool _outlineLoading = false;
  String? _outlineError;

  @override
  void initState() {
    super.initState();
    _textSearcher = PdfTextSearcher(_controller)..addListener(_refresh);
    _controller.addListener(_refresh);
  }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    _textSearcher
      ..removeListener(_refresh)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _onViewerReady(
    PdfDocument document,
    PdfViewerController controller,
  ) async {
    setState(() {
      _outlineLoading = true;
      _outlineError = null;
    });
    try {
      final outline = await document.loadOutline();
      if (!mounted) return;
      setState(() {
        _outline = outline;
        _outlineLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _outlineError = error.toString();
        _outlineLoading = false;
      });
    }
  }

  void _startSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _textSearcher.resetTextSearch();
      return;
    }
    _textSearcher.startTextSearch(
      trimmed,
      caseInsensitive: true,
      startPageNumber: _controller.pageNumber,
    );
  }

  Future<void> _showOutline() async {
    final strings = AppLocalizations.of(context)!;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.75,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  strings.bookmarks,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Expanded(
                child: _outlineLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _outlineError != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            '${strings.bookmarkLoadError} $_outlineError',
                          ),
                        ),
                      )
                    : _outline.isEmpty
                    ? Center(child: Text(strings.noBookmarks))
                    : ListView(
                        children: [
                          for (final entry in _flattenOutline(_outline))
                            ListTile(
                              contentPadding: EdgeInsetsDirectional.only(
                                start: 16.0 + entry.depth * 20,
                                end: 16,
                              ),
                              title: Text(entry.node.title),
                              enabled: entry.node.dest != null,
                              onTap: entry.node.dest == null
                                  ? null
                                  : () {
                                      final pageNumber =
                                          entry.node.dest!.pageNumber;
                                      Navigator.of(context).pop();
                                      _controller.goToPage(
                                        pageNumber: pageNumber,
                                      );
                                    },
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> _requestPassword() async {
    final strings = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    try {
      return await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(strings.pdfPasswordRequired),
          content: TextField(
            controller: controller,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (value) => Navigator.of(context).pop(value),
            decoration: InputDecoration(labelText: strings.password),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: Text(strings.continueAction),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final matchIndex = _textSearcher.currentIndex;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.file.uri.pathSegments.last,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: strings.zoomOut,
            onPressed: _controller.isReady ? _controller.zoomDown : null,
            icon: const Icon(Icons.zoom_out),
          ),
          IconButton(
            tooltip: strings.zoomIn,
            onPressed: _controller.isReady ? _controller.zoomUp : null,
            icon: const Icon(Icons.zoom_in),
          ),
          IconButton(
            tooltip: strings.searchInPdf,
            onPressed: () => setState(() {
              _searchVisible = !_searchVisible;
              if (!_searchVisible) {
                _searchController.clear();
                _textSearcher.resetTextSearch();
              }
            }),
            icon: const Icon(Icons.search),
          ),
          IconButton(
            tooltip: strings.bookmarks,
            onPressed: _showOutline,
            icon: const Icon(Icons.bookmarks_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_searchVisible)
            Material(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: strings.searchInPdf,
                          border: InputBorder.none,
                        ),
                        onSubmitted: _startSearch,
                      ),
                    ),
                    if (_textSearcher.isSearching)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Text(
                        matchIndex == null
                            ? '${_textSearcher.matches.length}'
                            : '${matchIndex + 1}/${_textSearcher.matches.length}',
                      ),
                    IconButton(
                      tooltip: strings.previousMatch,
                      onPressed: _textSearcher.matches.isEmpty
                          ? null
                          : _textSearcher.goToPrevMatch,
                      icon: const Icon(Icons.keyboard_arrow_up),
                    ),
                    IconButton(
                      tooltip: strings.nextMatch,
                      onPressed: _textSearcher.matches.isEmpty
                          ? null
                          : _textSearcher.goToNextMatch,
                      icon: const Icon(Icons.keyboard_arrow_down),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: PdfViewer.file(
              widget.file.path,
              passwordProvider: _requestPassword,
              controller: _controller,
              params: PdfViewerParams(
                pagePaintCallbacks: [_textSearcher.pageTextMatchPaintCallback],
                onViewerReady: _onViewerReady,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<_OutlineEntry> _flattenOutline(List<PdfOutlineNode> nodes) {
    final entries = <_OutlineEntry>[];
    void addNodes(List<PdfOutlineNode> items, int depth) {
      for (final node in items) {
        entries.add(_OutlineEntry(node, depth));
        addNodes(node.children, depth + 1);
      }
    }

    addNodes(nodes, 0);
    return entries;
  }
}

class _OutlineEntry {
  const _OutlineEntry(this.node, this.depth);

  final PdfOutlineNode node;
  final int depth;
}
