# PDF Toolbox libraries and feature feasibility

Checked against the current package documentation on 2026-12-29. Platform
matrix below is native support for Android, Windows, macOS, and Linux (A/W/M/L).
"Yes" means the package documents the capability on that target; it does not
mean this app has implemented or tested it yet.

| Feature | Candidate library | License | A/W/M/L | Limits and decision |
|---|---|---|---|---|
| View, zoom, render page thumbnails | `pdfrx` 3.9.1 + PDFium | MIT package; PDFium is BSD-style with bundled third-party notices to preserve | Yes / Yes / Yes / Yes | Implemented; requires Flutter 3.50/Dart 3.14 and native toolchains. |
| Search PDF text, read bookmarks | `pdfrx` 3.9.1 | MIT + PDFium notices | Yes / Yes / Yes / Yes | Implemented for selectable text and existing document outlines. Scanned pages need OCR; bookmark editing is not included. |
| Merge, split, extract, reorder, rotate pages | `pdfrx` document/page manipulation API | MIT + PDFium notices | Yes / Yes / Yes / Yes | Current docs cover combining, selecting/reordering pages, duplicate pages, and rotated page proxies. Test forms, links, outlines, annotations, and metadata preservation before relying on them. |
| Compress PDFs including images | `pdf_manipulator` 6.0.9 (`pdf_oxide`) | MIT; engine is MIT/Apache-2.0 | Yes / Yes / Yes / Yes | Implemented with lossless as the default and explicit eBook/screen/print image profiles. Outputs are validated copies; lossy profiles can reduce image quality. |
| PDF to PNG/JPEG at chosen DPI | `pdfrx`/PDFium rendering + Dart `image` 4.15.1 where encoding is needed | MIT for `image`; PDFium notices | Yes / Yes / Yes / Yes | Page rendering is supported; output DPI and memory use need per-page streaming and tests for large documents. |
| Images to PDF, page size and margins | `pdfrx` 3.9.1 + Dart `image` 4.15.1 | MIT for both; PDFium notices | Yes / Yes / Yes / Yes | Implemented with ordered pages, A4/Letter/image-sized output, margins, EXIF orientation, a white background for transparency, image downscaling, and generated-file tests. |
| Remove password with correct password | `pdfrx` / PDFium `PdfDocument.openFile` + `PdfDocument.saveTo(removeSecurity: true)` | MIT + PDFium notices | Yes / Yes / Yes / Yes | Implemented as a new validated copy, with prompt-only password handling, streaming output, and AES-256 tests for correct user/owner passwords, wrong-password rejection, and no-overwrite/source preservation. It does not prove that adding encryption is supported. |
| Add AES-256 password | `pdf_manipulator` 6.0.9 (`pdf_oxide`) | MIT; engine is MIT/Apache-2.0 | Yes / Yes / Yes / Yes | Implemented as a separately validated copy with a required open password, ephemeral random owner password, optional source password, and viewer password prompt. Native builds and full transitive license notices still need release verification. |
| Annotations, signatures, form filling | `pdf_manipulator` 6.0.9 | MIT; engine is MIT/Apache-2.0 | Yes / Yes / Yes / Yes | Core form editing and signature APIs are available, but visual forms/signature workflows are not implemented yet. Annotation flattening and stamp APIs are available. |
| Watermark/page numbers | `pdf_manipulator` 6.0.9 (`pdf_oxide`) | MIT; engine is MIT/Apache-2.0 | Yes / Yes / Yes / Yes | Text watermarking is implemented as a validated copy. It is a visible overlay, not redaction; page numbering is not implemented. |
| Camera scan | Flutter `camera` 0.12.2 | BSD-3-Clause | Android yes; desktop no | Camera package documents Android/iOS/Web, not Windows/macOS/Linux. Android-only feature is possible, but crop/deskew and permission handling need implementation. |
| Extract text/images | `pdfrx` 3.9.1 / PDFium + `image` | MIT + PDFium notices | Yes / Yes / Yes / Yes | Implemented for selectable page text and embedded image objects with generated-file tests. Does not recognize text in scanned images. |
| English/Hindi OCR | No verified maintained package for all four targets | — | — | The previously reviewed Flutter Tesseract fork is discontinued and only lists Android/iOS/Web. Do not include an OCR control until a maintained offline option is validated for desktop too. |
| Edit document properties | `pdf_manipulator` 6.0.9 (`pdf_oxide`) | MIT; engine is MIT/Apache-2.0 | Yes / Yes / Yes / Yes | Title, author, subject, and keywords are editable in a validated copy; the original remains unchanged and other core metadata is retained. |
| Existing-text replacement (Beta) | No verified cross-platform content-editing API selected | — | — | Replacing text may require rebuilding glyphs, fonts, and layout; scanned PDFs have no text layer. Keep out unless fidelity can be honestly guaranteed. |
| True redaction (Beta) | `pdf_manipulator` 6.0.9 (`pdf_oxide`) | MIT; engine is MIT/Apache-2.0 | Yes / Yes / Yes / Yes | Implemented for explicit page-coordinate regions: underlying content is removed and a validated copy is produced. Visual drag-to-select and extraction recovery verification are still being added. |
| Native file picking and save dialogs | `file_picker` 13.6.3 + `file_selector` 1.1.0 | MIT + Apache-2.0/BSD-3-Clause | Yes / Yes / Yes / Yes | Opening and saving use OS dialogs; saving completed outputs copies from the app documents folder. macOS sandbox uses selected-file read/write entitlement. Dialog behavior still needs real-device testing. |
| Create/inspect images, EXIF orientation | `image` 4.15.1 | MIT | Yes / Yes / Yes / Yes | Pure Dart; docs cover EXIF metadata and orientation handling. Large images must be processed off the UI isolate. |

