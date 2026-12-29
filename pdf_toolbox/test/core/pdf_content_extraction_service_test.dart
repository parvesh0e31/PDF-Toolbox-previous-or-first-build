import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf_toolbox/core/pdf_content_extraction_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;
  late File input;
  late PdfContentExtractionService service;

  setUpAll(() async {
    pdfrxCache = await Directory.systemTemp.createTemp('pdfrx_extract_cache_');
    Pdfrx.cacheDirectoryPath = pdfrxCache.path;
    await pdfrxFlutterInitialize();
  });

  tearDownAll(() async {
    await pdfrxCache.delete(recursive: true);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pdf_extract_test_');
    input = await _createPdf(directory);
    service = PdfContentExtractionService();
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('writes page-separated text without changing the source', () async {
    final original = await input.readAsBytes();
    final progress = <(int, int)>[];
    final textFile = await service.extractText(
      input: input,
      outputDirectory: directory,
      onProgress: (done, total) => progress.add((done, total)),
    );
    final text = await textFile.readAsString();
    expect(text, contains('--- Page 1 ---'));
    expect(text, contains('--- Page 2 ---'));
    expect(progress, [(1, 2), (2, 2)]);
    expect(await input.readAsBytes(), original);
  });

  test('extracts valid PNGs for embedded images', () async {
    final outputs = await service.extractImages(
      input: input,
      outputDirectory: directory,
    );
    expect(outputs, isNotEmpty);
    for (final output in outputs) {
      expect(img.decodePng(await output.readAsBytes()), isNotNull);
    }
  });

  test('cancels without leaving partial images', () async {
    var shouldCancel = false;
    await expectLater(
      service.extractImages(
        input: input,
        outputDirectory: directory,
        isCancelRequested: () => shouldCancel,
        onProgress: (done, _) {
          if (done == 1) shouldCancel = true;
        },
      ),
      throwsA(isA<PdfContentExtractionCancelledException>()),
    );
    expect(
      directory.listSync().where((entity) => entity.path.endsWith('.png')),
      isEmpty,
    );
  });
}

Future<File> _createPdf(Directory directory) async {
  final raster = img.Image(width: 8, height: 8);
  img.fill(raster, color: img.ColorRgb8(30, 120, 200));
  final jpeg = Uint8List.fromList(img.encodeJpg(raster));
  final imagePage = await PdfDocument.createFromJpegData(
    jpeg,
    width: 72,
    height: 72,
    sourceName: 'image.pdf',
  );
  PdfDocument? document;
  try {
    document = await PdfDocument.createNew(sourceName: 'source.pdf');
    document.pages = [...imagePage.pages, ...imagePage.pages];
    final file = File('${directory.path}/source.pdf');
    await file.writeAsBytes(await document.encodePdf());
    return file;
  } finally {
    await document?.dispose();
    await imagePage.dispose();
  }
}
