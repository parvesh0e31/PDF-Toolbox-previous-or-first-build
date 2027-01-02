import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf_toolbox/core/pdf_batch_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;

  setUpAll(() async {
    pdfrxCache = await Directory.systemTemp.createTemp('pdfrx_batch_');
    Pdfrx.cacheDirectoryPath = pdfrxCache.path;
    await pdfrxFlutterInitialize();
  });

  tearDownAll(() async {
    await pdfrxCache.delete(recursive: true);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('batch_test_');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('continues after each batch source and returns a result', () async {
    final source = await _createPdf(directory, 'source.pdf');
    final outputDirectory = Directory('${directory.path}/batch');
    await outputDirectory.create(recursive: true);
    final result = await PdfBatchService().runOne(
      source: source,
      outputDirectory: outputDirectory,
      operation: PdfBatchOperation.extractText,
    );

    expect(result.succeeded, isTrue);
    expect(await result.output!.exists(), isTrue);
  });

  test('reports batch progress and failed sources independently', () async {
    final missing = File('${directory.path}/missing.pdf');
    final results = await PdfBatchService().run(
      sources: [missing],
      operation: PdfBatchOperation.compress,
      outputDirectory: directory,
      onProgress: (completed, _) => expect(completed, 1),
    );
    expect(results.single.succeeded, isFalse);
    expect(results.single.error, isNotEmpty);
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
