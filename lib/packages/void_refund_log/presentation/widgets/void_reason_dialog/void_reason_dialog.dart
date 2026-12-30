import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';

import '../../../domain/entities/void_refund_log_models.dart';
import '../../../domain/usecases/void_refund_log_usecases.dart';

class VoidReasonDialog extends StatefulWidget {
  final String contextSummary;
  final double? amountAffected;
  final List<VoidReasonPreset> presets;
  final String? title;

  const VoidReasonDialog({
    super.key,
    required this.contextSummary,
    this.amountAffected,
    this.presets = VoidReasonPreset.values,
    this.title,
  });

  static Future<VoidReasonPromptResult?> show(
    BuildContext context, {
    required String contextSummary,
    double? amountAffected,
    List<VoidReasonPreset> presets = VoidReasonPreset.values,
    String? title,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    final resolvedTitle =
        title ??
        context.tr(
          shared.LocaleKeys.voidRefundLogDialogTitle,
          track: shared.TrackConstants.voidRefundLogPageTrack,
        ) ??
        'Reason for Void / Change';
    return shared.showResponsiveModal<VoidReasonPromptResult>(
      context: context,
      maxWidth: 560,
      title: resolvedTitle,
      child: VoidReasonDialog(
        contextSummary: contextSummary,
        amountAffected: amountAffected,
        presets: presets,
        title: resolvedTitle,
      ),
    );
  }

  /// Opens the reason picker dialog and writes an entry to `void_refund_logs` if confirmed.
  static Future<VoidReasonPromptResult?> promptAndLog(
    BuildContext context, {
    required VoidRefundEventType eventType,
    required String referenceType,
    required String contextSummary,
    int? referenceId,
    int? orderId,
    int? invoiceId,
    String? tableLabel,
    String? itemName,
    int quantity = 1,
    double amountAffected = 0.0,
    List<VoidReasonPreset> presets = VoidReasonPreset.values,
    String? title,
  }) async {
    final picked = await show(
      context,
      contextSummary: contextSummary,
      amountAffected: amountAffected > 0 ? amountAffected : null,
      presets: presets,
      title: title,
    );

    if (picked == null) return null;

    final sl = GetIt.instance;
    if (sl.isRegistered<LogVoidRefundUseCase>()) {
      await sl<LogVoidRefundUseCase>()(
        eventType: eventType,
        referenceType: referenceType,
        referenceId: referenceId,
        orderId: orderId,
        invoiceId: invoiceId,
        tableLabel: tableLabel,
        itemName: itemName,
        quantity: quantity,
        amountAffected: amountAffected,
        reasonCode: picked.reasonCode,
        reasonLabel: picked.reasonLabel,
        customNotes: picked.notes,
      );
    }

    return picked;
  }

  @override
  State<VoidReasonDialog> createState() => _VoidReasonDialogState();
}

class _VoidReasonDialogState extends State<VoidReasonDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _notesController;
  late final FocusNode _notesFocusNode;
  late final ValueNotifier<VoidReasonPreset> _selectedPresetNotifier;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController();
    _notesFocusNode = FocusNode();
    _selectedPresetNotifier = ValueNotifier<VoidReasonPreset>(
      widget.presets.isNotEmpty
          ? widget.presets.first
          : VoidReasonPreset.wrongItemTapped,
    );
  }

  @override
  void dispose() {
    _notesController.clear();
    _notesController.dispose();
    _notesFocusNode.dispose();
    _selectedPresetNotifier.dispose();
    super.dispose();
  }

  String _localizedPresetLabel(BuildContext context, VoidReasonPreset preset) {
    switch (preset) {
      case VoidReasonPreset.wrongItemTapped:
        return context.tr(
              shared.LocaleKeys.voidRefundLogReasonWrongItemTapped,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            preset.defaultLabel;
      case VoidReasonPreset.customerChangedMind:
        return context.tr(
              shared.LocaleKeys.voidRefundLogReasonCustomerChangedMind,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            preset.defaultLabel;
      case VoidReasonPreset.tooLongWait:
        return context.tr(
              shared.LocaleKeys.voidRefundLogReasonTooLongWait,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            preset.defaultLabel;
      case VoidReasonPreset.outOfStock:
        return context.tr(
              shared.LocaleKeys.voidRefundLogReasonOutOfStock,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            preset.defaultLabel;
      case VoidReasonPreset.qualityIssue:
        return context.tr(
              shared.LocaleKeys.voidRefundLogReasonQualityIssue,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            preset.defaultLabel;
      case VoidReasonPreset.kitchenMistake:
        return context.tr(
              shared.LocaleKeys.voidRefundLogReasonKitchenMistake,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            preset.defaultLabel;
      case VoidReasonPreset.pricingCorrection:
        return context.tr(
              shared.LocaleKeys.voidRefundLogReasonPricingCorrection,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            preset.defaultLabel;
      case VoidReasonPreset.other:
        return context.tr(
              shared.LocaleKeys.voidRefundLogReasonOther,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            preset.defaultLabel;
    }
  }

  void _confirm() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final selected = _selectedPresetNotifier.value;
    final label = _localizedPresetLabel(context, selected);
    final notes = _notesController.text.trim();
    Navigator.of(context).pop(
      VoidReasonPromptResult(
        reasonCode: selected.code,
        reasonLabel: label,
        notes: notes.isEmpty ? null : notes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (MediaQuery.sizeOf(context).width <= 560) ...[
              Row(
                children: [
                  Icon(Icons.history_edu_outlined, color: colorScheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title ??
                          (context.tr(
                                shared.LocaleKeys.voidRefundLogDialogTitle,
                                track: shared
                                    .TrackConstants
                                    .voidRefundLogPageTrack,
                              ) ??
                              'Reason for Void / Change'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],

            // Context banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: colorScheme.error.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.contextSummary,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (widget.amountAffected != null &&
                      widget.amountAffected! > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        core.CurrencyFormatter.format(
                          value: widget.amountAffected!,
                        ),
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            Text(
              context.tr(
                    shared.LocaleKeys.voidRefundLogDialogReasonPrompt,
                    track: shared.TrackConstants.voidRefundLogPageTrack,
                  ) ??
                  'Select a quick reason:',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),

            ValueListenableBuilder<VoidReasonPreset>(
              valueListenable: _selectedPresetNotifier,
              builder: (context, selected, _) {
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.presets.map((preset) {
                    final isSelected = selected == preset;
                    return ChoiceChip(
                      label: Text(_localizedPresetLabel(context, preset)),
                      selected: isSelected,
                      selectedColor: colorScheme.errorContainer,
                      labelStyle: theme.textTheme.labelLarge?.copyWith(
                        color: isSelected
                            ? colorScheme.onErrorContainer
                            : colorScheme.onSurface,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                      onSelected: (_) {
                        _selectedPresetNotifier.value = preset;
                        if (preset == VoidReasonPreset.other) {
                          _notesFocusNode.requestFocus();
                        }
                      },
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _notesController,
              focusNode: _notesFocusNode,
              maxLines: 2,
              validator: (val) {
                if (_selectedPresetNotifier.value == VoidReasonPreset.other &&
                    (val == null || val.trim().isEmpty)) {
                  return context.tr(
                        shared.LocaleKeys.voidRefundLogDialogNoteRequired,
                        track: shared.TrackConstants.voidRefundLogPageTrack,
                      ) ??
                      'Please enter a brief note when selecting Other';
                }
                return null;
              },
              decoration: InputDecoration(
                labelText:
                    context.tr(
                      shared.LocaleKeys.voidRefundLogDialogNoteLabel,
                      track: shared.TrackConstants.voidRefundLogPageTrack,
                    ) ??
                    'Additional Notes',
                hintText:
                    context.tr(
                      shared.LocaleKeys.voidRefundLogDialogNoteHint,
                      track: shared.TrackConstants.voidRefundLogPageTrack,
                    ) ??
                    'Add optional context...',
                prefixIcon: const Icon(Icons.note_alt_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.commonCancel,
                            track: shared.TrackConstants.commonTrack,
                          ) ??
                          'Cancel',
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.error,
                      foregroundColor: colorScheme.onError,
                    ),
                    onPressed: _confirm,
                    icon: const Icon(Icons.check, size: 18),
                    label: Text(
                      context.tr(
                            shared.LocaleKeys.voidRefundLogConfirmBtn,
                            track: shared.TrackConstants.voidRefundLogPageTrack,
                          ) ??
                          'Confirm & Record',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
