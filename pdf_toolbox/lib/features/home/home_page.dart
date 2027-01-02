import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/recent_files_store.dart';
import '../../l10n/app_localizations.dart';
import '../edit/ai_assistant_page.dart';
import '../convert/batch_page.dart';
import '../convert/conversion_wrappers.dart';
import '../convert/images_to_pdf_page.dart';
import '../convert/pdf_to_images_page.dart';
import '../edit/forms_page.dart';
import '../edit/ocr_page.dart';
import '../edit/pdf_edit_tool_page.dart';
import '../extract/pdf_extract_page.dart';
import '../merge/merge_page.dart';
import '../pages/page_organizer_page.dart';
import '../secure/add_password_page.dart';
import '../secure/document_inspection_page.dart';
import '../secure/redaction_page.dart';
import '../secure/remove_password_page.dart';
import '../split/split_page.dart';
import '../viewer/pdf_viewer_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.recentFilesStore, this.onCycleTheme});

  final RecentFilesStore? recentFilesStore;
  final Future<void> Function()? onCycleTheme;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _searchController = TextEditingController();
  final _recentFiles = <File>[];
  late final RecentFilesStore _recentFilesStore;
  int _destination = 0;

  @override
  void initState() {
    super.initState();
    _recentFilesStore = widget.recentFilesStore ?? RecentFilesStore();
    _loadRecentFiles();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openPdf([File? recent]) async {
    final strings = AppLocalizations.of(context)!;
    File? file = recent;
    if (file == null) {
      try {
        final picked = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: const ['pdf'],
        );
        if (picked == null) return;
        final path = picked.path;
        if (path == null) {
          if (!mounted) return;
          _showMessage(strings.filePathUnavailable);
          return;
        }
        file = File(path);
      } catch (error) {
        if (mounted) {
          _showMessage('${strings.pdfOpenError} $error');
        }
        return;
      }
    }

    final selectedFile = file;
    if (!mounted) return;
    if (!await selectedFile.exists()) {
      if (!mounted) return;
      _showMessage(strings.pdfOpenError);
      return;
    }
    if (!mounted) return;
    try {
      final recentFiles = await _recentFilesStore.add(selectedFile);
      if (!mounted) return;
      setState(() {
        _recentFiles
          ..clear()
          ..addAll(recentFiles);
        _destination = 0;
      });
    } catch (error) {
      if (!mounted) return;
      _showMessage('${strings.recentFilesError} $error');
      setState(() {
        _recentFiles.removeWhere((item) => item.path == selectedFile.path);
        _recentFiles.insert(0, selectedFile);
        _destination = 0;
      });
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PdfViewerPage(file: selectedFile),
      ),
    );
  }

  Future<void> _loadRecentFiles() async {
    try {
      final files = await _recentFilesStore.read();
      if (!mounted) return;
      setState(() {
        _recentFiles
          ..clear()
          ..addAll(files);
      });
    } catch (error) {
      if (mounted) {
        _showMessage(
          '${AppLocalizations.of(context)!.recentFilesError} $error',
        );
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final isDesktop = MediaQuery.sizeOf(context).width >= 850;
    final content = _destination == 1
        ? _buildRecent(strings)
        : _buildHome(strings);

    return Scaffold(
      appBar: AppBar(
        title: Text(_destination == 1 ? strings.recent : strings.appTitle),
        actions: [
          IconButton(
            tooltip: 'Cycle theme',
            onPressed: widget.onCycleTheme,
            icon: const Icon(Icons.brightness_6_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Row(
          children: [
            if (isDesktop)
              NavigationRail(
                selectedIndex: _destination,
                onDestinationSelected: (index) =>
                    setState(() => _destination = index),
                labelType: NavigationRailLabelType.all,
                destinations: [
                  NavigationRailDestination(
                    icon: const Icon(Icons.home_outlined),
                    selectedIcon: const Icon(Icons.home),
                    label: Text(strings.home),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.history_outlined),
                    selectedIcon: const Icon(Icons.history),
                    label: Text(strings.recent),
                  ),
                ],
              ),
            Expanded(child: content),
          ],
        ),
      ),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: _destination,
              onDestinationSelected: (index) =>
                  setState(() => _destination = index),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home),
                  label: strings.home,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.history_outlined),
                  selectedIcon: const Icon(Icons.history),
                  label: strings.recent,
                ),
              ],
            ),
    );
  }

  Widget _buildHome(AppLocalizations strings) {
    final query = _searchController.text.trim().toLowerCase();
    final groups = _toolGroups(strings)
        .map((group) {
          final matchesCategory =
              query.isEmpty || group.title.toLowerCase().contains(query);
          return _ToolGroup(
            group.title,
            group.tools
                .where(
                  (tool) =>
                      query.isEmpty ||
                      matchesCategory ||
                      tool.title.toLowerCase().contains(query) ||
                      tool.description.toLowerCase().contains(query),
                )
                .toList(),
          );
        })
        .where((group) => group.tools.isNotEmpty)
        .toList();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1050),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(strings.homeDescription),
            const SizedBox(height: 20),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: strings.searchTools,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: strings.clearSearch,
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              clipBehavior: Clip.antiAlias,
              child: FilledButton.tonalIcon(
                onPressed: _openPdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(strings.openPdf),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(60),
                  shape: const RoundedRectangleBorder(),
                ),
              ),
            ),
            if (groups.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(strings.emptySearch),
              ),
            for (final group in groups) _buildToolGroup(group),
          ],
        ),
      ),
    );
  }

  List<_ToolGroup> _toolGroups(AppLocalizations strings) => [
    _ToolGroup(strings.organize, [
      _ToolItem(
        strings.mergePdfs,
        strings.mergeDescription,
        Icons.call_merge,
        () => const MergePage(),
      ),
      _ToolItem(
        strings.splitPdfs,
        strings.splitDescription,
        Icons.call_split,
        () => const SplitPage(),
      ),
      _ToolItem(
        strings.managePages,
        strings.managePagesDescription,
        Icons.view_agenda_outlined,
        () => const PageOrganizerPage(),
      ),
    ]),
    _ToolGroup(strings.convert, [
      _ToolItem(
        strings.pdfToImages,
        strings.pdfToImagesDescription,
        Icons.image_outlined,
        () => const PdfToImagesPage(),
      ),
      _ToolItem(
        strings.imagesToPdf,
        strings.imagesToPdfDescription,
        Icons.picture_as_pdf_outlined,
        () => const ImagesToPdfPage(),
      ),
      const _ToolItem(
        'PDF to Office',
        'Convert PDF to Word, Excel, or PowerPoint.',
        Icons.description_outlined,
        ConversionPdfToOffice.new,
      ),
      const _ToolItem(
        'Office to PDF',
        'Convert Word, Excel, or PowerPoint to PDF.',
        Icons.note_add_outlined,
        ConversionOfficeToPdf.new,
      ),
      const _ToolItem(
        'Batch processing',
        'Compress, protect, watermark, or extract multiple PDFs.',
        Icons.dynamic_feed_outlined,
        BatchPage.new,
      ),
    ]),
    _ToolGroup(strings.edit, [
      _ToolItem(
        strings.extractContent,
        strings.extractDescription,
        Icons.file_download_outlined,
        () => const PdfExtractPage(),
      ),
      _ToolItem(
        strings.compressPdf,
        strings.compressDescription,
        Icons.compress,
        () => const PdfEditToolPage(tool: PdfEditTool.compress),
      ),
      _ToolItem(
        strings.addWatermark,
        strings.watermarkDescription,
        Icons.branding_watermark_outlined,
        () => const PdfEditToolPage(tool: PdfEditTool.watermark),
      ),
      _ToolItem(
        strings.editMetadata,
        strings.metadataDescription,
        Icons.description_outlined,
        () => const PdfEditToolPage(tool: PdfEditTool.metadata),
      ),
      const _ToolItem(
        'PDF forms',
        'Create, fill, export, and flatten interactive PDF forms.',
        Icons.assignment_outlined,
        FormsPage.new,
      ),
      const _ToolItem(
        'OCR & searchable PDF',
        'Recognize on-device text and create a searchable PDF.',
        Icons.document_scanner_outlined,
        OcrPage.new,
      ),
      const _ToolItem(
        'AI assistant',
        'Ask a consent-based local or cloud AI about document text.',
        Icons.psychology_outlined,
        AiAssistantPage.new,
      ),
    ]),
    _ToolGroup(strings.secure, [
      _ToolItem(
        strings.addPassword,
        strings.addPasswordDescription,
        Icons.lock_outline,
        () => const AddPasswordPage(),
      ),
      _ToolItem(
        strings.removePassword,
        strings.removePasswordDescription,
        Icons.lock_open_outlined,
        () => const RemovePasswordPage(),
      ),
      const _ToolItem(
        'Permanent redaction',
        'Remove underlying page content within selected regions.',
        Icons.privacy_tip_outlined,
        RedactionPage.new,
      ),
      const _ToolItem(
        'Document inspection',
        'Check signatures, encryption, PDF/A, PDF/UA, tags, and properties.',
        Icons.fact_check_outlined,
        DocumentInspectionPage.new,
      ),
    ]),
  ];

  Widget _buildToolGroup(_ToolGroup group) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(group.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900
                  ? 3
                  : constraints.maxWidth >= 560
                  ? 2
                  : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * 12) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final tool in group.tools)
                    SizedBox(
                      width: width,
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => tool.page(),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    tool.icon,
                                    color: theme.colorScheme.onPrimaryContainer,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tool.title,
                                        style: theme.textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        tool.description,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRecent(AppLocalizations strings) {
    if (_recentFiles.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.history, size: 48),
            const SizedBox(height: 12),
            Text(strings.noRecentFiles),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _openPdf,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text(strings.openPdf),
            ),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final file in _recentFiles)
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: Text(file.uri.pathSegments.last),
            subtitle: Text(
              file.path,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => _openPdf(file),
          ),
      ],
    );
  }
}

class _ToolGroup {
  const _ToolGroup(this.title, this.tools);

  final String title;
  final List<_ToolItem> tools;
}

class _ToolItem {
  const _ToolItem(this.title, this.description, this.icon, this.page);

  final String title;
  final String description;
  final IconData icon;
  final Widget Function() page;
}
