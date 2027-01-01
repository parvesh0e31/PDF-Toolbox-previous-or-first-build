import 'dart:io';

import 'package:pdfrx/pdfrx.dart';

import '../data/pdf_output_transaction.dart';

class PdfMergeService {
  Future<void> merge({
    required List<File> inputs,
    required File output,
    PdfDocumentSaveCancellationToken? cancellationToken,
  }) async {
    if (inputs.length < 2) {
      throw ArgumentError('Choose at least two PDF files.');
    }

    final inputPaths = inputs.map((file) => file.absolute.path).toList();
    if (inputPaths.toSet().length != inputPaths.length) {
      throw ArgumentError('The same PDF was selected more than once.');
    }

    final outputPath = output.absolute.path;
    if (inputPaths.contains(outputPath)) {
      throw ArgumentError(
        'Choose a new output file; inputs are never changed.',
      );
    }

    final sourceDocuments = <PdfDocument>[];
    PdfDocument? mergedDocument;
    PdfOutputTransaction? transaction;

    try {
      for (final input in inputs) {
        cancellationToken?.throwIfCancelled();
        if (!await input.exists()) {
          throw FileSystemException('PDF file not found.', input.path);
        }
        final document = await PdfDocument.openFile(input.absolute.path);
        sourceDocuments.add(document);
        if (document.pages.isEmpty) {
          throw FileSystemException('PDF contains no pages.', input.path);
        }
      }

      cancellationToken?.throwIfCancelled();
      mergedDocument = await PdfDocument.createNew(sourceName: outputPath);
      mergedDocument.pages = [
        for (final document in sourceDocuments) ...document.pages,
      ];

      transaction = await PdfOutputTransaction.begin(output);
      await mergedDocument.saveTo(
        transaction.write,
        cancellationToken: cancellationToken,
      );
      await transaction.commit(
        validate: (temporary) async {
          final check = await PdfDocument.openFile(temporary.path);
          try {
            final expectedPageCount = sourceDocuments.fold<int>(
              0,
              (total, document) => total + document.pages.length,
            );
            if (check.pages.length != expectedPageCount) {
              throw const FormatException(
                'The merged PDF did not pass its page-count check.',
              );
            }
          } finally {
            await check.dispose();
          }
        },
      );
    } finally {
      await transaction?.dispose();
      await mergedDocument?.dispose();
      for (final document in sourceDocuments.reversed) {
        await document.dispose();
      }
    }
  }
}
