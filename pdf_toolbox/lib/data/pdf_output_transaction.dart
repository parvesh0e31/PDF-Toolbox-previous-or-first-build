import 'dart:io';
import 'dart:typed_data';

import 'package:pdf_manipulator/pdf_manipulator.dart';

class PdfOutputTransaction {
  PdfOutputTransaction._(this.destination, this.temporary, this._writer);

  final File destination;
  final File temporary;
  RandomAccessFile? _writer;
  bool _writerClosed = false;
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

  DataSink get sink => _PdfOutputTransactionSink(this);

  Future<void> writeChunk(Uint8List bytes, int position) async {
    final written = await write(bytes, position);
    if (written != bytes.length) {
      throw FileSystemException('Could not write the complete PDF chunk.');
    }
  }

  Future<void> abortWrites() async {
    final writer = _writer;
    if (writer == null) {
      throw StateError('The output transaction is already closed.');
    }
    await writer.truncate(0);
    await writer.setPosition(0);
  }

  Future<void> closeWriter() async {
    final writer = _writer;
    if (writer == null) {
      if (_writerClosed) return;
      throw StateError('The output transaction is already closed.');
    }
    await writer.flush();
    await writer.close();
    _writer = null;
    _writerClosed = true;
  }

  Future<void> commit({
    required Future<void> Function(File temporaryFile) validate,
  }) async {
    final writer = _writer;
    if (writer == null && !_writerClosed) {
      throw StateError('The output transaction is already closed.');
    }
    if (writer != null) await closeWriter();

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
    _writerClosed = true;
    if (!_committed && await temporary.exists()) {
      await temporary.delete();
    }
  }
}

class _PdfOutputTransactionSink implements DataSink {
  _PdfOutputTransactionSink(this._transaction);

  final PdfOutputTransaction _transaction;
  int _position = 0;
  bool _closed = false;

  @override
  Future<void> write(Uint8List chunk) async {
    if (_closed) throw StateError('The PDF output sink is closed.');
    await _transaction.writeChunk(chunk, _position);
    _position += chunk.length;
  }

  @override
  Future<void> abort(Object reason) async {
    if (_closed) return;
    await _transaction.abortWrites();
    _position = 0;
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _transaction.closeWriter();
  }
}
