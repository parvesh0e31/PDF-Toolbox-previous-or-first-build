import 'dart:io';

import 'package:pdfrx/pdfrx.dart';

import '../data/pdf_output_transaction.dart';

class PdfPageSelection {
  const PdfPageSelection({
    required this.pageNumber,
    this.clockwiseQuarterTurns = 0,
  });

  final int pageNumber;
  final int clockwiseQuarterTurns;
}

class PdfPageOrganizerService {
  Future<void> savePages({
    required File input,
    required File output,
    required List<PdfPageSelection> pages,
    PdfDocumentSaveCancellationToken? cancellationToken,
  }) async {
    if (pages.isEmpty) {
      throw ArgumentError('Keep or extract at least one page.');
    }
    if (input.absolute.path == output.absolute.path) {
      throw ArgumentError('Choose a new output file; the source is unchanged.');
    }

    final source = await PdfDocument.openFile(input.absolute.path);
    PdfDocument? result;
    PdfOutputTransaction? transaction;
    try {
      for (final page in pages) {
        if (page.pageNumber < 1 || page.pageNumber > source.pages.length) {
          throw RangeError.range(
            page.pageNumber,
            1,
            source.pages.length,
            'pageNumber',
          );
        }
      }

      result = await PdfDocument.createNew(sourceName: output.absolute.path);
      result.pages = [
        for (final item in pages)
          _withRotation(
            source.pages[item.pageNumber - 1],
            item.clockwiseQuarterTurns,
          ),
      ];

      transaction = await PdfOutputTransaction.begin(output);
      await result.saveTo(
        transaction.write,
        cancellationToken: cancellationToken,
      );
      await transaction.commit(
        validate: (temporary) async {
          final check = await PdfDocument.openFile(temporary.path);
          try {
            if (check.pages.length != pages.length) {
              throw const FormatException(
                'The organized PDF did not pass its page-count check.',
              );
            }
          } finally {
            await check.dispose();
          }
        },
      );
    } finally {
      await transaction?.dispose();
      await result?.dispose();
      await source.dispose();
    }
  }

  PdfPage _withRotation(PdfPage page, int quarterTurns) {
    return switch (quarterTurns % 4) {
      1 => page.rotatedCW90(),
      2 => page.rotated180(),
      3 => page.rotatedCCW90(),
      _ => page,
    };
  }
}
