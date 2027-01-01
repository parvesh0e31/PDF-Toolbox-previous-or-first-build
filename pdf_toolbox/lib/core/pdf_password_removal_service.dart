import 'dart:io';

import 'package:pdfrx/pdfrx.dart';

import '../data/pdf_output_transaction.dart';

class PdfPasswordRemovalService {
  Future<void> removePassword({
    required File input,
    required File output,
    required PdfPasswordProvider passwordProvider,
    PdfDocumentSaveCancellationToken? cancellationToken,
  }) async {
    if (input.absolute.path == output.absolute.path) {
      throw ArgumentError(
        'Choose a new output file; the source is never changed.',
      );
    }

    PdfDocument? document;
    PdfOutputTransaction? transaction;
    try {
      document = await PdfDocument.openFile(
        input.absolute.path,
        passwordProvider: passwordProvider,
      );
      if (document.pages.isEmpty) {
        throw const FormatException('The PDF contains no pages.');
      }

      transaction = await PdfOutputTransaction.begin(output);
      await document.saveTo(
        transaction.write,
        removeSecurity: true,
        cancellationToken: cancellationToken,
      );
      await transaction.commit(
        validate: (temporary) async {
          final check = await PdfDocument.openFile(temporary.path);
          try {
            if (check.pages.length != document!.pages.length) {
              throw const FormatException(
                'The password-free PDF did not pass its page-count check.',
              );
            }
          } finally {
            await check.dispose();
          }
        },
      );
    } finally {
      await transaction?.dispose();
      await document?.dispose();
    }
  }
}
