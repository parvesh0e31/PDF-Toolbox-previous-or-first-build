import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/pdf_content_extraction_service.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';
import '../viewer/pdf_viewer_page.dart';

enum _ExtractionKind { text, images }

class PdfExtractPage extends StatefulWidget {
  const PdfExtractPage({super.key});

  @override
  State<PdfExtractPage> createState() => _PdfExtractPageState();
}

class _PdfExtractPageState extends State<PdfExtractPage> {
  final _service = PdfContentExtractionService();
  File? _input;
  int? _pageCount;
  _ExtractionKind _kind = _ExtractionKind.text;
  bool _isExtracting = false;
  bool _cancelRequested = false;
  int _completedPages = 0;
  int _totalPages = 0;
  String? _errorMessage;
  List<File> _outputs = [];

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
      final document = await PdfDocument.openFile(path);
      final pageCount = document.pages.length;
      await document.dispose();
      if (!mounted) return;
      setState(() {
        _input = File(path);
        _pageCount = pageCount;
        _outputs = [];
        _errorMessage = null;
      });
    } catch (error) {
      if (mounted) _showError('${strings.pdfOpenError} $error');
    }
  }

  Future<void> _extract() async {
    final strings = AppLocalizations.of(context)!;
    final input = _input;
    if (input == null || _pageCount == null) {
      _showError(strings.selectPdfFirst);
      return;
    }
    setState(() {
      _isExtracting = true;
      _cancelRequested = false;
      _completedPages = 0;
      _totalPages = _pageCount!;
      _outputs = [];
      _errorMessage = null;
    });
    try {
      final directory = await getApplicationDocumentsDirectory();
      if (_kind == _ExtractionKind.text) {
        final output = await _service.extractText(
          input: input,
          outputDirectory: directory,
          isCancelRequested: () => _cancelRequested,
          onProgress: (completed, total) {
            if (mounted) {
              setState(() {
                _completedPages = completed;
                _totalPages = total;
              });
            }
          },
        );
        if (!mounted) return;
        setState(() => _outputs = [output]);
      } else {
        final outputs = await _service.extractImages(
          input: input,
          outputDirectory: directory,
          isCancelRequested: () => _cancelRequested,
          onProgress: (completed, total) {
            if (mounted) {
              setState(() {
                _completedPages = completed;
                _totalPages = total;
              });
            }
          },
        );
        if (!mounted) return;
        if (outputs.isEmpty) {
          _showError(strings.noEmbeddedImages);
        } else {
          setState(() => _outputs = outputs);
        }
      }
    } on PdfContentExtractionCancelledException {
      if (mounted) _showError(strings.cancel);
    } catch (error) {
      if (mounted) _showError('${strings.extractError} $error');
    } finally {
      if (mounted) setState(() => _isExtracting = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _errorMessage = message);
  }

  Future<void> _preview(File file) async {
    final strings = AppLocalizations.of(context)!;
    if (_kind == _ExtractionKind.images) {
      await showDialog<void>(
        context: context,
        builder: (context) =>
            Dialog(child: InteractiveViewer(child: Image.file(file))),
      );
      return;
    }
    final text = await file.readAsString();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.extractedText),
        content: SizedBox(
          width: 720,
          child: SingleChildScrollView(child: SelectableText(text)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(strings.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(strings.extractContent)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              OutlinedButton.icon(
                onPressed: _isExtracting ? null : _choosePdf,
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
              SegmentedButton<_ExtractionKind>(
                segments: [
                  ButtonSegment(
                    value: _ExtractionKind.text,
                    icon: const Icon(Icons.text_snippet_outlined),
                    label: Text(strings.extractText),
                  ),
                  ButtonSegment(
                    value: _ExtractionKind.images,
                    icon: const Icon(Icons.image_outlined),
                    label: Text(strings.extractImages),
                  ),
                ],
                selected: {_kind},
                onSelectionChanged: _isExtracting
                    ? null
                    : (selection) => setState(() => _kind = selection.first),
              ),
              const SizedBox(height: 12),
              Text(strings.extractContentHelp),
              if (_isExtracting) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: _totalPages == 0
                      ? null
                      : _completedPages / _totalPages,
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.extractProgress(_completedPages, _totalPages),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _cancelRequested = true;
                      }),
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
                onPressed: _isExtracting ? null : _extract,
                icon: const Icon(Icons.file_download_outlined),
                label: Text(
                  _isExtracting ? strings.extracting : strings.extract,
                ),
              ),
              for (final output in _outputs)
                Card(
                  child: ListTile(
                    leading: Icon(
                      output.path.endsWith('.png')
                          ? Icons.image_outlined
                          : Icons.text_snippet_outlined,
                    ),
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
                      tooltip: strings.preview,
                      onPressed: () => _preview(output),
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
