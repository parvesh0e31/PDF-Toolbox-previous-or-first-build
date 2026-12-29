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
  merge screen, temporary-file output transaction, merge service, and
  generated-PDF tests.
- Installed Flutter source tag 3.50.1 and verified Dart 3.14.0.
- Generated Android, Windows, macOS, and Linux project scaffolding.
- Resolved app dependencies, including `pdfrx` 3.9.1 and `material_ui` 1.14.0.
- Started the split implementation: every page, page ranges, and every N pages,
  with page-count validation and cancellation support.
- Added GitHub Actions jobs for analysis/tests and per-platform builds. The
  workflow has not run yet; its artifacts are app bundles, not final
  installers.

## Tested

- `dart format lib test`: passed.
- `flutter analyze`: passed with no issues.
- `flutter test`: passed; merge, split, range parsing, and output transaction
  tests use generated PDFs and temporary files.
- `flutter pub get`: passed.
- Attempted `flutter build macos`; Flutter could prepare its framework, but
  the app build stopped because full Xcode is not installed.

## Not tested

- App launch and interactive UI on a real device.
- Android, Windows, macOS, and Linux application builds. The macOS attempt
  stopped before producing an app; Android SDK and full Xcode are unavailable
  on this host, while Windows/Linux need their matching operating systems.
- GitHub Actions build jobs; they need a GitHub run to verify.
- Large/damaged/encrypted files, cross-platform PDF fidelity, accessibility,
  and operations other than basic viewing and merging.
- Requested installer formats, signing, complete license notices, and
  distribution readiness.

## Next

1. Use a macOS runner with full Xcode and Android SDK, plus Windows/Linux
   runners, to verify the open-and-merge foundation on all targets.
2. Complete user-directed output saving/sharing and improve the initial
   screens before declaring the foundation ready.
3. Add supported PDF features one at a time, with generated-file tests and a
   progress entry after each feature.
4. Package installers and prepare signing instructions and license notices
   before claiming release readiness.
