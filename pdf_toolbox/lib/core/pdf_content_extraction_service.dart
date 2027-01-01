import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart';

class PdfContentExtractionCancelledException implements Exception {
  const PdfContentExtractionCancelledException();
}

class PdfContentExtractionService {
  Future<File> extractText({
    required File input,
    required Directory outputDirectory,
    bool Function()? isCancelRequested,
    void Function(int completed, int total)? onProgress,
  }) async {
    final document = await PdfDocument.openFile(input.absolute.path);
    try {
      if (document.pages.isEmpty) {
        throw const FormatException('The PDF contains no pages.');
      }
      final buffer = StringBuffer();
      for (var index = 0; index < document.pages.length; index++) {
        if (isCancelRequested?.call() ?? false) {
          throw const PdfContentExtractionCancelledException();
        }
        final pageText = await document.pages[index].loadText();
        buffer
          ..writeln('--- Page ${index + 1} ---')
          ..writeln(pageText?.fullText ?? '');
        onProgress?.call(index + 1, document.pages.length);
      }
      if (isCancelRequested?.call() ?? false) {
        throw const PdfContentExtractionCancelledException();
      }
      final baseName = _baseName(input);
      final output = File(
        '${outputDirectory.path}${Platform.pathSeparator}'
        '${baseName}_text_${DateTime.now().microsecondsSinceEpoch}.txt',
      );
      await _writeAtomic(
        output,
        Uint8List.fromList(utf8.encode(buffer.toString())),
      );
      return output;
    } finally {
      await document.dispose();
    }
  }

  Future<List<File>> extractImages({
    required File input,
    required Directory outputDirectory,
    bool Function()? isCancelRequested,
    void Function(int completed, int total)? onProgress,
  }) async {
    final document = await PdfDocument.openFile(input.absolute.path);
    final outputs = <File>[];
    try {
      if (document.pages.isEmpty) {
        throw const FormatException('The PDF contains no pages.');
      }
      await outputDirectory.create(recursive: true);
      final batchId = DateTime.now().microsecondsSinceEpoch;
      final baseName = _baseName(input);
      for (var pageIndex = 0; pageIndex < document.pages.length; pageIndex++) {
        if (isCancelRequested?.call() ?? false) {
          throw const PdfContentExtractionCancelledException();
        }
        final page = document.pages[pageIndex];
        final imageObjects = await page.loadImages();
        for (
          var imageIndex = 0;
          imageIndex < imageObjects.length;
          imageIndex++
        ) {
          if (isCancelRequested?.call() ?? false) {
            throw const PdfContentExtractionCancelledException();
          }
          final image = await imageObjects[imageIndex].loadImage();
          if (image == null) {
            throw FormatException(
              'Could not decode image ${imageIndex + 1} on page ${pageIndex + 1}.',
            );
          }
          late final Uint8List png;
          try {
            final pixels = image.pixels;
            final width = image.width;
            final height = image.height;
            png = await Isolate.run(() => _encodePng(pixels, width, height));
          } finally {
            image.dispose();
          }
          final output = File(
            '${outputDirectory.path}${Platform.pathSeparator}'
            '${baseName}_${batchId}_page_${(pageIndex + 1).toString().padLeft(3, '0')}_'
            'image_${(imageIndex + 1).toString().padLeft(3, '0')}.png',
          );
          await _writeAtomic(output, png, validatePng: true);
          outputs.add(output);
        }
        onProgress?.call(pageIndex + 1, document.pages.length);
      }
      return outputs;
    } catch (_) {
      for (final output in outputs.reversed) {
        if (await output.exists()) await output.delete();
      }
      rethrow;
    } finally {
      await document.dispose();
    }
  }
}

String _baseName(File file) {
  return file.uri.pathSegments.last.replaceFirst(
    RegExp(r'\.pdf$', caseSensitive: false),
    '',
  );
}

Uint8List _encodePng(Uint8List pixels, int width, int height) {
  final raster = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: pixels.buffer,
    bytesOffset: pixels.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.bgra,
  );
  return Uint8List.fromList(img.encodePng(raster));
}

Future<void> _writeAtomic(
  File destination,
  Uint8List bytes, {
  bool validatePng = false,
}) async {
  if (await destination.exists()) {
    throw FileSystemException(
      'The output file already exists.',
      destination.path,
    );
  }
  await destination.parent.create(recursive: true);
  final temporary = File(
    '${destination.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
  );
  await temporary.create(exclusive: true);
  try {
    await temporary.writeAsBytes(bytes, flush: true);
    if (validatePng) {
      final image = img.decodePng(await temporary.readAsBytes());
      if (image == null || image.width < 1 || image.height < 1) {
        throw const FormatException('The extracted image failed validation.');
      }
    } else {
      final text = await temporary.readAsString();
      if (text.isEmpty) {
        throw const FormatException('The extracted text file is empty.');
      }
    }
    if (await destination.exists()) {
      throw FileSystemException(
        'The output file already exists.',
        destination.path,
      );
    }
    await temporary.rename(destination.path);
  } catch (_) {
    if (await temporary.exists()) await temporary.delete();
    rethrow;
  }
}
