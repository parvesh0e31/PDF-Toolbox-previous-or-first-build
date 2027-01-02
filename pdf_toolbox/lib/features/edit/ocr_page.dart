import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/pdf_ocr_service.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';

class OcrPage extends StatefulWidget {
  const OcrPage({super.key});

  @override
  State<OcrPage> createState() => _OcrPageState();
}

class _OcrPageState extends State<OcrPage> {
  final _service = PdfOcrService();
  File? _input;
  File? _textOutput;
  File? _searchableOutput;
  List<PdfOcrPageResult> _pages = const [];
  bool _isWorking = false;
  String? _message;

  Future<void> _choosePdf() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (picked?.path == null) return;
    setState(() {
      _input = File(picked!.path!);
      _pages = const [];
      _textOutput = null;
      _searchableOutput = null;
      _message = null;
    });
  }

  Future<void> _runOcr({required bool searchable}) async {
    final input = _input;
    if (input == null) {
      setState(() => _message = 'Choose a PDF first.');
      return;
    }
    setState(() {
      _isWorking = true;
      _message = null;
      _textOutput = null;
      _searchableOutput = null;
    });
    try {
      final directory = await getApplicationDocumentsDirectory();
      final stem = input.uri.pathSegments.last.replaceFirst(
        RegExp(r'\.pdf$', caseSensitive: false),
        '',
      );
      if (searchable) {
        final output = File(
          '${directory.path}${Platform.pathSeparator}'
          '${stem}_searchable_${DateTime.now().millisecondsSinceEpoch}.pdf',
        );
        final result = await _service.createSearchablePdf(
          input: input,
          output: output,
        );
        if (!mounted) return;
        setState(() {
          _searchableOutput = result;
          _message =
              'A raster PDF with invisible searchable OCR text was created.';
        });
      } else {
        final pages = await _service.recognize(input: input);
        final text = [
          for (final page in pages) 'PAGE ${page.pageNumber}\n${page.text}',
        ].join('\n\n');
        final output = File(
          '${directory.path}${Platform.pathSeparator}'
          '${stem}_ocr_${DateTime.now().millisecondsSinceEpoch}.txt',
        );
        await output.writeAsString(text);
        if (!mounted) return;
        setState(() {
          _pages = pages;
          _textOutput = output;
          _message = '${pages.length} PDF pages processed.';
        });
      }
    } catch (error) {
      if (mounted) setState(() => _message = 'Could not run OCR: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: const Text('OCR & searchable PDF')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              OutlinedButton.icon(
                onPressed: _isWorking ? null : _choosePdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(_input?.uri.pathSegments.last ?? strings.selectPdf),
              ),
              const SizedBox(height: 12),
              Text(
                'OCR runs fully on-device. Linux text recognition requires '
                'Tesseract and the native OCR package; PDF rendering is '
                'handled through the app PDF engine.',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _isWorking
                        ? null
                        : () => _runOcr(searchable: false),
                    icon: const Icon(Icons.text_fields),
                    label: Text(
                      _isWorking ? 'Processing...' : 'Extract OCR text',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isWorking
                        ? null
                        : () => _runOcr(searchable: true),
                    icon: const Icon(Icons.manage_search),
                    label: const Text('Create searchable PDF'),
                  ),
                ],
              ),
              if (_isWorking)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: LinearProgressIndicator(),
                ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_message!),
                ),
              if (_textOutput != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text(_textOutput!.uri.pathSegments.last),
                    subtitle: SaveOutputButton(file: _textOutput!),
                  ),
                ),
              if (_searchableOutput != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.find_in_page_outlined),
                    title: Text(_searchableOutput!.uri.pathSegments.last),
                    subtitle: SaveOutputButton(file: _searchableOutput!),
                  ),
                ),
              if (_pages.isNotEmpty)
                Card(
                  child: ExpansionTile(
                    initiallyExpanded: true,
                    title: const Text('Recognized text preview'),
                    children: [
                      for (final page in _pages)
                        ListTile(
                          title: Text('Page ${page.pageNumber}'),
                          subtitle: Text(
                            page.text.isEmpty
                                ? 'No text recognized.'
                                : page.text,
                          ),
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
