import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/pdf_password_removal_service.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';
import '../viewer/pdf_viewer_page.dart';

class RemovePasswordPage extends StatefulWidget {
  const RemovePasswordPage({super.key});

  @override
  State<RemovePasswordPage> createState() => _RemovePasswordPageState();
}

class _RemovePasswordPageState extends State<RemovePasswordPage> {
  final _service = PdfPasswordRemovalService();
  File? _input;
  File? _output;
  bool _isRemoving = false;
  PdfDocumentSaveCancellationToken? _cancellationToken;
  String? _errorMessage;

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
      if (!mounted) return;
      setState(() {
        _input = File(path);
        _output = null;
        _errorMessage = null;
      });
    } catch (error) {
      if (mounted) _showError('${strings.pdfOpenError} $error');
    }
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

  Future<void> _removePassword() async {
    final strings = AppLocalizations.of(context)!;
    final input = _input;
    if (input == null) {
      _showError(strings.selectPdfFirst);
      return;
    }
    setState(() {
      _isRemoving = true;
      _output = null;
      _errorMessage = null;
    });
    final cancellationToken = PdfDocumentSaveCancellationToken();
    _cancellationToken = cancellationToken;
    try {
      final directory = await getApplicationDocumentsDirectory();
      final name = input.uri.pathSegments.last.replaceFirst(
        RegExp(r'\.pdf$', caseSensitive: false),
        '',
      );
      final output = File(
        '${directory.path}${Platform.pathSeparator}'
        '${name}_unlocked_${DateTime.now().microsecondsSinceEpoch}.pdf',
      );
      await _service.removePassword(
        input: input,
        output: output,
        passwordProvider: _requestPassword,
        cancellationToken: cancellationToken,
      );
      if (!mounted) return;
      setState(() => _output = output);
    } on PdfDocumentSaveCancelledException {
      if (mounted) _showError(strings.cancel);
    } catch (error) {
      if (mounted) {
        _showError('${strings.passwordRemovalError} $error');
      }
    } finally {
      _cancellationToken = null;
      if (mounted) setState(() => _isRemoving = false);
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
      appBar: AppBar(title: Text(strings.removePassword)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              OutlinedButton.icon(
                onPressed: _isRemoving ? null : _choosePdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(_input?.uri.pathSegments.last ?? strings.selectPdf),
              ),
              const SizedBox(height: 12),
              Text(strings.passwordRemovalHelp),
              if (_isRemoving)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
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
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _isRemoving ? null : _removePassword,
                icon: const Icon(Icons.lock_open_outlined),
                label: Text(
                  _isRemoving
                      ? strings.removingPassword
                      : strings.removePassword,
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
