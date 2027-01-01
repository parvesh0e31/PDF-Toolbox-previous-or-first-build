import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/pdf_image_export_service.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';
import '../viewer/pdf_viewer_page.dart';

class PdfToImagesPage extends StatefulWidget {
  const PdfToImagesPage({super.key});

  @override
  State<PdfToImagesPage> createState() => _PdfToImagesPageState();
}

class _PdfToImagesPageState extends State<PdfToImagesPage> {
  final _service = PdfImageExportService();
  File? _input;
  int? _pageCount;
  int _dpi = 150;
  PdfImageFormat _format = PdfImageFormat.png;
  bool _isExporting = false;
  int _completedPages = 0;
  int _totalPages = 0;
  PdfImageExportCancellationToken? _cancellationToken;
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
      if (pageCount == 0) {
        _showError(strings.pdfContainsNoPages);
        return;
      }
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

  Future<void> _export() async {
    final strings = AppLocalizations.of(context)!;
    final input = _input;
    if (input == null || _pageCount == null) {
      _showError(strings.selectPdfFirst);
      return;
    }
    setState(() {
      _isExporting = true;
      _completedPages = 0;
      _totalPages = _pageCount!;
      _outputs = [];
      _errorMessage = null;
    });
    final token = PdfImageExportCancellationToken();
    _cancellationToken = token;
    try {
      final directory = await getApplicationDocumentsDirectory();
      final outputs = await _service.exportPages(
        input: input,
        outputDirectory: directory,
        dpi: _dpi,
        format: _format,
        cancellationToken: token,
        onProgress: (completed, total) {
          if (!mounted) return;
          setState(() {
            _completedPages = completed;
            _totalPages = total;
          });
        },
      );
      if (!mounted) return;
      setState(() => _outputs = outputs);
    } on PdfImageExportCancelledException {
      if (mounted) _showError(strings.cancel);
    } catch (error) {
      if (mounted) _showError('${strings.pdfToImagesError} $error');
    } finally {
      _cancellationToken = null;
      if (mounted) setState(() => _isExporting = false);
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
      appBar: AppBar(title: Text(strings.pdfToImages)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              OutlinedButton.icon(
                onPressed: _isExporting ? null : _choosePdf,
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
                initialValue: _dpi,
                decoration: InputDecoration(labelText: strings.imageDpi),
                items: [
                  for (final dpi in [72, 150, 300])
                    DropdownMenuItem(value: dpi, child: Text('$dpi DPI')),
                ],
                onChanged: _isExporting
                    ? null
                    : (value) => setState(() => _dpi = value ?? 150),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<PdfImageFormat>(
                initialValue: _format,
                decoration: InputDecoration(labelText: strings.imageFormat),
                items: [
                  DropdownMenuItem(
                    value: PdfImageFormat.png,
                    child: const Text('PNG'),
                  ),
                  DropdownMenuItem(
                    value: PdfImageFormat.jpeg,
                    child: const Text('JPEG'),
                  ),
                ],
                onChanged: _isExporting
                    ? null
                    : (value) =>
                          setState(() => _format = value ?? PdfImageFormat.png),
              ),
              const SizedBox(height: 12),
              Text(strings.imageOutputLocation),
              if (_isExporting) ...[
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
                        strings.exportProgress(_completedPages, _totalPages),
                      ),
                    ),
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
                onPressed: _isExporting ? null : _export,
                icon: const Icon(Icons.image_outlined),
                label: Text(_isExporting ? strings.exporting : strings.export),
              ),
              for (final output in _outputs)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.image_outlined),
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
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (context) => Dialog(
                          child: InteractiveViewer(child: Image.file(output)),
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
