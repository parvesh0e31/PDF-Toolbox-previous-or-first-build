import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf_toolbox/core/pdf_image_export_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;
  late File input;
  late PdfImageExportService service;

  setUpAll(() async {
    pdfrxCache = await Directory.systemTemp.createTemp('pdfrx_image_cache_');
    Pdfrx.cacheDirectoryPath = pdfrxCache.path;
    await pdfrxFlutterInitialize();
  });

  tearDownAll(() async {
    await pdfrxCache.delete(recursive: true);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pdf_to_image_test_');
    input = await _createPdf(directory);
    service = PdfImageExportService();
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('exports one PNG per page at the selected resolution', () async {
    final originalBytes = await input.readAsBytes();
    final outputs = await service.exportPages(
      input: input,
      outputDirectory: directory,
      dpi: 72,
      format: PdfImageFormat.png,
    );

    expect(outputs, hasLength(2));
    final first = img.decodeImage(await outputs[0].readAsBytes());
    final second = img.decodeImage(await outputs[1].readAsBytes());
    expect((first!.width, first.height), (72, 144));
    expect((second!.width, second.height), (144, 72));
    expect(await input.readAsBytes(), originalBytes);
  });

  test('exports JPEG when selected and cleans up if canceled', () async {
    final outputs = await service.exportPages(
      input: input,
      outputDirectory: directory,
      dpi: 72,
      format: PdfImageFormat.jpeg,
    );
    expect(outputs, hasLength(2));
    expect(outputs.every((file) => file.path.endsWith('.jpg')), isTrue);
    expect(
      outputs.every((file) => img.decodeImage(file.readAsBytesSync()) != null),
      isTrue,
    );

    for (final output in outputs) {
      await output.delete();
    }
    final token = PdfImageExportCancellationToken()..cancel();
    await expectLater(
      service.exportPages(
        input: input,
        outputDirectory: directory,
        dpi: 72,
        format: PdfImageFormat.png,
        cancellationToken: token,
      ),
      throwsA(isA<PdfImageExportCancelledException>()),
    );
    expect(
      directory.listSync().where((entity) => entity.path.contains('_page_')),
      isEmpty,
    );
  });

  test('rejects unsupported DPI values', () async {
    await expectLater(
      service.exportPages(
        input: input,
        outputDirectory: directory,
        dpi: 0,
        format: PdfImageFormat.png,
      ),
      throwsRangeError,
    );
  });
}

Future<File> _createPdf(Directory directory) async {
  final raster = img.Image(width: 4, height: 4);
  final jpeg = Uint8List.fromList(img.encodeJpg(raster));
  final sourcePages = <PdfDocument>[];
  PdfDocument? combined;
  try {
    for (final size in [(72.0, 144.0), (144.0, 72.0)]) {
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
