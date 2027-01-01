import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/recent_files_store.dart';
import '../../l10n/app_localizations.dart';
import '../convert/images_to_pdf_page.dart';
import '../convert/pdf_to_images_page.dart';
import '../extract/pdf_extract_page.dart';
import '../merge/merge_page.dart';
import '../pages/page_organizer_page.dart';
import '../secure/add_password_page.dart';
import '../secure/remove_password_page.dart';
import '../split/split_page.dart';
import '../viewer/pdf_viewer_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _searchController = TextEditingController();
  final _recentFiles = <File>[];
  final _recentFilesStore = RecentFilesStore();
  int _destination = 0;

  @override
  void initState() {
    super.initState();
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
    final showMerge =
        query.isEmpty ||
        strings.mergePdfs.toLowerCase().contains(query) ||
        strings.organize.toLowerCase().contains(query);
    final showSplit =
        query.isEmpty ||
        strings.splitPdfs.toLowerCase().contains(query) ||
        strings.organize.toLowerCase().contains(query);
    final showPageOrganizer =
        query.isEmpty ||
        strings.managePages.toLowerCase().contains(query) ||
        strings.organize.toLowerCase().contains(query);
    final showPdfToImages =
        query.isEmpty ||
        strings.pdfToImages.toLowerCase().contains(query) ||
        strings.convert.toLowerCase().contains(query);
    final showImagesToPdf =
        query.isEmpty ||
        strings.imagesToPdf.toLowerCase().contains(query) ||
        strings.convert.toLowerCase().contains(query);
    final showExtract =
        query.isEmpty ||
        strings.extractContent.toLowerCase().contains(query) ||
        strings.edit.toLowerCase().contains(query);
    final showPasswordProtection =
        query.isEmpty ||
        strings.addPassword.toLowerCase().contains(query) ||
        strings.secure.toLowerCase().contains(query);
    final showPasswordRemoval =
        query.isEmpty ||
        strings.removePassword.toLowerCase().contains(query) ||
        strings.secure.toLowerCase().contains(query);
    final hasMatchingTool =
        showMerge ||
        showSplit ||
        showPageOrganizer ||
        showPdfToImages ||
        showImagesToPdf ||
        showExtract ||
        showPasswordProtection ||
        showPasswordRemoval;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1050),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              strings.appTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: strings.searchTools,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 64,
              child: FilledButton.icon(
                onPressed: _openPdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(strings.openPdf),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              strings.organize,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (showMerge)
              Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  minVerticalPadding: 20,
                  leading: const CircleAvatar(child: Icon(Icons.call_merge)),
                  title: Text(strings.mergePdfs),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const MergePage()),
                  ),
                ),
              )
            else if (!hasMatchingTool)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(strings.emptySearch),
              )
            else
              const SizedBox.shrink(),
            if (showSplit)
              Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  minVerticalPadding: 20,
                  leading: const CircleAvatar(child: Icon(Icons.call_split)),
                  title: Text(strings.splitPdfs),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const SplitPage()),
                  ),
                ),
              ),
            if (showPageOrganizer)
              Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  minVerticalPadding: 20,
                  leading: const CircleAvatar(
                    child: Icon(Icons.view_agenda_outlined),
                  ),
                  title: Text(strings.managePages),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PageOrganizerPage(),
                    ),
                  ),
                ),
              ),
            if (showPdfToImages || showImagesToPdf) ...[
              const SizedBox(height: 24),
              Text(
                strings.convert,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (showPdfToImages)
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    minVerticalPadding: 20,
                    leading: const CircleAvatar(
                      child: Icon(Icons.image_outlined),
                    ),
                    title: Text(strings.pdfToImages),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PdfToImagesPage(),
                      ),
                    ),
                  ),
                ),
              if (showImagesToPdf)
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    minVerticalPadding: 20,
                    leading: const CircleAvatar(
                      child: Icon(Icons.picture_as_pdf_outlined),
                    ),
                    title: Text(strings.imagesToPdf),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ImagesToPdfPage(),
                      ),
                    ),
                  ),
                ),
            ],
            if (showExtract)
              Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  minVerticalPadding: 20,
                  leading: const CircleAvatar(
                    child: Icon(Icons.file_download_outlined),
                  ),
                  title: Text(strings.extractContent),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PdfExtractPage(),
                    ),
                  ),
                ),
              ),
            if (showPasswordProtection || showPasswordRemoval) ...[
              const SizedBox(height: 24),
              Text(
                strings.secure,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (showPasswordProtection)
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    minVerticalPadding: 20,
                    leading: const CircleAvatar(
                      child: Icon(Icons.lock_outline),
                    ),
                    title: Text(strings.addPassword),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AddPasswordPage(),
                      ),
                    ),
                  ),
                ),
              if (showPasswordRemoval)
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    minVerticalPadding: 20,
                    leading: const CircleAvatar(
                      child: Icon(Icons.lock_open_outlined),
                    ),
                    title: Text(strings.removePassword),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const RemovePasswordPage(),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecent(AppLocalizations strings) {
    if (_recentFiles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(strings.noRecentFiles),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(strings.recent, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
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
