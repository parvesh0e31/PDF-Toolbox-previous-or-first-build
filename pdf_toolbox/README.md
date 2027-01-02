# PDF Toolbox

PDF Toolbox is a privacy-first Flutter app being rebuilt for Android, Windows,
macOS, and Linux. PDF files are processed on the device; the app has no
accounts, uploads, ads, or tracking.

## What is implemented now

- Open and view a PDF selected from your device.
- Search selectable PDF text, use document bookmarks where present, and zoom
  the page.
- Recent PDFs are remembered locally by file path, up to 20 files; no document
  contents are saved in the history.
- Extract selectable text to a page-labeled text file, or extract embedded
  image objects to PNG files. Text extraction does not perform OCR.
- Add PDFs to a merge list, drag them into order, remove items, and merge.
- Split a PDF into single pages, visually selected thumbnail pages, specified
  page ranges, or groups of N pages.
- Organize pages from thumbnails: reorder, rotate, delete, or extract selected
  pages into a separate PDF.
- Compress PDFs with a lossless default, plus optional eBook, screen, and print
  image profiles. The lossy profiles may reduce image quality.
- Add a text watermark to every page in a new copy, with adjustable opacity.
  This is a visible overlay, not secure redaction or removal of page content.
- Edit PDF title, author, subject, and keywords while keeping the source file
  unchanged.
- Create images-to-PDF with a live split-screen preview, A3/A4/A5/Letter/Legal/custom
  page sizes, orientation, contain/cover/stretch fitting, DPI and JPEG quality
  controls, grayscale output, image rotation/reordering, and optional AES-256
  protection in the final generated copy.
- Permanently redact selected PDF regions using the native engine's destructive
  redaction operation. Redaction removes underlying content instead of drawing
  a decorative rectangle.
- Duplicate and reorder pages in the page organizer.
- Insert blank pages, fill or create interactive AcroForm fields, and flatten
  completed forms.
- Convert PDF to DOCX/XLSX/PPTX and Office documents to PDF with native
  engine support; export text as layout text, Markdown, or HTML.
- Inspect signatures and verify cryptographic status, validate PDF/A and
  PDF/UA, and create PDF/A-2b copies.
- Run on-device OCR, extract recognized text, and create a raster-backed
  searchable PDF with invisible OCR text.
- Run reusable batch compression, watermark, protection, and text extraction.
- Use consent-based OpenAI-compatible AI chat for extracted PDF text.
- Share generated files and print PDF outputs where the platform supports it.
- Export every PDF page as PNG or JPEG at 72, 150, or 300 DPI.
- Convert an ordered list of images into a multi-page PDF, with A4, Letter, or
  image-sized pages and adjustable margins. Photo orientation is corrected and
  transparent pixels are placed on white.
- Remove PDF password protection when a valid user or owner password is
  supplied. The password is requested only when needed and is not saved; the
  result is a separate, validated copy.
- Add AES-256 password protection to a PDF using a new password of at least
  eight characters. The original is unchanged, the output is a validated
  copy, and the app does not save either password. Protected PDFs can be
  opened in the in-app viewer by entering their password.
- The merge operation writes a new PDF, checks its page count, and does not
  intentionally replace an existing file or change its inputs.
- Page edits and extracted pages are saved as new, validated PDF files.
- Image files from a PDF are saved in the app documents folder, validated, and
  previewable in the app.
- Merged output is saved in the platform's application documents folder. The
  app shows its location and offers an Open action.

This is a feature build, not a full PDF editor. It does not add OCR scans,
replace existing page text, apply true redactions, fill forms, or create
signatures. Those operations are intentionally absent rather than represented
by unsafe substitutes.
Permanent region redaction is now implemented for inspected PDF coordinate
regions. It does not yet provide visual drag-to-select redaction rectangles.
Existing-text object replacement is also not claimed: native PDF text editing
requires a font/layout-preserving engine that is not yet verified.
OCR platform support depends on the native engine: Android, Windows, macOS,
and Linux use on-device providers, while Linux requires Tesseract runtime
libraries. Searchable PDFs preserve the page image and add OCR text; they do
not reconstruct native text layout.
Generated files are initially stored in the app documents folder; use
**Save a copy** on a completed result to choose a destination on your device.
See [LIBRARIES.md](LIBRARIES.md) for what can and cannot be added safely, and
[PROGRESS.md](PROGRESS.md) for test and build status.

