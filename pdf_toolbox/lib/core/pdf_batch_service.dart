import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf_manipulator/io.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';

import 'pdf_edit_services.dart';
import 'pdf_password_protection_service.dart';

enum PdfBatchOperation { compress, watermark, protect, extractText }

class PdfBatchResult {
  const PdfBatchResult({required this.source, this.output, this.error});

  final File source;
  final File? output;
  final String? error;
  bool get succeeded => output != null && error == null;
}

class PdfBatchService {
  Future<PdfBatchResult> runOne({
    required File source,
    required Directory outputDirectory,
    required PdfBatchOperation operation,
    String watermarkText = 'CONFIDENTIAL',
    String password = '',
  }) async {
    final stem = source.uri.pathSegments.last.replaceFirst(
      RegExp(r'\.pdf$', caseSensitive: false),
      '',
    );
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    try {
      switch (operation) {
        case PdfBatchOperation.compress:
          final output = File(
            '${outputDirectory.path}${Platform.pathSeparator}'
            '${stem}_compressed_$timestamp.pdf',
          );
          await PdfCompressionService().compress(input: source, output: output);
          return PdfBatchResult(source: source, output: output);
        case PdfBatchOperation.watermark:
          final output = File(
            '${outputDirectory.path}${Platform.pathSeparator}'
            '${stem}_watermarked_$timestamp.pdf',
          );
          await PdfWatermarkService().addTextWatermark(
            input: source,
            output: output,
            text: watermarkText,
          );
          return PdfBatchResult(source: source, output: output);
        case PdfBatchOperation.protect:
          if (password.length < 8) {
            throw ArgumentError('Passwords must be at least 8 characters.');
          }
          final output = File(
            '${outputDirectory.path}${Platform.pathSeparator}'
            '${stem}_protected_$timestamp.pdf',
          );
          await PdfPasswordProtectionService().protect(
            input: source,
            output: output,
            password: password,
          );
          return PdfBatchResult(source: source, output: output);
        case PdfBatchOperation.extractText:
          final output = File(
            '${outputDirectory.path}${Platform.pathSeparator}'
            '${stem}_text_$timestamp.txt',
          );
          final pdf = Pdf();
          try {
            final sink = MemorySink();
            await pdf
                .readOnce(PdfFile(source))
                .extractText(sink, format: PdfExtractionFormat.layout);
            await output.writeAsString(sink.takeString());
          } finally {
            await pdf.dispose();
          }
          return PdfBatchResult(source: source, output: output);
      }
    } catch (error) {
      return PdfBatchResult(source: source, error: error.toString());
    }
  }

  Future<List<PdfBatchResult>> run({
    required List<File> sources,
    required PdfBatchOperation operation,
    String watermarkText = 'CONFIDENTIAL',
    String password = '',
    Directory? outputDirectory,
    void Function(int completed, int total)? onProgress,
  }) async {
    final directory =
        outputDirectory ?? await getApplicationDocumentsDirectory();
    final batchDirectory =
        outputDirectory ??
        Directory(
          '${directory.path}${Platform.pathSeparator}'
          'batch_${DateTime.now().microsecondsSinceEpoch}',
        );
    await batchDirectory.create(recursive: true);
    final results = <PdfBatchResult>[];
    for (var index = 0; index < sources.length; index++) {
      results.add(
        await runOne(
          source: sources[index],
          outputDirectory: batchDirectory,
          operation: operation,
          watermarkText: watermarkText,
          password: password,
        ),
      );
      onProgress?.call(index + 1, sources.length);
    }
    return results;
  }
}
