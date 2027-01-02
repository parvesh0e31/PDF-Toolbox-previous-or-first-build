import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';

import '../../core/pdf_inspection_service.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';

class DocumentInspectionPage extends StatefulWidget {
  const DocumentInspectionPage({super.key});

  @override
  State<DocumentInspectionPage> createState() => _DocumentInspectionPageState();
}

class _DocumentInspectionPageState extends State<DocumentInspectionPage> {
  final _service = PdfInspectionService();
  final _passwordController = TextEditingController();
  File? _input;
  PdfDocumentInfo? _info;
  PdfDocumentKind? _kind;
  List<PdfSignatureInfo> _signatures = const [];
  bool _signaturesValid = false;
  PdfValidationReport? _pdfA;
  PdfValidationReport? _pdfUa;
  File? _pdfAOutput;
  bool _isWorking = false;
  String? _message;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _choosePdf() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (picked?.path == null) return;
    setState(() {
      _input = File(picked!.path!);
      _info = null;
      _kind = null;
      _signatures = const [];
      _signaturesValid = false;
      _pdfA = null;
      _pdfUa = null;
      _pdfAOutput = null;
      _message = null;
    });
  }

  String? get _password =>
      _passwordController.text.trim().isEmpty ? null : _passwordController.text;

  Future<void> _inspect() async {
    final input = _input;
    if (input == null) {
      setState(() => _message = 'Choose a PDF first.');
      return;
    }
    setState(() {
      _isWorking = true;
      _message = null;
    });
    try {
      final info = await _service.inspect(input: input, password: _password);
      final kind = await _service.classify(input: input, password: _password);
      final signatures = await _service.signatures(
        input: input,
        password: _password,
      );
      final signaturesValid = await _service.verifySignatures(
        input: input,
        password: _password,
      );
      final pdfA = await _service.validatePdfA(
        input: input,
        level: PdfALevel.a2,
        password: _password,
      );
      final pdfUa = await _service.validatePdfUa(
        input: input,
        level: PdfUaLevel.ua1,
        password: _password,
      );
      if (!mounted) return;
      setState(() {
        _info = info;
        _kind = kind;
        _signatures = signatures;
        _signaturesValid = signaturesValid;
        _pdfA = pdfA;
        _pdfUa = pdfUa;
        _message = 'Document inspection completed.';
      });
    } catch (error) {
      if (mounted) setState(() => _message = 'Could not inspect: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _convertPdfA() async {
    final input = _input;
    if (input == null) return;
    setState(() {
      _isWorking = true;
      _pdfAOutput = null;
      _message = null;
    });
    try {
      final directory = await getApplicationDocumentsDirectory();
      final stem = input.uri.pathSegments.last.replaceFirst(
        RegExp(r'\.pdf$', caseSensitive: false),
        '',
      );
      var output = File(
        '${directory.path}${Platform.pathSeparator}'
        '${stem}_pdfa.pdf',
      );
      if (await output.exists()) {
        await output.delete();
      }
      output = await _service.convertToPdfA(
        input: input,
        output: output,
        level: PdfALevel.a2,
        password: _password,
      );
      if (!mounted) return;
      setState(() {
        _pdfAOutput = output;
        _message = 'PDF/A-2b conversion completed.';
      });
    } catch (error) {
      if (mounted) {
        setState(() => _message = 'Could not convert to PDF/A: $error');
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: const Text('Document security & PDF/A')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              OutlinedButton.icon(
                onPressed: _isWorking ? null : _choosePdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(_input?.uri.pathSegments.last ?? strings.selectPdf),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'PDF password (if needed)',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _isWorking ? null : _inspect,
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(_isWorking ? 'Inspecting...' : 'Inspect document'),
              ),
              if (_info != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Document properties',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text('Pages: ${_info!.pageCount}'),
                        Text('PDF version: ${_info!.version}'),
                        Text('Tagged: ${_info!.isTagged ? 'Yes' : 'No'}'),
                        Text('Content kind: ${_kind?.wire ?? 'Unknown'}'),
                        Text(
                          'Encryption: ${_info!.encryption?.algorithm.wire ?? 'None'}',
                        ),
                        if (_info!.metadata.title != null)
                          Text('Title: ${_info!.metadata.title}'),
                      ],
                    ),
                  ),
                ),
              ],
              if (_signatures.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Digital signatures',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          _signaturesValid
                              ? 'Cryptographic verification passed.'
                              : 'Signature verification failed or document changed.',
                        ),
                        for (final signature in _signatures)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              signature.isValid
                                  ? Icons.verified_outlined
                                  : Icons.warning_outlined,
                            ),
                            title: Text(
                              signature.signerName ?? 'Unknown signer',
                            ),
                            subtitle: Text(
                              'Whole document: ${signature.coversWholeDocument ? 'Yes' : 'No'}'
                              '${signature.reason == null ? '' : '\nReason: ${signature.reason}'}',
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              if (_pdfA != null || _pdfUa != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Standards validation',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (_pdfA != null)
                          Text(
                            'PDF/A-2b: ${_pdfA!.isCompliant ? 'Compliant' : 'Not compliant'} '
                            '(${_pdfA!.errorCount} errors, ${_pdfA!.warningCount} warnings)',
                          ),
                        if (_pdfUa != null)
                          Text(
                            'PDF/UA-1: ${_pdfUa!.isCompliant ? 'Compliant' : 'Not compliant'} '
                            '(${_pdfUa!.errorCount} errors, ${_pdfUa!.warningCount} warnings)',
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              if (_info != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _isWorking ? null : _convertPdfA,
                  icon: const Icon(Icons.architecture_outlined),
                  label: const Text('Create PDF/A-2b copy'),
                ),
              ],
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_message!),
                ),
              if (_pdfAOutput != null) ...[
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.check_circle_outline),
                    title: Text(_pdfAOutput!.uri.pathSegments.last),
                    subtitle: SaveOutputButton(file: _pdfAOutput!),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
