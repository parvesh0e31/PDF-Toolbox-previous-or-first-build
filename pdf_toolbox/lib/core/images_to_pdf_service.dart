import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart';

import '../data/pdf_output_transaction.dart';

enum ImagePdfPageSize { a4, letter, fitImage }

const _maximumPixels = 40000000;

class ImagePdfOptions {
  const ImagePdfOptions({
    this.pageSize = ImagePdfPageSize.a4,
    this.marginMillimeters = 10,
    this.imageDpi = 150,
    this.jpegQuality = 92,
  });

  final ImagePdfPageSize pageSize;
  final double marginMillimeters;
  final int imageDpi;
  final int jpegQuality;
}

class ImagesToPdfService {
  Future<void> createPdf({
    required List<File> images,
    required File output,
    required ImagePdfOptions options,
    PdfDocumentSaveCancellationToken? cancellationToken,
    void Function(int completed, int total)? onProgress,
  }) async {
    if (images.isEmpty) throw ArgumentError('Choose at least one image.');
    if (images.map((file) => file.absolute.path).toSet().length !=
        images.length) {
      throw ArgumentError('The same image was selected more than once.');
    }
    if (options.marginMillimeters < 0 ||
        options.marginMillimeters > 50 ||
        !options.marginMillimeters.isFinite) {
      throw RangeError.range(
        options.marginMillimeters,
        0,
        50,
        'marginMillimeters',
      );
    }
    if (options.imageDpi < 72 || options.imageDpi > 300) {
      throw RangeError.range(options.imageDpi, 72, 300, 'imageDpi');
    }
    if (options.jpegQuality < 1 || options.jpegQuality > 100) {
      throw RangeError.range(options.jpegQuality, 1, 100, 'jpegQuality');
    }

    final imageDocuments = <PdfDocument>[];
    PdfDocument? result;
    PdfOutputTransaction? transaction;
    try {
      for (var index = 0; index < images.length; index++) {
        cancellationToken?.throwIfCancelled();
        final file = images[index];
        if (!await file.exists()) {
          throw FileSystemException('Image file not found.', file.path);
        }
        final bytes = await file.readAsBytes();
        final prepared = await Isolate.run(
          () => _prepareImage(
            bytes,
            options.pageSize.index,
            options.marginMillimeters,
            options.imageDpi,
            options.jpegQuality,
          ),
        );
        cancellationToken?.throwIfCancelled();
        final page = await PdfDocument.createFromJpegData(
          prepared.jpegBytes,
          width: prepared.pageWidthPoints,
          height: prepared.pageHeightPoints,
          sourceName: '${output.absolute.path}_$index',
        );
        imageDocuments.add(page);
        onProgress?.call(index + 1, images.length);
      }

      result = await PdfDocument.createNew(sourceName: output.absolute.path);
      result.pages = [for (final document in imageDocuments) ...document.pages];
      cancellationToken?.throwIfCancelled();
      transaction = await PdfOutputTransaction.begin(output);
      await result.saveTo(
        transaction.write,
        cancellationToken: cancellationToken,
      );
      await transaction.commit(
        validate: (temporary) async {
          final check = await PdfDocument.openFile(temporary.path);
          try {
            if (check.pages.length != images.length) {
              throw const FormatException(
                'The image PDF did not pass its page-count check.',
              );
            }
          } finally {
            await check.dispose();
          }
        },
      );
    } finally {
      await transaction?.dispose();
      await result?.dispose();
      for (final document in imageDocuments.reversed) {
        await document.dispose();
      }
    }
  }
}

class _PreparedImage {
  const _PreparedImage({
    required this.jpegBytes,
    required this.pageWidthPoints,
    required this.pageHeightPoints,
  });

  final Uint8List jpegBytes;
  final double pageWidthPoints;
  final double pageHeightPoints;
}

_PreparedImage _prepareImage(
  Uint8List bytes,
  int pageSizeIndex,
  double marginMillimeters,
  int imageDpi,
  int jpegQuality,
) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null || decoded.width < 1 || decoded.height < 1) {
    throw const FormatException('The selected image could not be decoded.');
  }
  final oriented = img.bakeOrientation(decoded);
  final pageSize = ImagePdfPageSize.values[pageSizeIndex];
  final pageWidth = switch (pageSize) {
    ImagePdfPageSize.a4 => oriented.width >= oriented.height ? 842.0 : 595.0,
    ImagePdfPageSize.letter =>
      oriented.width >= oriented.height ? 792.0 : 612.0,
    ImagePdfPageSize.fitImage => oriented.width * 72 / imageDpi,
  };
  final pageHeight = switch (pageSize) {
    ImagePdfPageSize.a4 => oriented.width >= oriented.height ? 595.0 : 842.0,
    ImagePdfPageSize.letter =>
      oriented.width >= oriented.height ? 612.0 : 792.0,
    ImagePdfPageSize.fitImage => oriented.height * 72 / imageDpi,
  };
  final margin = pageSize == ImagePdfPageSize.fitImage
      ? 0.0
      : marginMillimeters * 72 / 25.4;
  final pagePixelWidth = (pageWidth * imageDpi / 72).ceil();
  final pagePixelHeight = (pageHeight * imageDpi / 72).ceil();
  final marginPixels = (margin * imageDpi / 72).round();
  final contentPixelWidth = pagePixelWidth - marginPixels * 2;
  final contentPixelHeight = pagePixelHeight - marginPixels * 2;
  if (contentPixelWidth <= 0 || contentPixelHeight <= 0) {
    throw const FormatException('The margins leave no printable page area.');
  }

  final scale = [
    contentPixelWidth / oriented.width,
    contentPixelHeight / oriented.height,
  ].reduce((a, b) => a < b ? a : b);
  final targetWidth = (oriented.width * scale).round().clamp(1, 100000);
  final targetHeight = (oriented.height * scale).round().clamp(1, 100000);
  if (pagePixelWidth * pagePixelHeight > _maximumPixels ||
      targetWidth * targetHeight > _maximumPixels ||
      oriented.width * oriented.height > _maximumPixels) {
    throw const FormatException(
      'This image is too large to safely add to the PDF.',
    );
  }
  final resized =
      targetWidth == oriented.width && targetHeight == oriented.height
      ? oriented
      : img.copyResize(
          oriented,
          width: targetWidth,
          height: targetHeight,
          interpolation: img.Interpolation.average,
        );
  final canvas = img.Image(width: pagePixelWidth, height: pagePixelHeight);
  img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
  img.compositeImage(
    canvas,
    resized,
    dstX: ((pagePixelWidth - targetWidth) / 2).round(),
    dstY: ((pagePixelHeight - targetHeight) / 2).round(),
  );
  final jpeg = Uint8List.fromList(img.encodeJpg(canvas, quality: jpegQuality));
  return _PreparedImage(
    jpegBytes: jpeg,
    pageWidthPoints: pageWidth,
    pageHeightPoints: pageHeight,
  );
}
