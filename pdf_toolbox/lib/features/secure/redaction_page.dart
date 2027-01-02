import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/pdf_redaction_service.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';

class RedactionPage extends StatefulWidget {
  const RedactionPage({super.key});

  @override
  State<RedactionPage> createState() => _RedactionPageState();
}

class _RedactionPageState extends State<RedactionPage> {
  final _service = PdfRedactionService();
  final _passwordController = TextEditingController();
  final _pageController = TextEditingController(text: '1');
  final _leftController = TextEditingController(text: '0');
  final _bottomController = TextEditingController(text: '0');
  final _widthController = TextEditingController(text: '100');
  final _heightController = TextEditingController(text: '100');
  final _regions = <PdfRedactionRegion>[];

  File? _input;
  File? _output;
  bool _isProcessing = false;
  String? _message;

  @override
  void dispose() {
    _passwordController.dispose();
    _pageController.dispose();
    _leftController.dispose();
    _bottomController.dispose();
    _widthController.dispose();
    _heightController.dispose();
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
      _output = null;
      _regions.clear();
      _message = null;
    });
  }

  void _addRegion() {
    final page = int.tryParse(_pageController.text);
    final left = double.tryParse(_leftController.text);
    final bottom = double.tryParse(_bottomController.text);
    final width = double.tryParse(_widthController.text);
    final height = double.tryParse(_heightController.text);
    if (page == null ||
        page < 1 ||
        left == null ||
        bottom == null ||
        width == null ||
        height == null ||
        width <= 0 ||
        height <= 0) {
      setState(() => _message = 'Enter valid page and positive region values.');
      return;
    }
    setState(() {
      _regions.add(
        PdfRedactionRegion(
          pageIndex: page - 1,
          left: left,
          bottom: bottom,
          width: width,
          height: height,
        ),
      );
      _output = null;
      _message = null;
    });
  }

  Future<void> _applyRedaction() async {
    final input = _input;
    if (input == null) {
      setState(() => _message = 'Choose a PDF first.');
      return;
    }
    if (_regions.isEmpty) {
      setState(() => _message = 'Add at least one redaction region.');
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
        RegExp(r'\.pdf$', caseSensitive: false),
        '',
      );
      final output = File(
        '${directory.path}${Platform.pathSeparator}'
        '${stem}_redacted_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      final report = await _service.redact(
        input: input,
        output: output,
        regions: List<PdfRedactionRegion>.of(_regions),
        inputPassword: _passwordController.text.trim().isEmpty
            ? null
            : _passwordController.text,
      );
      if (!mounted) return;
      setState(() {
        _output = output;
        final removed =
            report.glyphsRemoved +
            report.imagesModified +
            report.imagesRemoved +
            report.pathsPruned +
            report.xobjectsSpecialized;
        _message =
            'Permanent redaction applied. $removed content objects affected.';
      });
    } catch (error) {
      if (mounted) {
        setState(() => _message = 'Could not redact this PDF: $error');
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: const Text('Permanent redaction')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              OutlinedButton.icon(
                onPressed: _isProcessing ? null : _choosePdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(_input?.uri.pathSegments.last ?? strings.selectPdf),
              ),
              const SizedBox(height: 12),
              Text(
                'Permanent redaction removes underlying page content. '
                'Regions use PDF coordinates in points, measured from the lower-left '
                'of each page.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Existing PDF password (if needed)',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Add redaction region',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: 90,
                    child: TextField(
                      controller: _pageController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Page'),
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _leftController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Left'),
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _bottomController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Bottom'),
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _widthController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Width'),
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _heightController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Height'),
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: _isProcessing ? null : _addRegion,
                    child: const Text('Add region'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_regions.isEmpty)
                const Text('No regions added.')
              else
                Card(
                  child: Column(
                    children: [
                      for (var index = 0; index < _regions.length; index++)
                        ListTile(
                          leading: const Icon(Icons.rectangle_outlined),
                          title: Text('Page ${_regions[index].pageIndex + 1}'),
                          subtitle: Text(
                            'x=${_regions[index].left}, y=${_regions[index].bottom}, '
                            'w=${_regions[index].width}, h=${_regions[index].height}',
                          ),
                          trailing: IconButton(
                            tooltip: 'Remove',
                            onPressed: _isProcessing
                                ? null
                                : () =>
                                      setState(() => _regions.removeAt(index)),
                            icon: const Icon(Icons.close),
                          ),
                        ),
                    ],
                  ),
                ),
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
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _isProcessing ? null : _applyRedaction,
                icon: const Icon(Icons.security),
                label: Text(
                  _isProcessing ? 'Applying...' : 'Apply permanent redaction',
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
