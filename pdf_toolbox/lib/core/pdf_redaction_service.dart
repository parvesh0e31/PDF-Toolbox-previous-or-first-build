import 'dart:io';

import 'package:pdf_manipulator/io.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';

import '../data/pdf_output_transaction.dart';

class PdfRedactionRegion {
  const PdfRedactionRegion({
    required this.pageIndex,
    required this.left,
    required this.bottom,
    required this.width,
    required this.height,
  });

  final int pageIndex;
  final double left;
  final double bottom;
  final double width;
  final double height;
}

class PdfRedactionService {
  Future<PdfRedactionReport> redact({
    required File input,
    required File output,
    required List<PdfRedactionRegion> regions,
    String? inputPassword,
  }) async {
    if (regions.isEmpty) {
      throw ArgumentError('Add at least one redaction region.');
    }
    if (input.absolute.path == output.absolute.path) {
      throw ArgumentError('Choose a new output file; the source is unchanged.');
    }
    for (final region in regions) {
      if (region.pageIndex < 0 ||
          region.left < 0 ||
          region.bottom < 0 ||
          region.width <= 0 ||
          region.height <= 0 ||
          !region.left.isFinite ||
          !region.bottom.isFinite ||
          !region.width.isFinite ||
          !region.height.isFinite) {
        throw ArgumentError('Redaction regions must have positive dimensions.');
      }
    }

    final pdf = Pdf();
    PdfOutputTransaction? transaction;
    PdfRedactionReport? report;
    try {
      transaction = await PdfOutputTransaction.begin(output);
      final source = PdfFile(input, password: inputPassword);
      await pdf.rewrite(source, transaction.sink, (editor) async {
        for (final region in regions) {
          await editor.markRedaction(region.pageIndex, [
            PdfRect(
              x: region.left,
              y: region.bottom,
              width: region.width,
              height: region.height,
            ),
          ], overlay: const PdfRedactionOverlay.fill(PdfColor.black));
        }
        report = await editor.applyRedactions();
      });
      await transaction.commit(
        validate: (temporary) async {
          final check = await pdf.info(
            PdfFile(temporary, password: inputPassword),
          );
          if (check.pageCount == 0) {
            throw const FormatException(
              'The redacted PDF did not pass its page-count check.',
            );
          }
        },
      );
      return report!;
    } finally {
      await pdf.dispose();
      await transaction?.dispose();
    }
  }
}
