import 'dart:io';

import 'package:pdf_manipulator/io.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';

import '../data/pdf_output_transaction.dart';

enum PdfCompressionPreset {
  lossless,
  screen,
  ebook,
  print;

  PdfImagePolicy get imagePolicy => switch (this) {
    PdfCompressionPreset.lossless => PdfImagePolicy.lossless,
    PdfCompressionPreset.screen => PdfImagePolicy.screen,
    PdfCompressionPreset.ebook => PdfImagePolicy.ebook,
    PdfCompressionPreset.print => PdfImagePolicy.print,
  };
}

typedef _PdfTransform = Future<void> Function(
  Pdf pdf,
  PdfFile source,
  DataSink output,
);
typedef _PdfValidator = Future<void> Function(
  Pdf pdf,
  PdfFile source,
  File temporary,
);

Future<void> _writePdfCopy({
  required File input,
  required File output,
  required String? inputPassword,
  required _PdfTransform transform,
  required _PdfValidator validate,
}) async {
  if (input.absolute.path == output.absolute.path) {
    throw ArgumentError(
      'Choose a new output file; the source is never changed.',
    );
  }

  final pdf = Pdf();
  PdfOutputTransaction? transaction;
  try {
    transaction = await PdfOutputTransaction.begin(output);
    final source = PdfFile(input, password: inputPassword);
    final sink = transaction.sink;
    try {
      await transform(pdf, source, sink);
    } finally {
      await sink.close();
    }

    await transaction.commit(
      validate: (temporary) => validate(pdf, source, temporary),
    );
  } finally {
    try {
      await pdf.dispose();
    } finally {
      await transaction?.dispose();
    }
  }
}

Future<void> _validatePageCount(Pdf pdf, PdfFile source, File temporary) async {
  final originalInfo = await pdf.info(source);
  final outputInfo = await pdf.info(
    PdfFile(temporary, password: source.password),
  );
  if (originalInfo.pageCount == 0 ||
      outputInfo.pageCount != originalInfo.pageCount) {
    throw const FormatException(
      'The generated PDF did not preserve the source pages.',
    );
  }
}

class PdfCompressionService {
  Future<void> compress({
    required File input,
    required File output,
    PdfCompressionPreset preset = PdfCompressionPreset.lossless,
    String? inputPassword,
  }) => _writePdfCopy(
    input: input,
    output: output,
    inputPassword: inputPassword,
    transform: (pdf, source, sink) =>
        pdf.compress(source, sink, images: preset.imagePolicy),
    validate: _validatePageCount,
  );
}

class PdfWatermarkService {
  Future<void> addTextWatermark({
    required File input,
    required File output,
    required String text,
    double opacity = 0.3,
    String? inputPassword,
  }) async {
    final watermark = text.trim();
    if (watermark.isEmpty) {
      throw ArgumentError.value(text, 'text', 'must not be empty.');
    }
    if (!opacity.isFinite || opacity < 0 || opacity > 1) {
      throw ArgumentError.value(opacity, 'opacity', 'must be between 0 and 1.');
    }

    await _writePdfCopy(
      input: input,
      output: output,
      inputPassword: inputPassword,
      transform: (pdf, source, sink) => pdf
          .editOnce(source, sink)
          .addWatermark(watermark, style: PdfWatermarkStyle(opacity: opacity)),
      validate: _validatePageCount,
    );
  }
}

class PdfMetadataService {
  Future<void> update({
    required File input,
    required File output,
    required String title,
    required String author,
    required String subject,
    required String keywords,
    String? inputPassword,
  }) => _writePdfCopy(
    input: input,
    output: output,
    inputPassword: inputPassword,
    transform: (pdf, source, sink) async {
      final current = (await pdf.info(source)).metadata;
      await pdf
          .editOnce(source, sink)
          .setMetadata(
            PdfMetadata(
              title: _meaningful(title),
              author: _meaningful(author),
              subject: _meaningful(subject),
              keywords: _meaningful(keywords),
              creator: current.creator,
              producer: current.producer,
              creationDate: current.creationDate,
              modificationDate: DateTime.now(),
            ),
          );
    },
    validate: (pdf, source, temporary) async {
      await _validatePageCount(pdf, source, temporary);
      final metadata = (await pdf.info(
        PdfFile(temporary, password: source.password),
      )).metadata;
      if (metadata.title != _meaningful(title) ||
          metadata.author != _meaningful(author) ||
          metadata.subject != _meaningful(subject) ||
          metadata.keywords != _meaningful(keywords)) {
        throw const FormatException(
          'The generated PDF metadata did not match the requested values.',
        );
      }
    },
  );

  String? _meaningful(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
