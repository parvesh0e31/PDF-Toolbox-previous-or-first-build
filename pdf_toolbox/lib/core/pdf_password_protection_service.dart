import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:pdf_manipulator/io.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';

import '../data/pdf_output_transaction.dart';

class PdfPasswordProtectionService {
  Future<void> protect({
    required File input,
    required File output,
    required String password,
    String? inputPassword,
  }) async {
    if (password.length < 8) {
      throw ArgumentError.value(
        password,
        'password',
        'must be at least 8 characters long.',
      );
    }
    if (input.absolute.path == output.absolute.path) {
      throw ArgumentError(
        'Choose a new output file; the source is never changed.',
      );
    }

    final ownerPassword = base64Url
        .encode(List<int>.generate(32, (_) => Random.secure().nextInt(256)))
        .replaceAll('=', '');
    final pdf = Pdf();
    PdfOutputTransaction? transaction;
    try {
      transaction = await PdfOutputTransaction.begin(output);
      final sink = transaction.sink;
      try {
        await pdf.resave(
          PdfFile(input, password: inputPassword),
          sink,
          save: PdfSave.full(
            encryption: PdfEncryption.password(
              ownerPassword: ownerPassword,
              userPassword: password,
              algorithm: PdfEncryptionAlgorithm.aesKey256,
            ),
          ),
        );
      } finally {
        await sink.close();
      }

      await transaction.commit(
        validate: (temporary) async {
          final info = await pdf.info(PdfFile(temporary, password: password));
          if (info.pageCount == 0 ||
              info.encryption?.algorithm != PdfEncryptionAlgorithm.aesKey256) {
            throw const FormatException(
              'The password-protected PDF did not pass encryption validation.',
            );
          }
          try {
            await pdf.info(PdfFile(temporary));
          } on PdfPasswordRequired {
            return;
          }
          throw const FormatException(
            'The generated PDF does not require a password to open.',
          );
        },
      );
    } finally {
      await pdf.dispose();
      await transaction?.dispose();
    }
  }
}
