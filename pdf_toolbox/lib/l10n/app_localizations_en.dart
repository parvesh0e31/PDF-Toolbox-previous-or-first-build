// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'PDF Toolbox';

  @override
  String get home => 'Home';

  @override
  String get recent => 'Recent';

  @override
  String get searchTools => 'Search tools';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get homeDescription =>
      'Private, practical PDF tools for your everyday documents.';

  @override
  String get openPdf => 'Open PDF';

  @override
  String get organize => 'Organize';

  @override
  String get mergePdfs => 'Merge PDFs';

  @override
  String get addPdfs => 'Add PDFs';

  @override
  String get merge => 'Merge';

  @override
  String get remove => 'Remove';

  @override
  String get noPdfsSelected => 'No PDFs selected yet.';

  @override
  String get selectAtLeastTwo => 'Choose at least two PDF files to merge.';

  @override
  String get choosePdfFiles => 'Choose PDF files';

  @override
  String get mergedSuccessfully => 'Merged PDF saved';

  @override
  String get open => 'Open';

  @override
  String get cancel => 'Cancel';

  @override
  String get merging => 'Merging PDFs…';

  @override
  String get noRecentFiles =>
      'PDFs you open will appear here during this session.';

  @override
  String get pdfOpenError => 'Could not open this PDF.';

  @override
  String get mergeError => 'Could not merge these PDFs.';

  @override
  String get filePathUnavailable =>
      'The selected file is not available as a local file.';

  @override
  String get emptySearch => 'No matching tools.';

  @override
  String get splitPdfs => 'Split PDF';

  @override
  String get selectPdf => 'Choose a PDF';

  @override
  String get selectPdfFirst => 'Choose a PDF first.';

  @override
  String pageCount(int count) {
    return 'Pages: $count';
  }

  @override
  String get preview => 'Preview';

  @override
  String get splitMode => 'Split method';

  @override
  String get everyPage => 'One PDF per page';

  @override
  String get byPageRange => 'By page range';

  @override
  String get everyNPages => 'Every N pages';

  @override
  String get pageRanges => 'Page ranges';

  @override
  String get pageRangesHint => 'Example: 1-3,5-7';

  @override
  String get pagesPerFile => 'Pages per PDF';

  @override
  String get splitOutputLocation =>
      'Output files are saved in the app\'s documents folder.';

  @override
  String get enterPositivePageCount =>
      'Enter a whole number greater than zero.';

  @override
  String get split => 'Split';

  @override
  String get splitting => 'Splitting...';

  @override
  String get splitError => 'Could not split this PDF:';

  @override
  String get managePages => 'Organize pages';

  @override
  String get rotateSelected => 'Rotate selected';

  @override
  String get deleteSelected => 'Delete selected';

  @override
  String get extractSelected => 'Extract selected';

  @override
  String selectedPageCount(int count) {
    return 'Selected: $count';
  }

  @override
  String get dragPagesToReorder => 'Tap pages to select them. Drag to reorder.';

  @override
  String get rotationApplied => 'Will be rotated in the saved copy';

  @override
  String pageNumber(int number) {
    return 'Page $number';
  }

  @override
  String get keepAtLeastOnePage => 'Keep at least one page in the saved copy.';

  @override
  String get selectPagesToExtract => 'Select one or more pages to extract.';

  @override
  String get saveOrganizedCopy => 'Save organized copy';

  @override
  String get pageOperationError => 'Could not process these pages:';

  @override
  String get convert => 'Convert';

  @override
  String get pdfToImages => 'PDF to images';

  @override
  String get imageDpi => 'Image resolution';

  @override
  String get imageFormat => 'Image format';

  @override
  String get imageOutputLocation =>
      'Images are saved in the app\'s documents folder.';

  @override
  String get pdfContainsNoPages => 'This PDF has no pages.';

  @override
  String get pdfToImagesError => 'Could not export PDF pages:';

  @override
  String get export => 'Export images';

  @override
  String get exporting => 'Exporting images...';

  @override
  String exportProgress(int completed, int total) {
    return '$completed of $total pages exported';
  }

  @override
  String get imagesToPdf => 'Images to PDF';

  @override
  String get addImages => 'Add images';

  @override
  String get pageSize => 'PDF page size';

  @override
  String get a4AutomaticOrientation => 'A4, match image orientation';

  @override
  String get letterAutomaticOrientation => 'Letter, match image orientation';

  @override
  String get fitImagePageSize => 'Fit page to image';

  @override
  String marginMillimeters(int margin) {
    return 'Page margins: $margin mm';
  }

  @override
  String get imagesToPdfHelp =>
      'Images are ordered as shown. Transparency is placed on white and photo rotation is corrected.';

  @override
  String get noImagesSelected => 'No images selected yet.';

  @override
  String get selectImagesFirst => 'Choose one or more images first.';

  @override
  String get imagesToPdfError => 'Could not create a PDF from these images:';

  @override
  String get createPdf => 'Create PDF';

  @override
  String get creatingPdf => 'Creating PDF...';

  @override
  String get recentFilesError => 'Could not update the recent-file list:';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get bookmarkLoadError => 'Could not load bookmarks:';

  @override
  String get noBookmarks => 'This PDF has no bookmarks.';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get searchInPdf => 'Search in PDF';

  @override
  String get previousMatch => 'Previous match';

  @override
  String get nextMatch => 'Next match';

  @override
  String get extractContent => 'Extract text and images';

  @override
  String get extractText => 'Text';

  @override
  String get extractImages => 'Images';

  @override
  String get extractContentHelp =>
      'Text extraction reads selectable text; it does not recognize scanned pages. Image extraction saves embedded image objects, not a screenshot of the whole page.';

  @override
  String get extract => 'Extract';

  @override
  String get extracting => 'Extracting...';

  @override
  String extractProgress(int completed, int total) {
    return 'Processed $completed of $total pages';
  }

  @override
  String get extractError => 'Could not extract PDF content:';

  @override
  String get noEmbeddedImages => 'No embedded images were found in this PDF.';

  @override
  String get extractedText => 'Extracted text';

  @override
  String get close => 'Close';

  @override
  String get edit => 'Edit';

  @override
  String get secure => 'Secure';

  @override
  String get addPassword => 'Add PDF password';

  @override
  String get protectingPdf => 'Adding password...';

  @override
  String get passwordProtectionHelp =>
      'Create an AES-256 encrypted copy of your PDF. The original is not changed, and passwords are not saved.';

  @override
  String get newPassword => 'New password (at least 8 characters)';

  @override
  String get confirmNewPassword => 'Confirm new password';

  @override
  String get existingPasswordOptional => 'Existing PDF password (if needed)';

  @override
  String get passwordMinimumLength =>
      'Use a password at least 8 characters long.';

  @override
  String get passwordsDoNotMatch => 'The passwords do not match.';

  @override
  String get passwordProtectionError => 'Could not add PDF password:';

  @override
  String get removePassword => 'Remove PDF password';

  @override
  String get removingPassword => 'Removing password...';

  @override
  String get passwordRemovalHelp =>
      'Enter the correct document password when asked. A new unprotected copy is created; the original is not changed. The password is not saved.';

  @override
  String get pdfPasswordRequired => 'Enter the PDF password';

  @override
  String get password => 'Password';

  @override
  String get continueAction => 'Continue';

  @override
  String get passwordRemovalError => 'Could not remove PDF protection:';

  @override
  String get selectPages => 'Select pages';

  @override
  String get choosePagesToSplit => 'Select at least one page to split.';

  @override
  String get saveCopy => 'Save a copy';

  @override
  String get savingCopy => 'Saving...';

  @override
  String outputSavedTo(String path) {
    return 'Saved copy to $path';
  }

  @override
  String get outputSaveError => 'Could not save a copy:';

  @override
  String get outputAlreadyAtLocation => 'The file is already at that location.';

  @override
  String get mergeDescription => 'Combine several documents into one PDF.';

  @override
  String get splitDescription =>
      'Save page ranges or individual pages as new PDFs.';

  @override
  String get managePagesDescription =>
      'Reorder, rotate, remove, or extract pages.';

  @override
  String get pdfToImagesDescription => 'Export PDF pages as image files.';

  @override
  String get imagesToPdfDescription => 'Create a PDF from selected images.';

  @override
  String get extractDescription => 'Save selectable text or embedded images.';

  @override
  String get addPasswordDescription =>
      'Protect a copy with AES-256 encryption.';

  @override
  String get removePasswordDescription =>
      'Create an unprotected copy with the correct password.';

  @override
  String get compressPdf => 'Compress PDF';

  @override
  String get compressDescription =>
      'Reduce file size with a lossless option and image presets.';

  @override
  String get addWatermark => 'Add text watermark';

  @override
  String get watermarkDescription => 'Stamp readable text across every page.';

  @override
  String get editMetadata => 'Edit PDF details';

  @override
  String get metadataDescription =>
      'Update the title, author, subject, and keywords.';

  @override
  String get compressionPreset => 'Compression profile';

  @override
  String get compressionLossless => 'Lossless (preserve image quality)';

  @override
  String get compressionEbook => 'eBook (smaller images)';

  @override
  String get compressionScreen => 'Screen (smallest images)';

  @override
  String get compressionPrint => 'Print (higher image quality)';

  @override
  String get compressionHelp =>
      'Lossless is selected by default. Other profiles may reduce image quality to shrink the PDF. The original file is never changed.';

  @override
  String get watermarkText => 'Watermark text';

  @override
  String watermarkOpacity(String opacity) {
    return 'Opacity: $opacity';
  }

  @override
  String get watermarkHelp =>
      'The text is added to every page in the saved copy. It does not remove or redact the original page content.';

  @override
  String get watermarkTextRequired => 'Enter text to add as a watermark.';

  @override
  String get metadataTitle => 'Title';

  @override
  String get metadataAuthor => 'Author';

  @override
  String get metadataSubject => 'Subject';

  @override
  String get metadataKeywords => 'Keywords';

  @override
  String get metadataHelp =>
      'Empty fields are removed from the saved copy. Other existing document details are preserved.';

  @override
  String get processingPdf => 'Processing PDF...';

  @override
  String get pdfEditError => 'Could not process this PDF:';

  @override
  String get pdfOutputInAppFolder =>
      'A new copy is saved in the app\'s documents folder.';
}
