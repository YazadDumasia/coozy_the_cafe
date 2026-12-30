import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class ThresholdConfigDialog extends StatefulWidget {
  final int inventoryId;
  final String itemName;
  final double currentMinThreshold;
  final double currentReorderQuantity;
  final bool currentAutoReorder;
  final void Function(
    double minThreshold,
    double reorderQuantity,
    bool autoReorder,
  )
  onSave;

  const ThresholdConfigDialog({
    super.key,
    required this.inventoryId,
    required this.itemName,
    required this.currentMinThreshold,
    required this.currentReorderQuantity,
    required this.currentAutoReorder,
    required this.onSave,
  });

  @override
  State<ThresholdConfigDialog> createState() => _ThresholdConfigDialogState();
}

class _ThresholdConfigDialogState extends State<ThresholdConfigDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _minThresholdController;
  late final TextEditingController _reorderQtyController;
  late final FocusNode _minThresholdFocus;
  late final FocusNode _reorderQtyFocus;
  late final ValueNotifier<bool> _autoReorderNotifier;

  @override
  void initState() {
    super.initState();
    _minThresholdController = TextEditingController(
      text: widget.currentMinThreshold.toString(),
    );
    _reorderQtyController = TextEditingController(
      text: widget.currentReorderQuantity.toString(),
    );
    _minThresholdFocus = FocusNode();
    _reorderQtyFocus = FocusNode();
    _autoReorderNotifier = ValueNotifier<bool>(widget.currentAutoReorder);
  }

  @override
  void dispose() {
    _minThresholdController.clear();
    _minThresholdController.dispose();
    _reorderQtyController.clear();
    _reorderQtyController.dispose();
    _minThresholdFocus.dispose();
    _reorderQtyFocus.dispose();
    _autoReorderNotifier.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final minThreshold =
          double.tryParse(_minThresholdController.text) ??
          widget.currentMinThreshold;
      final reorderQty =
          double.tryParse(_reorderQtyController.text) ??
          widget.currentReorderQuantity;
      widget.onSave(minThreshold, reorderQty, _autoReorderNotifier.value);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showCompactHeader = MediaQuery.sizeOf(context).width <= 500;
    final bottomPadding = 20.0 + MediaQuery.viewPaddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        showCompactHeader ? 8 : 20,
        24,
        bottomPadding,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showCompactHeader) ...[
              Row(
                children: [
                  Icon(Icons.tune_rounded, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.stockAlertsConfigTitle,
                            track: shared.TrackConstants.stockAlertsPageTrack,
                          ) ??
                          'Configure Safety Stock',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Text(
              context.tr(
                    shared.LocaleKeys.stockAlertsConfigItemLabel,
                    track: shared.TrackConstants.stockAlertsPageTrack,
                    params: {'name': widget.itemName},
                  ) ??
                  'Item: ${widget.itemName}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),

            // Min Threshold input
            TextFormField(
              controller: _minThresholdController,
              focusNode: _minThresholdFocus,
              autofocus: true,
              textInputAction: TextInputAction.next,
              onFieldSubmitted: (_) => _reorderQtyFocus.requestFocus(),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
              ],
              decoration: InputDecoration(
                labelText:
                    context.tr(
                      shared.LocaleKeys.stockAlertsConfigMinLabel,
                      track: shared.TrackConstants.stockAlertsPageTrack,
                    ) ??
                    'Minimum Safety Threshold Qty',
                helperText:
                    context.tr(
                      shared.LocaleKeys.stockAlertsConfigMinHelper,
                      track: shared.TrackConstants.stockAlertsPageTrack,
                    ) ??
                    'Alert triggers when stock drops at or below this level',
                helperMaxLines: 2,
                prefixIcon: const Icon(Icons.warning_amber_rounded),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return context.tr(
                        shared.LocaleKeys.stockAlertsConfigMinRequired,
                        track: shared.TrackConstants.stockAlertsPageTrack,
                      ) ??
                      'Please enter minimum threshold';
                }
                final parsed = double.tryParse(value);
                if (parsed == null || parsed < 0) {
                  return context.tr(
                        shared.LocaleKeys.stockAlertsConfigMinNegative,
                        track: shared.TrackConstants.stockAlertsPageTrack,
                      ) ??
                      'Enter a valid non-negative number';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Suggested Reorder Quantity
            TextFormField(
              controller: _reorderQtyController,
              focusNode: _reorderQtyFocus,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
              ],
              decoration: InputDecoration(
                labelText:
                    context.tr(
                      shared.LocaleKeys.stockAlertsConfigReorderLabel,
                      track: shared.TrackConstants.stockAlertsPageTrack,
                    ) ??
                    'Suggested Reorder Quantity',
                helperText:
                    context.tr(
                      shared.LocaleKeys.stockAlertsConfigReorderHelper,
                      track: shared.TrackConstants.stockAlertsPageTrack,
                    ) ??
                    'Quantity populated when generating 1-click purchase order',
                helperMaxLines: 2,
                prefixIcon: const Icon(Icons.add_shopping_cart_rounded),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return context.tr(
                        shared.LocaleKeys.stockAlertsConfigReorderRequired,
                        track: shared.TrackConstants.stockAlertsPageTrack,
                      ) ??
                      'Please enter reorder quantity';
                }
                final parsed = double.tryParse(value);
                if (parsed == null || parsed <= 0) {
                  return context.tr(
                        shared.LocaleKeys.stockAlertsConfigReorderPositive,
                        track: shared.TrackConstants.stockAlertsPageTrack,
                      ) ??
                      'Enter a positive quantity greater than 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Auto-Reorder switch
            ValueListenableBuilder<bool>(
              valueListenable: _autoReorderNotifier,
              builder: (context, autoReorder, child) {
                return SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    context.tr(
                          shared.LocaleKeys.stockAlertsConfigAutoReorderTitle,
                          track: shared.TrackConstants.stockAlertsPageTrack,
                        ) ??
                        'Auto-Reorder Eligibility',
                  ),
                  subtitle: Text(
                    context.tr(
                          shared
                              .LocaleKeys
                              .stockAlertsConfigAutoReorderSubtitle,
                          track: shared.TrackConstants.stockAlertsPageTrack,
                        ) ??
                        'Include in 1-click batch reorders',
                  ),
                  value: autoReorder,
                  onChanged: (val) {
                    _autoReorderNotifier.value = val;
                  },
                );
              },
            ),
            const SizedBox(height: 20),

            // Action Buttons
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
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
                  FilledButton(
                    onPressed: _submit,
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.stockAlertsConfigSaveBtn,
                            track: shared.TrackConstants.stockAlertsPageTrack,
                          ) ??
                          'Save Threshold',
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
