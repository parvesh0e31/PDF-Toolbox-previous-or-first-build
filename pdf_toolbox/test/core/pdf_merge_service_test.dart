import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf_toolbox/core/pdf_merge_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;
  late PdfMergeService service;

  setUpAll(() async {
    pdfrxCache = await Directory.systemTemp.createTemp('pdfrx_cache_');
    Pdfrx.cacheDirectoryPath = pdfrxCache.path;
    await pdfrxFlutterInitialize();
  });

  tearDownAll(() async {
    await pdfrxCache.delete(recursive: true);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pdf_toolbox_test_');
    service = PdfMergeService();
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('merges pages and leaves both input files unchanged', () async {
    final first = await _createPdf(directory, 'first.pdf');
    final second = await _createPdf(directory, 'second.pdf');
    final firstBytes = await first.readAsBytes();
    final secondBytes = await second.readAsBytes();
    final output = File('${directory.path}/merged.pdf');

    await service.merge(inputs: [first, second], output: output);

    final result = await PdfDocument.openFile(output.path);
    try {
      expect(result.pages, hasLength(2));
    } finally {
      await result.dispose();
    }
    expect(await first.readAsBytes(), firstBytes);
    expect(await second.readAsBytes(), secondBytes);
  });

  test('rejects fewer than two input files', () async {
    final output = File('${directory.path}/merged.pdf');

    await expectLater(
      service.merge(inputs: [], output: output),
      throwsArgumentError,
    );
    expect(await output.exists(), isFalse);
  });

  test('does not overwrite an existing output file', () async {
    final first = await _createPdf(directory, 'first.pdf');
    final second = await _createPdf(directory, 'second.pdf');
    final output = File('${directory.path}/existing.pdf');
    await output.writeAsString('keep this file');

    await expectLater(
      service.merge(inputs: [first, second], output: output),
      throwsA(isA<FileSystemException>()),
    );
    expect(await output.readAsString(), 'keep this file');
  });

  test('removes partial output when an input is damaged', () async {
    final first = await _createPdf(directory, 'first.pdf');
    final damaged = File('${directory.path}/damaged.pdf');
    await damaged.writeAsString('not a PDF');
    final output = File('${directory.path}/merged.pdf');

    await expectLater(
      service.merge(inputs: [first, damaged], output: output),
      throwsA(anything),
    );
    expect(await output.exists(), isFalse);
    expect(
      directory.listSync().where((entity) => entity.path.endsWith('.tmp')),
      isEmpty,
    );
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
