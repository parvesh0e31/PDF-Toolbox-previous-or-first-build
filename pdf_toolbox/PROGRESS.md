# Progress

Last updated: 2027-01-01

## Done

- Created an isolated `pdf_toolbox/` project area; no files from the old
  repository were copied.
- Wrote `PLAN.md`, `DECISIONS.md`, and the first documentation-based feature
  feasibility table in `LIBRARIES.md`.
- Confirmed current `pdfrx` documents Android, Windows, macOS, and Linux
  support, plus PDF viewing and page manipulation.
- Confirmed `pdfrx` has a `removeSecurity: true` save option after a document
  has been opened.
- Implemented the Material 3 app shell, local PDF opening/viewing, reorderable
  merge screen, page splitting, thumbnail-based page organization, and safe
  temporary-file output for PDF operations.
- Implemented PNG/JPEG export for PDF pages at 72, 150, and 300 DPI, with
  per-page progress, cancellation, bounded render dimensions, output
  validation, and image encoding off the UI isolate.
- Implemented images-to-PDF: multiple-image selection and drag reordering,
  A4/Letter/image-fit page sizes, adjustable margins, EXIF orientation,
  flattening transparency onto white, image resizing/encoding off the UI
  isolate, output validation, and cancellation.
- Added viewer zoom controls, selectable-text search with highlights and
  match navigation, existing PDF bookmark navigation, and persistent recent
  PDF paths capped at 20 entries.
- Added page-labeled selectable-text extraction and embedded image-to-PNG
  extraction with temporary-file validation and cancellation between pages.
- Added thumbnail-based split selection so users can choose specific pages
  visually in addition to page ranges and fixed-size groups.
- Added PDF password removal: the correct password is requested only when
  needed, a new unprotected copy is streamed to a temporary file, and the
  original is left unchanged. Tests cover output validation, source
  preservation, damaged input, no-overwrite handling, and a generated AES-256
  fixture with correct user/owner and wrong passwords.
- Added AES-256 PDF password protection with a required opening password,
  optional password for an already-protected source, a random ephemeral owner
  password, validated copy output, and password prompting in the viewer.
- Added lossless-first PDF compression with optional eBook, screen, and print
  image profiles. Each profile writes a separate PDF and validates its pages.
- Added text watermarks with adjustable opacity and validated-copy output.
  Watermarks are explicitly not presented as secure redaction.
- Added editing for PDF title, author, subject, and keywords, preserving other
  document metadata and validating the output before keeping it.
- Reworked the home screen into responsive, descriptive tool cards, fixed
  search so it only shows matching categories, and improved the empty recent
  files state.
- Added focused service and home-screen widget tests for these features.
- Configured the PDF engine to build only the required rendering capability
  with size-focused optimization, and added Rust toolchain setup to every CI
  job that compiles the engine.
- Enabled sandboxed macOS builds to read files explicitly selected by the
  user and save copies to a user-selected location, for both debug/profile
  and release builds.
- Added a native save-location action for generated PDFs, images, and extracted
  text so users can copy completed results out of the app's private documents
  folder. Android uses `file_picker`'s Storage Access Framework save stream;
  desktop uses the native `file_selector` save dialog.
- Added a tested copy helper that preserves output extensions and handles
  selecting the original location without duplicating the file.
- Installed Flutter source tag 3.50.1 and verified Dart 3.14.0.
- Generated Android, Windows, macOS, and Linux project scaffolding.
- Resolved app dependencies, including `pdfrx` 3.9.1 and `material_ui` 1.14.0.
- Added GitHub Actions builds for analysis/tests, Android APKs split by ABI,
  Android Play Store AAB, Windows, macOS, Linux x64, and Linux ARM64/aarch64.
- Added an ARM64 Linux bundle for Kali and other aarch64 distributions.
- Verified analysis, all 47 tests, and Android, Windows, macOS, Linux x64, and
  Linux ARM64 builds on commit `ebdbc2a331839481671b3fe6157e027385987bc1` in
  [run 53135432530](https://github.com/parvesh0e31/PDF-Toolbox-previous-or-first-build/actions/runs/53135432530).
- Measured the ARM64 APK file at 37,680,810 bytes (35.94 MiB), down from
  53,474,570 bytes (51.00 MiB) on the previous build: 29.5% smaller. The
  GitHub Actions artifact wrapper is compressed separately from the APK.
- Added a release workflow that only publishes assets after verifying the
  selected successful build run, exact commit SHA, and every platform job.
- Added an advanced image-to-PDF workspace with a live PDF preview,
  A3/A4/A5/Letter/Legal/custom page sizes, orientation, contain/cover/stretch
  fitting, DPI/JPEG quality/grayscale controls, image reorder and rotation,
  and optional AES-256 protection.
- Added a native permanent-redaction workflow for page-coordinate regions and
  page duplication in the organizer. Existing-text object replacement remains
  explicitly unimplemented rather than simulated.
- Added Office conversion, text/Markdown/HTML extraction, PDF/A and PDF/UA
  validation, signature verification, form fill/create/flatten, OCR/searchable
  PDF, reusable batch processing, consent-based AI chat, theme cycling,
  sharing, printing, and blank-page insertion.
- Added focused tests for advanced page insertion, fillable forms, and batch
  result isolation.

## Tested

- `dart format lib test`: passed.
- CI `flutter analyze`: passed with no issues.
- Local and CI `flutter test`: all 54 tests passed. Generated-file tests cover merge,
  split, page organization, range parsing, image conversion, text/image
  extraction, and recent-file storage. Password-removal tests cover AES-256
  user and owner passwords, wrong-password rejection, cleanup, and source
  preservation. Output-copy tests cover extension preservation, creating the
  selected copy, and selecting the source location.
- Password-protection tests cover AES-256 encryption, correct-password
  opening, wrong-password rejection, source preservation, no-overwrite
  behavior, and temporary-file cleanup.
- `flutter pub get`: passed.
- All five platform build jobs (Android, Windows, macOS, Linux x64, and Linux
  ARM64/aarch64) passed in the latest verification run.
- Attempted `flutter build macos`; Flutter could prepare its framework, but
  the app build stopped because full Xcode is not installed.

## Not tested

- App launch and interactive UI on the user's actual devices.
- Android Storage Access Framework save flow and desktop save dialogs through
  real user interaction; CI confirms the code builds, not the device UX.
- Large files, cross-platform PDF fidelity, accessibility,
  search and bookmark behavior against real user documents.
- Store signing with the user's release keys and a separate legal review of
  third-party notices for the exact packaged native binaries. Android APKs use
  the debug signing key; desktop builds are not publisher-signed.
- Actual Play Store upload, app installation, and interactive file-picker UX.
- Installer formats such as a Windows installer, macOS DMG, Linux AppImage, or
  Debian package; current desktop downloads are bundles.

## Remaining before wider distribution

- Install the latest Android ARM64 APK on a real device and verify saving to a
  user-selected location.
- Add the appropriate private signing keys before any Play Store or signed
  desktop release, and complete a separate legal review of native-binary
  notices.
- Decide which advanced operations are actually required. Safe, tested
  implementations are not currently selected for OCR, true redaction,
  existing-text replacement, signatures, or interactive form filling; the app
  intentionally has no misleading controls for them.
