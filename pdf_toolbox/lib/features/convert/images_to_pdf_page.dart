import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/images_to_pdf_service.dart';
import '../../core/pdf_password_protection_service.dart';
import '../../l10n/app_localizations.dart';
import '../shared/save_output_button.dart';
import '../viewer/pdf_viewer_page.dart';

class ImagesToPdfPage extends StatefulWidget {
  const ImagesToPdfPage({super.key});

  @override
  State<ImagesToPdfPage> createState() => _ImagesToPdfPageState();
}

class _ImagesToPdfPageState extends State<ImagesToPdfPage> {
  final _service = ImagesToPdfService();
  final _passwordService = PdfPasswordProtectionService();
  final _images = <File>[];
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  Timer? _previewTimer;
  PdfDocumentSaveCancellationToken? _previewCancellation;
  int _previewSequence = 0;

  double _marginMillimeters = 10;
  double _customWidthMillimeters = 210;
  double _customHeightMillimeters = 297;
  ImagePdfPageSize _pageSize = ImagePdfPageSize.a4;
  ImagePdfOrientation _orientation = ImagePdfOrientation.automatic;
  ImagePdfFit _fit = ImagePdfFit.contain;
  int _imageDpi = 150;
  int _jpegQuality = 92;
  bool _grayscale = false;
  bool _protect = false;
  bool _isCreating = false;
  bool _previewing = false;
  bool _passwordVisible = false;
  int _completedImages = 0;
  PdfDocumentSaveCancellationToken? _cancellationToken;
  File? _preview;
  File? _output;
  String? _errorMessage;

