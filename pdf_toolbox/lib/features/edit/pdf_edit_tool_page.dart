import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/pdf_edit_services.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';

enum PdfEditTool { compress, watermark, metadata }

class PdfEditToolPage extends StatefulWidget {
  const PdfEditToolPage({required this.tool, super.key});

  final PdfEditTool tool;

  @override
  State<PdfEditToolPage> createState() => _PdfEditToolPageState();
}

class _PdfEditToolPageState extends State<PdfEditToolPage> {
  final _compression = PdfCompressionService();
  final _watermark = PdfWatermarkService();
  final _metadata = PdfMetadataService();
  final _passwordController = TextEditingController();
  final _watermarkController = TextEditingController();
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _subjectController = TextEditingController();
  final _keywordsController = TextEditingController();

  File? _input;
  File? _output;
  PdfCompressionPreset _preset = PdfCompressionPreset.lossless;
  double _opacity = 0.3;
  bool _isProcessing = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    _watermarkController.dispose();
    _titleController.dispose();
    _authorController.dispose();
    _subjectController.dispose();
    _keywordsController.dispose();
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
        _passwordController.clear();
        _watermarkController.clear();
        _titleController.clear();
        _authorController.clear();
        _subjectController.clear();
        _keywordsController.clear();
      });
    } catch (error) {
      if (mounted) _showError('${strings.pdfEditError} $error');
    }
  }

  Future<void> _process() async {
    final strings = AppLocalizations.of(context)!;
    final input = _input;
    if (input == null) {
      _showError(strings.selectPdfFirst);
      return;
    }
    if (widget.tool == PdfEditTool.watermark &&
        _watermarkController.text.trim().isEmpty) {
      _showError(strings.watermarkTextRequired);
      return;
    }

    setState(() {
      _isProcessing = true;
      _output = null;
      _errorMessage = null;
    });
    try {
      final directory = await getApplicationDocumentsDirectory();
      final output = await _newOutputFile(directory, input);
      final password = _passwordController.text.isEmpty
          ? null
          : _passwordController.text;
      switch (widget.tool) {
        case PdfEditTool.compress:
          await _compression.compress(
            input: input,
            output: output,
            preset: _preset,
            inputPassword: password,
          );
          break;
        case PdfEditTool.watermark:
          await _watermark.addTextWatermark(
            input: input,
            output: output,
            text: _watermarkController.text,
            opacity: _opacity,
            inputPassword: password,
          );
          break;
        case PdfEditTool.metadata:
          await _metadata.update(
            input: input,
            output: output,
            title: _titleController.text,
            author: _authorController.text,
            subject: _subjectController.text,
            keywords: _keywordsController.text,
            inputPassword: password,
          );
          break;
      }
      if (mounted) setState(() => _output = output);
    } catch (error) {
      if (mounted) _showError('${strings.pdfEditError} $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<File> _newOutputFile(Directory directory, File input) async {
    final stem = input.uri.pathSegments.last.replaceFirst(
      RegExp(r'\.pdf$', caseSensitive: false),
      '',
    );
    final suffix = switch (widget.tool) {
      PdfEditTool.compress => 'compressed',
      PdfEditTool.watermark => 'watermarked',
      PdfEditTool.metadata => 'metadata',
    };
    var candidate = File(
      '${directory.path}/$stem-$suffix-${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    while (await candidate.exists()) {
      candidate = File(
        '${directory.path}/$stem-$suffix-${DateTime.now().microsecondsSinceEpoch}.pdf',
      );
    }
    return candidate;
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _errorMessage = message);
  }

  String _title(AppLocalizations strings) => switch (widget.tool) {
    PdfEditTool.compress => strings.compressPdf,
    PdfEditTool.watermark => strings.addWatermark,
    PdfEditTool.metadata => strings.editMetadata,
  };

  IconData _icon() => switch (widget.tool) {
    PdfEditTool.compress => Icons.compress,
    PdfEditTool.watermark => Icons.branding_watermark_outlined,
    PdfEditTool.metadata => Icons.description_outlined,
  };

  Widget _buildOptions(AppLocalizations strings) => switch (widget.tool) {
    PdfEditTool.compress => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<PdfCompressionPreset>(
          initialValue: _preset,
          decoration: InputDecoration(labelText: strings.compressionPreset),
          items: [
            DropdownMenuItem(
              value: PdfCompressionPreset.lossless,
              child: Text(strings.compressionLossless),
            ),
            DropdownMenuItem(
              value: PdfCompressionPreset.ebook,
              child: Text(strings.compressionEbook),
            ),
            DropdownMenuItem(
              value: PdfCompressionPreset.screen,
              child: Text(strings.compressionScreen),
            ),
            DropdownMenuItem(
              value: PdfCompressionPreset.print,
              child: Text(strings.compressionPrint),
            ),
          ],
          onChanged: _isProcessing
              ? null
              : (value) => setState(
                  () => _preset = value ?? PdfCompressionPreset.lossless,
                ),
        ),
        const SizedBox(height: 10),
        Text(strings.compressionHelp),
      ],
    ),
    PdfEditTool.watermark => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _watermarkController,
          enabled: !_isProcessing,
          maxLength: 120,
          decoration: InputDecoration(
            labelText: strings.watermarkText,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Text(strings.watermarkOpacity(_opacity.toStringAsFixed(1))),
        Slider(
          value: _opacity,
          min: 0.1,
          max: 0.8,
          divisions: 7,
          label: _opacity.toStringAsFixed(1),
          onChanged: _isProcessing
              ? null
              : (value) => setState(() => _opacity = value),
        ),
        Text(strings.watermarkHelp),
      ],
    ),
    PdfEditTool.metadata => Column(
      children: [
        for (final field in [
          (_titleController, strings.metadataTitle),
          (_authorController, strings.metadataAuthor),
          (_subjectController, strings.metadataSubject),
          (_keywordsController, strings.metadataKeywords),
        ]) ...[
          TextField(
            controller: field.$1,
            enabled: !_isProcessing,
            decoration: InputDecoration(
              labelText: field.$2,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: Text(strings.metadataHelp),
        ),
      ],
    ),
  };

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(_title(strings))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              OutlinedButton.icon(
                onPressed: _isProcessing ? null : _choosePdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(_input?.uri.pathSegments.last ?? strings.selectPdf),
              ),
              const SizedBox(height: 16),
              _buildOptions(strings),
              const SizedBox(height: 20),
              TextField(
                controller: _passwordController,
                enabled: !_isProcessing,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: strings.existingPasswordOptional,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _isProcessing ? null : _process,
                icon: _isProcessing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(_icon()),
                label: Text(
                  _isProcessing ? strings.processingPdf : _title(strings),
                ),
              ),
              if (_isProcessing) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (_output case final output?) ...[
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.check_circle_outline),
                    title: Text(output.uri.pathSegments.last),
                    subtitle: Text(strings.pdfOutputInAppFolder),
                    trailing: SaveOutputButton(file: output),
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