## License and native-binary notes

- `pdfrx` and `file_picker`: MIT.
- `file_selector`: Apache-2.0 and BSD-3-Clause.
- `image`: MIT.
- `pdf_manipulator`: MIT; its `pdf_oxide` engine is MIT/Apache-2.0.
- `pdf_manipulator` retains `render`, `signatures`, `pdfa`, and `office`
  capabilities, plus core document operations, with size-focused optimization.
- `pdf`: Apache License 2.0.
- Flutter's `camera`: BSD 3-Clause; it is not selected for desktop targets.
- PDFium uses a BSD-style license and ships with third-party components. The
  final app must include the complete notices from the exact PDFium binaries
  and every resolved Dart/native dependency.
- No paid, subscription, or field-of-use-restricted library has been selected.
- This is a feasibility review, not a finished legal audit. Before release,
  generate notices from `pubspec.lock` and inspect native PDFium distribution
  notices for the exact versions packaged.

## Sources

- [pdfrx package and platform support](https://pub.dev/packages/pdfrx)
- [pdfrx license](https://pub.dev/packages/pdfrx/license)
- [pdfrx engine save API](https://pub.dev/documentation/pdfrx_engine/latest/pdfrx_engine/PdfDocument/encodePdf.html)
- [pdfrx engine streaming save API](https://pub.dev/documentation/pdfrx_engine/latest/pdfrx_engine/PdfDocumentSaving/saveTo.html)
- [pdfrx password provider API](https://pub.dev/documentation/pdfrx/latest/pdfrx/PdfDocument/openFile.html)
- [pdfrx engine license](https://pub.dev/packages/pdfrx_engine/license)
- [pdfrx page manipulation guide](https://github.com/espresso3389/pdfrx/blob/master/doc/PDF-Page-Manipulation.md)
- [pdfrx image import guide](https://github.com/espresso3389/pdfrx/blob/master/doc/Importing-Images-to-PDF.md)
- [pdfrx docs index (search, bookmarks, text and image extraction)](https://github.com/espresso3389/pdfrx/blob/master/doc/README.md)
- [pdfrx changelog](https://pub.dev/packages/pdfrx/changelog)
- [`pdf_manipulator` package and platform support](https://pub.dev/packages/pdf_manipulator)
- [`pdf_manipulator` license](https://pub.dev/packages/pdf_manipulator/license)
- [`pdf_oxide` engine](https://github.com/oqtacore/pdf_oxide)
- [Dart `pdf` package](https://pub.dev/packages/pdf)
- [`file_picker` package](https://pub.dev/packages/file_picker)
- [`file_selector` package](https://pub.dev/packages/file_selector)
- [`image` package](https://pub.dev/packages/image)
- [`camera` package](https://pub.dev/packages/camera)
- [Flutter Tesseract fork status/platform listing](https://pub.dev/packages/flutter_tesseract_ocr)
