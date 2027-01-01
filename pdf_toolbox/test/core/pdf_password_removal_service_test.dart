import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf_toolbox/core/pdf_password_removal_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;
  late PdfPasswordRemovalService service;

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
    service = PdfPasswordRemovalService();
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('writes a new valid PDF and leaves the source unchanged', () async {
    final input = await _createPdf(directory);
    final original = await input.readAsBytes();
    final output = File('${directory.path}/unlocked.pdf');

    await service.removePassword(
      input: input,
      output: output,
      passwordProvider: () async => null,
    );

    final result = await PdfDocument.openFile(output.path);
    try {
      expect(result.pages, hasLength(1));
    } finally {
      await result.dispose();
    }
    expect(await input.readAsBytes(), original);
  });

  test('does not overwrite an existing output', () async {
    final input = await _createPdf(directory);
    final output = File('${directory.path}/existing.pdf');
    await output.writeAsString('keep this file');

    await expectLater(
      service.removePassword(
        input: input,
        output: output,
        passwordProvider: () async => null,
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(await output.readAsString(), 'keep this file');
  });

  test('removes partial output when the source is damaged', () async {
    final input = File('${directory.path}/damaged.pdf');
    await input.writeAsString('not a PDF');
    final output = File('${directory.path}/unlocked.pdf');

    await expectLater(
      service.removePassword(
        input: input,
        output: output,
        passwordProvider: () async => null,
      ),
      throwsA(anything),
    );
    expect(await output.exists(), isFalse);
    expect(
      directory.listSync().where((entity) => entity.path.endsWith('.tmp')),
      isEmpty,
    );
  });

  test('rejects using the source as output', () async {
    final input = await _createPdf(directory);

    await expectLater(
      service.removePassword(
        input: input,
        output: input,
        passwordProvider: () async => null,
      ),
      throwsArgumentError,
    );
  });

  test('removes AES-256 security using the document password', () async {
    final input = await _encryptedFixture(directory);
    final output = File('${directory.path}/unlocked.pdf');

    await service.removePassword(
      input: input,
      output: output,
      passwordProvider: () async => 'user-test-password',
    );

    final result = await PdfDocument.openFile(output.path);
    try {
      expect(result.pages, hasLength(1));
    } finally {
      await result.dispose();
    }
  });

  test('removes AES-256 security using the owner password', () async {
    final input = await _encryptedFixture(directory);
    final output = File('${directory.path}/unlocked-owner.pdf');

    await service.removePassword(
      input: input,
      output: output,
      passwordProvider: () async => 'owner-test-password',
    );

    final result = await PdfDocument.openFile(output.path);
    try {
      expect(result.pages, hasLength(1));
    } finally {
      await result.dispose();
    }
  });

  test('rejects a wrong password without leaving output', () async {
    final input = await _encryptedFixture(directory);
    final output = File('${directory.path}/unlocked.pdf');
    var passwordAttempts = 0;

    await expectLater(
      service.removePassword(
        input: input,
        output: output,
        passwordProvider: () async {
          passwordAttempts++;
          return passwordAttempts == 1 ? 'incorrect-password' : null;
        },
      ),
      throwsA(anything),
    );

    expect(passwordAttempts, greaterThan(1));
    expect(await output.exists(), isFalse);
    expect(
      directory.listSync().where((entity) => entity.path.endsWith('.tmp')),
      isEmpty,
    );
  });
}

Future<File> _encryptedFixture(Directory directory) async {
  final fixture = File('test/fixtures/encrypted-aes256.pdf');
  final input = File('${directory.path}/encrypted.pdf');
  await input.writeAsBytes(await fixture.readAsBytes());
  return input;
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
