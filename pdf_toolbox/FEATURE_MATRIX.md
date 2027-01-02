# PDF Toolbox feature support matrix

| Feature | Android | Windows | macOS | Linux | Status |
|---|---|---|---|---|---|
| Open and render PDF | Yes | Yes | Yes | Yes | Implemented |
| Merge, split, reorder, rotate, delete, extract | Yes | Yes | Yes | Yes | Implemented |
| Insert blank pages | Yes | Yes | Yes | Yes | Implemented |
| Insert pages from another PDF | Yes | Yes | Yes | Yes | Processing service implemented; dedicated UI pending |
| PDF to image | Yes | Yes | Yes | Yes | Implemented |
| Image to PDF | Yes | Yes | Yes | Yes | Implemented |
| Live image-to-PDF preview | Yes | Yes | Yes | Yes | Implemented |
| Compression, watermark, metadata | Yes | Yes | Yes | Yes | Implemented |
| Password protect/remove | Yes | Yes | Yes | Yes | Implemented |
| Text/Markdown/HTML extraction | Yes | Yes | Yes | Yes | Implemented |
| PDF to DOCX/XLSX/PPTX | Yes | Yes | Yes | Yes | Engine capability enabled; requires real-format validation |
| DOCX/XLSX/PPTX to PDF | Yes | Yes | Yes | Yes | Engine capability enabled; requires real-format validation |
| PDF/A-2b validation and conversion | Yes | Yes | Yes | Yes | Implemented |
| PDF/UA validation | Yes | Yes | Yes | Yes | Implemented |
| Signature verification | Yes | Yes | Yes | Yes | Implemented |
| Signature creation | Requires certificate | Requires certificate | Requires certificate | Requires certificate | Credentials API available; UI requires private certificate workflow |
| Form inspect/fill/flatten/create | Yes | Yes | Yes | Yes | Implemented for AcroForms and generated sample fields |
| Import/export form data | Yes | Yes | Yes | Yes | Core export implemented |
| Visual form designer | Partial | Partial | Partial | Partial | Generated form and field fill UI exist; arbitrary existing-page placement pending |
| Permanent coordinate redaction | Yes | Yes | Yes | Yes | Implemented |
| Visual drag-to-select redaction | Partial | Partial | Partial | Partial | Coordinate workflow only |
| OCR text extraction | Native provider | Native provider | Native provider | Tesseract runtime | Implemented |
| Searchable OCR PDF | Native provider | Native provider | Native provider | Tesseract runtime | Implemented as raster pages with invisible text |
| Camera document scanning | Android; partial other platforms | Not supported | Not supported | Not supported | Camera dependency added; dedicated scan UI pending |
| Batch compress/watermark/protect/extract | Yes | Yes | Yes | Yes | Implemented |
| Batch cancellation/failure recovery | Partial | Partial | Partial | Partial | Per-file failure isolation; dedicated cancel control pending |
| AI chat | Optional | Optional | Optional | Optional | Consent-based OpenAI-compatible endpoint |
| Summarize/translate/extract AI | Optional | Optional | Optional | Optional | Generic chat endpoint; dedicated prompts pending |
| Printing | Yes | Yes | Yes | Yes | PDF print preview |
| Sharing | Yes | Yes | Yes | Yes | Native share API |
| Dark/system theme | Yes | Yes | Yes | Yes | Implemented |
| Existing-text object editing | Not verified | Not verified | Not verified | Not verified | Not implemented honestly |
| Annotation editing | Partial | Partial | Partial | Partial | Flatten and stamp APIs exist; visual editor pending |
| OCR table extraction | Provider-dependent | Provider-dependent | Provider-dependent | Provider-dependent | Text extraction only |
| AI document upload privacy | Explicit consent | Explicit consent | Explicit consent | Explicit consent | Text-only upload only after consent |
