import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_ocr_native/flutter_ocr_native.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart' hide PdfDocument;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart';

class PdfOcrPageResult {
  const PdfOcrPageResult({required this.pageNumber, required this.text});

  final int pageNumber;
  final String text;
}

class PdfOcrService {
  Future<List<PdfOcrPageResult>> recognize({required File input}) async {
    final bytes = await input.readAsBytes();
    final document = await PdfDocument.openData(bytes);
    try {
      final reader = OcrReader();
      final results = <PdfOcrPageResult>[];
      try {
        for (var index = 0; index < document.pages.length; index++) {
          final page = document.pages[index];
          final width = page.width.ceil().clamp(600, 2400);
          final height = page.height * width / page.width;
          final rendered = await page.render(
            fullWidth: width.toDouble(),
            fullHeight: height.roundToDouble(),
          );
          if (rendered == null) continue;
          try {
            final png = _renderedPixelsToPng(rendered);
            if (png == null) continue;
            final result = await reader.readFromBytes(png);
            results.add(
              PdfOcrPageResult(pageNumber: index + 1, text: result.text.trim()),
            );
          } finally {
            rendered.dispose();
          }
        }
      } finally {
        await reader.dispose();
      }
      return results;
    } finally {
      await document.dispose();
    }
  }

  Future<File> createSearchablePdf({
    required File input,
    required File output,
  }) async {
    if (await output.exists()) {
      throw FileSystemException('The output file already exists.', output.path);
    }
    final bytes = await input.readAsBytes();
    final document = await PdfDocument.openData(bytes);
    final pdf = pw.Document(version: PdfVersion.pdf_1_5, compress: true);
    final reader = OcrReader();
    try {
      for (var index = 0; index < document.pages.length; index++) {
        final page = document.pages[index];
        final width = page.width.ceil().clamp(600, 2400);
        final height = page.height * width / page.width;
        final rendered = await page.render(
          fullWidth: width.toDouble(),
          fullHeight: height.roundToDouble(),
        );
        if (rendered == null) continue;
        Uint8List? png;
        OcrResult? ocr;
        try {
          png = _renderedPixelsToPng(rendered);
          if (png != null) {
            ocr = await reader.readFromBytes(png);
          }
        } finally {
          rendered.dispose();
        }
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat(page.width, page.height),
            build: (context) {
              final widgets = <pw.Widget>[
                pw.Image(
                  pw.MemoryImage(png!),
                  width: page.width,
                  height: page.height,
                  fit: pw.BoxFit.fill,
                ),
              ];
              if (ocr != null) {
                for (final line in ocr.blocks.expand((block) => block.lines)) {
                  final left = line.boundingBox.left / width * page.width;
                  final top = line.boundingBox.top / height * page.height;
                  widgets.add(
                    pw.Positioned(
                      left: left,
                      top: top,
                      child: pw.Opacity(
                        opacity: 0,
                        child: pw.Text(
                          line.text,
                          style: const pw.TextStyle(fontSize: 1),
                        ),
                      ),
                    ),
                  );
                }
              }
              return pw.Stack(children: widgets);
            },
          ),
        );
      }
      await output.parent.create(recursive: true);
      await output.writeAsBytes(await pdf.save());
      if (!await output.exists() || await output.length() == 0) {
        throw const FormatException('The searchable OCR PDF was not created.');
      }
      return output;
    } finally {
      await reader.dispose();
      await document.dispose();
    }
  }

  Uint8List? _renderedPixelsToPng(dynamic rendered) {
    final rgba = Uint8List.fromList(rendered.pixels);
    for (var offset = 0; offset < rgba.length; offset += 4) {
      final blue = rgba[offset];
      rgba[offset] = rgba[offset + 2];
      rgba[offset + 2] = blue;
    }
    final image = img.Image.fromBytes(
      width: rendered.width,
      height: rendered.height,
      bytes: rgba.buffer,
      numChannels: 4,
    );
    return Uint8List.fromList(img.encodePng(image));
  }
}
