import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

class PdfPageThumbnail extends StatefulWidget {
  const PdfPageThumbnail({required this.page, super.key});

  final PdfPage page;

  @override
  State<PdfPageThumbnail> createState() => _PdfPageThumbnailState();
}

class _PdfPageThumbnailState extends State<PdfPageThumbnail> {
  late Future<Uint8List?> _image;

  @override
  void initState() {
    super.initState();
    _image = _render();
  }

  @override
  void didUpdateWidget(covariant PdfPageThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page) _image = _render();
  }

  Future<Uint8List?> _render() async {
    final pageWidth = widget.page.width;
    final pageHeight = widget.page.height;
    if (pageWidth <= 0 || pageHeight <= 0) return null;
    const maxWidth = 160.0;
    final maxHeight = maxWidth * pageHeight / pageWidth;
    final rendered = await widget.page.render(
      fullWidth: maxWidth,
      fullHeight: maxHeight,
      backgroundColor: 0xFFFFFFFF,
    );
    if (rendered == null) return null;
    try {
      final raster = rendered.createImageNF();
      return Uint8List.fromList(img.encodePng(raster));
    } finally {
      rendered.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _image,
    builder: (context, snapshot) {
      if (snapshot.data case final bytes?) {
        return Image.memory(bytes, fit: BoxFit.contain);
      }
      if (snapshot.hasError) {
        return const Icon(Icons.broken_image_outlined);
      }
      return const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    },
  );
}
