import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf_toolbox/core/pdf_page_organizer_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;
  late File input;
  late PdfPageOrganizerService service;

  setUpAll(() async {
    pdfrxCache = await Directory.systemTemp.createTemp('pdfrx_pages_cache_');
    Pdfrx.cacheDirectoryPath = pdfrxCache.path;
    await pdfrxFlutterInitialize();
  });

  tearDownAll(() async {
    await pdfrxCache.delete(recursive: true);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pdf_pages_test_');
    input = await _createPdf(directory);
    service = PdfPageOrganizerService();
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test(
    'extracts, reorders, and rotates selected pages without changing input',
    () async {
      final originalBytes = await input.readAsBytes();
      final output = File('${directory.path}/organized.pdf');

      await service.savePages(
        input: input,
        output: output,
        pages: const [
          PdfPageSelection(pageNumber: 3, clockwiseQuarterTurns: 1),
          PdfPageSelection(pageNumber: 1),
        ],
      );

      final result = await PdfDocument.openFile(output.path);
      try {
        expect(result.pages, hasLength(2));
        expect(result.pages[0].width, closeTo(144, 1));
        expect(result.pages[0].height, closeTo(72, 1));
        expect(result.pages[1].width, closeTo(72, 1));
        expect(result.pages[1].height, closeTo(72, 1));
      } finally {
        await result.dispose();
      }
      expect(await input.readAsBytes(), originalBytes);
    },
  );

  test('rejects invalid page numbers without creating an output', () async {
    final output = File('${directory.path}/organized.pdf');
    await expectLater(
      service.savePages(
        input: input,
        output: output,
        pages: const [PdfPageSelection(pageNumber: 4)],
      ),
      throwsRangeError,
    );
    expect(await output.exists(), isFalse);
    expect(
      directory.listSync().where((entry) => entry.path.endsWith('.tmp')),
      isEmpty,
    );
  });

  test('does not replace an existing source or output', () async {
    final originalBytes = await input.readAsBytes();
    await expectLater(
      service.savePages(
        input: input,
        output: input,
        pages: const [PdfPageSelection(pageNumber: 1)],
      ),
      throwsArgumentError,
    );
    expect(await input.readAsBytes(), originalBytes);
  });
}

Future<File> _createPdf(Directory directory) async {
  final raster = img.Image(width: 4, height: 4);
  final jpeg = Uint8List.fromList(img.encodeJpg(raster));
  final sourcePages = <PdfDocument>[];
  PdfDocument? combined;
  try {
    for (final size in [(72.0, 72.0), (144.0, 72.0), (72.0, 144.0)]) {
      sourcePages.add(
        await PdfDocument.createFromJpegData(
          jpeg,
          width: size.$1,
          height: size.$2,
          sourceName: 'page_${sourcePages.length}.pdf',
        ),
      );
    }
    combined = await PdfDocument.createNew(sourceName: 'source.pdf');
    combined.pages = [for (final document in sourcePages) ...document.pages];
    final file = File('${directory.path}/source.pdf');
    await file.writeAsBytes(await combined.encodePdf());
    return file;
  } finally {
    await combined?.dispose();
    for (final document in sourcePages.reversed) {
      await document.dispose();
    }
  }
}
