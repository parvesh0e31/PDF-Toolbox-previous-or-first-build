import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/pdf_merge_service.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';
import '../viewer/pdf_viewer_page.dart';

class MergePage extends StatefulWidget {
  const MergePage({super.key});

  @override
  State<MergePage> createState() => _MergePageState();
}

class _MergePageState extends State<MergePage> {
  final _files = <File>[];
  final _service = PdfMergeService();
  PdfDocumentSaveCancellationToken? _cancellationToken;
  File? _mergedFile;
  bool _isMerging = false;
  String? _errorMessage;

  Future<void> _addFiles() async {
    final strings = AppLocalizations.of(context)!;
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (!mounted) return;
      final paths = picked.map((file) => file.path).whereType<String>();
      final unavailable = picked.any((file) => file.path == null);
      if (unavailable) {
        _showError(AppLocalizations.of(context)!.filePathUnavailable);
      }
      setState(() {
        for (final path in paths) {
          if (!_files.any((file) => file.path == path)) {
            _files.add(File(path));
          }
        }
        _errorMessage = null;
      });
    } catch (error) {
      _showError('${strings.mergeError} $error');
    }
  }

  Future<void> _merge() async {
    final strings = AppLocalizations.of(context)!;
    if (_files.length < 2) {
      _showError(strings.selectAtLeastTwo);
      return;
    }

    setState(() {
      _isMerging = true;
      _errorMessage = null;
      _mergedFile = null;
    });
    final cancellationToken = PdfDocumentSaveCancellationToken();
    _cancellationToken = cancellationToken;

    try {
      final directory = await getApplicationDocumentsDirectory();
      final output = File(
        '${directory.path}${Platform.pathSeparator}'
        'merged_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      await _service.merge(
        inputs: List<File>.of(_files),
        output: output,
        cancellationToken: cancellationToken,
      );
      if (!mounted) return;
      setState(() => _mergedFile = output);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${strings.mergedSuccessfully}: ${output.path}'),
        ),
      );
    } on PdfDocumentSaveCancelledException {
      if (mounted) {
        setState(() => _errorMessage = strings.cancel);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = '${strings.mergeError} $error');
      }
    } finally {
      _cancellationToken = null;
      if (mounted) {
        setState(() => _isMerging = false);
      }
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
      appBar: AppBar(title: Text(strings.mergePdfs)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isMerging ? null : _addFiles,
                        icon: const Icon(Icons.add),
                        label: Text(strings.addPdfs),
                      ),
                    ),
                  ],
                ),
              ),
              if (_files.isEmpty)
                Expanded(child: Center(child: Text(strings.noPdfsSelected)))
              else
                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _files.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final file = _files.removeAt(oldIndex);
                        _files.insert(newIndex, file);
                      });
                    },
                    itemBuilder: (context, index) {
                      final file = _files[index];
                      return Card(
                        key: ValueKey(file.path),
                        child: ListTile(
                          leading: const Icon(Icons.picture_as_pdf_outlined),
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
                                onPressed: _isMerging
                                    ? null
                                    : () => setState(
                                        () => _files.removeAt(index),
                                      ),
                                icon: const Icon(Icons.close),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              if (_isMerging)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Expanded(child: LinearProgressIndicator()),
                      const SizedBox(width: 12),
                      TextButton(
                        onPressed: _cancellationToken?.cancel,
                        child: Text(strings.cancel),
                      ),
                    ],
                  ),
                ),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _isMerging ? null : _merge,
                        icon: const Icon(Icons.call_merge),
                        label: Text(
                          _isMerging ? strings.merging : strings.merge,
                        ),
                      ),
                    ),
                    if (_mergedFile != null) ...[
                      const SizedBox(width: 12),
                      SaveOutputButton(file: _mergedFile!),
                      IconButton.filledTonal(
                        tooltip: strings.open,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PdfViewerPage(file: _mergedFile!),
                          ),
                        ),
                        icon: const Icon(Icons.open_in_new),
                      ),
                    ],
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
