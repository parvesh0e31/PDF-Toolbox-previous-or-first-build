import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf_manipulator/io.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart' hide PdfDocument;
import 'package:pdf_toolbox/core/pdf_password_protection_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;
  late PdfPasswordProtectionService service;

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
    service = PdfPasswordProtectionService();
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('creates an AES-256 PDF that opens with the chosen password', () async {
    final input = await _createPdf(directory);
    final original = await input.readAsBytes();
    final output = File('${directory.path}/protected.pdf');

    await service.protect(
      input: input,
      output: output,
      password: 'test-password-123',
    );

    final pdf = Pdf();
    try {
      final info = await pdf.info(
        PdfFile(output, password: 'test-password-123'),
      );
      expect(info.pageCount, 1);
      expect(info.encryption?.algorithm, PdfEncryptionAlgorithm.aesKey256);
      await expectLater(
        pdf.info(PdfFile(output, password: 'incorrect-password')),
        throwsA(anything),
      );
    } finally {
      await pdf.dispose();
    }

    final viewerDocument = await PdfDocument.openFile(
      output.path,
      passwordProvider: () async => 'test-password-123',
    );
    try {
      expect(viewerDocument.pages, hasLength(1));
    } finally {
      await viewerDocument.dispose();
    }
    expect(await input.readAsBytes(), original);
  });

  test('does not overwrite an existing output', () async {
    final input = await _createPdf(directory);
    final output = File('${directory.path}/existing.pdf');
    await output.writeAsString('keep this file');

    await expectLater(
      service.protect(
        input: input,
        output: output,
        password: 'test-password-123',
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(await output.readAsString(), 'keep this file');
  });

  test('removes partial output when the source is damaged', () async {
    final input = File('${directory.path}/damaged.pdf');
    await input.writeAsString('not a PDF');
    final output = File('${directory.path}/protected.pdf');

    await expectLater(
      service.protect(
        input: input,
        output: output,
        password: 'test-password-123',
      ),
      throwsA(anything),
    );
    expect(await output.exists(), isFalse);
    expect(
      directory.listSync().where((entity) => entity.path.endsWith('.tmp')),
      isEmpty,
    );
  });

  test('requires a password of at least eight characters', () async {
    final input = await _createPdf(directory);

    await expectLater(
      service.protect(
        input: input,
        output: File('${directory.path}/protected.pdf'),
        password: 'short',
      ),
      throwsArgumentError,
    );
  });
}

Future<File> _createPdf(Directory directory) async {
  final image = img.Image(width: 4, height: 4);
  final jpeg = Uint8List.fromList(img.encodeJpg(image));
  final document = await PdfDocument.createFromJpegData(
    jpeg,
    width: 72,
    height: 72,
    sourceName: 'input.pdf',
  );
  try {
    final output = File('${directory.path}/input.pdf');
    await output.writeAsBytes(await document.encodePdf());
    return output;
  } finally {
    await document.dispose();
  }
}
