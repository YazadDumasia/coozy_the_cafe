import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:coozy_the_cafe/packages/inventory/domain/entities/inventory_item.dart';
import 'package:coozy_the_cafe/packages/inventory/domain/entities/stock_adjustment.dart';

import '../../../../domain/entities/waste_and_shelf_count_models.dart';
import '../../../bloc/waste_shelf_count_cubit/waste_shelf_count_cubit.dart';
import '../waste_and_shelf_count_actions.dart';
import 'waste_shelf_count_empty_view.dart';

class WasteLogTab extends StatefulWidget {
  final WasteShelfCountLoaded state;

  const WasteLogTab({super.key, required this.state});

  @override
  State<WasteLogTab> createState() => _WasteLogTabState();
}

class _WasteLogTabState extends State<WasteLogTab> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _qtyController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final FocusNode _qtyFocusNode = FocusNode();
  final FocusNode _noteFocusNode = FocusNode();
  final ScrollController _formScrollController = ScrollController();
  final ScrollController _mobileScrollController = ScrollController();
  final ScrollController _logsScrollController = ScrollController();
  final ValueNotifier<WasteReason> _selectedReasonNotifier =
      ValueNotifier<WasteReason>(WasteReason.spoiled);

  @override
  void dispose() {
    _qtyController.clear();
    _qtyController.dispose();
    _noteController.clear();
    _noteController.dispose();
    _qtyFocusNode.dispose();
    _noteFocusNode.dispose();
    _formScrollController.dispose();
    _mobileScrollController.dispose();
    _logsScrollController.dispose();
    _selectedReasonNotifier.dispose();
    super.dispose();
  }

  Future<void> _submitWaste(BuildContext context, InventoryItem item) async {
    if (_formKey.currentState?.validate() != true) return;
    final id = item.id;
    final wastedQty = double.tryParse(_qtyController.text.trim()) ?? 0.0;
    if (id == null || wastedQty <= 0) return;

    final reason = _selectedReasonNotifier.value;
    final note = _noteController.text.trim();
    final cubit = context.read<WasteShelfCountCubit>();

    final success = await cubit.logWaste(
      inventoryId: id,
      wastedQty: wastedQty,
      reason: reason,
      note: note.isEmpty ? null : note,
    );

    if (!context.mounted) return;
    if (success) {
      _qtyController.clear();
      _noteController.clear();
      final msg =
          context.tr(
            shared.LocaleKeys.inventoryWasteLoggedSuccess,
            track: shared.TrackConstants.inventoryPageTrack,
            params: {
              'qty': WasteAndShelfCountActions.formatQty(wastedQty),
              'unit': item.purchaseUnit ?? '',
              'item': item.name ?? '',
            },
          ) ??
          'Logged waste of ${WasteAndShelfCountActions.formatQty(wastedQty)} ${item.purchaseUnit ?? ''} for ${item.name ?? ''}.';
      shared.SnackBarUtils.showSuccess(context, message: msg);
    } else {
      final rawErr = cubit.state is WasteShelfCountLoaded
          ? (cubit.state as WasteShelfCountLoaded).actionError
          : null;
      final errMsg = rawErr == 'Failed to log food waste.'
          ? (context.tr(
                  shared.LocaleKeys.inventoryWasteLogFailed,
                  track: shared.TrackConstants.inventoryPageTrack,
                ) ??
                rawErr!)
          : (rawErr ??
                (context.tr(
                      shared.LocaleKeys.commonErrorMsg,
                      track: shared.TrackConstants.commonTrack,
                    ) ??
                    'Something went wrong. Please try again.'));
      shared.SnackBarUtils.showError(context, message: errMsg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.state.items;
    if (items.isEmpty) {
      return WasteShelfCountEmptyView(
        icon: Icons.inventory_2_outlined,
        title:
            context.tr(
              shared.LocaleKeys.inventoryWasteNoItemsTitle,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'No Inventory Items Available',
        subtitle:
            context.tr(
              shared.LocaleKeys.inventoryWasteNoItemsSubtitle,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Add ingredients to your inventory first before logging waste or running a shelf count.',
      );
    }

    final isWide = !shared.ResponsiveLayout.isMobile(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    if (isWide) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: Scrollbar(
                    controller: _formScrollController,
                    interactive: true,
                    child: SingleChildScrollView(
                      controller: _formScrollController,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: _buildFormCard(context),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(flex: 6, child: _buildRecentLogsCard(context)),
              ],
            ),
          ),
        ),
      );
    }

    return PrimaryScrollController(
      controller: _mobileScrollController,
      child: Scrollbar(
        controller: _mobileScrollController,
        interactive: true,
        child: SingleChildScrollView(
          controller: _mobileScrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildFormCard(context),
              const SizedBox(height: 16),
              _buildRecentLogsCard(context, shrinkWrap: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormCard(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = widget.state.items;
    final selectedItem =
        widget.state.selectedWasteItem ??
        (items.isNotEmpty ? items.first : null);
    if (selectedItem == null) return const SizedBox.shrink();

    final currentStock = selectedItem.currentStock ?? 0.0;
    final unit = selectedItem.purchaseUnit ?? '';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                key: ValueKey(selectedItem.id),
                initialValue: selectedItem.id,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText:
                      context.tr(
                        shared.LocaleKeys.inventoryWasteSelectIngredientLabel,
                        track: shared.TrackConstants.inventoryPageTrack,
                      ) ??
                      'Select Ingredient',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.kitchen_outlined),
                ),
                items: items
                    .where((e) => e.id != null)
                    .map(
                      (item) => DropdownMenuItem<int>(
                        value: item.id,
                        child: Text(
                          '${item.name ?? ''} (${WasteAndShelfCountActions.formatQty(item.currentStock ?? 0)} ${item.purchaseUnit ?? ''})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: widget.state.isSubmitting
                    ? null
                    : (id) {
                        if (id == null) return;
                        final match = items.firstWhere(
                          (element) => element.id == id,
                          orElse: () => selectedItem,
                        );
                        context.read<WasteShelfCountCubit>().selectWasteItem(
                          match,
                        );
                      },
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(
                    avatar: Icon(
                      Icons.inventory_2_outlined,
                      size: 16,
                      color: scheme.primary,
                    ),
                    label: Text(
                      context.tr(
                            shared.LocaleKeys.inventoryWasteCurrentStockChip,
                            track: shared.TrackConstants.inventoryPageTrack,
                            params: {
                              'qty': WasteAndShelfCountActions.formatQty(
                                currentStock,
                              ),
                              'unit': unit,
                            },
                          ) ??
                          'In stock: ${WasteAndShelfCountActions.formatQty(currentStock)} $unit',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _qtyController,
                focusNode: _qtyFocusNode,
                textInputAction: TextInputAction.next,
                onFieldSubmitted: (_) => _noteFocusNode.requestFocus(),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                decoration: InputDecoration(
                  labelText:
                      context.tr(
                        shared.LocaleKeys.inventoryWasteQtyLabel,
                        track: shared.TrackConstants.inventoryPageTrack,
                        params: {'unit': unit},
                      ) ??
                      'Wasted Quantity ($unit)',
                  hintText:
                      context.tr(
                        shared.LocaleKeys.inventoryWasteQtyHint,
                        track: shared.TrackConstants.inventoryPageTrack,
                      ) ??
                      'Enter amount lost or spoiled',
                  border: const OutlineInputBorder(),
                ),
                validator: (val) {
                  final parsed = double.tryParse((val ?? '').trim());
                  if (parsed == null || parsed <= 0) {
                    return context.tr(
                          shared.LocaleKeys.inventoryWasteQtyRequired,
                          track: shared.TrackConstants.inventoryPageTrack,
                        ) ??
                        'Please enter a wasted quantity greater than 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in [0.5, 1.0, 2.0, 5.0])
                    ActionChip(
                      label: Text(
                        '${WasteAndShelfCountActions.formatQty(preset)} $unit',
                      ),
                      onPressed: () {
                        _qtyController.text =
                            WasteAndShelfCountActions.formatQty(preset);
                      },
                    ),
                  if (currentStock > 0)
                    ActionChip(
                      avatar: const Icon(Icons.all_inclusive, size: 16),
                      label: Text(
                        context.tr(
                              shared.LocaleKeys.inventoryWasteQuickAllBtn,
                              track: shared.TrackConstants.inventoryPageTrack,
                            ) ??
                            'All Remaining',
                      ),
                      onPressed: () {
                        _qtyController.text =
                            WasteAndShelfCountActions.formatQty(currentStock);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 10),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _qtyController,
                builder: (context, qtyValue, _) {
                  final typed = double.tryParse(qtyValue.text.trim()) ?? 0.0;
                  final nextStock = (currentStock - typed) < 0
                      ? 0.0
                      : (currentStock - typed);
                  return Text(
                    context.tr(
                          shared.LocaleKeys.inventoryWasteNewStockPreview,
                          track: shared.TrackConstants.inventoryPageTrack,
                          params: {
                            'newStock': WasteAndShelfCountActions.formatQty(
                              nextStock,
                            ),
                            'unit': unit,
                          },
                        ) ??
                        'Stock after deduction: ${WasteAndShelfCountActions.formatQty(nextStock)} $unit',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: typed > 0 ? scheme.error : scheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                context.tr(
                      shared.LocaleKeys.inventoryWasteReasonLabel,
                      track: shared.TrackConstants.inventoryPageTrack,
                    ) ??
                    'Waste Reason',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<WasteReason>(
                valueListenable: _selectedReasonNotifier,
                builder: (context, selectedReason, _) {
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: WasteReason.values.map((reason) {
                      return ChoiceChip(
                        label: Text(
                          WasteAndShelfCountActions.localizedReasonLabel(
                            context,
                            reason,
                          ),
                        ),
                        selected: selectedReason == reason,
                        onSelected: widget.state.isSubmitting
                            ? null
                            : (_) {
                                _selectedReasonNotifier.value = reason;
                              },
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteController,
                focusNode: _noteFocusNode,
                textInputAction: TextInputAction.done,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText:
                      context.tr(
                        shared.LocaleKeys.inventoryWasteNoteLabel,
                        track: shared.TrackConstants.inventoryPageTrack,
                      ) ??
                      'Notes (Optional)',
                  hintText:
                      context.tr(
                        shared.LocaleKeys.inventoryWasteNoteHint,
                        track: shared.TrackConstants.inventoryPageTrack,
                      ) ??
                      'e.g., Left out overnight or spilled during prep',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: widget.state.isSubmitting
                    ? null
                    : () => _submitWaste(context, selectedItem),
                icon: widget.state.isSubmitting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.onError,
                        ),
                      )
                    : const Icon(Icons.delete_sweep_outlined),
                label: Text(
                  context.tr(
                        shared.LocaleKeys.inventoryWasteSubmitBtn,
                        track: shared.TrackConstants.inventoryPageTrack,
                      ) ??
                      'Log Waste & Deduct Stock',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentLogsCard(BuildContext context, {bool shrinkWrap = false}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final logs = widget.state.recentWasteLogs;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
          children: [
            Text(
              context.tr(
                    shared.LocaleKeys.inventoryWasteRecentTitle,
                    track: shared.TrackConstants.inventoryPageTrack,
                  ) ??
                  'Recent Waste Logs',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (logs.isEmpty)
              shrinkWrap
                  ? WasteShelfCountEmptyView(
                      icon: Icons.eco_outlined,
                      title:
                          context.tr(
                            shared.LocaleKeys.inventoryWasteRecentEmptyTitle,
                            track: shared.TrackConstants.inventoryPageTrack,
                          ) ??
                          'No Waste Logged Yet',
                      subtitle:
                          context.tr(
                            shared.LocaleKeys.inventoryWasteRecentEmptySubtitle,
                            track: shared.TrackConstants.inventoryPageTrack,
                          ) ??
                          'Spoiled or dropped ingredients logged here will automatically deduct from stock.',
                    )
                  : Expanded(
                      child: WasteShelfCountEmptyView(
                        icon: Icons.eco_outlined,
                        title:
                            context.tr(
                              shared.LocaleKeys.inventoryWasteRecentEmptyTitle,
                              track: shared.TrackConstants.inventoryPageTrack,
                            ) ??
                            'No Waste Logged Yet',
                        subtitle:
                            context.tr(
                              shared
                                  .LocaleKeys
                                  .inventoryWasteRecentEmptySubtitle,
                              track: shared.TrackConstants.inventoryPageTrack,
                            ) ??
                            'Spoiled or dropped ingredients logged here will automatically deduct from stock.',
                      ),
                    )
            else if (shrinkWrap)
              _buildLogsList(context, logs, shrinkWrap: true)
            else
              Expanded(child: _buildLogsList(context, logs, shrinkWrap: false)),
          ],
        ),
      ),
    );
  }

  Widget _buildLogsList(
    BuildContext context,
    List<StockAdjustment> logs, {
    required bool shrinkWrap,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final listView = ListView.separated(
      controller: shrinkWrap ? null : _logsScrollController,
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      itemCount: logs.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final log = logs[index];
        final prevStr = WasteAndShelfCountActions.formatQty(
          log.previousStock ?? 0,
        );
        final nextStr = WasteAndShelfCountActions.formatQty(log.newStock ?? 0);
        final deltaStr = WasteAndShelfCountActions.formatQty(
          log.adjustedQty ?? 0,
        );
        final dateStr = WasteAndShelfCountActions.formatDateTime(
          log.createdDate,
        );
        final logUnit = WasteAndShelfCountActions.resolveItemUnit(
          widget.state.items,
          log.inventoryId,
        );
        final rawName = log.inventoryName?.trim();
        final itemName =
            (rawName != null && rawName.isNotEmpty && rawName != 'null')
            ? rawName
            : (context.tr(
                    shared.LocaleKeys.commonUnknown,
                    track: shared.TrackConstants.commonTrack,
                  ) ??
                  'Unknown');
        final rawReason = log.reason?.trim();
        final hasReason =
            rawReason != null && rawReason.isNotEmpty && rawReason != 'null';

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      itemName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '-$deltaStr',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.error,
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (hasReason)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        rawReason,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onErrorContainer,
                        ),
                      ),
                    ),
                  Text(
                    (context.tr(
                              shared.LocaleKeys.inventoryWasteStockChangeLine,
                              track: shared.TrackConstants.inventoryPageTrack,
                              params: {
                                'prev': prevStr,
                                'next': nextStr,
                                'unit': logUnit,
                              },
                            ) ??
                            '$prevStr -> $nextStr $logUnit')
                        .trim(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (dateStr.isNotEmpty)
                    Text(
                      dateStr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );

    return shrinkWrap
        ? listView
        : Scrollbar(
            controller: _logsScrollController,
            interactive: true,
            child: listView,
          );
  }
}
