import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf_toolbox/core/pdf_advanced_page_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;

  setUpAll(() async {
    pdfrxCache = await Directory.systemTemp.createTemp('pdfrx_advanced_pages_');
    Pdfrx.cacheDirectoryPath = pdfrxCache.path;
    await pdfrxFlutterInitialize();
  });

  tearDownAll(() async {
    await pdfrxCache.delete(recursive: true);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('advanced_pages_test_');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('inserts blank pages at a selected position', () async {
    final source = await _createPdf(directory, 'source.pdf');
    final output = File('${directory.path}/with_blank.pdf');

    await PdfAdvancedPageService().insertBlankPages(
      input: source,
      output: output,
      insertAtIndex: 0,
      count: 2,
    );

    final document = await PdfDocument.openFile(output.path);
    try {
      expect(document.pages, hasLength(3));
    } finally {
      await document.dispose();
    }
  });
}

Future<File> _createPdf(Directory directory, String name) async {
  final image = img.Image(width: 4, height: 4);
  final jpeg = Uint8List.fromList(img.encodeJpg(image));
  final document = await PdfDocument.createFromJpegData(
    jpeg,
    width: 72,
    height: 72,
    sourceName: name,
  );
  try {
    final output = File('${directory.path}/$name');
    await output.writeAsBytes(await document.encodePdf());
    return output;
  } finally {
    await document.dispose();
  }
}
