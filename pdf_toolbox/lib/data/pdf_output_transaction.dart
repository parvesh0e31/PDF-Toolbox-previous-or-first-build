import 'dart:io';
import 'dart:typed_data';

class PdfOutputTransaction {
  PdfOutputTransaction._(this.destination, this.temporary, this._writer);

  final File destination;
  final File temporary;
  RandomAccessFile? _writer;
  bool _committed = false;

  static Future<PdfOutputTransaction> begin(File destination) async {
    final normalizedDestination = File(destination.absolute.path);
    if (!normalizedDestination.path.toLowerCase().endsWith('.pdf')) {
      throw ArgumentError('The output file must end in .pdf.');
    }
    if (await normalizedDestination.exists()) {
      throw FileSystemException(
        'The output file already exists. Choose a different name.',
        normalizedDestination.path,
      );
    }

    await normalizedDestination.parent.create(recursive: true);
    final temporary = File(
      '${normalizedDestination.path}.'
      '${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    await temporary.create(exclusive: true);
    try {
      final writer = await temporary.open(mode: FileMode.writeOnly);
      return PdfOutputTransaction._(normalizedDestination, temporary, writer);
    } catch (_) {
      await temporary.delete();
      rethrow;
    }
  }

  Future<int> write(Uint8List bytes, int position) async {
    final writer = _writer;
    if (writer == null) {
      throw StateError('The output transaction is already closed.');
    }
    await writer.setPosition(position);
    await writer.writeFrom(bytes);
    return bytes.length;
  }

  Future<void> commit({
    required Future<void> Function(File temporaryFile) validate,
  }) async {
    final writer = _writer;
    if (writer == null) {
      throw StateError('The output transaction is already closed.');
    }
    await writer.flush();
    await writer.close();
    _writer = null;

    await validate(temporary);
    if (await destination.exists()) {
      throw FileSystemException(
        'The output file already exists. Choose a different name.',
        destination.path,
      );
    }
    await temporary.rename(destination.path);
    _committed = true;
  }

  Future<void> dispose() async {
    final writer = _writer;
    _writer = null;
    if (writer != null) {
      await writer.close();
    }
    if (!_committed && await temporary.exists()) {
      await temporary.delete();
    }
  }
}
