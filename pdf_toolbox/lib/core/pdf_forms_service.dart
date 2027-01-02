import 'dart:io';

import 'package:pdf_manipulator/io.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';

class PdfFormValues {
  const PdfFormValues({required this.name, required this.value});

  final String name;
  final PdfFormFieldValue value;
}

class PdfFormsService {
  Future<List<PdfFormField>> inspect({
    required File input,
    String? password,
  }) async {
    final pdf = Pdf();
    try {
      final document = await pdf.open(PdfFile(input, password: password));
      try {
        return await document.formFields();
      } finally {
        await document.dispose();
      }
    } finally {
      await pdf.dispose();
    }
  }

  Future<File> fill({
    required File input,
    required File output,
    required List<PdfFormValues> values,
    String? password,
  }) async {
    if (await output.exists()) {
      throw FileSystemException('The output file already exists.', output.path);
    }
    final pdf = Pdf();
    try {
      await output.parent.create(recursive: true);
      final sink = await FileSink.open(output);
      try {
        await pdf.rewrite(PdfFile(input, password: password), sink, (
          editor,
        ) async {
          for (final item in values) {
            await editor.field(item.name).setValue(item.value);
          }
        });
      } finally {
        await sink.close();
      }
      if (!await output.exists() || await output.length() == 0) {
        throw const FormatException('The filled form PDF was not created.');
      }
      return output;
    } finally {
      await pdf.dispose();
    }
  }

  Future<File> exportData({
    required File input,
    required File output,
    PdfFormDataFormat format = PdfFormDataFormat.xfdf,
    String? password,
  }) async {
    if (await output.exists()) {
      throw FileSystemException('The output file already exists.', output.path);
    }
    final pdf = Pdf();
    try {
      await output.parent.create(recursive: true);
      final sink = await FileSink.open(output);
      try {
        await pdf
            .readOnce(PdfFile(input, password: password))
            .exportFormData(sink, format: format);
      } finally {
        await sink.close();
      }
      return output;
    } finally {
      await pdf.dispose();
    }
  }

  Future<File> flatten({
    required File input,
    required File output,
    String? password,
  }) async {
    if (await output.exists()) {
      throw FileSystemException('The output file already exists.', output.path);
    }
    final pdf = Pdf();
    try {
      await output.parent.create(recursive: true);
      final sink = await FileSink.open(output);
      try {
        await pdf.rewrite(PdfFile(input, password: password), sink, (
          editor,
        ) async {
          await editor.flattenForms();
        });
      } finally {
        await sink.close();
      }
      return output;
    } finally {
      await pdf.dispose();
    }
  }

  Future<File> createForm({required File output}) async {
    if (await output.exists()) {
      throw FileSystemException('The output file already exists.', output.path);
    }
    final pdf = Pdf();
    try {
      await output.parent.create(recursive: true);
      final sink = await FileSink.open(output);
      try {
        await pdf.buildTo(sink, (builder) async {
          final page = await builder.addPage(const PdfPageSize.a4());
          await page.textField(
            'full_name',
            const PdfRect(x: 72, y: 700, width: 320, height: 28),
            value: '',
          );
          await page.text('Full name');
          await page.checkbox(
            'accept_terms',
            const PdfRect(x: 72, y: 650, width: 16, height: 16),
          );
          await page.comboBox(
            'document_type',
            const PdfRect(x: 72, y: 600, width: 240, height: 28),
            const ['Passport', 'Invoice', 'Contract', 'Other'],
            selected: 'Passport',
          );
          await page.signatureField(
            'signature',
            const PdfRect(x: 72, y: 520, width: 260, height: 60),
          );
        });
      } finally {
        await sink.close();
      }
      return output;
    } finally {
      await pdf.dispose();
    }
  }
}
