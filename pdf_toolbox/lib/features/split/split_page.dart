import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/pdf_split_service.dart';
import '../../l10n/app_localizations.dart';
import '../pages/pdf_page_thumbnail.dart';
import '../shared/save_output_button.dart';
import '../viewer/pdf_viewer_page.dart';
import 'page_range_parser.dart';

class SplitPage extends StatefulWidget {
  const SplitPage({super.key});

  @override
  State<SplitPage> createState() => _SplitPageState();
}

class _SplitPageState extends State<SplitPage> {
  final _service = PdfSplitService();
  final _rangeController = TextEditingController(text: '1');
  final _pagesPerFileController = TextEditingController(text: '1');
  final _selectedPages = <int>{};
  PdfDocument? _document;
  File? _input;
  int? _pageCount;
  int _mode = 0;
  bool _isSplitting = false;
  PdfDocumentSaveCancellationToken? _cancellationToken;
  String? _errorMessage;
  List<File> _outputs = [];

  @override
  void dispose() {
    _document?.dispose();
    _rangeController.dispose();
    _pagesPerFileController.dispose();
    super.dispose();
  }

  Future<void> _choosePdf() async {
    final strings = AppLocalizations.of(context)!;
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (picked == null) return;
      final path = picked.path;
      if (path == null) {
        if (mounted) _showError(strings.filePathUnavailable);
        return;
      }

      final file = File(path);
      final document = await PdfDocument.openFile(path);
      final pageCount = document.pages.length;
      if (!mounted) {
        await document.dispose();
        return;
      }
      await _document?.dispose();
      setState(() {
        _document = document;
        _input = file;
        _pageCount = pageCount;
        _selectedPages.clear();
        _outputs = [];
        _errorMessage = null;
      });
    } catch (error) {
      if (mounted) _showError('${strings.splitError} $error');
    }
  }

  Future<void> _split() async {
    final strings = AppLocalizations.of(context)!;
    final input = _input;
    final pageCount = _pageCount;
    if (input == null || pageCount == null) {
      _showError(strings.selectPdfFirst);
      return;
    }

    late final List<List<int>> pageGroups;
    try {
      if (_mode == 0) {
        pageGroups = [
          for (var page = 1; page <= pageCount; page++) [page],
        ];
      } else if (_mode == 1) {
        pageGroups = parsePageRanges(_rangeController.text, pageCount);
      } else if (_mode == 2) {
        final pagesPerFile = int.tryParse(_pagesPerFileController.text);
        if (pagesPerFile == null || pagesPerFile < 1) {
          _showError(strings.enterPositivePageCount);
          return;
        }
        pageGroups = [
          for (var first = 1; first <= pageCount; first += pagesPerFile)
            [
              for (
                var page = first;
                page <= pageCount && page < first + pagesPerFile;
                page++
              )
                page,
            ],
        ];
      } else {
        final selected = _selectedPages.toList()..sort();
        if (selected.isEmpty) {
          _showError(strings.choosePagesToSplit);
          return;
        }
        pageGroups = [
          for (final page in selected) [page],
        ];
      }
    } on Object catch (error) {
      _showError(error.toString());
      return;
    }

    setState(() {
      _isSplitting = true;
      _outputs = [];
      _errorMessage = null;
    });
    final cancellationToken = PdfDocumentSaveCancellationToken();
    _cancellationToken = cancellationToken;
    try {
      final directory = await getApplicationDocumentsDirectory();
      final outputs = await _service.split(
        input: input,
        outputDirectory: directory,
        pageGroups: pageGroups,
        cancellationToken: cancellationToken,
      );
      if (!mounted) return;
      setState(() => _outputs = outputs);
    } on PdfDocumentSaveCancelledException {
      if (mounted) _showError(strings.cancel);
    } catch (error) {
      if (mounted) _showError('${strings.splitError} $error');
    } finally {
      _cancellationToken = null;
      if (mounted) setState(() => _isSplitting = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _errorMessage = message);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(strings.splitPdfs)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              OutlinedButton.icon(
                onPressed: _isSplitting ? null : _choosePdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(_input?.uri.pathSegments.last ?? strings.selectPdf),
              ),
              if (_input != null && _pageCount != null) ...[
                const SizedBox(height: 8),
                Text(strings.pageCount(_pageCount!)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PdfViewerPage(file: _input!),
                      ),
                    ),
                    icon: const Icon(Icons.visibility_outlined),
                    label: Text(strings.preview),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _mode,
                decoration: InputDecoration(labelText: strings.splitMode),
                items: [
                  DropdownMenuItem(value: 0, child: Text(strings.everyPage)),
                  DropdownMenuItem(value: 1, child: Text(strings.byPageRange)),
                  DropdownMenuItem(value: 2, child: Text(strings.everyNPages)),
                  DropdownMenuItem(value: 3, child: Text(strings.selectPages)),
                ],
                onChanged: _isSplitting
                    ? null
                    : (value) => setState(() => _mode = value ?? 0),
              ),
              if (_mode == 1) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _rangeController,
                  enabled: !_isSplitting,
                  decoration: InputDecoration(
                    labelText: strings.pageRanges,
                    hintText: strings.pageRangesHint,
                  ),
                ),
              ],
              if (_mode == 2) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _pagesPerFileController,
                  enabled: !_isSplitting,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: strings.pagesPerFile),
                ),
              ],
              if (_mode == 3 && _document != null) ...[
                const SizedBox(height: 8),
                Text(strings.selectedPageCount(_selectedPages.length)),
                SizedBox(
                  height: 260,
                  child: GridView.builder(
                    itemCount: _document!.pages.length,
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 150,
                          mainAxisExtent: 180,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemBuilder: (context, index) {
                      final pageNumber = index + 1;
                      final isSelected = _selectedPages.contains(pageNumber);
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _isSplitting
                              ? null
                              : () => setState(() {
                                  if (isSelected) {
                                    _selectedPages.remove(pageNumber);
                                  } else {
                                    _selectedPages.add(pageNumber);
                                  }
                                  _outputs = [];
                                }),
                          child: Column(
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: PdfPageThumbnail(
                                    page: _document!.pages[index],
                                  ),
                                ),
                              ),
                              CheckboxListTile(
                                dense: true,
                                value: isSelected,
                                title: Text(strings.pageNumber(pageNumber)),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                onChanged: _isSplitting
                                    ? null
                                    : (value) => setState(() {
                                        if (value ?? false) {
                                          _selectedPages.add(pageNumber);
                                        } else {
                                          _selectedPages.remove(pageNumber);
                                        }
                                        _outputs = [];
                                      }),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(strings.splitOutputLocation),
              if (_isSplitting) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(child: LinearProgressIndicator()),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: _cancellationToken?.cancel,
                      child: Text(strings.cancel),
                    ),
                  ],
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _isSplitting ? null : _split,
                icon: const Icon(Icons.call_split),
                label: Text(_isSplitting ? strings.splitting : strings.split),
              ),
              for (final output in _outputs)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.picture_as_pdf_outlined),
                    title: Text(output.uri.pathSegments.last),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          output.path,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SaveOutputButton(file: output),
                      ],
                    ),
                    trailing: IconButton(
                      tooltip: strings.open,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PdfViewerPage(file: output),
                        ),
                      ),
                      icon: const Icon(Icons.open_in_new),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
