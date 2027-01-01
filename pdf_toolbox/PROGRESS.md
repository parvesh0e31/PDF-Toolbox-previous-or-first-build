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
- Enabled sandboxed macOS builds to read files explicitly selected by the
  user and save copies to a user-selected location, for both debug/profile
  and release builds.
- Added a native save-location action for generated PDFs, images, and extracted
  text so users can copy completed results out of the app's private documents
  folder.
- Added a tested copy helper that preserves output extensions and handles
  selecting the original location without duplicating the file.
- Installed Flutter source tag 3.50.1 and verified Dart 3.14.0.
- Generated Android, Windows, macOS, and Linux project scaffolding.
- Resolved app dependencies, including `pdfrx` 3.9.1 and `material_ui` 1.14.0.
- Added GitHub Actions jobs for analysis/tests and per-platform builds. The
  latest checked run for the previously pushed commit passed analysis/tests,
  Android, Windows, and Linux; its macOS job was cancelled. Those results do
  not cover the newer local commits. Its artifacts are app bundles, not final
  installers.
- Added a native Linux ARM64 GitHub Actions build and downloadable bundle for
  aarch64 distributions, including Kali Linux. Its first build must complete
  in CI before the artifact is confirmed.

## Tested

- `dart format lib test`: passed.
- `flutter analyze`: passed with no issues.
- `flutter test`: passed; merge, split, page organization, range parsing, and
  image conversion, text/image extraction, and recent-file store tests use
  generated files. Password removal also passed tests for AES-256 user and
  owner passwords, wrong-password rejection, cleanup, and source preservation.
  Output-copy tests cover extension preservation, creating the selected copy,
  and selecting the source location. The   suite reports 40 passing tests.
- Password-protection tests cover AES-256 encryption, correct-password
  opening, wrong-password rejection, source preservation, no-overwrite
  behavior, and temporary-file cleanup.
- `flutter pub get`: passed.
- Attempted `flutter build macos`; Flutter could prepare its framework, but
  the app build stopped because full Xcode is not installed.

## Not tested

- App launch and interactive UI on a real device.
- Not yet tested the native save-location dialog on real devices/desktop
  builds. The entitlement property lists validate, but the currently
  downloaded app predates these file access changes.
- Current-revision Android, Windows, macOS, and Linux application builds. An
  older pushed revision passed Android, Windows, and Linux CI builds, but its
  macOS job was cancelled. This host lacks the Android SDK and full Xcode;
  Windows/Linux need their matching operating systems.
- Large files, cross-platform PDF fidelity, accessibility,
  search and bookmark behavior against real user documents, and UI interaction
  on real devices.
- Requested installer formats, signing, complete license notices, and
  distribution readiness.

## Next

1. Push the newer local commits, then inspect Actions for the current-revision
   builds and resolve any failures.
2. Add user-selected output saving/sharing and package the requested
   installers.
3. Implement any remaining feasible operations without adding fake controls.
4. Prepare signing instructions and complete dependency notices before
   claiming release readiness.
