import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_toolbox/core/pdf_forms_service.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;

  setUpAll(() async {
    pdfrxCache = await Directory.systemTemp.createTemp('pdfrx_forms_');
    Pdfrx.cacheDirectoryPath = pdfrxCache.path;
    await pdfrxFlutterInitialize();
  });

  tearDownAll(() async {
    await pdfrxCache.delete(recursive: true);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('forms_test_');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('creates a fillable form and fills its text field', () async {
    final service = PdfFormsService();
    final created = await service.createForm(
      output: File('${directory.path}/form.pdf'),
    );

    final fields = await service.inspect(input: created);
    expect(fields.map((field) => field.name), contains('full_name'));

    final filled = await service.fill(
      input: created,
      output: File('${directory.path}/filled.pdf'),
      values: const [
        PdfFormValues(
          name: 'full_name',
          value: PdfFormFieldValue.text('Ada Lovelace'),
        ),
      ],
    );

    final filledFields = await service.inspect(input: filled);
    final nameField = filledFields.singleWhere(
      (field) => field.name == 'full_name',
    );
    expect((nameField.value as PdfTextValue).text, 'Ada Lovelace');

    final flattened = await service.flatten(
      input: filled,
      output: File('${directory.path}/flattened.pdf'),
    );
    expect(await flattened.exists(), isTrue);
  });
}
