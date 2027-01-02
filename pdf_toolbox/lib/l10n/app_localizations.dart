import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'PDF Toolbox'**
  String get appTitle;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @recent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recent;

  /// No description provided for @searchTools.
  ///
  /// In en, this message translates to:
  /// **'Search tools'**
  String get searchTools;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @homeDescription.
  ///
  /// In en, this message translates to:
  /// **'Private, practical PDF tools for your everyday documents.'**
  String get homeDescription;

  /// No description provided for @openPdf.
  ///
  /// In en, this message translates to:
  /// **'Open PDF'**
  String get openPdf;

  /// No description provided for @organize.
  ///
  /// In en, this message translates to:
  /// **'Organize'**
  String get organize;

  /// No description provided for @mergePdfs.
  ///
  /// In en, this message translates to:
  /// **'Merge PDFs'**
  String get mergePdfs;

  /// No description provided for @addPdfs.
  ///
  /// In en, this message translates to:
  /// **'Add PDFs'**
  String get addPdfs;

  /// No description provided for @merge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get merge;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @noPdfsSelected.
  ///
  /// In en, this message translates to:
  /// **'No PDFs selected yet.'**
  String get noPdfsSelected;

  /// No description provided for @selectAtLeastTwo.
  ///
  /// In en, this message translates to:
  /// **'Choose at least two PDF files to merge.'**
  String get selectAtLeastTwo;

  /// No description provided for @choosePdfFiles.
  ///
  /// In en, this message translates to:
  /// **'Choose PDF files'**
  String get choosePdfFiles;

  /// No description provided for @mergedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Merged PDF saved'**
  String get mergedSuccessfully;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @merging.
  ///
  /// In en, this message translates to:
  /// **'Merging PDFs…'**
  String get merging;

  /// No description provided for @noRecentFiles.
  ///
  /// In en, this message translates to:
  /// **'PDFs you open will appear here during this session.'**
  String get noRecentFiles;

  /// No description provided for @pdfOpenError.
  ///
  /// In en, this message translates to:
  /// **'Could not open this PDF.'**
  String get pdfOpenError;

  /// No description provided for @mergeError.
  ///
  /// In en, this message translates to:
  /// **'Could not merge these PDFs.'**
  String get mergeError;

  /// No description provided for @filePathUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The selected file is not available as a local file.'**
  String get filePathUnavailable;

  /// No description provided for @emptySearch.
  ///
  /// In en, this message translates to:
  /// **'No matching tools.'**
  String get emptySearch;

  /// No description provided for @splitPdfs.
  ///
  /// In en, this message translates to:
  /// **'Split PDF'**
  String get splitPdfs;

  /// No description provided for @selectPdf.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF'**
  String get selectPdf;

  /// No description provided for @selectPdfFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF first.'**
  String get selectPdfFirst;

  /// No description provided for @pageCount.
  ///
  /// In en, this message translates to:
  /// **'Pages: {count}'**
  String pageCount(int count);

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @splitMode.
  ///
  /// In en, this message translates to:
  /// **'Split method'**
  String get splitMode;

  /// No description provided for @everyPage.
  ///
  /// In en, this message translates to:
  /// **'One PDF per page'**
  String get everyPage;

  /// No description provided for @byPageRange.
  ///
  /// In en, this message translates to:
  /// **'By page range'**
  String get byPageRange;

  /// No description provided for @everyNPages.
  ///
  /// In en, this message translates to:
  /// **'Every N pages'**
  String get everyNPages;

  /// No description provided for @pageRanges.
  ///
  /// In en, this message translates to:
  /// **'Page ranges'**
  String get pageRanges;

  /// No description provided for @pageRangesHint.
  ///
  /// In en, this message translates to:
  /// **'Example: 1-3,5-7'**
  String get pageRangesHint;

  /// No description provided for @pagesPerFile.
  ///
  /// In en, this message translates to:
  /// **'Pages per PDF'**
  String get pagesPerFile;

  /// No description provided for @splitOutputLocation.
  ///
  /// In en, this message translates to:
  /// **'Output files are saved in the app\'s documents folder.'**
  String get splitOutputLocation;

  /// No description provided for @enterPositivePageCount.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number greater than zero.'**
  String get enterPositivePageCount;

  /// No description provided for @split.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get split;

  /// No description provided for @splitting.
  ///
  /// In en, this message translates to:
  /// **'Splitting...'**
  String get splitting;

  /// No description provided for @splitError.
  ///
  /// In en, this message translates to:
  /// **'Could not split this PDF:'**
  String get splitError;

  /// No description provided for @managePages.
  ///
  /// In en, this message translates to:
  /// **'Organize pages'**
  String get managePages;

  /// No description provided for @rotateSelected.
  ///
  /// In en, this message translates to:
  /// **'Rotate selected'**
  String get rotateSelected;

  /// No description provided for @deleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get deleteSelected;

  /// No description provided for @extractSelected.
  ///
  /// In en, this message translates to:
  /// **'Extract selected'**
  String get extractSelected;

  /// No description provided for @selectedPageCount.
  ///
  /// In en, this message translates to:
  /// **'Selected: {count}'**
  String selectedPageCount(int count);

  /// No description provided for @dragPagesToReorder.
  ///
  /// In en, this message translates to:
  /// **'Tap pages to select them. Drag to reorder.'**
  String get dragPagesToReorder;

  /// No description provided for @rotationApplied.
  ///
  /// In en, this message translates to:
  /// **'Will be rotated in the saved copy'**
  String get rotationApplied;

  /// No description provided for @pageNumber.
  ///
  /// In en, this message translates to:
  /// **'Page {number}'**
  String pageNumber(int number);

  /// No description provided for @keepAtLeastOnePage.
  ///
  /// In en, this message translates to:
  /// **'Keep at least one page in the saved copy.'**
  String get keepAtLeastOnePage;

  /// No description provided for @selectPagesToExtract.
  ///
  /// In en, this message translates to:
  /// **'Select one or more pages to extract.'**
  String get selectPagesToExtract;

  /// No description provided for @saveOrganizedCopy.
  ///
  /// In en, this message translates to:
  /// **'Save organized copy'**
  String get saveOrganizedCopy;

  /// No description provided for @pageOperationError.
  ///
  /// In en, this message translates to:
  /// **'Could not process these pages:'**
  String get pageOperationError;

  /// No description provided for @convert.
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get convert;

  /// No description provided for @pdfToImages.
  ///
  /// In en, this message translates to:
  /// **'PDF to images'**
  String get pdfToImages;

  /// No description provided for @imageDpi.
  ///
  /// In en, this message translates to:
  /// **'Image resolution'**
  String get imageDpi;

  /// No description provided for @imageFormat.
  ///
  /// In en, this message translates to:
  /// **'Image format'**
  String get imageFormat;

  /// No description provided for @imageOutputLocation.
  ///
  /// In en, this message translates to:
  /// **'Images are saved in the app\'s documents folder.'**
  String get imageOutputLocation;

  /// No description provided for @pdfContainsNoPages.
  ///
  /// In en, this message translates to:
  /// **'This PDF has no pages.'**
  String get pdfContainsNoPages;

  /// No description provided for @pdfToImagesError.
  ///
  /// In en, this message translates to:
  /// **'Could not export PDF pages:'**
  String get pdfToImagesError;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export images'**
  String get export;

  /// No description provided for @exporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting images...'**
  String get exporting;

  /// No description provided for @exportProgress.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total} pages exported'**
  String exportProgress(int completed, int total);

  /// No description provided for @imagesToPdf.
  ///
  /// In en, this message translates to:
  /// **'Images to PDF'**
  String get imagesToPdf;

  /// No description provided for @addImages.
  ///
  /// In en, this message translates to:
  /// **'Add images'**
  String get addImages;

  /// No description provided for @pageSize.
  ///
  /// In en, this message translates to:
  /// **'PDF page size'**
  String get pageSize;

  /// No description provided for @a4AutomaticOrientation.
  ///
  /// In en, this message translates to:
  /// **'A4, match image orientation'**
  String get a4AutomaticOrientation;

  /// No description provided for @letterAutomaticOrientation.
  ///
  /// In en, this message translates to:
  /// **'Letter, match image orientation'**
  String get letterAutomaticOrientation;

  /// No description provided for @fitImagePageSize.
  ///
  /// In en, this message translates to:
  /// **'Fit page to image'**
  String get fitImagePageSize;

  /// No description provided for @marginMillimeters.
  ///
  /// In en, this message translates to:
  /// **'Page margins: {margin} mm'**
  String marginMillimeters(int margin);

  /// No description provided for @imagesToPdfHelp.
  ///
  /// In en, this message translates to:
  /// **'Images are ordered as shown. Transparency is placed on white and photo rotation is corrected.'**
  String get imagesToPdfHelp;

  /// No description provided for @noImagesSelected.
  ///
  /// In en, this message translates to:
  /// **'No images selected yet.'**
  String get noImagesSelected;

  /// No description provided for @selectImagesFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose one or more images first.'**
  String get selectImagesFirst;

  /// No description provided for @imagesToPdfError.
  ///
  /// In en, this message translates to:
  /// **'Could not create a PDF from these images:'**
  String get imagesToPdfError;

  /// No description provided for @createPdf.
  ///
  /// In en, this message translates to:
  /// **'Create PDF'**
  String get createPdf;

  /// No description provided for @creatingPdf.
  ///
  /// In en, this message translates to:
  /// **'Creating PDF...'**
  String get creatingPdf;

  /// No description provided for @recentFilesError.
  ///
  /// In en, this message translates to:
  /// **'Could not update the recent-file list:'**
  String get recentFilesError;

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @bookmarkLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load bookmarks:'**
  String get bookmarkLoadError;

  /// No description provided for @noBookmarks.
  ///
  /// In en, this message translates to:
  /// **'This PDF has no bookmarks.'**
  String get noBookmarks;

  /// No description provided for @zoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get zoomOut;

  /// No description provided for @searchInPdf.
  ///
  /// In en, this message translates to:
  /// **'Search in PDF'**
  String get searchInPdf;

  /// No description provided for @previousMatch.
  ///
  /// In en, this message translates to:
  /// **'Previous match'**
  String get previousMatch;

  /// No description provided for @nextMatch.
  ///
  /// In en, this message translates to:
  /// **'Next match'**
  String get nextMatch;

  /// No description provided for @extractContent.
  ///
  /// In en, this message translates to:
  /// **'Extract text and images'**
  String get extractContent;

  /// No description provided for @extractText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get extractText;

  /// No description provided for @extractImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get extractImages;

  /// No description provided for @extractContentHelp.
  ///
  /// In en, this message translates to:
  /// **'Text extraction reads selectable text; it does not recognize scanned pages. Image extraction saves embedded image objects, not a screenshot of the whole page.'**
  String get extractContentHelp;

  /// No description provided for @extract.
  ///
  /// In en, this message translates to:
  /// **'Extract'**
  String get extract;

  /// No description provided for @extracting.
  ///
  /// In en, this message translates to:
  /// **'Extracting...'**
  String get extracting;

  /// No description provided for @extractProgress.
  ///
  /// In en, this message translates to:
  /// **'Processed {completed} of {total} pages'**
  String extractProgress(int completed, int total);

  /// No description provided for @extractError.
  ///
  /// In en, this message translates to:
  /// **'Could not extract PDF content:'**
  String get extractError;

  /// No description provided for @noEmbeddedImages.
  ///
  /// In en, this message translates to:
  /// **'No embedded images were found in this PDF.'**
  String get noEmbeddedImages;

  /// No description provided for @extractedText.
  ///
  /// In en, this message translates to:
  /// **'Extracted text'**
  String get extractedText;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @secure.
  ///
  /// In en, this message translates to:
  /// **'Secure'**
  String get secure;

  /// No description provided for @addPassword.
  ///
  /// In en, this message translates to:
  /// **'Add PDF password'**
  String get addPassword;

  /// No description provided for @protectingPdf.
  ///
  /// In en, this message translates to:
  /// **'Adding password...'**
  String get protectingPdf;

  /// No description provided for @passwordProtectionHelp.
  ///
  /// In en, this message translates to:
  /// **'Create an AES-256 encrypted copy of your PDF. The original is not changed, and passwords are not saved.'**
  String get passwordProtectionHelp;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password (at least 8 characters)'**
  String get newPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmNewPassword;

  /// No description provided for @existingPasswordOptional.
  ///
  /// In en, this message translates to:
  /// **'Existing PDF password (if needed)'**
  String get existingPasswordOptional;

  /// No description provided for @passwordMinimumLength.
  ///
  /// In en, this message translates to:
  /// **'Use a password at least 8 characters long.'**
  String get passwordMinimumLength;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match.'**
  String get passwordsDoNotMatch;

  /// No description provided for @passwordProtectionError.
  ///
  /// In en, this message translates to:
  /// **'Could not add PDF password:'**
  String get passwordProtectionError;

  /// No description provided for @removePassword.
  ///
  /// In en, this message translates to:
  /// **'Remove PDF password'**
  String get removePassword;

  /// No description provided for @removingPassword.
  ///
  /// In en, this message translates to:
  /// **'Removing password...'**
  String get removingPassword;

  /// No description provided for @passwordRemovalHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter the correct document password when asked. A new unprotected copy is created; the original is not changed. The password is not saved.'**
  String get passwordRemovalHelp;

  /// No description provided for @pdfPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the PDF password'**
  String get pdfPasswordRequired;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @passwordRemovalError.
  ///
  /// In en, this message translates to:
  /// **'Could not remove PDF protection:'**
  String get passwordRemovalError;

  /// No description provided for @selectPages.
  ///
  /// In en, this message translates to:
  /// **'Select pages'**
  String get selectPages;

  /// No description provided for @choosePagesToSplit.
  ///
  /// In en, this message translates to:
  /// **'Select at least one page to split.'**
  String get choosePagesToSplit;

  /// No description provided for @saveCopy.
  ///
  /// In en, this message translates to:
  /// **'Save a copy'**
  String get saveCopy;

  /// No description provided for @savingCopy.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get savingCopy;

  /// No description provided for @outputSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved copy to {path}'**
  String outputSavedTo(String path);

  /// No description provided for @outputSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save a copy:'**
  String get outputSaveError;

  /// No description provided for @outputAlreadyAtLocation.
  ///
  /// In en, this message translates to:
  /// **'The file is already at that location.'**
  String get outputAlreadyAtLocation;

  /// No description provided for @mergeDescription.
  ///
  /// In en, this message translates to:
  /// **'Combine several documents into one PDF.'**
  String get mergeDescription;

  /// No description provided for @splitDescription.
  ///
  /// In en, this message translates to:
  /// **'Save page ranges or individual pages as new PDFs.'**
  String get splitDescription;

  /// No description provided for @managePagesDescription.
  ///
  /// In en, this message translates to:
  /// **'Reorder, rotate, remove, or extract pages.'**
  String get managePagesDescription;

  /// No description provided for @pdfToImagesDescription.
  ///
  /// In en, this message translates to:
  /// **'Export PDF pages as image files.'**
  String get pdfToImagesDescription;

  /// No description provided for @imagesToPdfDescription.
  ///
  /// In en, this message translates to:
  /// **'Create a PDF from selected images.'**
  String get imagesToPdfDescription;

  /// No description provided for @extractDescription.
  ///
  /// In en, this message translates to:
  /// **'Save selectable text or embedded images.'**
  String get extractDescription;

  /// No description provided for @addPasswordDescription.
  ///
  /// In en, this message translates to:
  /// **'Protect a copy with AES-256 encryption.'**
  String get addPasswordDescription;

  /// No description provided for @removePasswordDescription.
  ///
  /// In en, this message translates to:
  /// **'Create an unprotected copy with the correct password.'**
  String get removePasswordDescription;

  /// No description provided for @compressPdf.
  ///
  /// In en, this message translates to:
  /// **'Compress PDF'**
  String get compressPdf;

  /// No description provided for @compressDescription.
  ///
  /// In en, this message translates to:
  /// **'Reduce file size with a lossless option and image presets.'**
  String get compressDescription;

  /// No description provided for @addWatermark.
  ///
  /// In en, this message translates to:
  /// **'Add text watermark'**
  String get addWatermark;

  /// No description provided for @watermarkDescription.
  ///
  /// In en, this message translates to:
  /// **'Stamp readable text across every page.'**
  String get watermarkDescription;

  /// No description provided for @editMetadata.
  ///
  /// In en, this message translates to:
  /// **'Edit PDF details'**
  String get editMetadata;

  /// No description provided for @metadataDescription.
  ///
  /// In en, this message translates to:
  /// **'Update the title, author, subject, and keywords.'**
  String get metadataDescription;

  /// No description provided for @compressionPreset.
  ///
  /// In en, this message translates to:
  /// **'Compression profile'**
  String get compressionPreset;

  /// No description provided for @compressionLossless.
  ///
  /// In en, this message translates to:
  /// **'Lossless (preserve image quality)'**
  String get compressionLossless;

  /// No description provided for @compressionEbook.
  ///
  /// In en, this message translates to:
  /// **'eBook (smaller images)'**
  String get compressionEbook;

  /// No description provided for @compressionScreen.
  ///
  /// In en, this message translates to:
  /// **'Screen (smallest images)'**
  String get compressionScreen;

  /// No description provided for @compressionPrint.
  ///
  /// In en, this message translates to:
  /// **'Print (higher image quality)'**
  String get compressionPrint;

  /// No description provided for @compressionHelp.
  ///
  /// In en, this message translates to:
  /// **'Lossless is selected by default. Other profiles may reduce image quality to shrink the PDF. The original file is never changed.'**
  String get compressionHelp;

  /// No description provided for @watermarkText.
  ///
  /// In en, this message translates to:
  /// **'Watermark text'**
  String get watermarkText;

  /// No description provided for @watermarkOpacity.
  ///
  /// In en, this message translates to:
  /// **'Opacity: {opacity}'**
  String watermarkOpacity(String opacity);

  /// No description provided for @watermarkHelp.
  ///
  /// In en, this message translates to:
  /// **'The text is added to every page in the saved copy. It does not remove or redact the original page content.'**
  String get watermarkHelp;

  /// No description provided for @watermarkTextRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter text to add as a watermark.'**
  String get watermarkTextRequired;

  /// No description provided for @metadataTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get metadataTitle;

  /// No description provided for @metadataAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get metadataAuthor;

  /// No description provided for @metadataSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get metadataSubject;

  /// No description provided for @metadataKeywords.
  ///
  /// In en, this message translates to:
  /// **'Keywords'**
  String get metadataKeywords;

  /// No description provided for @metadataHelp.
  ///
  /// In en, this message translates to:
  /// **'Empty fields are removed from the saved copy. Other existing document details are preserved.'**
  String get metadataHelp;

  /// No description provided for @processingPdf.
  ///
  /// In en, this message translates to:
  /// **'Processing PDF...'**
  String get processingPdf;

  /// No description provided for @pdfEditError.
  ///
  /// In en, this message translates to:
  /// **'Could not process this PDF:'**
  String get pdfEditError;

  /// No description provided for @pdfOutputInAppFolder.
  ///
  /// In en, this message translates to:
  /// **'A new copy is saved in the app\'s documents folder.'**
  String get pdfOutputInAppFolder;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
