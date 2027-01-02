import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/pdf_batch_service.dart';
import '../shared/save_output_button.dart';

class BatchPage extends StatefulWidget {
  const BatchPage({super.key});

  @override
  State<BatchPage> createState() => _BatchPageState();
}

class _BatchPageState extends State<BatchPage> {
  final _service = PdfBatchService();
  final _watermarkController = TextEditingController(text: 'CONFIDENTIAL');
  final _passwordController = TextEditingController();
  final _files = <File>[];
  final _results = <PdfBatchResult>[];
  PdfBatchOperation _operation = PdfBatchOperation.compress;
  bool _isWorking = false;
  int _completed = 0;
  String? _message;

  @override
  void dispose() {
    _watermarkController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _addFiles() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (picked.isEmpty) return;
    setState(() {
      for (final file in picked) {
        if (file.path != null &&
            !_files.any((existing) => existing.path == file.path)) {
          _files.add(File(file.path!));
        }
      }
      _results.clear();
      _message = null;
    });
  }

  Future<void> _runBatch() async {
    if (_files.isEmpty) {
      setState(() => _message = 'Choose at least one PDF.');
      return;
    }
    if (_operation == PdfBatchOperation.protect &&
        _passwordController.text.length < 8) {
      setState(
        () => _message = 'Protection passwords must be at least 8 characters.',
      );
      return;
    }
    setState(() {
      _isWorking = true;
      _completed = 0;
      _results.clear();
      _message = null;
    });
    try {
      final results = await _service.run(
        sources: List<File>.of(_files),
        operation: _operation,
        watermarkText: _watermarkController.text,
        password: _passwordController.text,
        onProgress: (completed, _) {
          if (mounted) setState(() => _completed = completed);
        },
      );
      if (!mounted) return;
      final successes = results.where((result) => result.succeeded).length;
      setState(() {
        _results
          ..clear()
          ..addAll(results);
        _message =
            '$successes of ${results.length} documents completed successfully.';
      });
    } catch (error) {
      if (mounted) setState(() => _message = 'Batch processing failed: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Batch PDF processing')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              OutlinedButton.icon(
                onPressed: _isWorking ? null : _addFiles,
                icon: const Icon(Icons.playlist_add),
                label: const Text('Add PDF files'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<PdfBatchOperation>(
                initialValue: _operation,
                decoration: const InputDecoration(labelText: 'Batch operation'),
                items: const [
                  DropdownMenuItem(
                    value: PdfBatchOperation.compress,
                    child: Text('Compress PDFs'),
                  ),
                  DropdownMenuItem(
                    value: PdfBatchOperation.watermark,
                    child: Text('Add text watermark'),
                  ),
                  DropdownMenuItem(
                    value: PdfBatchOperation.protect,
                    child: Text('Protect PDFs'),
                  ),
                  DropdownMenuItem(
                    value: PdfBatchOperation.extractText,
                    child: Text('Extract selectable text'),
                  ),
                ],
                onChanged: _isWorking
                    ? null
                    : (value) => setState(
                        () => _operation = value ?? PdfBatchOperation.compress,
                      ),
              ),
              if (_operation == PdfBatchOperation.watermark) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _watermarkController,
                  decoration: const InputDecoration(
                    labelText: 'Watermark text',
                  ),
                ),
              ],
              if (_operation == PdfBatchOperation.protect) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Opening password (at least 8 characters)',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (_files.isEmpty)
                const Text('No PDF files selected.')
              else
                Card(
                  child: Column(
                    children: [
                      for (var index = 0; index < _files.length; index++)
                        ListTile(
                          leading: const Icon(Icons.picture_as_pdf_outlined),
                          title: Text(
                            _files[index].uri.pathSegments.last,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: IconButton(
                            tooltip: 'Remove',
                            onPressed: _isWorking
                                ? null
                                : () {
                                    setState(() {
                                      _files.removeAt(index);
                                      _results.clear();
                                    });
                                  },
                            icon: const Icon(Icons.close),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _isWorking ? null : _runBatch,
                icon: const Icon(Icons.play_arrow),
                label: Text(_isWorking ? 'Processing...' : 'Run batch'),
              ),
              if (_isWorking)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: LinearProgressIndicator(
                    value: _files.isEmpty ? null : _completed / _files.length,
                  ),
                ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_message!),
                ),
              if (_results.isNotEmpty)
                Card(
                  child: Column(
                    children: [
                      for (final result in _results)
                        ListTile(
                          leading: Icon(
                            result.succeeded
                                ? Icons.check_circle_outline
                                : Icons.error_outline,
                          ),
                          title: Text(result.source.uri.pathSegments.last),
                          subtitle: result.succeeded
                              ? Text(result.output!.uri.pathSegments.last)
                              : Text(result.error ?? 'Unknown error'),
                          trailing: result.succeeded
                              ? SaveOutputButton(file: result.output!)
                              : null,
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
}
