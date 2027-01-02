import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/pdf_page_organizer_service.dart';
import '../../core/pdf_advanced_page_service.dart';
import '../../l10n/app_localizations.dart';
import 'pdf_page_thumbnail.dart';
import '../shared/save_output_button.dart';
import '../viewer/pdf_viewer_page.dart';

class PageOrganizerPage extends StatefulWidget {
  const PageOrganizerPage({super.key});

  @override
  State<PageOrganizerPage> createState() => _PageOrganizerPageState();
}

class _PageOrganizerPageState extends State<PageOrganizerPage> {
  final _service = PdfPageOrganizerService();
  final _advancedService = PdfAdvancedPageService();
  final _pages = <_EditablePage>[];
  PdfDocument? _document;
  File? _input;
  bool _isLoading = false;
  bool _isSaving = false;
  PdfDocumentSaveCancellationToken? _cancellationToken;
  String? _errorMessage;
  List<File> _outputs = [];

  @override
  void dispose() {
    _document?.dispose();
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

      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _outputs = [];
      });
      final document = await PdfDocument.openFile(path);
      if (!mounted) {
        await document.dispose();
        return;
      }
      await _document?.dispose();
      setState(() {
        _document = document;
        _input = File(path);
        _pages
          ..clear()
          ..addAll(
            List.generate(
              document.pages.length,
              (index) => _EditablePage(pageNumber: index + 1),
            ),
          );
        _isLoading = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('${strings.pageOperationError} $error');
      }
    }
  }

  void _rotateSelected() {
    setState(() {
      for (final page in _pages.where((page) => page.selected)) {
        page.clockwiseQuarterTurns = (page.clockwiseQuarterTurns + 1) % 4;
      }
    });
  }

  void _deleteSelected() {
    final selectedCount = _pages.where((page) => page.selected).length;
    if (selectedCount == 0) return;
    if (selectedCount == _pages.length) {
      _showError(AppLocalizations.of(context)!.keepAtLeastOnePage);
      return;
    }
    setState(() {
      _pages.removeWhere((page) => page.selected);
      _outputs = [];
    });
  }

  void _duplicateSelected() {
    final selected = _pages
        .where((page) => page.selected)
        .map(
          (page) =>
              _EditablePage(pageNumber: page.pageNumber)
                ..clockwiseQuarterTurns = page.clockwiseQuarterTurns,
        )
        .toList();
    if (selected.isEmpty) return;
    setState(() {
      _pages.addAll(selected);
      _outputs = [];
    });
  }

  Future<void> _save({required bool selectedOnly}) async {
    final strings = AppLocalizations.of(context)!;
    final input = _input;
    final document = _document;
    if (input == null || document == null) {
      _showError(strings.selectPdfFirst);
      return;
    }

    final pages = selectedOnly
        ? _pages.where((page) => page.selected).toList()
        : List<_EditablePage>.of(_pages);
    if (pages.isEmpty) {
      _showError(strings.selectPagesToExtract);
      return;
    }

    setState(() {
      _isSaving = true;
      _outputs = [];
      _errorMessage = null;
    });
    final cancellationToken = PdfDocumentSaveCancellationToken();
    _cancellationToken = cancellationToken;
    try {
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().microsecondsSinceEpoch;
      final suffix = selectedOnly ? 'extracted' : 'organized';
      final output = File(
        '${directory.path}${Platform.pathSeparator}'
        '${input.uri.pathSegments.last.replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '')}_'
        '${suffix}_$timestamp.pdf',
      );
      await _service.savePages(
        input: input,
        output: output,
        pages: [
          for (final page in pages)
            PdfPageSelection(
              pageNumber: page.pageNumber,
              clockwiseQuarterTurns: page.clockwiseQuarterTurns,
            ),
        ],
        cancellationToken: cancellationToken,
      );
      if (!mounted) return;
      setState(() => _outputs = [output]);
    } on PdfDocumentSaveCancelledException {
      if (mounted) _showError(strings.cancel);
    } catch (error) {
      if (mounted) _showError('${strings.pageOperationError} $error');
    } finally {
      _cancellationToken = null;
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _insertBlankPages() async {
    final input = _input;
    if (input == null) {
      _showError(AppLocalizations.of(context)!.selectPdfFirst);
      return;
    }
    final countController = TextEditingController(text: '1');
    final positionController = TextEditingController(text: '1');
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Insert blank pages'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: countController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Number of blank pages',
                ),
              ),
              TextField(
                controller: positionController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Insert before page',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Insert'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      final count = int.tryParse(countController.text);
      final position = int.tryParse(positionController.text);
      if (count == null ||
          count < 1 ||
          position == null ||
          position < 1 ||
          position > _pages.length + 1) {
        _showError('Enter a valid page count and insertion position.');
        return;
      }
      setState(() {
        _isSaving = true;
        _outputs = [];
      });
      final directory = await getApplicationDocumentsDirectory();
      final output = File(
        '${directory.path}${Platform.pathSeparator}'
        '${input.uri.pathSegments.last.replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '')}'
        '_blank_${DateTime.now().microsecondsSinceEpoch}.pdf',
      );
      await _advancedService.insertBlankPages(
        input: input,
        output: output,
        insertAtIndex: position - 1,
        count: count,
      );
      if (!mounted) return;
      setState(() => _outputs = [output]);
    } catch (error) {
      if (mounted) {
        _showError('Could not insert blank pages: $error');
      }
    } finally {
      countController.dispose();
      positionController.dispose();
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _errorMessage = message);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final selectedCount = _pages.where((page) => page.selected).length;
    return Scaffold(
      appBar: AppBar(title: Text(strings.managePages)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: _isLoading || _isSaving ? null : _choosePdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(
                    _input?.uri.pathSegments.last ?? strings.selectPdf,
                  ),
                ),
                if (_document != null) ...[
                  const SizedBox(height: 8),
                  Text(strings.pageCount(_pages.length)),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: selectedCount == 0 || _isSaving
                            ? null
                            : _rotateSelected,
                        icon: const Icon(Icons.rotate_right),
                        label: Text(strings.rotateSelected),
                      ),
                      OutlinedButton.icon(
                        onPressed: selectedCount == 0 || _isSaving
                            ? null
                            : _deleteSelected,
                        icon: const Icon(Icons.delete_outline),
                        label: Text(strings.deleteSelected),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isSaving ? null : _insertBlankPages,
                        icon: const Icon(Icons.add_box_outlined),
                        label: const Text('Insert blank pages'),
                      ),
                      OutlinedButton.icon(
                        onPressed: selectedCount == 0 || _isSaving
                            ? null
                            : _duplicateSelected,
                        icon: const Icon(Icons.content_copy_outlined),
                        label: const Text('Duplicate selected'),
                      ),
                      OutlinedButton.icon(
                        onPressed: selectedCount == 0 || _isSaving
                            ? null
                            : () => _save(selectedOnly: true),
                        icon: const Icon(Icons.file_copy_outlined),
                        label: Text(strings.extractSelected),
                      ),
                    ],
                  ),
                  Text(strings.selectedPageCount(selectedCount)),
                  Text(strings.dragPagesToReorder),
                ],
              ],
            ),
          ),
          if (_isLoading) const LinearProgressIndicator(),
          if (_pages.isNotEmpty)
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _pages.length,
                onReorderItem: (oldIndex, newIndex) {
                  setState(() {
                    final page = _pages.removeAt(oldIndex);
                    _pages.insert(newIndex, page);
                    _outputs = [];
                  });
                },
                itemBuilder: (context, index) {
                  final item = _pages[index];
                  final document = _document!;
                  return Card(
                    key: ValueKey(identityHashCode(item)),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: SizedBox(
                        width: 52,
                        height: 68,
                        child: PdfPageThumbnail(
                          page: _rotatedPage(
                            document.pages[item.pageNumber - 1],
                            item.clockwiseQuarterTurns,
                          ),
                        ),
                      ),
                      title: Text(strings.pageNumber(item.pageNumber)),
                      subtitle: item.clockwiseQuarterTurns == 0
                          ? null
                          : Text(strings.rotationApplied),
                      selected: item.selected,
                      onTap: _isSaving
                          ? null
                          : () =>
                                setState(() => item.selected = !item.selected),
                      trailing: ReorderableDragStartListener(
                        index: index,
                        child: const Padding(
                          padding: EdgeInsets.all(12),
                          child: Icon(Icons.drag_handle),
                        ),
                      ),
                    ),
                  );
                },
              ),
            )
          else if (!_isLoading)
            Expanded(child: Center(child: Text(strings.selectPdfFirst))),
          if (_isSaving)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Expanded(child: LinearProgressIndicator()),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _cancellationToken?.cancel,
                    child: Text(strings.cancel),
                  ),
                ],
              ),
            ),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (_document != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: _isSaving || _isLoading
                    ? null
                    : () => _save(selectedOnly: false),
                icon: const Icon(Icons.save_outlined),
                label: Text(strings.saveOrganizedCopy),
              ),
            ),
          for (final output in _outputs)
            Card(
              child: ListTile(
                leading: const Icon(Icons.check_circle_outline),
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
    );
  }

  PdfPage _rotatedPage(PdfPage page, int turns) => switch (turns % 4) {
    1 => page.rotatedCW90(),
    2 => page.rotated180(),
    3 => page.rotatedCCW90(),
    _ => page,
  };
}

class _EditablePage {
  _EditablePage({required this.pageNumber});

  final int pageNumber;
  int clockwiseQuarterTurns = 0;
  bool selected = false;
}
