import 'dart:io';

import 'package:pdfrx/pdfrx.dart';

import '../data/pdf_output_transaction.dart';

class PdfSplitService {
  Future<List<File>> split({
    required File input,
    required Directory outputDirectory,
    required List<List<int>> pageGroups,
    PdfDocumentSaveCancellationToken? cancellationToken,
  }) async {
    if (pageGroups.isEmpty || pageGroups.any((group) => group.isEmpty)) {
      throw ArgumentError('Choose at least one non-empty page range.');
    }

    final source = await PdfDocument.openFile(input.absolute.path);
    final completedOutputs = <File>[];
    try {
      for (final group in pageGroups) {
        for (final pageNumber in group) {
          if (pageNumber < 1 || pageNumber > source.pages.length) {
            throw RangeError.range(
              pageNumber,
              1,
              source.pages.length,
              'pageNumber',
            );
          }
        }
      }

      final baseName = input.uri.pathSegments.last.replaceFirst(
        RegExp(r'\.pdf$', caseSensitive: false),
        '',
      );
      final batchId = DateTime.now().microsecondsSinceEpoch;
      final outputs = <File>[];

      for (var index = 0; index < pageGroups.length; index++) {
        cancellationToken?.throwIfCancelled();
        final output = File(
          '${outputDirectory.path}${Platform.pathSeparator}'
          '${baseName}_split_${batchId}_${index + 1}.pdf',
        );
        final document = await PdfDocument.createNew(sourceName: output.path);
        PdfOutputTransaction? transaction;
        try {
          document.pages = [
            for (final pageNumber in pageGroups[index])
              source.pages[pageNumber - 1],
          ];
          transaction = await PdfOutputTransaction.begin(output);
          await document.saveTo(
            transaction.write,
            cancellationToken: cancellationToken,
          );
          await transaction.commit(
            validate: (temporary) async {
              final check = await PdfDocument.openFile(temporary.path);
              try {
                if (check.pages.length != pageGroups[index].length) {
                  throw const FormatException(
                    'The split PDF did not pass its page-count check.',
                  );
                }
              } finally {
                await check.dispose();
              }
            },
          );
          outputs.add(output);
          completedOutputs.add(output);
        } finally {
          await transaction?.dispose();
          await document.dispose();
        }
      }

      return outputs;
    } catch (_) {
      for (final output in completedOutputs.reversed) {
        if (await output.exists()) {
          await output.delete();
        }
      }
      rethrow;
    } finally {
      await source.dispose();
    }
  }
}
