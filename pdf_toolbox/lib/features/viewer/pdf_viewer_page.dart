import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

class PdfViewerPage extends StatelessWidget {
  const PdfViewerPage({required this.file, super.key});

  final File file;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(file.uri.pathSegments.last)),
      body: PdfViewer.file(file.path),
    );
  }
}
