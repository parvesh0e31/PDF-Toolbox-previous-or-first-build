import 'package:material_ui/material_ui.dart';

import 'conversion_page.dart';

class ConversionPdfToOffice extends StatelessWidget {
  const ConversionPdfToOffice({super.key});

  @override
  Widget build(BuildContext context) =>
      const ConversionPage(direction: ConversionDirection.pdfToOffice);
}

class ConversionOfficeToPdf extends StatelessWidget {
  const ConversionOfficeToPdf({super.key});

  @override
  Widget build(BuildContext context) =>
      const ConversionPage(direction: ConversionDirection.officeToPdf);
}
