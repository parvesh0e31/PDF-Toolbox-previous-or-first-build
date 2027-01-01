# Project decisions

This file records implementation choices so the project can be continued
without requiring the owner to know Flutter or PDF internals.

## Product and privacy

- Keep the new app in `pdf_toolbox/`; do not move, edit, or copy any old sample
  PDFs or personal documents.
- Process documents locally. Do not add accounts, uploads, analytics, ads, or
  network document handling.
- Never modify source PDFs. Create output in a temporary file in the
  destination directory, validate it, and rename it only after success.
- Never store passwords or PDF contents in logs, settings, or recent-file
  metadata.

## Technology

- Use Flutter/Dart with Material 3 and a blue seed color.
- Use `pdfrx` 3.9.1 / PDFium for viewing and only those PDF operations that its
  current documented APIs support and tests verify.
- Use a pure-Dart package for image conversion and PDF creation when it
  preserves image orientation/transparency correctly.
- Do not use Syncfusion commercial/community-license packages or any paid
  service. Re-check every direct and transitive dependency license before
  publishing.
- Use feature-gated implementation, not placeholder buttons. A feature that
  cannot be implemented reliably stays out of the UI and is marked Not done.

## Platforms and distribution

- Flutter targets: Android, Windows, macOS, and Linux.
- Build each platform on its own GitHub Actions runner. Do not infer success
  from a workflow file; report actual workflow results only.
- Unsigned/test artifacts are acceptable until a user-provided signing key is
  available. Never generate, request, or commit signing secrets.
- Windows and Linux native builds cannot be produced on this macOS host; those
  are CI build targets. Android also requires Android SDK tooling.

## Engineering

- Keep UI, PDF operations, and file handling in separate folders.
- Use small generated PDFs for tests and never make tests depend on user files.
- Add features one at a time; update `PROGRESS.md` and make local commits after
  coherent, tested milestones.
- Do not claim compatibility or correctness beyond the platforms and sample
  files actually tested.
