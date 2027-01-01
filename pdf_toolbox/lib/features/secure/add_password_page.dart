import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/pdf_password_protection_service.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';
import '../viewer/pdf_viewer_page.dart';

class AddPasswordPage extends StatefulWidget {
  const AddPasswordPage({super.key});

  @override
  State<AddPasswordPage> createState() => _AddPasswordPageState();
}

class _AddPasswordPageState extends State<AddPasswordPage> {
  final _service = PdfPasswordProtectionService();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _sourcePasswordController = TextEditingController();
  File? _input;
  File? _output;
  bool _isProtecting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _sourcePasswordController.dispose();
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

  Future<void> _protectPdf() async {
    final strings = AppLocalizations.of(context)!;
    final input = _input;
    final password = _passwordController.text;
    if (input == null) {
      _showError(strings.selectPdfFirst);
      return;
    }
    if (password.length < 8) {
      _showError(strings.passwordMinimumLength);
      return;
    }
    if (password != _confirmPasswordController.text) {
      _showError(strings.passwordsDoNotMatch);
      return;
    }

    setState(() {
      _isProtecting = true;
      _output = null;
      _errorMessage = null;
    });
    try {
      final directory = await getApplicationDocumentsDirectory();
      final name = input.uri.pathSegments.last.replaceFirst(
        RegExp(r'\.pdf$', caseSensitive: false),
        '',
      );
      final output = File(
        '${directory.path}${Platform.pathSeparator}'
        '${name}_protected_${DateTime.now().microsecondsSinceEpoch}.pdf',
      );
      await _service.protect(
        input: input,
        output: output,
        password: password,
        inputPassword: _sourcePasswordController.text.isEmpty
            ? null
            : _sourcePasswordController.text,
      );
      if (!mounted) return;
      setState(() => _output = output);
    } catch (error) {
      if (mounted) _showError('${strings.passwordProtectionError} $error');
    } finally {
      if (mounted) setState(() => _isProtecting = false);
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
      appBar: AppBar(title: Text(strings.addPassword)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              OutlinedButton.icon(
                onPressed: _isProtecting ? null : _choosePdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(_input?.uri.pathSegments.last ?? strings.selectPdf),
              ),
              const SizedBox(height: 12),
              Text(strings.passwordProtectionHelp),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                enabled: !_isProtecting,
                obscureText: true,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: strings.newPassword),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _confirmPasswordController,
                enabled: !_isProtecting,
                obscureText: true,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: strings.confirmNewPassword,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _sourcePasswordController,
                enabled: !_isProtecting,
                obscureText: true,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: strings.existingPasswordOptional,
                ),
              ),
              if (_isProtecting) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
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
                onPressed: _isProtecting ? null : _protectPdf,
                icon: const Icon(Icons.lock_outline),
                label: Text(
                  _isProtecting ? strings.protectingPdf : strings.addPassword,
                ),
              ),
              if (_output case final output?)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.verified_user_outlined),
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
