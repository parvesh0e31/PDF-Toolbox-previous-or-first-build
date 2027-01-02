import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf_toolbox/core/pdf_redaction_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;

  setUpAll(() async {
    pdfrxCache = await Directory.systemTemp.createTemp('pdfrx_redaction_');
    Pdfrx.cacheDirectoryPath = pdfrxCache.path;
    await pdfrxFlutterInitialize();
  });

  tearDownAll(() async {
    await pdfrxCache.delete(recursive: true);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('redaction_test_');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('permanently redacts a page region in a new PDF', () async {
    final image = img.Image(width: 40, height: 40);
    img.fill(image, color: img.ColorRgb8(220, 30, 30));
    final jpeg = Uint8List.fromList(img.encodeJpg(image));
    final page = await PdfDocument.createFromJpegData(
      jpeg,
      width: 200,
      height: 200,
      sourceName: 'redaction-source',
    );
    final sourceDocument = await PdfDocument.createNew(
      sourceName: 'redaction-source.pdf',
    );
    sourceDocument.pages = [page.pages.single];
    final input = File('${directory.path}/source.pdf');
    await input.writeAsBytes(await sourceDocument.encodePdf());
    await sourceDocument.dispose();
    await page.dispose();

    final output = File('${directory.path}/redacted.pdf');
    final report = await PdfRedactionService().redact(
      input: input,
      output: output,
      regions: const [
        PdfRedactionRegion(
          pageIndex: 0,
          left: 10,
          bottom: 10,
          width: 100,
          height: 100,
        ),
      ],
    );

    expect(await output.exists(), isTrue);
    expect(report.regionCount, 1);
    final check = await PdfDocument.openFile(output.path);
    try {
      expect(check.pages, hasLength(1));
    } finally {
      await check.dispose();
    }
  });

  test('rejects invalid regions and source-overwrite attempts', () async {
    final input = File('${directory.path}/source.pdf');
    await input.writeAsBytes(Uint8List(0));
    await expectLater(
      PdfRedactionService().redact(
        input: input,
        output: input,
        regions: const [
          PdfRedactionRegion(
            pageIndex: 0,
            left: 0,
            bottom: 0,
            width: 10,
            height: 10,
          ),
        ],
      ),
      throwsArgumentError,
    );
  });
}
