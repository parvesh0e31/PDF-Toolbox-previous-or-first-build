import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart';

import '../data/pdf_output_transaction.dart';

enum ImagePdfPageSize { a3, a4, a5, letter, legal, fitImage, custom }

enum ImagePdfOrientation { automatic, portrait, landscape }

enum ImagePdfFit { contain, cover, stretch }

const _maximumPixels = 40000000;

class ImagePdfOptions {
  const ImagePdfOptions({
    this.pageSize = ImagePdfPageSize.a4,
    this.marginMillimeters = 10,
    this.imageDpi = 150,
    this.jpegQuality = 92,
    this.orientation = ImagePdfOrientation.automatic,
    this.fit = ImagePdfFit.contain,
    this.customWidthMillimeters = 210,
    this.customHeightMillimeters = 297,
    this.grayscale = false,
  });

  final ImagePdfPageSize pageSize;
  final double marginMillimeters;
  final int imageDpi;
  final int jpegQuality;
  final ImagePdfOrientation orientation;
  final ImagePdfFit fit;
  final double customWidthMillimeters;
  final double customHeightMillimeters;
  final bool grayscale;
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
    if (options.pageSize == ImagePdfPageSize.custom &&
        (options.customWidthMillimeters <= 0 ||
            options.customHeightMillimeters <= 0 ||
            options.customWidthMillimeters > 1000 ||
            options.customHeightMillimeters > 1000)) {
      throw RangeError(
        'Custom page dimensions must be between 1 and 1000 millimeters.',
      );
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
            options.orientation.index,
            options.fit.index,
            options.customWidthMillimeters,
            options.customHeightMillimeters,
            options.grayscale,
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
  int orientationIndex,
  int fitIndex,
  double customWidthMillimeters,
  double customHeightMillimeters,
  bool grayscale,
) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null || decoded.width < 1 || decoded.height < 1) {
    throw const FormatException('The selected image could not be decoded.');
  }
  final oriented = img.bakeOrientation(decoded);
  final pageSize = ImagePdfPageSize.values[pageSizeIndex];
  final orientation = ImagePdfOrientation.values[orientationIndex];
  final fit = ImagePdfFit.values[fitIndex];
  var pageWidth = switch (pageSize) {
    ImagePdfPageSize.a3 => 841.89,
    ImagePdfPageSize.a4 => 595.28,
    ImagePdfPageSize.a5 => 419.53,
    ImagePdfPageSize.letter => 612.0,
    ImagePdfPageSize.legal => 612.0,
    ImagePdfPageSize.fitImage => oriented.width * 72 / imageDpi,
    ImagePdfPageSize.custom => customWidthMillimeters * 72 / 25.4,
  };
  var pageHeight = switch (pageSize) {
    ImagePdfPageSize.a3 => 1190.55,
    ImagePdfPageSize.a4 => 841.89,
    ImagePdfPageSize.a5 => 595.28,
    ImagePdfPageSize.letter => 792.0,
    ImagePdfPageSize.legal => 1008.0,
    ImagePdfPageSize.fitImage => oriented.height * 72 / imageDpi,
    ImagePdfPageSize.custom => customHeightMillimeters * 72 / 25.4,
  };
  if (pageSize != ImagePdfPageSize.fitImage &&
      pageSize != ImagePdfPageSize.custom) {
    final wantsLandscape =
        orientation == ImagePdfOrientation.landscape ||
        (orientation == ImagePdfOrientation.automatic &&
            oriented.width >= oriented.height);
    final wantsPortrait = orientation == ImagePdfOrientation.portrait;
    if (wantsLandscape && pageHeight > pageWidth) {
      final width = pageWidth;
      pageWidth = pageHeight;
      pageHeight = width;
    } else if (wantsPortrait && pageWidth > pageHeight) {
      final width = pageWidth;
      pageWidth = pageHeight;
      pageHeight = width;
    }
  } else if (pageSize == ImagePdfPageSize.custom &&
      orientation == ImagePdfOrientation.landscape &&
      pageHeight > pageWidth) {
    final width = pageWidth;
    pageWidth = pageHeight;
    pageHeight = width;
  } else if (pageSize == ImagePdfPageSize.custom &&
      orientation == ImagePdfOrientation.portrait &&
      pageWidth > pageHeight) {
    final width = pageWidth;
    pageWidth = pageHeight;
    pageHeight = width;
  }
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

  final xScale = contentPixelWidth / oriented.width;
  final yScale = contentPixelHeight / oriented.height;
  final scale = switch (fit) {
    ImagePdfFit.contain => xScale < yScale ? xScale : yScale,
    ImagePdfFit.cover => xScale > yScale ? xScale : yScale,
    ImagePdfFit.stretch => 1.0,
  };
  var targetWidth = fit == ImagePdfFit.stretch
      ? contentPixelWidth
      : (oriented.width * scale).round().clamp(1, 100000);
  var targetHeight = fit == ImagePdfFit.stretch
      ? contentPixelHeight
      : (oriented.height * scale).round().clamp(1, 100000);
  if (pagePixelWidth * pagePixelHeight > _maximumPixels ||
      targetWidth * targetHeight > _maximumPixels ||
      oriented.width * oriented.height > _maximumPixels) {
    throw const FormatException(
      'This image is too large to safely add to the PDF.',
    );
  }
  var resized = targetWidth == oriented.width && targetHeight == oriented.height
      ? oriented
      : img.copyResize(
          oriented,
          width: targetWidth,
          height: targetHeight,
          interpolation: img.Interpolation.average,
        );
  if (grayscale) {
    resized = img.grayscale(resized);
  }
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
