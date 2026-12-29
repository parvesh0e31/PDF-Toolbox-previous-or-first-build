import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_toolbox/data/pdf_output_transaction.dart';

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pdf_output_test_');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('commits only after validation succeeds', () async {
    final output = File('${directory.path}/result.pdf');
    final transaction = await PdfOutputTransaction.begin(output);
    addTearDown(transaction.dispose);
    final bytes = Uint8List.fromList([1, 2, 3]);
    await transaction.write(bytes, 0);

    await transaction.commit(validate: (_) async {});

    expect(await output.readAsBytes(), bytes);
    expect(
      directory.listSync().where((entity) => entity.path.endsWith('.tmp')),
      isEmpty,
    );
  });

  test('keeps an existing destination unchanged', () async {
    final output = File('${directory.path}/result.pdf');
    await output.writeAsString('original');

    await expectLater(
      PdfOutputTransaction.begin(output),
      throwsA(isA<FileSystemException>()),
    );
    expect(await output.readAsString(), 'original');
  });

  test('removes temporary data when validation fails', () async {
    final output = File('${directory.path}/result.pdf');
    final transaction = await PdfOutputTransaction.begin(output);
    await transaction.write(Uint8List.fromList([1, 2]), 0);

    await expectLater(
      transaction.commit(
        validate: (_) async => throw const FormatException('invalid'),
      ),
      throwsFormatException,
    );
    await transaction.dispose();

    expect(await output.exists(), isFalse);
    expect(
      directory.listSync().where((entity) => entity.path.endsWith('.tmp')),
      isEmpty,
    );
  });
}
