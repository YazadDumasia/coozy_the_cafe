import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Floating stadium-capsule message composer paired with quick model-manager
/// access, optional local vision image attachment, and a contextual send /
/// setup / stop action button.
class AiChatInputBar extends StatefulWidget {
  const AiChatInputBar({
    super.key,
    required this.isGenerating,
    required this.hasActiveModel,
    required this.onSend,
    required this.onStop,
    required this.onOpenModels,
    this.supportsImage = false,
    this.initialPrompt,
  });

  final bool isGenerating;
  final bool hasActiveModel;
  final bool supportsImage;
  final void Function(String prompt, {Uint8List? imageBytes}) onSend;
  final VoidCallback onStop;
  final VoidCallback onOpenModels;
  final String? initialPrompt;

  @override
  State<AiChatInputBar> createState() => _AiChatInputBarState();
}

class _AttachedImageDraft {
  const _AttachedImageDraft({required this.bytes, this.fileName});

  final Uint8List bytes;
  final String? fileName;
}

class _AiChatInputBarState extends State<AiChatInputBar> {
  late final TextEditingController _promptController;
  late final FocusNode _promptFocusNode;
  late final ValueNotifier<_AttachedImageDraft?> _attachedImageNotifier;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _promptController = TextEditingController(text: widget.initialPrompt ?? '');
    _promptFocusNode = FocusNode();
    _attachedImageNotifier = ValueNotifier(null);
  }

  @override
  void dispose() {
    _promptController.clear();
    _promptController.dispose();
    _promptFocusNode.dispose();
    _attachedImageNotifier.dispose();
    super.dispose();
  }

  bool get _supportsCameraPicker =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _handlePickImagePressed() async {
    if (widget.isGenerating) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!widget.hasActiveModel) {
      widget.onOpenModels();
      return;
    }
    if (!widget.supportsImage) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantAttachVisionUnsupported,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Active model is text-only. Switch to a Vision model (e.g. Gemma 4 E2B or E4B) in Models & RAM to analyze images.',
          ),
          action: SnackBarAction(
            label:
                context.tr(
                  shared.LocaleKeys.aiAssistantModelManagerBtn,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Models & RAM',
            onPressed: widget.onOpenModels,
          ),
        ),
      );
      return;
    }

    if (_supportsCameraPicker) {
      await showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (sheetContext) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: Text(
                    context.tr(
                          shared.LocaleKeys.aiAssistantAttachCamera,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                        ) ??
                        'Take Photo',
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickViaImagePicker(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: Text(
                    context.tr(
                          shared.LocaleKeys.aiAssistantAttachGallery,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                        ) ??
                        'Choose from Gallery',
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickViaImagePicker(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.folder_open_outlined),
                  title: Text(
                    context.tr(
                          shared.LocaleKeys.aiAssistantAttachFiles,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                        ) ??
                        'Choose Image File',
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickViaFilePicker();
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      );
      return;
    }

    await _pickViaFilePicker();
  }

  Future<void> _pickViaImagePicker(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        _showReadError();
        return;
      }
      _attachedImageNotifier.value = _AttachedImageDraft(
        bytes: bytes,
        fileName: picked.name,
      );
    } catch (_) {
      if (mounted) _showReadError();
    }
  }

  Future<void> _pickViaFilePicker() async {
    try {
      final picked = await FilePicker.pickFile(type: FileType.image);
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        _showReadError();
        return;
      }
      _attachedImageNotifier.value = _AttachedImageDraft(
        bytes: bytes,
        fileName: picked.name,
      );
    } catch (_) {
      if (mounted) _showReadError();
    }
  }

  void _showReadError() {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          context.tr(
                shared.LocaleKeys.aiAssistantAttachReadError,
                track: shared.TrackConstants.aiAssistantPageTrack,
              ) ??
              'Could not read the selected image file.',
        ),
      ),
    );
  }

  void _handleSubmit() {
    if (widget.isGenerating) return;
    if (!widget.hasActiveModel) {
      FocusManager.instance.primaryFocus?.unfocus();
      widget.onOpenModels();
      return;
    }
    final text = _promptController.text.trim();
    final attached = _attachedImageNotifier.value;
    if (text.isEmpty && attached == null) return;
    HapticFeedback.lightImpact();
    _promptController.clear();
    _attachedImageNotifier.value = null;
    widget.onSend(text, imageBytes: attached?.bytes);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      color: colorScheme.surface,
      padding: EdgeInsets.fromLTRB(
        isMobile ? 12 : 20,
        8,
        isMobile ? 12 : 20,
        bottomInset > 10 ? bottomInset : 10,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ValueListenableBuilder<_AttachedImageDraft?>(
                  valueListenable: _attachedImageNotifier,
                  builder: (context, attached, _) {
                    if (attached == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8, left: 4),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: colorScheme.outlineVariant.withValues(
                              alpha: 0.8,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(
                                attached.bytes,
                                width: 48,
                                height: 48,
                                fit: BoxFit.cover,
                              ),
                            ),
                            if (attached.fileName != null &&
                                attached.fileName!.trim().isNotEmpty) ...[
                              const SizedBox(width: 8),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 160,
                                ),
                                child: Text(
                                  attached.fileName!.trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium,
                                ),
                              ),
                            ],
                            const SizedBox(width: 4),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip:
                                  context.tr(
                                    shared
                                        .LocaleKeys
                                        .aiAssistantRemoveImageTooltip,
                                    track: shared
                                        .TrackConstants
                                        .aiAssistantPageTrack,
                                  ) ??
                                  'Remove attached image',
                              onPressed: widget.isGenerating
                                  ? null
                                  : () => _attachedImageNotifier.value = null,
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.85),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.shadow.withValues(
                          alpha: isDark ? 0.28 : 0.06,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          backgroundColor: colorScheme.surfaceContainerHigh,
                          foregroundColor: colorScheme.onSurfaceVariant,
                          minimumSize: const Size(40, 40),
                          padding: EdgeInsets.zero,
                        ),
                        tooltip:
                            context.tr(
                              shared.LocaleKeys.aiAssistantModelManagerBtn,
                              track: shared.TrackConstants.aiAssistantPageTrack,
                            ) ??
                            'Models & RAM',
                        onPressed: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          HapticFeedback.selectionClick();
                          widget.onOpenModels();
                        },
                        icon: const Icon(Icons.tune_rounded, size: 20),
                      ),
                      const SizedBox(width: 4),
                      IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          backgroundColor: widget.supportsImage
                              ? colorScheme.secondaryContainer.withValues(
                                  alpha: 0.7,
                                )
                              : colorScheme.surfaceContainerHigh,
                          foregroundColor: widget.supportsImage
                              ? colorScheme.onSecondaryContainer
                              : colorScheme.onSurfaceVariant.withValues(
                                  alpha: 0.6,
                                ),
                          minimumSize: const Size(40, 40),
                          padding: EdgeInsets.zero,
                        ),
                        tooltip:
                            context.tr(
                              shared.LocaleKeys.aiAssistantAttachImageTooltip,
                              track: shared.TrackConstants.aiAssistantPageTrack,
                            ) ??
                            'Attach image for local AI vision',
                        onPressed: widget.isGenerating
                            ? null
                            : _handlePickImagePressed,
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 20,
                        ),
                      ),
                      Expanded(
                        child: ValueListenableBuilder<_AttachedImageDraft?>(
                          valueListenable: _attachedImageNotifier,
                          builder: (context, attached, _) {
                            return TextFormField(
                              controller: _promptController,
                              focusNode: _promptFocusNode,
                              autofocus: false,
                              enabled: !widget.isGenerating,
                              textInputAction: TextInputAction.send,
                              keyboardType: TextInputType.text,
                              minLines: 1,
                              maxLines: 4,
                              maxLength: 1000,
                              buildCounter: (
                                _, {
                                required currentLength,
                                required isFocused,
                                required maxLength,
                              }) => null,
                              onFieldSubmitted: (_) => _handleSubmit(),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: attached != null
                                    ? (context.tr(
                                            shared
                                                .LocaleKeys
                                                .aiAssistantComposerImageHint,
                                            track: shared
                                                .TrackConstants
                                                .aiAssistantPageTrack,
                                          ) ??
                                          'Ask about this image (or leave blank to analyze)...')
                                    : (context.tr(
                                            shared
                                                .LocaleKeys
                                                .aiAssistantComposerHint,
                                            track: shared
                                                .TrackConstants
                                                .aiAssistantPageTrack,
                                          ) ??
                                          'Message Coozy AI...'),
                                hintMaxLines: 1,
                                hintStyle: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                filled: false,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                focusedErrorBorder: InputBorder.none,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 4),
                      if (widget.isGenerating)
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: colorScheme.errorContainer,
                            foregroundColor: colorScheme.onErrorContainer,
                            minimumSize: const Size(40, 40),
                            padding: EdgeInsets.zero,
                          ),
                          tooltip:
                              context.tr(
                                shared.LocaleKeys.aiAssistantStopTooltip,
                                track:
                                    shared.TrackConstants.aiAssistantPageTrack,
                              ) ??
                              'Stop generating',
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            widget.onStop();
                          },
                          icon: const Icon(Icons.stop_rounded, size: 20),
                        )
                      else if (!widget.hasActiveModel)
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            backgroundColor:
                                colorScheme.surfaceContainerHighest,
                            foregroundColor: colorScheme.primary,
                            minimumSize: const Size(40, 40),
                            padding: EdgeInsets.zero,
                          ),
                          tooltip:
                              context.tr(
                                shared.LocaleKeys.aiAssistantModelManagerBtn,
                                track:
                                    shared.TrackConstants.aiAssistantPageTrack,
                              ) ??
                              'Models & RAM',
                          onPressed: () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            HapticFeedback.lightImpact();
                            widget.onOpenModels();
                          },
                          icon: const Icon(Icons.download_outlined, size: 20),
                        )
                      else
                        ListenableBuilder(
                          listenable: Listenable.merge([
                            _promptController,
                            _attachedImageNotifier,
                          ]),
                          builder: (context, _) {
                            final canSend =
                                _promptController.text.trim().isNotEmpty ||
                                _attachedImageNotifier.value != null;
                            return IconButton.filled(
                              style: IconButton.styleFrom(
                                backgroundColor: canSend
                                    ? colorScheme.primary
                                    : colorScheme.surfaceContainerHighest,
                                foregroundColor: canSend
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurfaceVariant,
                                disabledBackgroundColor:
                                    colorScheme.surfaceContainerHighest,
                                disabledForegroundColor:
                                    colorScheme.onSurfaceVariant,
                                minimumSize: const Size(40, 40),
                                padding: EdgeInsets.zero,
                              ),
                              tooltip:
                                  context.tr(
                                    shared.LocaleKeys.aiAssistantSendTooltip,
                                    track: shared
                                        .TrackConstants
                                        .aiAssistantPageTrack,
                                  ) ??
                                  'Send message',
                              onPressed: canSend ? _handleSubmit : null,
                              icon: const Icon(
                                Icons.arrow_upward_rounded,
                                size: 20,
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
