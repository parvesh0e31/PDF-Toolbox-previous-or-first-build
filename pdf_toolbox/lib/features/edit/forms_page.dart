import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';

import '../../core/pdf_forms_service.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';

class FormsPage extends StatefulWidget {
  const FormsPage({super.key});

  @override
  State<FormsPage> createState() => _FormsPageState();
}

class _FormsPageState extends State<FormsPage> {
  final _service = PdfFormsService();
  final _passwordController = TextEditingController();
  final _values = <String, TextEditingController>{};
  File? _input;
  File? _output;
  List<PdfFormField> _fields = const [];
  bool _isWorking = false;
  String? _message;

  @override
  void dispose() {
    _passwordController.dispose();
    for (final controller in _values.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? get _password =>
      _passwordController.text.trim().isEmpty ? null : _passwordController.text;

  Future<void> _choosePdf() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (picked?.path == null) return;
    setState(() {
      _input = File(picked!.path!);
      _fields = const [];
      _output = null;
      _message = null;
    });
    await _inspect();
  }

  Future<void> _inspect() async {
    final input = _input;
    if (input == null) return;
    setState(() {
      _isWorking = true;
      _message = null;
    });
    try {
      final fields = await _service.inspect(input: input, password: _password);
      for (final controller in _values.values) {
        controller.dispose();
      }
      _values.clear();
      for (final field in fields) {
        final textValue = field.value is PdfTextValue
            ? (field.value as PdfTextValue).text
            : field.value is PdfChoiceValue
            ? (field.value as PdfChoiceValue).choice
            : '';
        _values[field.name] = TextEditingController(text: textValue);
      }
      if (!mounted) return;
      setState(() {
        _fields = fields;
        _message = fields.isEmpty
            ? 'No interactive AcroForm fields were found.'
            : '${fields.length} form fields found.';
      });
    } catch (error) {
      if (mounted) setState(() => _message = 'Could not inspect form: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _fillForm() async {
    final input = _input;
    if (input == null) {
      setState(() => _message = 'Choose a PDF first.');
      return;
    }
    setState(() {
      _isWorking = true;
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
        '${stem}_filled_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      final values = <PdfFormValues>[
        for (final field in _fields)
          if (field.kind == PdfFormFieldKind.textField ||
              field.kind == PdfFormFieldKind.comboBox ||
              field.kind == PdfFormFieldKind.listBox ||
              field.kind == PdfFormFieldKind.checkbox)
            PdfFormValues(
              name: field.name,
              value: field.kind == PdfFormFieldKind.checkbox
                  ? PdfFormFieldValue.checked(
                      _values[field.name]!.text == 'true',
                    )
                  : field.kind == PdfFormFieldKind.comboBox ||
                        field.kind == PdfFormFieldKind.listBox
                  ? PdfFormFieldValue.choice(_values[field.name]!.text)
                  : PdfFormFieldValue.text(_values[field.name]!.text),
            ),
      ];
      final result = await _service.fill(
        input: input,
        output: output,
        values: values,
        password: _password,
      );
      if (!mounted) return;
      setState(() {
        _output = result;
        _message = 'Completed form saved.';
      });
    } catch (error) {
      if (mounted) setState(() => _message = 'Could not fill form: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _createForm() async {
    setState(() {
      _isWorking = true;
      _output = null;
      _message = null;
    });
    try {
      final directory = await getApplicationDocumentsDirectory();
      final output = File(
        '${directory.path}${Platform.pathSeparator}'
        'new_form_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      final result = await _service.createForm(output: output);
      if (!mounted) return;
      setState(() {
        _output = result;
        _message = 'A fillable PDF form was created.';
      });
    } catch (error) {
      if (mounted) setState(() => _message = 'Could not create form: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _flattenForm() async {
    final input = _input;
    if (input == null) return;
    setState(() {
      _isWorking = true;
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
        '${stem}_flattened_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      final result = await _service.flatten(
        input: input,
        output: output,
        password: _password,
      );
      if (!mounted) return;
      setState(() {
        _output = result;
        _message = 'Interactive form fields were flattened.';
      });
    } catch (error) {
      if (mounted) setState(() => _message = 'Could not flatten form: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: const Text('PDF forms')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _isWorking ? null : _createForm,
                    icon: const Icon(Icons.add_box_outlined),
                    label: const Text('Create form'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isWorking ? null : _flattenForm,
                    icon: const Icon(Icons.layers_clear_outlined),
                    label: const Text('Flatten form'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isWorking ? null : _fillForm,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save completed form'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_fields.isEmpty)
                Text(_message ?? 'Choose a PDF to find form fields.')
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        for (final field in _fields)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: field.kind == PdfFormFieldKind.checkbox
                                ? SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(field.tooltip ?? field.name),
                                    value:
                                        field.value is PdfCheckedValue &&
                                        (field.value as PdfCheckedValue)
                                            .isChecked,
                                    onChanged: field.isReadOnly
                                        ? null
                                        : (value) {
                                            setState(() {
                                              _values[field.name] =
                                                  TextEditingController(
                                                    text: value
                                                        ? 'true'
                                                        : 'false',
                                                  );
                                            });
                                          },
                                  )
                                : TextField(
                                    controller: _values[field.name],
                                    enabled: !field.isReadOnly,
                                    decoration: InputDecoration(
                                      labelText: field.tooltip ?? field.name,
                                      helperText: field.isRequired
                                          ? 'Required'
                                          : null,
                                    ),
                                  ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (_message != null && (_fields.isEmpty || _output != null))
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_message!),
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
