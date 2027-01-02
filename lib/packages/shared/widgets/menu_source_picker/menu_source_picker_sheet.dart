import 'dart:typed_data';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../coozy_shared.dart';

/// Opens a responsive picker sheet/dialog to choose menu photos or a PDF.
Future<PickedMenuSource?> showMenuSourcePickerSheet(BuildContext context) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showResponsiveModal<PickedMenuSource>(
    context: context,
    maxWidth: 560,
    child: const MenuSourcePickerSheet(),
  );
}

/// Cross-platform picker for menu images (camera/gallery/drop) or a single PDF.
class MenuSourcePickerSheet extends StatefulWidget {
  const MenuSourcePickerSheet({super.key});

  @override
  State<MenuSourcePickerSheet> createState() => _MenuSourcePickerSheetState();
}

class _MenuSourcePickerSheetState extends State<MenuSourcePickerSheet> {
  static const Set<String> _imageExtensions = {
    '.png',
    '.jpg',
    '.jpeg',
    '.webp',
  };
  static const String _pdfExtension = '.pdf';

  final ValueNotifier<bool> _isDraggingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<List<MenuImageSourceFile>> _capturedPagesNotifier =
      ValueNotifier<List<MenuImageSourceFile>>(const []);
  final ValueNotifier<bool> _isReadingFilesNotifier = ValueNotifier<bool>(
    false,
  );
  final ValueNotifier<String?> _errorNotifier = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _isDraggingNotifier.dispose();
    _capturedPagesNotifier.dispose();
    _isReadingFilesNotifier.dispose();
    _errorNotifier.dispose();
    super.dispose();
  }

  Future<void> _captureCameraPage() async {
    if (_isReadingFilesNotifier.value) return;
    _errorNotifier.value = null;
    _isReadingFilesNotifier.value = true;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 92,
        maxWidth: 2048,
        maxHeight: 2048,
      );
      if (!mounted) return;
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        _reportError(
          _tr(
            LocaleKeys.menuItemPageImportSourceReadError,
            'Could not read the selected menu file(s).',
          ),
        );
        return;
      }
      final nextIndex = _capturedPagesNotifier.value.length + 1;
      final fileName = picked.name.trim().isNotEmpty
          ? picked.name
          : 'menu_page_$nextIndex.jpg';
      _capturedPagesNotifier.value = [
        ..._capturedPagesNotifier.value,
        MenuImageSourceFile(bytes: bytes, fileName: fileName),
      ];
      HapticFeedback.selectionClick();
    } catch (_) {
      if (mounted) {
        _reportError(
          _tr(
            LocaleKeys.menuItemPageImportSourceReadError,
            'Could not read the selected menu file(s).',
          ),
        );
      }
    } finally {
      if (mounted) _isReadingFilesNotifier.value = false;
    }
  }

  Future<Uint8List> _readPlatformFileBytes(PlatformFile file) async {
    try {
      return await file.readAsBytes();
    } catch (_) {
      // Fall back to byte stream when direct byte reads are unavailable.
      final builder = BytesBuilder(copy: false);
      await for (final chunk in file.readAsByteStream()) {
        builder.add(chunk);
      }
      return builder.takeBytes();
    }
  }

  bool _preValidateSelection(
    List<({String name, String? mimeType, bool isDirectory})> items,
  ) {
    var pdfCount = 0;
    var imageCount = 0;
    var hasUnsupported = false;

    for (final item in items) {
      if (item.isDirectory) {
        hasUnsupported = true;
        continue;
      }
      final ext = _resolveExtension(item.name, mimeType: item.mimeType);
      if (ext == _pdfExtension) {
        pdfCount++;
      } else if (_imageExtensions.contains(ext)) {
        imageCount++;
      } else {
        hasUnsupported = true;
      }
    }

    if ((pdfCount > 0 && imageCount > 0) || pdfCount > 1) {
      _reportError(
        _tr(
          LocaleKeys.menuItemPageImportMixedFilesError,
          'Select either one PDF file OR one or more images, not both together.',
        ),
      );
      return false;
    }

    if (hasUnsupported) {
      _reportError(
        _tr(
          LocaleKeys.menuItemPageImportEmptyFilesError,
          'Please choose a valid PDF or image file (PNG, JPG, WebP).',
        ),
      );
      return false;
    }

    return true;
  }

  Future<void> _pickFromFiles() async {
    if (_isReadingFilesNotifier.value ||
        (!kIsWeb && _capturedPagesNotifier.value.isNotEmpty)) {
      return;
    }
    _errorNotifier.value = null;
    _isReadingFilesNotifier.value = true;
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
      );
      if (!mounted || files.isEmpty) return;

      final candidates = [
        for (final file in files)
          (name: file.name, mimeType: file.xFile.mimeType, isDirectory: false),
      ];
      if (!_preValidateSelection(candidates)) return;

      final entries = <_RawPickedFile>[];
      for (var i = 0; i < files.length; i++) {
        final file = files[i];
        final candidate = candidates[i];
        final bytes = await _readPlatformFileBytes(file);
        entries.add(
          _RawPickedFile(
            name: candidate.name,
            bytes: bytes,
            mimeType: candidate.mimeType,
          ),
        );
      }
      if (!mounted) return;
      _resolveAndFinish(entries);
    } catch (_) {
      if (mounted) {
        _reportError(
          _tr(
            LocaleKeys.menuItemPageImportSourceReadError,
            'Could not read the selected menu file(s).',
          ),
        );
      }
    } finally {
      if (mounted) _isReadingFilesNotifier.value = false;
    }
  }

  Future<void> _handleDrop(DropDoneDetails details) async {
    _isDraggingNotifier.value = false;
    if (_isReadingFilesNotifier.value || details.files.isEmpty) return;
    _errorNotifier.value = null;
    _isReadingFilesNotifier.value = true;
    try {
      final candidates = [
        for (final item in details.files)
          (
            name: item.name,
            mimeType: item.mimeType,
            isDirectory: item is DropItemDirectory,
          ),
      ];
      if (!_preValidateSelection(candidates)) return;

      final entries = <_RawPickedFile>[];
      for (var i = 0; i < details.files.length; i++) {
        final item = details.files[i];
        final candidate = candidates[i];
        final bytes = await item.readAsBytes();
        entries.add(
          _RawPickedFile(
            name: candidate.name,
            bytes: bytes,
            mimeType: candidate.mimeType,
          ),
        );
      }
      if (!mounted) return;
      _resolveAndFinish(entries);
    } catch (_) {
      if (mounted) {
        _reportError(
          _tr(
            LocaleKeys.menuItemPageImportSourceReadError,
            'Could not read the selected menu file(s).',
          ),
        );
      }
    } finally {
      if (mounted) _isReadingFilesNotifier.value = false;
    }
  }

  String _resolveExtension(String name, {String? mimeType}) {
    final ext = p.extension(name).toLowerCase();
    if (ext.isNotEmpty) return ext;
    return switch (mimeType?.toLowerCase().trim()) {
      'application/pdf' => _pdfExtension,
      'image/png' => '.png',
      'image/jpeg' || 'image/jpg' => '.jpg',
      'image/webp' => '.webp',
      _ => '',
    };
  }

  void _reportError(String message) {
    _errorNotifier.value = message;
    HapticFeedback.lightImpact();
  }

  void _resolveAndFinish(List<_RawPickedFile> entries) {
    final pdfs = <MenuPdfSourceFile>[];
    final images = <MenuImageSourceFile>[];
    var hasUnsupported = false;

    for (final entry in entries) {
      if (entry.bytes.isEmpty) {
        hasUnsupported = true;
        continue;
      }
      final ext = _resolveExtension(entry.name, mimeType: entry.mimeType);
      if (ext == _pdfExtension) {
        pdfs.add(MenuPdfSourceFile(bytes: entry.bytes, fileName: entry.name));
      } else if (_imageExtensions.contains(ext)) {
        images.add(
          MenuImageSourceFile(bytes: entry.bytes, fileName: entry.name),
        );
      } else {
        hasUnsupported = true;
      }
    }

    if ((pdfs.isNotEmpty && images.isNotEmpty) || pdfs.length > 1) {
      _reportError(
        _tr(
          LocaleKeys.menuItemPageImportMixedFilesError,
          'Select either one PDF file OR one or more images, not both together.',
        ),
      );
      return;
    }

    if (hasUnsupported) {
      _reportError(
        _tr(
          LocaleKeys.menuItemPageImportEmptyFilesError,
          'Please choose a valid PDF or image file (PNG, JPG, WebP).',
        ),
      );
      return;
    }

    if (pdfs.length == 1) {
      HapticFeedback.selectionClick();
      Navigator.of(context).pop(PickedMenuPdf(pdfs.first));
      return;
    }

    if (images.isNotEmpty) {
      HapticFeedback.selectionClick();
      Navigator.of(context).pop(PickedMenuImages(List.unmodifiable(images)));
      return;
    }

    if (entries.isNotEmpty) {
      _reportError(
        _tr(
          LocaleKeys.menuItemPageImportEmptyFilesError,
          'Please choose a valid PDF or image file (PNG, JPG, WebP).',
        ),
      );
    }
  }

  void _clearCapturedCameraPages() {
    if (_isReadingFilesNotifier.value) return;
    _capturedPagesNotifier.value = const [];
    _errorNotifier.value = null;
    HapticFeedback.selectionClick();
  }

  void _finishCapturedCameraPages() {
    final pages = _capturedPagesNotifier.value;
    if (pages.isEmpty) return;
    HapticFeedback.selectionClick();
    Navigator.of(context).pop(PickedMenuImages(List.unmodifiable(pages)));
  }

  String _tr(
    String key,
    String fallback, {
    String track = TrackConstants.menuItemPageTrack,
    Map<String, String>? params,
  }) {
    return context.tr(key, track: track, params: params) ?? fallback;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        bottomInset > 20 ? bottomInset : 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.document_scanner_outlined,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _tr(
                        LocaleKeys.menuItemPageImportPickerTitle,
                        'Import Menu with AI',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _tr(
                        LocaleKeys.menuItemPageImportPickerSubtitle,
                        'Import dishes, prices, categories, and Veg/Non-Veg labels into a draft review list.',
                      ),
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder<String?>(
            valueListenable: _errorNotifier,
            builder: (context, errorMessage, _) {
              if (errorMessage == null || errorMessage.isEmpty) {
                return const SizedBox.shrink();
              }
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: colorScheme.onErrorContainer,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        errorMessage,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          ValueListenableBuilder<bool>(
            valueListenable: _isReadingFilesNotifier,
            builder: (context, isBusy, _) {
              if (kIsWeb) {
                return _buildWebPicker(context, isBusy: isBusy);
              }
              return _buildMobilePicker(context, isBusy: isBusy);
            },
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                _tr(LocaleKeys.menuItemPageImportCancelBtn, 'Cancel'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobilePicker(BuildContext context, {required bool isBusy}) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ValueListenableBuilder<List<MenuImageSourceFile>>(
      valueListenable: _capturedPagesNotifier,
      builder: (context, capturedPages, _) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.55,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.center_focus_strong_outlined,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _tr(
                        LocaleKeys.menuItemPageImportAutoFocusTip,
                        'Hold steady and ensure sharp auto-focus so small prices and Veg/Non-Veg dots stay readable. Capture Front/Back or multiple pages in order.',
                      ),
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (capturedPages.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.collections_outlined,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _tr(
                              LocaleKeys.menuItemPageImportCapturedPagesCount,
                              '${capturedPages.length} page(s) ready',
                              params: {'count': '${capturedPages.length}'},
                            ),
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: isBusy ? null : _clearCapturedCameraPages,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: Text(
                            _tr(
                              LocaleKeys.commonClear,
                              'Clear',
                              track: TrackConstants.commonTrack,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.end,
                      children: [
                        OutlinedButton.icon(
                          onPressed: isBusy ? null : _captureCameraPage,
                          icon: const Icon(Icons.add_a_photo_outlined),
                          label: Text(
                            _tr(
                              LocaleKeys.menuItemPageImportAddAnotherPage,
                              'Add Another Page',
                            ),
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: isBusy ? null : _finishCapturedCameraPages,
                          icon: const Icon(Icons.arrow_forward),
                          label: Text(
                            _tr(
                              LocaleKeys.menuItemPageImportContinueBtn,
                              'Continue (${capturedPages.length})',
                              params: {'count': '${capturedPages.length}'},
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            _PickerOptionCard(
              icon: Icons.photo_camera_outlined,
              title: _tr(LocaleKeys.menuItemPageImportCameraTitle, 'Camera'),
              subtitle: _tr(
                LocaleKeys.menuItemPageImportCameraSubtitle,
                'Take sharp photos of printed menu pages (Front/Back supported)',
              ),
              isBusy: isBusy,
              onTap: _captureCameraPage,
            ),
            const SizedBox(height: 10),
            _PickerOptionCard(
              icon: Icons.folder_open_outlined,
              title: _tr(
                LocaleKeys.menuItemPageImportFilePickerTitle,
                'File Picker',
              ),
              subtitle: _tr(
                LocaleKeys.menuItemPageImportFilePickerSubtitle,
                'Select one or more menu images, or a single menu PDF',
              ),
              isBusy: isBusy,
              isEnabled: capturedPages.isEmpty,
              onTap: _pickFromFiles,
            ),
          ],
        );
      },
    );
  }

  Widget _buildWebPicker(BuildContext context, {required bool isBusy}) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ValueListenableBuilder<bool>(
      valueListenable: _isDraggingNotifier,
      builder: (context, isDragging, _) {
        return DropTarget(
          enable: !isBusy,
          onDragEntered: (_) => _isDraggingNotifier.value = true,
          onDragExited: (_) => _isDraggingNotifier.value = false,
          onDragDone: _handleDrop,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            decoration: BoxDecoration(
              color: isDragging
                  ? colorScheme.primaryContainer.withValues(alpha: 0.45)
                  : colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDragging
                    ? colorScheme.primary
                    : colorScheme.outlineVariant,
                width: isDragging ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_upload_outlined,
                  size: 44,
                  color: isDragging
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Text(
                  _tr(
                    LocaleKeys.menuItemPageImportDropTitle,
                    'Drop Menu Images or PDF',
                  ),
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _tr(
                    LocaleKeys.menuItemPageImportDropSubtitle,
                    'Drag & drop menu photos (PNG, JPG, WebP) or a menu PDF here',
                  ),
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: isBusy ? null : _pickFromFiles,
                  icon: isBusy
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.folder_open_outlined),
                  label: Text(
                    _tr(
                      LocaleKeys.menuItemPageImportBrowseFilesBtn,
                      'Browse Files',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PickerOptionCard extends StatelessWidget {
  const _PickerOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isBusy,
    this.isEnabled = true,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isBusy;
  final bool isEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final interactive = isEnabled && !isBusy;

    return Opacity(
      opacity: isEnabled ? 1.0 : 0.55,
      child: InkWell(
        onTap: interactive ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isEnabled
                ? colorScheme.surfaceContainerLow
                : colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(
                alpha: isEnabled ? 0.7 : 0.4,
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isEnabled
                      ? colorScheme.secondaryContainer.withValues(alpha: 0.7)
                      : colorScheme.surfaceContainerHighest.withValues(
                          alpha: 0.6,
                        ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: isEnabled
                      ? colorScheme.onSecondaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isEnabled ? null : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isBusy)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (!isEnabled)
                Icon(
                  Icons.lock_outline,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                )
              else
                Icon(
                  Icons.chevron_right,
                  color: colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RawPickedFile {
  const _RawPickedFile({
    required this.name,
    required this.bytes,
    this.mimeType,
  });

  final String name;
  final Uint8List bytes;
  final String? mimeType;
}
