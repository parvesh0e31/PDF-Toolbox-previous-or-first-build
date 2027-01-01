import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf_toolbox/core/pdf_split_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;
  late File input;
  late PdfSplitService service;

  setUpAll(() async {
    pdfrxCache = await Directory.systemTemp.createTemp('pdfrx_split_cache_');
    Pdfrx.cacheDirectoryPath = pdfrxCache.path;
    await pdfrxFlutterInitialize();
  });

  tearDownAll(() async {
    await pdfrxCache.delete(recursive: true);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pdf_split_test_');
    input = await _createMultiPagePdf(directory, 4);
    service = PdfSplitService();
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('writes separate validated PDFs for requested page groups', () async {
    final inputBytes = await input.readAsBytes();
    final outputs = await service.split(
      input: input,
      outputDirectory: directory,
      pageGroups: [
        [1],
        [2, 3],
        [4],
      ],
    );

    expect(outputs, hasLength(3));
    for (var index = 0; index < outputs.length; index++) {
      final document = await PdfDocument.openFile(outputs[index].path);
      try {
        expect(document.pages, hasLength(index == 1 ? 2 : 1));
      } finally {
        await document.dispose();
      }
    }
    expect(await input.readAsBytes(), inputBytes);
  });

  test('rejects page numbers outside the source document', () async {
    await expectLater(
      service.split(
        input: input,
        outputDirectory: directory,
        pageGroups: [
          [5],
        ],
      ),
      throwsRangeError,
    );
    expect(
      directory.listSync().where(
        (entity) => RegExp(
          r'_split_\d+_\d+\.pdf$',
          caseSensitive: false,
        ).hasMatch(entity.path),
      ),
      isEmpty,
    );
  });
}

Future<File> _createMultiPagePdf(Directory directory, int pageCount) async {
  final image = img.Image(width: 4, height: 4);
  final jpeg = Uint8List.fromList(img.encodeJpg(image));
  final sourcePages = <PdfDocument>[];
  PdfDocument? combined;
  try {
    for (var index = 0; index < pageCount; index++) {
      sourcePages.add(
        await PdfDocument.createFromJpegData(
          jpeg,
          width: 72,
          height: 72,
          sourceName: 'page_$index.pdf',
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
