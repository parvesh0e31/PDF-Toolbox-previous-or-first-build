import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf_manipulator/io.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart' hide PdfDocument;
import 'package:pdf_toolbox/core/pdf_edit_services.dart';
import 'package:pdf_toolbox/core/pdf_password_protection_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;
  late File input;

  setUpAll(() async {
    pdfrxCache = await Directory.systemTemp.createTemp('pdfrx_edit_cache_');
    Pdfrx.cacheDirectoryPath = pdfrxCache.path;
    await pdfrxFlutterInitialize();
  });

  tearDownAll(() async {
    await pdfrxCache.delete(recursive: true);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pdf_edit_test_');
    input = await _createPdf(directory);
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test(
    'compresses into a valid copy and leaves the source unchanged',
    () async {
      final original = await input.readAsBytes();
      final output = File('${directory.path}/compressed.pdf');

      await PdfCompressionService().compress(input: input, output: output);

      final pdf = Pdf();
      try {
        expect((await pdf.info(PdfFile(output))).pageCount, 1);
      } finally {
        await pdf.dispose();
      }
      expect(await output.length(), lessThanOrEqualTo(original.length));
      expect(await input.readAsBytes(), original);
    },
  );

  test('adds a watermark without changing the source pages', () async {
    final original = await input.readAsBytes();
    final output = File('${directory.path}/watermarked.pdf');

    await PdfWatermarkService().addTextWatermark(
      input: input,
      output: output,
      text: 'CONFIDENTIAL',
    );

    final pdf = Pdf();
    try {
      expect((await pdf.info(PdfFile(output))).pageCount, 1);
    } finally {
      await pdf.dispose();
    }
    final sourceDocument = await PdfDocument.openFile(input.path);
    final outputDocument = await PdfDocument.openFile(output.path);
    PdfImage? sourceImage;
    PdfImage? outputImage;
    try {
      sourceImage = await sourceDocument.pages.single.render(
        fullWidth: 72,
        fullHeight: 72,
        backgroundColor: 0xFFFFFFFF,
      );
      outputImage = await outputDocument.pages.single.render(
        fullWidth: 72,
        fullHeight: 72,
        backgroundColor: 0xFFFFFFFF,
      );
      expect(sourceImage, isNotNull);
      expect(outputImage, isNotNull);
      expect(outputImage!.pixels, isNot(equals(sourceImage!.pixels)));
    } finally {
      sourceImage?.dispose();
      outputImage?.dispose();
      await sourceDocument.dispose();
      await outputDocument.dispose();
    }
    expect(await input.readAsBytes(), original);
  });

  test('rejects an empty watermark before creating output', () async {
    final output = File('${directory.path}/watermarked.pdf');

    await expectLater(
      PdfWatermarkService().addTextWatermark(
        input: input,
        output: output,
        text: '  ',
      ),
      throwsArgumentError,
    );
    expect(await output.exists(), isFalse);
  });

  test('updates document metadata and preserves other pages', () async {
    final original = await input.readAsBytes();
    final output = File('${directory.path}/metadata.pdf');

    await PdfMetadataService().update(
      input: input,
      output: output,
      title: 'Annual report',
      author: 'PDF Toolbox user',
      subject: '',
      keywords: 'finance, annual',
    );

    final pdf = Pdf();
    try {
      final info = await pdf.info(PdfFile(output));
      expect(info.pageCount, 1);
      expect(info.metadata.title, 'Annual report');
      expect(info.metadata.author, 'PDF Toolbox user');
      expect(info.metadata.subject, isNull);
      expect(info.metadata.keywords, 'finance, annual');
    } finally {
      await pdf.dispose();
    }
    expect(await input.readAsBytes(), original);
  });

  test('keeps encrypted PDFs protected when creating edited copies', () async {
    const password = 'test-password-123';
    final protected = File('${directory.path}/protected.pdf');
    await PdfPasswordProtectionService().protect(
      input: input,
      output: protected,
      password: password,
    );

    final outputs = [
      File('${directory.path}/compressed-protected.pdf'),
      File('${directory.path}/watermarked-protected.pdf'),
      File('${directory.path}/metadata-protected.pdf'),
    ];
    await PdfCompressionService().compress(
      input: protected,
      output: outputs[0],
      inputPassword: password,
    );
    await PdfWatermarkService().addTextWatermark(
      input: protected,
      output: outputs[1],
      text: 'PRIVATE',
      inputPassword: password,
    );
    await PdfMetadataService().update(
      input: protected,
      output: outputs[2],
      title: 'Protected copy',
      author: '',
      subject: '',
      keywords: '',
      inputPassword: password,
    );

    final pdf = Pdf();
    try {
      for (final output in outputs) {
        final info = await pdf.info(PdfFile(output, password: password));
        expect(info.encryption?.algorithm, PdfEncryptionAlgorithm.aesKey256);
        await expectLater(
          pdf.info(PdfFile(output)),
          throwsA(isA<PdfPasswordRequired>()),
        );
      }
    } finally {
      await pdf.dispose();
    }
  });
}

Future<File> _createPdf(Directory directory) async {
  final raster = img.Image(width: 16, height: 16);
  img.fill(raster, color: img.ColorRgb8(30, 120, 200));
  final jpeg = Uint8List.fromList(img.encodeJpg(raster));
  final document = await PdfDocument.createFromJpegData(
    jpeg,
    width: 72,
    height: 72,
    sourceName: 'source.pdf',
  );
  try {
    final file = File('${directory.path}/source.pdf');
    await file.writeAsBytes(await document.encodePdf());
    return file;
  } finally {
    await document.dispose();
  }
}
