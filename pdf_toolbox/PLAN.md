# PDF Toolbox rebuild plan

## Goal

Build a privacy-first Flutter desktop/mobile app in this new `pdf_toolbox/`
folder. The existing Python app and its sample documents are reference-only;
none of those PDFs or personal files are copied.

## Delivery order

1. **Foundation:** create the Flutter project, establish the Material 3 shell,
   add local file opening and PDF viewing, and implement/test PDF merging.
   Enable Android, Windows, macOS, and Linux targets. Add CI jobs that build on
   each operating system because Windows and Linux builds cannot be validated
   on this macOS host.
2. **Phase 1:** implement supported PDF operations in small steps: split,
   organize pages, PDF-to-image export, images-to-PDF, and encryption only if a
   distributable free library can be verified for all four targets. Each
   operation gets generated-file tests and a progress update.
3. **Phase 2:** add viewer features and operations only after verifying that
   they preserve document content and work on all required targets.
4. **Phase 3:** keep existing-text replacement and true redaction out of the
   UI unless a tested implementation can remove/change underlying PDF content
   correctly. Document the limitations and status either way.
5. **Release:** add translation resources, accessibility checks, app icon and
   version, packaging scripts/workflows, complete dependency notices, and
   beginner-friendly build/install instructions.

## First screen sketches

### Desktop

```text
+-----------------------------------------------------------------------+
| PDF Toolbox                          Search tools...     [Open PDF]   |
+------------------+----------------------------------------------------+
| Home             | Organize             Convert                       |
| Recent           | [Merge] [Split]       [PDF to Images] [Images to PDF]|
|                  | Edit                  Secure                        |
|                  | [Viewer]              [Protect] [Unlock]            |
|                  |                                                    |
|                  | Recent files                                       |
+------------------+----------------------------------------------------+
```

### Android

```text
+--------------------------------------+
| PDF Toolbox              [Search]    |
|                                      |
|          [      Open PDF      ]      |
| Organize   [Merge] [Split] [Pages]   |
| Convert    [PDF to images] [Images]  |
| Edit       [Viewer]                  |
| Secure     [Protect] [Unlock]        |
| Recent files                         |
+--------------------------------------+
|         Home      Recent      Tools  |
+--------------------------------------+
```

### Common tool flow

```text
Choose local file(s) -> preview -> options -> run with progress/cancel
-> save a new file -> open / share / save-as
```

## Validation strategy

- Generate small PDFs inside tests; never use the old repository's PDFs.
- Test file safety: inputs stay unchanged, temporary outputs are cleaned on
  failure, and only successful results are renamed into place.
- Run Dart format, analyzer, and focused unit tests after each operation.
- Build Android, Windows, macOS, and Linux on their matching CI runners.
- This Mac can only directly validate macOS and (if the Android SDK is
  installed) Android. A configured CI workflow is not proof of a successful
  build until its run completes.
- Record every tested platform and every platform not tested in
  `PROGRESS.md`.

## Current host setup

Flutter 3.50.1 and Dart 3.14.0 are installed. The host can run Dart analysis
and generated-file tests. A macOS build was attempted but could not continue
because full Xcode is not installed. Android SDK is also unavailable here;
Windows and Linux builds must run on matching hosts. See `PROGRESS.md` for
actual validation results.
