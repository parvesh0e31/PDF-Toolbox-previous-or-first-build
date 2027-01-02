import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf_toolbox/core/images_to_pdf_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  late Directory directory;
  late Directory pdfrxCache;
  late ImagesToPdfService service;

  setUpAll(() async {
    pdfrxCache = await Directory.systemTemp.createTemp('pdfrx_images_pdf_');
    Pdfrx.cacheDirectoryPath = pdfrxCache.path;
    await pdfrxFlutterInitialize();
  });

  tearDownAll(() async {
    await pdfrxCache.delete(recursive: true);
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('images_pdf_test_');
    service = ImagesToPdfService();
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('creates an ordered multi-page A4 PDF with margins', () async {
    final first = await _createImage(directory, 'first.png', 40, 80);
    final second = await _createImage(directory, 'second.png', 80, 40);
    final output = File('${directory.path}/photos.pdf');
    final progress = <(int, int)>[];

    await service.createPdf(
      images: [first, second],
      output: output,
      options: const ImagePdfOptions(
        pageSize: ImagePdfPageSize.a4,
        marginMillimeters: 12,
      ),
      onProgress: (done, total) => progress.add((done, total)),
    );

    final document = await PdfDocument.openFile(output.path);
    try {
      expect(document.pages, hasLength(2));
      expect(document.pages[0].width, closeTo(595, 1));
      expect(document.pages[0].height, closeTo(842, 1));
      expect(document.pages[1].width, closeTo(842, 1));
      expect(document.pages[1].height, closeTo(595, 1));
    } finally {
      await document.dispose();
    }
    expect(progress, [(1, 2), (2, 2)]);
  });

  test(
    'bakes EXIF orientation and removes transparent pixels to white',
    () async {
      final image = img.Image(width: 2, height: 3, numChannels: 4);
      image.setPixelRgba(0, 0, 255, 0, 0, 0);
      image.exif.imageIfd.orientation = 6;
      final bytes = Uint8List.fromList(img.encodePng(image));
      final file = File('${directory.path}/rotated.png');
      await file.writeAsBytes(bytes);

      final output = File('${directory.path}/oriented.pdf');
      await service.createPdf(
        images: [file],
        output: output,
        options: const ImagePdfOptions(
          pageSize: ImagePdfPageSize.fitImage,
          imageDpi: 72,
          jpegQuality: 100,
        ),
      );

      final document = await PdfDocument.openFile(output.path);
      try {
        expect(document.pages.single.width, closeTo(3, 0.1));
        expect(document.pages.single.height, closeTo(2, 0.1));
        final rendered = await document.pages.single.render(
          fullWidth: 3,
          fullHeight: 2,
        );
        expect(rendered, isNotNull);
        try {
          expect(rendered!.pixels.length, 24);
          final transparentPixelOffset = (2 * 4);
          expect(rendered.pixels[transparentPixelOffset], greaterThan(230));
          expect(rendered.pixels[transparentPixelOffset + 1], greaterThan(230));
          expect(rendered.pixels[transparentPixelOffset + 2], greaterThan(230));
        } finally {
          rendered?.dispose();
        }
      } finally {
        await document.dispose();
      }
    },
  );

  test('rejects invalid margins without creating a PDF', () async {
    final file = await _createImage(directory, 'source.png', 8, 8);
    final output = File('${directory.path}/invalid.pdf');
    await expectLater(
      service.createPdf(
        images: [file],
        output: output,
        options: const ImagePdfOptions(marginMillimeters: 51),
      ),
      throwsRangeError,
    );
    expect(await output.exists(), isFalse);
  });

  test('places fixed-page images inside white margins', () async {
    final file = await _createImage(directory, 'blue.png', 20, 20);
    final output = File('${directory.path}/margins.pdf');
    await service.createPdf(
      images: [file],
      output: output,
      options: const ImagePdfOptions(
        pageSize: ImagePdfPageSize.a4,
        marginMillimeters: 12,
        imageDpi: 72,
      ),
    );
    final document = await PdfDocument.openFile(output.path);
    try {
      final rendered = await document.pages.single.render(
        fullWidth: 595,
        fullHeight: 842,
      );
      expect(rendered, isNotNull);
      try {
        final pixels = rendered!.pixels;
        final marginPixelOffset = 0;
        expect(pixels[marginPixelOffset], greaterThan(235));
        expect(pixels[marginPixelOffset + 1], greaterThan(235));
        expect(pixels[marginPixelOffset + 2], greaterThan(235));
      } finally {
        rendered?.dispose();
      }
    } finally {
      await document.dispose();
    }
  });

  test('creates A3 landscape, custom, and grayscale outputs', () async {
    final file = await _createImage(directory, 'source.png', 40, 20);

    final a3Output = File('${directory.path}/a3.pdf');
    await service.createPdf(
      images: [file],
      output: a3Output,
      options: const ImagePdfOptions(
        pageSize: ImagePdfPageSize.a3,
        orientation: ImagePdfOrientation.landscape,
        grayscale: true,
      ),
    );

    final a3Document = await PdfDocument.openFile(a3Output.path);
    try {
      expect(a3Document.pages.single.width, closeTo(1191, 1));
      expect(a3Document.pages.single.height, closeTo(842, 1));
    } finally {
      await a3Document.dispose();
    }

    final customOutput = File('${directory.path}/custom.pdf');
    await service.createPdf(
      images: [file],
      output: customOutput,
      options: const ImagePdfOptions(
        pageSize: ImagePdfPageSize.custom,
        orientation: ImagePdfOrientation.portrait,
        customWidthMillimeters: 100,
        customHeightMillimeters: 150,
        fit: ImagePdfFit.cover,
      ),
    );

    final customDocument = await PdfDocument.openFile(customOutput.path);
    try {
      expect(customDocument.pages.single.width, closeTo(283.5, 1));
      expect(customDocument.pages.single.height, closeTo(425.2, 1));
    } finally {
      await customDocument.dispose();
    }
  });
}

Future<File> _createImage(
  Directory directory,
  String name,
  int width,
  int height,
) async {
  final raster = img.Image(width: width, height: height);
  img.fill(raster, color: img.ColorRgb8(32, 96, 180));
  final file = File('${directory.path}/$name');
  await file.writeAsBytes(img.encodePng(raster));
  return file;
}
