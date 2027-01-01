import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_toolbox/data/output_file_copy_service.dart';

void main() {
  late Directory directory;
  late OutputFileCopyService service;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pdf_toolbox_copy_test_');
    service = OutputFileCopyService();
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test(
    'copies output to the chosen path and preserves its extension',
    () async {
      final source = File('${directory.path}/result.pdf');
      await source.writeAsString('pdf bytes');
      final destinationPath = '${directory.path}/chosen-folder/copy';
      await Directory('${directory.path}/chosen-folder').create();

      final copied = await service.saveCopy(
        source: source,
        destinationPath: destinationPath,
      );

      expect(copied.path, '$destinationPath.pdf');
      expect(await copied.readAsString(), 'pdf bytes');
    },
  );

  test('does not append the extension twice', () async {
    final source = File('${directory.path}/result.pdf');
    await source.writeAsString('pdf bytes');
    final destinationPath = '${directory.path}/copy.pdf';

    final copied = await service.saveCopy(
      source: source,
      destinationPath: destinationPath,
    );

    expect(copied.path, destinationPath);
    expect(await copied.readAsString(), 'pdf bytes');
  });

  test('returns the source when selected as its own destination', () async {
    final source = File('${directory.path}/result.pdf');
    await source.writeAsString('pdf bytes');

    final copied = await service.saveCopy(
      source: source,
      destinationPath: source.path,
    );

    expect(copied.path, source.path);
    expect(await source.readAsString(), 'pdf bytes');
  });
}