## Run and check the project

Install Flutter 3.50.1 with Dart 3.14 and Rust 1.93, then open a terminal in
this folder and run:

```sh
flutter pub get
flutter analyze
flutter test
flutter devices
```

Run on a device shown by `flutter devices`, for example:

```sh
flutter run -d macos
flutter run -d windows
flutter run -d linux
flutter run -d <device-id>
```

Replace `<device-id>` with the Android device ID shown by `flutter devices`.
The PDF engine is compiled from source with only the features this app uses;
local builds therefore require Rust 1.93. Android builds also need the Android
NDK. Each target needs its platform's development tools. In particular, macOS
builds need the full Xcode installation, Android builds need the Android SDK,
and Windows/Linux builds need their native desktop toolchains.

## Build outputs

Download the current
[PDF Toolbox v0.4.0 pre-release](https://github.com/parvesh0e31/PDF-Toolbox-previous-or-first-build/releases/tag/v0.4.0).
Android produces APKs split by processor architecture and a separate AAB. The
AAB is not installed directly. For most modern Android phones, download
`pdf-toolbox-android-arm64-v8a`; use `pdf-toolbox-android-armeabi-v7a` only for
32-bit ARM devices, and `pdf-toolbox-android-x86_64` for compatible x86-64
devices or emulators. Windows, macOS, Linux x64, and Linux ARM64 artifacts are
bundles, not native installers. The Linux ARM64 bundle is intended for
aarch64 distributions such as Kali Linux.

The ARM64 APK is 35.94 MiB, about 29.5% smaller than the previous 51.00 MiB
build. The APK remains a debug-signed testing build; the AAB is not ready for
Play Store submission without your private release key. Desktop packages are
unsigned and may trigger operating-system security warnings.

Successful build artifacts are also available from the repository's
[Actions page](https://github.com/parvesh0e31/PDF-Toolbox-previous-or-first-build/actions).
The workflow does not produce a Windows installer, macOS DMG, Linux AppImage,
or Debian package.
Builds are not signed with publisher keys, and signing keys are not included.
The APK can be installed for testing, but the AAB must be rebuilt with your
private Play Store release key before it can be published.

- **Windows:** extract the ZIP and run `pdf_toolbox.exe`.
- **Android:** extract the selected ABI artifact and install its APK. Choose
  the APK matching your device architecture; ARM64-v8a is the common choice.
- **macOS:** extract the ZIP and open the `.app`; unsigned builds may be
  blocked by macOS security settings.
- **Linux:** extract the archive and run `pdf_toolbox` from its bundle folder;
  required system libraries must be installed.
- **Kali Linux ARM64/aarch64:** download `pdf-toolbox-linux-aarch64`, extract
  the archive, and run `pdf_toolbox` from the bundle folder. The OS must
  provide glibc 2.31 or newer and the GTK 3 runtime libraries.

Local build commands, once the matching platform tools are installed:

```sh
flutter build apk --release
flutter build appbundle --release
flutter build windows --release
flutter build macos --release
flutter build linux --release
```

## Project notes

- [PLAN.md](PLAN.md): implementation order and screen sketches.
- [DECISIONS.md](DECISIONS.md): product, privacy, and technology decisions.
- [LIBRARIES.md](LIBRARIES.md): capability, license, platform, and limitation
  table.
- [PROGRESS.md](PROGRESS.md): what has actually been tested and what remains.

## License

The project has not selected a project-wide license. Flutter-generated
dependency notices are embedded in the app; a separate legal review of the
exact native-binary notices remains outstanding before wider distribution.
See [LIBRARIES.md](LIBRARIES.md) for the current dependency and license notes.
