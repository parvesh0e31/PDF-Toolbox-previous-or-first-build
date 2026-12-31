import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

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

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return TextButton.icon(
      onPressed: _isSaving ? null : _saveCopy,
      icon: _isSaving
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.save_alt_outlined),
      label: Text(_isSaving ? strings.savingCopy : strings.saveCopy),
    );
  }
}