  @override
  void dispose() {
    _previewTimer?.cancel();
    _previewCancellation?.cancel();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  ImagePdfOptions get _options => ImagePdfOptions(
    pageSize: _pageSize,
    marginMillimeters: _marginMillimeters,
    imageDpi: _imageDpi,
    jpegQuality: _jpegQuality,
    orientation: _orientation,
    fit: _fit,
    customWidthMillimeters: _customWidthMillimeters,
    customHeightMillimeters: _customHeightMillimeters,
    grayscale: _grayscale,
  );

  Future<void> _addImages() async {
    final strings = AppLocalizations.of(context)!;
    try {
      final picked = await FilePicker.pickFiles(type: FileType.image);
      if (!mounted || picked.isEmpty) return;
      final paths = picked.map((file) => file.path).whereType<String>();
      if (picked.any((file) => file.path == null)) {
        _showError(strings.filePathUnavailable);
      }
      setState(() {
        for (final path in paths) {
          if (!_images.any((file) => file.path == path)) {
            _images.add(File(path));
          }
        }
        _output = null;
        _errorMessage = null;
      });
      _schedulePreview();
    } catch (error) {
      if (mounted) _showError('${strings.imagesToPdfError} $error');
    }
  }

  void _schedulePreview() {
    _previewTimer?.cancel();
    _previewCancellation?.cancel();
    if (_images.isEmpty) {
      setState(() {
        _preview = null;
        _previewing = false;
      });
      return;
    }
    setState(() => _previewing = true);
    _previewTimer = Timer(const Duration(milliseconds: 550), _buildPreview);
  }

  Future<void> _buildPreview() async {
    if (!mounted || _images.isEmpty) return;
    final sequence = ++_previewSequence;
    final cancellation = PdfDocumentSaveCancellationToken();
    _previewCancellation = cancellation;
    try {
      final directory = await getApplicationDocumentsDirectory();
      final preview = File(
        '${directory.path}${Platform.pathSeparator}'
        'preview_${DateTime.now().microsecondsSinceEpoch}.pdf',
      );
      await _service.createPdf(
        images: List<File>.of(_images),
        output: preview,
        options: _options,
        cancellationToken: cancellation,
      );
      if (!mounted || sequence != _previewSequence) {
        if (await preview.exists()) await preview.delete();
        return;
      }
      setState(() => _preview = preview);
    } on PdfDocumentSaveCancelledException {
      return;
    } catch (error) {
      if (sequence == _previewSequence) {
        _showError('Live preview could not be generated: $error');
      }
    } finally {
      if (mounted && sequence == _previewSequence) {
        setState(() => _previewing = false);
      }
      if (identical(_previewCancellation, cancellation)) {
        _previewCancellation = null;
      }
    }
  }

  Future<void> _rotateImage(int index) async {
    if (_isCreating) return;
    try {
      final rotated = await compute(_rotateImageBytesSync, _images[index].path);
      if (!mounted) return;
      setState(() {
        _images[index] = File(rotated);
        _output = null;
        _errorMessage = null;
      });
      _schedulePreview();
    } catch (error) {
      _showError('Could not rotate image: $error');
    }
  }

  static String _rotateImageBytesSync(String sourcePath) {
    final source = File(sourcePath);
    final bytes = source.readAsBytesSync();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw const FormatException('Invalid image.');
    final rotated = img.copyRotate(img.bakeOrientation(decoded), angle: 90);
    final extension = sourcePath.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    source.parent.createSync(recursive: true);
    final destination = File(
      '${source.parent.path}${Platform.pathSeparator}'
      'rotated_${DateTime.now().microsecondsSinceEpoch}.$extension',
    );
    destination.writeAsBytesSync(
      extension == 'png'
          ? img.encodePng(rotated)
          : img.encodeJpg(rotated, quality: 95),
    );
    return destination.path;
  }

  Future<void> _createPdf() async {
    final strings = AppLocalizations.of(context)!;
    if (_images.isEmpty) {
      _showError(strings.selectImagesFirst);
      return;
    }
    if (_protect &&
        (_passwordController.text.length < 8 ||
            _passwordController.text != _confirmPasswordController.text)) {
      _showError(
        'Use an opening password of at least 8 characters and confirm it.',
      );
      return;
    }

    setState(() {
      _isCreating = true;
      _completedImages = 0;
      _output = null;
      _errorMessage = null;
    });
    final cancellationToken = PdfDocumentSaveCancellationToken();
    _cancellationToken = cancellationToken;
    File? unprotected;
    try {
      final directory = await getApplicationDocumentsDirectory();
      unprotected = File(
        '${directory.path}${Platform.pathSeparator}'
        'images_${DateTime.now().microsecondsSinceEpoch}.pdf',
      );
      await _service.createPdf(
        images: List<File>.of(_images),
        output: unprotected,
        options: _options,
        cancellationToken: cancellationToken,
        onProgress: (completed, _) {
          if (mounted) setState(() => _completedImages = completed);
        },
      );
      if (!mounted) return;

      if (_protect) {
        final protected = File(
          '${directory.path}${Platform.pathSeparator}'
          'images_protected_${DateTime.now().microsecondsSinceEpoch}.pdf',
        );
        await _passwordService.protect(
          input: unprotected,
          output: protected,
          password: _passwordController.text,
        );
        await unprotected.delete();
        unprotected = null;
        setState(() => _output = protected);
      } else {
        setState(() => _output = unprotected);
      }
    } on PdfDocumentSaveCancelledException {
      if (mounted) _showError(strings.cancel);
    } catch (error) {
      if (mounted) _showError('${strings.imagesToPdfError} $error');
    } finally {
      if (_protect && unprotected != null && await unprotected.exists()) {
        await unprotected.delete();
      }
      _cancellationToken = null;
      if (mounted) setState(() => _isCreating = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _errorMessage = message);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.imagesToPdf),
        actions: [
          if (_output != null)
            IconButton(
              tooltip: strings.open,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PdfViewerPage(file: _output!),
                ),
              ),
              icon: const Icon(Icons.open_in_new),
            ),
        ],
      ),
      body: SafeArea(
        child: isDesktop
            ? Row(
                children: [
                  SizedBox(width: 380, child: _buildControls(strings)),
                  const VerticalDivider(width: 1),
                  Expanded(child: _buildPreviewPane()),
                ],
              )
            : Column(
                children: [
                  Expanded(child: _buildPreviewPane()),
                  const Divider(height: 1),
                  SizedBox(height: 260, child: _buildControls(strings)),
                ],
              ),
      ),
    );
  }

  Widget _buildControls(AppLocalizations strings) {
    final passwordStrength = _passwordController.text.length >= 12
        ? 'Strong'
        : _passwordController.text.length >= 8
        ? 'Medium'
        : 'Too short';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isCreating ? null : _addImages,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(strings.addImages),
              ),
            ),
            if (_images.isNotEmpty) ...[
              const SizedBox(width: 8),
              IconButton(
                tooltip: strings.remove,
                onPressed: _isCreating
                    ? null
                    : () {
                        setState(() {
                          _images.clear();
                          _preview = null;
                          _output = null;
                        });
                        _schedulePreview();
                      },
                icon: const Icon(Icons.delete_sweep_outlined),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        if (_images.isEmpty)
          const SizedBox(
            height: 180,
            child: Card(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.photo_library_outlined, size: 42),
                    SizedBox(height: 8),
                    Text('Select one or more images'),
                  ],
                ),
              ),
            ),
          )
        else
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _images.length,
            onReorderItem: (oldIndex, newIndex) {
              setState(() {
                final file = _images.removeAt(oldIndex);
                _images.insert(newIndex, file);
                _output = null;
              });
              _schedulePreview();
            },
            itemBuilder: (context, index) {
              final file = _images[index];
              return Card(
                key: ValueKey(file.path),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.file(
                      file,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Text(
                    file.uri.pathSegments.last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Rotate 90 degrees',
                        onPressed: _isCreating
                            ? null
                            : () => _rotateImage(index),
                        icon: const Icon(Icons.rotate_right),
                      ),
                      IconButton(
                        tooltip: strings.remove,
                        onPressed: _isCreating
                            ? null
                            : () {
                                setState(() {
                                  _images.removeAt(index);
                                  _output = null;
                                });
                                _schedulePreview();
                              },
                        icon: const Icon(Icons.close),
                      ),
                      ReorderableDragStartListener(
                        index: index,
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(Icons.drag_handle),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: 16),
        Text('Page setup', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        DropdownButtonFormField<ImagePdfPageSize>(
          initialValue: _pageSize,
          decoration: const InputDecoration(labelText: 'Page size'),
          items: const [
            DropdownMenuItem(value: ImagePdfPageSize.a3, child: Text('A3')),
            DropdownMenuItem(value: ImagePdfPageSize.a4, child: Text('A4')),
            DropdownMenuItem(value: ImagePdfPageSize.a5, child: Text('A5')),
            DropdownMenuItem(
              value: ImagePdfPageSize.letter,
              child: Text('Letter'),
            ),
            DropdownMenuItem(
              value: ImagePdfPageSize.legal,
              child: Text('Legal'),
            ),
            DropdownMenuItem(
              value: ImagePdfPageSize.fitImage,
              child: Text('Fit image'),
            ),
            DropdownMenuItem(
              value: ImagePdfPageSize.custom,
              child: Text('Custom'),
            ),
          ],
          onChanged: _isCreating
              ? null
              : (value) {
                  setState(() => _pageSize = value ?? ImagePdfPageSize.a4);
                  _schedulePreview();
                },
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<ImagePdfOrientation>(
          initialValue: _orientation,
          decoration: const InputDecoration(labelText: 'Orientation'),
          items: const [
            DropdownMenuItem(
              value: ImagePdfOrientation.automatic,
              child: Text('Automatic'),
            ),
            DropdownMenuItem(
              value: ImagePdfOrientation.portrait,
              child: Text('Portrait'),
            ),
            DropdownMenuItem(
              value: ImagePdfOrientation.landscape,
              child: Text('Landscape'),
            ),
          ],
          onChanged: _isCreating
              ? null
              : (value) {
                  setState(
                    () => _orientation = value ?? ImagePdfOrientation.automatic,
                  );
                  _schedulePreview();
                },
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<ImagePdfFit>(
          initialValue: _fit,
          decoration: const InputDecoration(labelText: 'Image fit'),
          items: const [
            DropdownMenuItem(
              value: ImagePdfFit.contain,
              child: Text('Contain'),
            ),
            DropdownMenuItem(
              value: ImagePdfFit.cover,
              child: Text('Cover and crop'),
            ),
            DropdownMenuItem(
              value: ImagePdfFit.stretch,
              child: Text('Stretch'),
            ),
          ],
          onChanged: _isCreating
              ? null
              : (value) {
                  setState(() => _fit = value ?? ImagePdfFit.contain);
                  _schedulePreview();
                },
        ),
        if (_pageSize == ImagePdfPageSize.custom) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: _customWidthMillimeters.toStringAsFixed(0),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Width (mm)'),
                  onChanged: (value) {
                    final parsed = double.tryParse(value);
                    if (parsed != null) {
                      setState(() => _customWidthMillimeters = parsed);
                    }
                    _schedulePreview();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: _customHeightMillimeters.toStringAsFixed(0),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Height (mm)'),
                  onChanged: (value) {
                    final parsed = double.tryParse(value);
                    if (parsed != null) {
                      setState(() => _customHeightMillimeters = parsed);
                    }
                    _schedulePreview();
                  },
                ),
              ),
            ],
          ),
        ],
        if (_pageSize != ImagePdfPageSize.fitImage) ...[
          const SizedBox(height: 10),
          Text('Margin: ${_marginMillimeters.round()} mm'),
          Slider(
            value: _marginMillimeters,
            min: 0,
            max: 25,
            divisions: 25,
            label: '${_marginMillimeters.round()} mm',
            onChanged: _isCreating
                ? null
                : (value) {
                    setState(() => _marginMillimeters = value);
                    _schedulePreview();
                  },
          ),
        ],
        Text('DPI: $_imageDpi'),
        Slider(
          value: _imageDpi.toDouble(),
          min: 72,
          max: 300,
          divisions: 228,
          label: '$_imageDpi DPI',
          onChanged: _isCreating
              ? null
              : (value) {
                  setState(() => _imageDpi = value.round());
                  _schedulePreview();
                },
        ),
        Text('JPEG quality: $_jpegQuality'),
        Slider(
          value: _jpegQuality.toDouble(),
          min: 50,
          max: 100,
          divisions: 50,
          label: '$_jpegQuality',
          onChanged: _isCreating
              ? null
              : (value) {
                  setState(() => _jpegQuality = value.round());
                  _schedulePreview();
                },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Grayscale output'),
          value: _grayscale,
          onChanged: _isCreating
              ? null
              : (value) {
                  setState(() => _grayscale = value);
                  _schedulePreview();
                },
        ),
        const Divider(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Password protect'),
          subtitle: const Text('Encrypt the final PDF with AES-256'),
          value: _protect,
          onChanged: _isCreating
              ? null
              : (value) => setState(() => _protect = value),
        ),
        if (_protect) ...[
          TextField(
            controller: _passwordController,
            obscureText: !_passwordVisible,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Opening password',
              helperText: passwordStrength,
              suffixIcon: IconButton(
                tooltip: _passwordVisible ? 'Hide password' : 'Show password',
                onPressed: () =>
                    setState(() => _passwordVisible = !_passwordVisible),
                icon: Icon(
                  _passwordVisible ? Icons.visibility_off : Icons.visibility,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _confirmPasswordController,
            obscureText: !_passwordVisible,
            decoration: const InputDecoration(labelText: 'Confirm password'),
          ),
        ],
        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _isCreating ? null : _createPdf,
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text(_isCreating ? strings.creatingPdf : strings.createPdf),
        ),
        if (_isCreating)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: _images.isEmpty
                        ? null
                        : _completedImages / _images.length,
                  ),
                ),
                TextButton(
                  onPressed: _cancellationToken?.cancel,
                  child: Text(strings.cancel),
                ),
              ],
            ),
          ),
        if (_output != null) ...[
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: Text(_output!.uri.pathSegments.last),
              subtitle: SaveOutputButton(file: _output!),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPreviewPane() {
    if (_images.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.preview_outlined, size: 48),
            SizedBox(height: 10),
            Text('Generated PDF preview'),
          ],
        ),
      );
    }
    return Stack(
      children: [
        Positioned.fill(
          child: _preview == null
              ? const Center(child: CircularProgressIndicator())
              : PdfViewer.file(_preview!.path, params: const PdfViewerParams()),
        ),
        if (_previewing)
          Positioned(
            top: 12,
            right: 12,
            child: Chip(
              avatar: const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              label: const Text('Updating preview'),
            ),
          ),
      ],
    );
  }
}
