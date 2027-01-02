import 'dart:io';

import 'package:pdf_manipulator/io.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';

class PdfConversionService {
  Future<File> toOffice({
    required File input,
    required File output,
    required PdfOfficeFormat format,
  }) async {
    if (!await input.exists()) {
      throw FileSystemException('PDF file not found.', input.path);
    }
    final pdf = Pdf();
    try {
      if (await output.exists()) {
        throw FileSystemException(
          'The output file already exists.',
          output.path,
        );
      }
      await output.parent.create(recursive: true);
      final sink = await FileSink.open(output);
      try {
        await pdf.convertToOffice(PdfFile(input), sink, format: format);
      } finally {
        await sink.close();
      }
      if (!await output.exists() || await output.length() == 0) {
        throw const FormatException('The Office conversion produced no file.');
      }
      return output;
    } finally {
      await pdf.dispose();
    }
  }

  Future<File> fromOffice({
    required File input,
    required File output,
    required PdfOfficeFormat format,
  }) async {
    if (!await input.exists()) {
      throw FileSystemException('Source document not found.', input.path);
    }
    if (await output.exists()) {
      throw FileSystemException('The output file already exists.', output.path);
    }
    final pdf = Pdf();
    try {
      await output.parent.create(recursive: true);
      final sink = await FileSink.open(output);
      try {
        await pdf.convertFromOffice(
          MemorySource(await input.readAsBytes()),
          sink,
          format: format,
        );
      } finally {
        await sink.close();
      }
      if (!await output.exists() || await output.length() == 0) {
        throw const FormatException('The PDF conversion produced no file.');
      }
      return output;
    } finally {
      await pdf.dispose();
    }
  }

  Future<String> extractText({
    required File input,
    PdfExtractionFormat format = PdfExtractionFormat.layout,
  }) async {
    final pdf = Pdf();
    try {
      final sink = MemorySink();
      await pdf.readOnce(PdfFile(input)).extractText(sink, format: format);
      return sink.takeString();
    } finally {
      await pdf.dispose();
    }
  }
}
