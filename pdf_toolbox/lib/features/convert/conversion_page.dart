import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';

import '../../core/pdf_conversion_service.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';

enum ConversionDirection { pdfToOffice, officeToPdf }

class ConversionPage extends StatefulWidget {
  const ConversionPage({required this.direction, super.key});

  final ConversionDirection direction;

  @override
  State<ConversionPage> createState() => _ConversionPageState();
}

class _ConversionPageState extends State<ConversionPage> {
  final _service = PdfConversionService();
  File? _input;
  File? _output;
  PdfOfficeFormat _format = PdfOfficeFormat.docx;
  PdfExtractionFormat _textFormat = PdfExtractionFormat.layout;
  String? _message;
  bool _isProcessing = false;

  Future<void> _chooseInput() async {
    final extensions = widget.direction == ConversionDirection.pdfToOffice
        ? const ['pdf']
        : const ['docx', 'xlsx', 'pptx'];
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: extensions,
    );
    if (picked?.path == null) return;
    setState(() {
      _input = File(picked!.path!);
      _output = null;
      _message = null;
    });
  }

  Future<void> _convert() async {
    final input = _input;
    if (input == null) {
      setState(() => _message = 'Choose a source document first.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _output = null;
      _message = null;
    });
    try {
      final directory = await getApplicationDocumentsDirectory();
      final stem = input.uri.pathSegments.last.replaceFirst(
        RegExp(r'\.[^.]+$'),
        '',
      );
      final output = switch (widget.direction) {
        ConversionDirection.pdfToOffice => File(
          '${directory.path}${Platform.pathSeparator}'
          '$stem.${_format.wire}',
        ),
        ConversionDirection.officeToPdf => File(
          '${directory.path}${Platform.pathSeparator}'
          '$stem.pdf',
        ),
      };
      if (await output.exists()) {
        await output.delete();
      }
      final result = widget.direction == ConversionDirection.pdfToOffice
          ? await _service.toOffice(
              input: input,
              output: output,
              format: _format,
            )
          : await _service.fromOffice(
              input: input,
              output: output,
              format: _format,
            );
      if (!mounted) return;
      setState(() {
        _output = result;
        _message = 'Conversion completed.';
      });
    } catch (error) {
      if (mounted) {
        setState(() => _message = 'Could not convert: $error');
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _extract() async {
    final input = _input;
    if (input == null) return;
    setState(() {
      _isProcessing = true;
      _message = null;
      _output = null;
    });
    try {
      final text = await _service.extractText(
        input: input,
        format: _textFormat,
      );
      final directory = await getApplicationDocumentsDirectory();
      final stem = input.uri.pathSegments.last.replaceFirst(
        RegExp(r'\.pdf$', caseSensitive: false),
        '',
      );
      final extension = switch (_textFormat) {
        PdfExtractionFormat.markdown => 'md',
        PdfExtractionFormat.html => 'html',
        _ => 'txt',
      };
      final output = File(
        '${directory.path}${Platform.pathSeparator}'
        '$stem.$extension',
      );
      if (await output.exists()) await output.delete();
      await output.writeAsString(text);
      if (!mounted) return;
      setState(() {
        _output = output;
        _message = 'Text extraction completed.';
      });
    } catch (error) {
      if (mounted) setState(() => _message = 'Could not extract: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final isPdfToOffice = widget.direction == ConversionDirection.pdfToOffice;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isPdfToOffice ? 'Convert PDF to Office' : 'Convert Office to PDF',
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              OutlinedButton.icon(
                onPressed: _isProcessing ? null : _chooseInput,
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(_input?.uri.pathSegments.last ?? strings.selectPdf),
              ),
              const SizedBox(height: 16),
              if (isPdfToOffice) ...[
                DropdownButtonFormField<PdfOfficeFormat>(
                  initialValue: _format,
                  decoration: const InputDecoration(labelText: 'Output format'),
                  items: const [
                    DropdownMenuItem(
                      value: PdfOfficeFormat.docx,
                      child: Text('Microsoft Word (.docx)'),
                    ),
                    DropdownMenuItem(
                      value: PdfOfficeFormat.xlsx,
                      child: Text('Microsoft Excel (.xlsx)'),
                    ),
                    DropdownMenuItem(
                      value: PdfOfficeFormat.pptx,
                      child: Text('Microsoft PowerPoint (.pptx)'),
                    ),
                  ],
                  onChanged: _isProcessing
                      ? null
                      : (value) => setState(
                          () => _format = value ?? PdfOfficeFormat.docx,
                        ),
                ),
              ] else
                DropdownButtonFormField<PdfOfficeFormat>(
                  initialValue: _format,
                  decoration: const InputDecoration(labelText: 'Source format'),
                  items: const [
                    DropdownMenuItem(
                      value: PdfOfficeFormat.docx,
                      child: Text('Microsoft Word (.docx)'),
                    ),
                    DropdownMenuItem(
                      value: PdfOfficeFormat.xlsx,
                      child: Text('Microsoft Excel (.xlsx)'),
                    ),
                    DropdownMenuItem(
                      value: PdfOfficeFormat.pptx,
                      child: Text('Microsoft PowerPoint (.pptx)'),
                    ),
                  ],
                  onChanged: _isProcessing
                      ? null
                      : (value) => setState(
                          () => _format = value ?? PdfOfficeFormat.docx,
                        ),
                ),
              const SizedBox(height: 12),
              Text(
                'Conversions preserve as much layout and content as the native engine supports. '
                'Complex formatting may require manual review.',
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _isProcessing ? null : _convert,
                icon: const Icon(Icons.sync),
                label: Text(_isProcessing ? 'Converting...' : 'Convert'),
              ),
              if (isPdfToOffice) ...[
                const Divider(height: 32),
                DropdownButtonFormField<PdfExtractionFormat>(
                  initialValue: _textFormat,
                  decoration: const InputDecoration(
                    labelText: 'Text export format',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: PdfExtractionFormat.layout,
                      child: Text('Plain text, layout'),
                    ),
                    DropdownMenuItem(
                      value: PdfExtractionFormat.markdown,
                      child: Text('Markdown'),
                    ),
                    DropdownMenuItem(
                      value: PdfExtractionFormat.html,
                      child: Text('HTML'),
                    ),
                  ],
                  onChanged: _isProcessing
                      ? null
                      : (value) => setState(
                          () =>
                              _textFormat = value ?? PdfExtractionFormat.layout,
                        ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _isProcessing ? null : _extract,
                  icon: const Icon(Icons.text_snippet_outlined),
                  label: const Text('Export text'),
                ),
              ],
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _message!,
                    style: TextStyle(
                      color: _output == null
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              if (_output != null) ...[
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.check_circle_outline),
                    title: Text(_output!.uri.pathSegments.last),
                    subtitle: SaveOutputButton(file: _output!),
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
