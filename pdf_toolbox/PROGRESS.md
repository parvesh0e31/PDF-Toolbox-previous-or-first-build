# Progress

Last updated: 2026-12-29

## Done

- Created an isolated `pdf_toolbox/` project area; no files from the old
  repository were copied.
- Wrote `PLAN.md`, `DECISIONS.md`, and the first documentation-based feature
  feasibility table in `LIBRARIES.md`.
- Confirmed current `pdfrx` documents Android, Windows, macOS, and Linux
  support, plus PDF viewing and page manipulation.
- Confirmed `pdfrx` has a `removeSecurity: true` save option after a document
  has been opened; AES-256 password creation is still unverified.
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
  original is left unchanged. Generated unencrypted-file tests cover output
  validation, source preservation, damaged input, and no-overwrite handling.
  A generated AES-256 fixture also verifies correct user and owner passwords
  and wrong-password cleanup.
- Installed Flutter source tag 3.50.1 and verified Dart 3.14.0.
- Generated Android, Windows, macOS, and Linux project scaffolding.
- Resolved app dependencies, including `pdfrx` 3.9.1 and `material_ui` 1.14.0.
- Added GitHub Actions jobs for analysis/tests and per-platform builds. The
  first run's analysis and tests passed; the four platform jobs have not yet
  all completed. Its artifacts are app bundles, not final installers.

## Tested

- `dart format lib test`: passed.
- `flutter analyze`: passed with no issues.
- `flutter test`: passed; merge, split, page organization, range parsing, and
  image conversion, text/image extraction, and recent-file store tests use
  generated files. Password removal also passed tests for AES-256 user and
  owner passwords, wrong-password rejection, cleanup, and source preservation.
- `flutter pub get`: passed.
- Attempted `flutter build macos`; Flutter could prepare its framework, but
  the app build stopped because full Xcode is not installed.

## Not tested

- App launch and interactive UI on a real device.
- Android, Windows, macOS, and Linux application builds. The macOS attempt
  stopped before producing an app; Android SDK and full Xcode are unavailable
  on this host, while Windows/Linux need their matching operating systems.
- The GitHub Actions workflow's Android, Windows, macOS, and Linux builds are
  pending or in progress; the run must finish to verify them.
- Large files, cross-platform PDF fidelity, accessibility,
  search and bookmark behavior against real user documents, and UI interaction
  on real devices.
- Requested installer formats, signing, complete license notices, and
  distribution readiness.

## Next

1. Verify and repair all four platform builds based on the active Actions run.
2. Add user-selected output saving/sharing, polish the app screens, and package
   the requested installers.
3. Implement any remaining feasible operations without adding fake controls.
5. Prepare signing instructions and complete dependency notices before
   claiming release readiness.
