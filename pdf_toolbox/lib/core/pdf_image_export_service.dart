import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart';

enum PdfImageFormat { png, jpeg }

class PdfImageExportCancelledException implements Exception {
  const PdfImageExportCancelledException();
}

class PdfImageExportCancellationToken {
  bool _isCanceled = false;
  PdfPageRenderCancellationToken? _activeRender;

  bool get isCanceled => _isCanceled;

  void cancel() {
    _isCanceled = true;
    _activeRender?.cancel();
  }

  void _setActiveRender(PdfPageRenderCancellationToken? token) {
    _activeRender = token;
    if (_isCanceled) token?.cancel();
  }
}

class PdfImageExportService {
  static const _maximumPixelsPerPage = 40000000;

  Future<List<File>> exportPages({
    required File input,
    required Directory outputDirectory,
    required int dpi,
    required PdfImageFormat format,
    int jpegQuality = 92,
    PdfImageExportCancellationToken? cancellationToken,
    void Function(int completed, int total)? onProgress,
  }) async {
    if (dpi < 36 || dpi > 600) {
      throw RangeError.range(dpi, 36, 600, 'dpi');
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw RangeError.range(jpegQuality, 1, 100, 'jpegQuality');
    }

    final document = await PdfDocument.openFile(input.absolute.path);
    final createdFiles = <File>[];
    try {
      if (document.pages.isEmpty) {
        throw const FormatException('The PDF contains no pages.');
      }
      await outputDirectory.create(recursive: true);
      final baseName = input.uri.pathSegments.last.replaceFirst(
        RegExp(r'\.pdf$', caseSensitive: false),
        '',
      );
      final batchId = DateTime.now().microsecondsSinceEpoch;
      final outputs = <File>[];

      for (var index = 0; index < document.pages.length; index++) {
        if (cancellationToken?.isCanceled ?? false) {
          throw const PdfImageExportCancelledException();
        }
        final page = document.pages[index];
        final width = (page.width * dpi / 72).ceil();
        final height = (page.height * dpi / 72).ceil();
        if (width < 1 ||
            height < 1 ||
            width > _maximumPixelsPerPage ||
            height > _maximumPixelsPerPage ||
            width * height > _maximumPixelsPerPage) {
          throw FormatException(
            'Page ${index + 1} is too large to safely render at $dpi DPI.',
          );
        }

        final renderCancellationToken = page.createCancellationToken();
        cancellationToken?._setActiveRender(renderCancellationToken);
        PdfImage? rendered;
        try {
          rendered = await page.render(
            fullWidth: width.toDouble(),
            fullHeight: height.toDouble(),
            backgroundColor: 0xFFFFFFFF,
            cancellationToken: renderCancellationToken,
          );
        } catch (_) {
          if (cancellationToken?.isCanceled ?? false) {
            throw const PdfImageExportCancelledException();
          }
          rethrow;
        } finally {
          cancellationToken?._setActiveRender(null);
        }
        if (rendered == null) {
          if (cancellationToken?.isCanceled ?? false) {
            throw const PdfImageExportCancelledException();
          }
          throw FormatException('Could not render page ${index + 1}.');
        }

        late final Uint8List encoded;
        try {
          final pixels = rendered.pixels;
          final renderedWidth = rendered.width;
          final renderedHeight = rendered.height;
          encoded = await Isolate.run(
            () => _encodePixels(
              pixels,
              renderedWidth,
              renderedHeight,
              format.index,
              jpegQuality,
            ),
          );
        } finally {
          rendered.dispose();
        }
        cancellationToken?._setActiveRender(null);

        if (cancellationToken?.isCanceled ?? false) {
          throw const PdfImageExportCancelledException();
        }
        final extension = format == PdfImageFormat.png ? 'png' : 'jpg';
        final output = File(
          '${outputDirectory.path}${Platform.pathSeparator}'
          '${baseName}_${batchId}_page_${(index + 1).toString().padLeft(3, '0')}.$extension',
        );
        await _writeValidatedImage(output, encoded);
        outputs.add(output);
        createdFiles.add(output);
        onProgress?.call(index + 1, document.pages.length);
      }
      return outputs;
    } catch (_) {
      for (final file in createdFiles.reversed) {
        if (await file.exists()) await file.delete();
      }
      rethrow;
    } finally {
      await document.dispose();
    }
  }
}

Uint8List _encodePixels(
  Uint8List pixels,
  int width,
  int height,
  int formatIndex,
  int jpegQuality,
) {
  final raster = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: pixels.buffer,
    bytesOffset: pixels.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.bgra,
  );
  return formatIndex == PdfImageFormat.png.index
      ? Uint8List.fromList(img.encodePng(raster))
      : Uint8List.fromList(img.encodeJpg(raster, quality: jpegQuality));
}

Future<void> _writeValidatedImage(File destination, Uint8List bytes) async {
  if (await destination.exists()) {
    throw FileSystemException(
      'The output image already exists.',
      destination.path,
    );
  }
  final temporary = File(
    '${destination.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
  );
  await temporary.create(exclusive: true);
  try {
    await temporary.writeAsBytes(bytes, flush: true);
    final decoded = img.decodeImage(await temporary.readAsBytes());
    if (decoded == null || decoded.width < 1 || decoded.height < 1) {
      throw const FormatException('The image output did not pass validation.');
    }
    if (await destination.exists()) {
      throw FileSystemException(
        'The output image already exists.',
        destination.path,
      );
    }
    await temporary.rename(destination.path);
  } catch (_) {
    if (await temporary.exists()) await temporary.delete();
    rethrow;
  }
}
