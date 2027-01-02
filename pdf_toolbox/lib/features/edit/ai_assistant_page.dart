import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/pdf_ai_service.dart';
import '../../core/pdf_conversion_service.dart';
import '../../l10n/app_localizations.dart';

class AiAssistantPage extends StatefulWidget {
  const AiAssistantPage({super.key});

  @override
  State<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends State<AiAssistantPage> {
  final _endpointController = TextEditingController(
    text: 'http://localhost:11434/v1/chat/completions',
  );
  final _modelController = TextEditingController(text: 'llama3.2');
  final _apiKeyController = TextEditingController();
  final _questionController = TextEditingController();
  final _conversion = PdfConversionService();
  final _ai = PdfAiService();
  File? _input;
  String _documentText = '';
  String _answer = '';
  bool _consent = false;
  bool _isWorking = false;

  @override
  void dispose() {
    _endpointController.dispose();
    _modelController.dispose();
    _apiKeyController.dispose();
    _questionController.dispose();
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
      _documentText = '';
      _answer = '';
    });
  }

  Future<void> _ask() async {
    final input = _input;
    if (input == null) {
      setState(() => _answer = 'Choose a PDF first.');
      return;
    }
    if (!_consent) {
      setState(
        () => _answer = 'AI upload consent is required before document text leaves this device.',
      );
      return;
    }
    final question = _questionController.text.trim();
    if (question.isEmpty) {
      setState(() => _answer = 'Enter a question.');
      return;
    }
    final endpoint = Uri.tryParse(_endpointController.text.trim());
    if (endpoint == null || !endpoint.hasScheme) {
      setState(() => _answer = 'Enter a valid OpenAI-compatible endpoint URL.');
      return;
    }
    setState(() {
      _isWorking = true;
      _answer = '';
    });
    try {
      if (_documentText.isEmpty) {
        _documentText = await _conversion.extractText(input: input);
      }
      final answer = await _ai.chat(
        endpoint: endpoint,
        apiKey: _apiKeyController.text,
        model: _modelController.text.trim().isEmpty
            ? 'llama3.2'
            : _modelController.text.trim(),
        documentText: _documentText,
        question: question,
      );
      if (!mounted) return;
      setState(() => _answer = answer);
    } catch (error) {
      if (mounted) setState(() => _answer = 'Could not query AI: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: const Text('AI assistant')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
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
                controller: _endpointController,
                decoration: const InputDecoration(
                  labelText: 'OpenAI-compatible chat endpoint',
                  helperText: 'Local endpoint examples keep document data on this device.',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _modelController,
                decoration: const InputDecoration(labelText: 'Model'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _apiKeyController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'API key (optional, never shown or saved)',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('I consent to sending extracted PDF text'),
                subtitle: const Text(
                  'The selected document text is sent only when this is enabled.',
                ),
                value: _consent,
                onChanged: _isWorking
                    ? null
                    : (value) => setState(() => _consent = value),
              ),
              TextField(
                controller: _questionController,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Question',
                  hintText: 'Summarize this PDF, find dates, totals, names...',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _isWorking ? null : _ask,
                icon: const Icon(Icons.psychology_outlined),
                label: Text(_isWorking ? 'Thinking...' : 'Ask'),
              ),
              if (_isWorking)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: LinearProgressIndicator(),
                ),
              if (_answer.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(_answer),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
