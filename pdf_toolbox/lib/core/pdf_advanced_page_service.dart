import 'dart:io';

import 'package:pdf/pdf.dart' hide PdfDocument;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf_manipulator/io.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';
import 'package:pdfrx/pdfrx.dart' as pdfrx;

import '../data/pdf_output_transaction.dart';

class PdfAdvancedPageService {
  Future<File> insertBlankPages({
    required File input,
    required File output,
    required int insertAtIndex,
    required int count,
    String? inputPassword,
  }) async {
    if (count < 1 || count > 100) {
      throw RangeError.range(count, 1, 100, 'count');
    }
    final blank = await _createBlankPages(count);
    try {
      return await _appendAndMove(
        input: input,
        inserted: blank,
        output: output,
        insertAtIndex: insertAtIndex,
        insertedPageCount: count,
        inputPassword: inputPassword,
      );
    } finally {
      if (await blank.exists()) await blank.delete();
    }
  }

  Future<File> insertPages({
    required File input,
    required File inserted,
    required File output,
    required int insertAtIndex,
    required List<int> sourcePageIndices,
    String? inputPassword,
  }) async {
    if (sourcePageIndices.isEmpty) {
      throw ArgumentError('Choose at least one source page.');
    }
    if (inserted.absolute.path == output.absolute.path ||
        input.absolute.path == output.absolute.path) {
      throw ArgumentError('Choose a new output file.');
    }
    return _appendAndMove(
      input: input,
      inserted: inserted,
      output: output,
      insertAtIndex: insertAtIndex,
      insertedPageCount: sourcePageIndices.length,
      insertedPages: sourcePageIndices,
      inputPassword: inputPassword,
    );
  }

  Future<File> _createBlankPages(int count) async {
    final document = pw.Document(version: PdfVersion.pdf_1_5, compress: true);
    for (var index = 0; index < count; index++) {
      document.addPage(
        pw.Page(pageFormat: PdfPageFormat.a4, build: (_) => pw.SizedBox()),
      );
    }
    final directory = await Directory.systemTemp.createTemp('pdf_blank_pages_');
    final file = File('${directory.path}/blank.pdf');
    await file.writeAsBytes(await document.save());
    return file;
  }

  Future<File> _appendAndMove({
    required File input,
    required File inserted,
    required File output,
    required int insertAtIndex,
    required int insertedPageCount,
    List<int>? insertedPages,
    String? inputPassword,
  }) async {
    if (await output.exists()) {
      throw FileSystemException('The output file already exists.', output.path);
    }
    final pdf = Pdf();
    PdfOutputTransaction? transaction;
    try {
      transaction = await PdfOutputTransaction.begin(output);
      await pdf.rewrite(
        PdfFile(input, password: inputPassword),
        transaction.sink,
        (editor) async {
          await editor.appendPages(
            PdfFile(inserted),
            pages: insertedPages == null
                ? const PdfPages.all()
                : PdfPages.list(insertedPages),
          );
          final originalCount = await editor.pageCount();
          final endIndex = originalCount - insertedPageCount;
          for (var offset = 0; offset < insertedPageCount; offset++) {
            final from = endIndex + offset;
            await editor.movePage(from: from, to: insertAtIndex + offset);
          }
        },
      );
      await transaction.commit(
        validate: (temporary) async {
          final document = await pdfrx.PdfDocument.openFile(temporary.path);
          try {
            if (document.pages.length < insertedPageCount) {
              throw const FormatException(
                'The page insertion did not produce a valid PDF.',
              );
            }
          } finally {
            await document.dispose();
          }
        },
      );
      return output;
    } finally {
      await transaction?.dispose();
      await pdf.dispose();
    }
  }
}
