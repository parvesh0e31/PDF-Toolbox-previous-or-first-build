import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/images_to_pdf_service.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';
import '../viewer/pdf_viewer_page.dart';

class ImagesToPdfPage extends StatefulWidget {
  const ImagesToPdfPage({super.key});

  @override
  State<ImagesToPdfPage> createState() => _ImagesToPdfPageState();
}

class _ImagesToPdfPageState extends State<ImagesToPdfPage> {
  final _service = ImagesToPdfService();
  final _images = <File>[];
  double _marginMillimeters = 10;
  ImagePdfPageSize _pageSize = ImagePdfPageSize.a4;
  bool _isCreating = false;
  int _completedImages = 0;
  PdfDocumentSaveCancellationToken? _cancellationToken;
  File? _output;
  String? _errorMessage;

  Future<void> _addImages() async {
    final strings = AppLocalizations.of(context)!;
    try {
      final picked = await FilePicker.pickFiles(type: FileType.image);
      if (!mounted || picked.isEmpty) return;
      final paths = picked.map((file) => file.path).whereType<String>();
      if (picked.any((file) => file.path == null)) {
        _showError(strings.filePathUnavailable);
      }
      setState(() {
        for (final path in paths) {
          if (!_images.any((file) => file.path == path)) {
            _images.add(File(path));
          }
        }
        _output = null;
        _errorMessage = null;
      });
    } catch (error) {
      if (mounted) _showError('${strings.imagesToPdfError} $error');
    }
  }

  Future<void> _createPdf() async {
    final strings = AppLocalizations.of(context)!;
    if (_images.isEmpty) {
      _showError(strings.selectImagesFirst);
      return;
    }

    setState(() {
      _isCreating = true;
      _completedImages = 0;
      _output = null;
      _errorMessage = null;
    });
    final cancellationToken = PdfDocumentSaveCancellationToken();
    _cancellationToken = cancellationToken;
    try {
      final directory = await getApplicationDocumentsDirectory();
      final output = File(
        '${directory.path}${Platform.pathSeparator}'
        'images_${DateTime.now().microsecondsSinceEpoch}.pdf',
      );
      await _service.createPdf(
        images: List<File>.of(_images),
        output: output,
        options: ImagePdfOptions(
          pageSize: _pageSize,
          marginMillimeters: _marginMillimeters,
        ),
        cancellationToken: cancellationToken,
        onProgress: (completed, _) {
          if (mounted) setState(() => _completedImages = completed);
        },
      );
      if (!mounted) return;
      setState(() => _output = output);
    } on PdfDocumentSaveCancelledException {
      if (mounted) _showError(strings.cancel);
    } catch (error) {
      if (mounted) _showError('${strings.imagesToPdfError} $error');
    } finally {
      _cancellationToken = null;
      if (mounted) setState(() => _isCreating = false);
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
      appBar: AppBar(title: Text(strings.imagesToPdf)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _isCreating ? null : _addImages,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(strings.addImages),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<ImagePdfPageSize>(
                      initialValue: _pageSize,
                      decoration: InputDecoration(labelText: strings.pageSize),
                      items: [
                        DropdownMenuItem(
                          value: ImagePdfPageSize.a4,
                          child: Text(strings.a4AutomaticOrientation),
                        ),
                        DropdownMenuItem(
                          value: ImagePdfPageSize.letter,
                          child: Text(strings.letterAutomaticOrientation),
                        ),
                        DropdownMenuItem(
                          value: ImagePdfPageSize.fitImage,
                          child: Text(strings.fitImagePageSize),
                        ),
                      ],
                      onChanged: _isCreating
                          ? null
                          : (value) => setState(
                              () => _pageSize = value ?? ImagePdfPageSize.a4,
                            ),
                    ),
                    if (_pageSize != ImagePdfPageSize.fitImage) ...[
                      const SizedBox(height: 10),
                      Text(
                        strings.marginMillimeters(_marginMillimeters.round()),
                      ),
                      Slider(
                        value: _marginMillimeters,
                        min: 0,
                        max: 25,
                        divisions: 25,
                        label: '${_marginMillimeters.round()} mm',
                        onChanged: _isCreating
                            ? null
                            : (value) =>
                                  setState(() => _marginMillimeters = value),
                      ),
                    ],
                    Text(strings.imagesToPdfHelp),
                  ],
                ),
              ),
              if (_images.isEmpty)
                Expanded(child: Center(child: Text(strings.noImagesSelected)))
              else
                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _images.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final file = _images.removeAt(oldIndex);
                        _images.insert(newIndex, file);
                        _output = null;
                      });
                    },
                    itemBuilder: (context, index) {
                      final file = _images[index];
                      return Card(
                        key: ValueKey(file.path),
                        child: ListTile(
                          leading: const Icon(Icons.image_outlined),
                          title: Text(file.uri.pathSegments.last),
                          subtitle: Text(
                            file.path,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ReorderableDragStartListener(
                                index: index,
                                child: const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Icon(Icons.drag_handle),
                                ),
                              ),
                              IconButton(
                                tooltip: strings.remove,
                                onPressed: _isCreating
                                    ? null
                                    : () => setState(() {
                                        _images.removeAt(index);
                                        _output = null;
                                      }),
                                icon: const Icon(Icons.close),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              if (_isCreating)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: LinearProgressIndicator(
                          value: _images.isEmpty
                              ? null
                              : _completedImages / _images.length,
                        ),
                      ),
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
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: _isCreating ? null : _createPdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(
                    _isCreating ? strings.creatingPdf : strings.createPdf,
                  ),
                ),
              ),
              if (_output case final output?)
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
        ),
      ),
    );
  }
}
