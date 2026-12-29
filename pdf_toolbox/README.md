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
- Split a PDF into single pages, specified page ranges, or groups of N pages.
- Organize pages from thumbnails: reorder, rotate, delete, or extract selected
  pages into a separate PDF.
- Export every PDF page as PNG or JPEG at 72, 150, or 300 DPI.
- Convert an ordered list of images into a multi-page PDF, with A4, Letter, or
  image-sized pages and adjustable margins. Photo orientation is corrected and
  transparent pixels are placed on white.
- The merge operation writes a new PDF, checks its page count, and does not
  intentionally replace an existing file or change its inputs.
- Page edits and extracted pages are saved as new, validated PDF files.
- Image files from a PDF are saved in the app documents folder, validated, and
  previewable in the app.
- Merged output is saved in the platform's application documents folder. The
  app shows its location and offers an Open action.

This is an early foundation, not a finished PDF editor. Other operations are
not yet implemented. See [LIBRARIES.md](LIBRARIES.md) for what can and cannot
be added safely, and [PROGRESS.md](PROGRESS.md) for test and build status.

## Run and check the project

Install Flutter 3.50.1 or newer with Dart 3.14 or newer, then open a terminal
in this folder and run:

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
Each target also needs its platform's development tools. In particular,
macOS builds need the full Xcode installation, Android builds need the Android
SDK, and Windows/Linux builds need their native desktop toolchains.

## Build outputs

The GitHub Actions workflow builds Android APK/AAB files and bundles the
Windows, macOS, and Linux app files when it runs. It is not yet a signed
release or an installer workflow: Windows installer, macOS DMG, and Linux
AppImage/DEB packaging are still to do. Signing keys are not included.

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

The project has not selected a project-wide license yet. Dependency licenses
and PDFium notice requirements are summarized in [LIBRARIES.md](LIBRARIES.md);
complete notices must be prepared before distribution.
