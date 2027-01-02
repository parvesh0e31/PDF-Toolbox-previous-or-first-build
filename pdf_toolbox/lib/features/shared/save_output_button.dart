import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/output_file_copy_service.dart';
import '../../l10n/app_localizations.dart';

class SaveOutputButton extends StatefulWidget {
  const SaveOutputButton({required this.file, super.key});

  final File file;

  @override
  State<SaveOutputButton> createState() => _SaveOutputButtonState();
}

class _SaveOutputButtonState extends State<SaveOutputButton> {
  final _copyService = OutputFileCopyService();
  bool _isSaving = false;

  Future<void> _saveCopy() async {
    final strings = AppLocalizations.of(context)!;
    setState(() => _isSaving = true);
    try {
      if (Platform.isAndroid) {
        if (!FilePicker.supportsSaveFileFromStream) {
          throw UnsupportedError(
            'Streaming file saves are not available on this Android device.',
          );
        }
        final fileName = widget.file.uri.pathSegments.last;
        final location = await FilePicker.saveFileFromStream(
          fileName: fileName,
          mimeType: _mimeTypeFor(widget.file),
          dialogTitle: strings.saveCopy,
          data: widget.file.openRead().map(Uint8List.fromList),
        );
        if (location == null) return;
        _showMessage(strings.outputSavedTo(fileName));
        return;
      }

      final location = await getSaveLocation(
        suggestedName: widget.file.uri.pathSegments.last,
      );
      if (location == null) return;

      final destination = await _copyService.saveCopy(
        source: widget.file,
        destinationPath: location.path,
      );
      if (destination.absolute.path == widget.file.absolute.path) {
        _showMessage(strings.outputAlreadyAtLocation);
        return;
      }

      _showMessage(strings.outputSavedTo(destination.path));
    } catch (error) {
      _showMessage('${strings.outputSaveError} $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _mimeTypeFor(File file) {
    final path = file.path.toLowerCase();
    if (path.endsWith('.pdf')) return 'application/pdf';
    if (path.endsWith('.png')) return 'image/png';
    if (path.endsWith('.jpg') || path.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    if (path.endsWith('.txt')) return 'text/plain';
    return 'application/octet-stream';
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _share() async {
    await SharePlus.instance.share(
      ShareParams(
        text: widget.file.uri.pathSegments.last,
        files: [XFile(widget.file.path, mimeType: _mimeTypeFor(widget.file))],
      ),
    );
  }

  Future<void> _print() async {
    if (!widget.file.path.toLowerCase().endsWith('.pdf')) {
      _showMessage('Printing is available for PDF files.');
      return;
    }
    await Printing.layoutPdf(
      onLayout: (_) async => widget.file.readAsBytes(),
      name: widget.file.uri.pathSegments.last,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Wrap(
      children: [
        TextButton.icon(
          onPressed: _isSaving ? null : _saveCopy,
          icon: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_alt_outlined),
          label: Text(_isSaving ? strings.savingCopy : strings.saveCopy),
        ),
        IconButton(
          tooltip: 'Share',
          onPressed: _share,
          icon: const Icon(Icons.share_outlined),
        ),
        if (widget.file.path.toLowerCase().endsWith('.pdf'))
          IconButton(
            tooltip: 'Print',
            onPressed: _print,
            icon: const Icon(Icons.print_outlined),
          ),
      ],
    );
  }
}
