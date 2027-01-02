import 'dart:io';

import 'package:pdf_manipulator/io.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';

class PdfInspectionService {
  Future<PdfDocumentInfo> inspect({
    required File input,
    String? password,
  }) async {
    final pdf = Pdf();
    try {
      return await pdf.info(PdfFile(input, password: password));
    } finally {
      await pdf.dispose();
    }
  }

  Future<PdfDocumentKind> classify({
    required File input,
    String? password,
  }) async {
    final pdf = Pdf();
    try {
      final document = await pdf.open(PdfFile(input, password: password));
      try {
        return await document.classifyDocument();
      } finally {
        await document.dispose();
      }
    } finally {
      await pdf.dispose();
    }
  }

  Future<List<PdfSignatureInfo>> signatures({
    required File input,
    String? password,
  }) async {
    final pdf = Pdf();
    try {
      final document = await pdf.open(PdfFile(input, password: password));
      try {
        return await document.signatures();
      } finally {
        await document.dispose();
      }
    } finally {
      await pdf.dispose();
    }
  }

  Future<bool> verifySignatures({required File input, String? password}) async {
    final pdf = Pdf();
    try {
      final document = await pdf.open(PdfFile(input, password: password));
      try {
        return await document.verifySignatures();
      } finally {
        await document.dispose();
      }
    } finally {
      await pdf.dispose();
    }
  }

  Future<PdfValidationReport> validatePdfA({
    required File input,
    PdfALevel level = PdfALevel.a2,
    String? password,
  }) async {
    final pdf = Pdf();
    try {
      final document = await pdf.open(PdfFile(input, password: password));
      try {
        return await document.validatePdfA(level: level);
      } finally {
        await document.dispose();
      }
    } finally {
      await pdf.dispose();
    }
  }

  Future<PdfValidationReport> validatePdfUa({
    required File input,
    PdfUaLevel level = PdfUaLevel.ua1,
    String? password,
  }) async {
    final pdf = Pdf();
    try {
      final document = await pdf.open(PdfFile(input, password: password));
      try {
        return await document.validatePdfUa(level: level);
      } finally {
        await document.dispose();
      }
    } finally {
      await pdf.dispose();
    }
  }

  Future<File> convertToPdfA({
    required File input,
    required File output,
    PdfALevel level = PdfALevel.a2,
    String? password,
  }) async {
    if (await output.exists()) {
      throw FileSystemException('The output file already exists.', output.path);
    }
    final pdf = Pdf();
    try {
      await output.parent.create(recursive: true);
      final sink = await FileSink.open(output);
      try {
        await pdf.rewrite(PdfFile(input, password: password), sink, (
          editor,
        ) async {
          await editor.convertToPdfA(level: level);
        });
      } finally {
        await sink.close();
      }
      if (!await output.exists() || await output.length() == 0) {
        throw const FormatException('The PDF/A conversion produced no file.');
      }
      return output;
    } finally {
      await pdf.dispose();
    }
  }
}
