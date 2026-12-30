import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/entities/payment_method.dart';
import '../../../../domain/entities/payment_tender_entry.dart';

class _TenderRowController {
  final String id;
  final ValueNotifier<PaymentMethod> methodNotifier;
  final TextEditingController amountController;
  final FocusNode amountFocusNode;
  final TextEditingController cashTenderedController;
  final FocusNode cashTenderedFocusNode;
  final VoidCallback onChanged;

  _TenderRowController({
    required this.id,
    required PaymentMethod initialMethod,
    required double initialAmount,
    required this.onChanged,
  }) : methodNotifier = ValueNotifier<PaymentMethod>(initialMethod),
       amountController = TextEditingController(
         text: _formatInitial(initialAmount),
       ),
       amountFocusNode = FocusNode(),
       cashTenderedController = TextEditingController(),
       cashTenderedFocusNode = FocusNode() {
    amountController.addListener(onChanged);
    cashTenderedController.addListener(onChanged);
  }

  static String _formatInitial(double val) {
    if (val <= 0) return '';
    return val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(2);
  }

  double get appliedAmount =>
      double.tryParse(amountController.text.trim()) ?? 0.0;

  double get cashTenderedRaw =>
      double.tryParse(cashTenderedController.text.trim()) ?? 0.0;

  bool get isCash => methodNotifier.value.name.toLowerCase().contains('cash');

  double get effectiveCashReceived {
    if (!isCash) return 0.0;
    return cashTenderedRaw > appliedAmount ? cashTenderedRaw : appliedAmount;
  }

  double get changeAmount {
    if (!isCash || cashTenderedRaw <= appliedAmount) return 0.0;
    return ((cashTenderedRaw - appliedAmount) * 100).round() / 100.0;
  }

  void setAmount(double val) {
    final text = val <= 0
        ? ''
        : (val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(2));
    amountController.text = text;
    amountController.selection = TextSelection.collapsed(offset: text.length);
  }

  void dispose() {
    amountController.removeListener(onChanged);
    cashTenderedController.removeListener(onChanged);
    methodNotifier.dispose();
    amountController.clear();
    amountController.dispose();
    amountFocusNode.dispose();
    cashTenderedController.clear();
    cashTenderedController.dispose();
    cashTenderedFocusNode.dispose();
  }
}

class MultiPaymentView extends StatefulWidget {
  final double totalDue;
  final List<PaymentMethod> availableMethods;
  final VoidCallback? onBack;
  final String? titleOverride;
  final ValueChanged<({List<PaymentTenderEntry> entries, String? note})>
  onPaymentConfirmed;

  const MultiPaymentView({
    super.key,
    required this.totalDue,
    required this.availableMethods,
    this.onBack,
    this.titleOverride,
    required this.onPaymentConfirmed,
  });

  @override
  State<MultiPaymentView> createState() => _MultiPaymentViewState();
}

class _MultiPaymentViewState extends State<MultiPaymentView> {
  final ValueNotifier<List<_TenderRowController>> _rowsNotifier =
      ValueNotifier<List<_TenderRowController>>([]);
  final ValueNotifier<int> _recalcTickNotifier = ValueNotifier<int>(0);
  late final TextEditingController _noteController;
  late final FocusNode _noteFocusNode;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController();
    _noteFocusNode = FocusNode();
    _initRows();
  }

  void _notifyChanged() {
    _recalcTickNotifier.value = _recalcTickNotifier.value + 1;
  }

  void _initRows() {
    final methods = widget.availableMethods.where((m) => m.isEnabled).toList();
    if (methods.isEmpty) return;

    final firstMethod = methods.first;
    final secondMethod = methods.length > 1
        ? methods.firstWhere(
            (m) =>
                m.id != firstMethod.id && m.name.toLowerCase().contains('upi'),
            orElse: () => methods[1],
          )
        : firstMethod;

    final totalCents = (widget.totalDue * 100).round();
    final firstHalf = (totalCents ~/ 2) / 100.0;
    final secondHalf = (totalCents - (totalCents ~/ 2)) / 100.0;

    final initialRows = <_TenderRowController>[
      _TenderRowController(
        id: 'row_1_${DateTime.now().microsecondsSinceEpoch}',
        initialMethod: firstMethod,
        initialAmount: firstHalf,
        onChanged: _notifyChanged,
      ),
      if (methods.length > 1 || widget.totalDue > 0)
        _TenderRowController(
          id: 'row_2_${DateTime.now().microsecondsSinceEpoch + 1}',
          initialMethod: secondMethod,
          initialAmount: secondHalf,
          onChanged: _notifyChanged,
        ),
    ];

    _rowsNotifier.value = initialRows;
  }

  @override
  void dispose() {
    for (final row in _rowsNotifier.value) {
      row.dispose();
    }
    _rowsNotifier.dispose();
    _recalcTickNotifier.dispose();
    _noteController.clear();
    _noteController.dispose();
    _noteFocusNode.dispose();
    super.dispose();
  }

  void _addRow() {
    final methods = widget.availableMethods.where((m) => m.isEnabled).toList();
    if (methods.isEmpty) return;

    final usedIds = _rowsNotifier.value
        .map((r) => r.methodNotifier.value.id)
        .toSet();
    final nextMethod = methods.firstWhere(
      (m) => !usedIds.contains(m.id),
      orElse: () => methods.first,
    );

    final remaining = _calculateRemaining();
    final newRow = _TenderRowController(
      id: 'row_${DateTime.now().microsecondsSinceEpoch}',
      initialMethod: nextMethod,
      initialAmount: remaining > 0 ? remaining : 0.0,
      onChanged: _notifyChanged,
    );

    _rowsNotifier.value = [..._rowsNotifier.value, newRow];
    _notifyChanged();
  }

  void _removeRow(int index) {
    final current = List<_TenderRowController>.from(_rowsNotifier.value);
    if (current.length <= 2 || index < 0 || index >= current.length) return;
    final removed = current.removeAt(index);
    removed.dispose();
    _rowsNotifier.value = current;
    _notifyChanged();
  }

  void _fillRemainingForRow(_TenderRowController targetRow) {
    double otherSum = 0.0;
    for (final row in _rowsNotifier.value) {
      if (row.id != targetRow.id) {
        otherSum += row.appliedAmount;
      }
    }
    final remaining = ((widget.totalDue - otherSum) * 100).round() / 100.0;
    targetRow.setAmount(remaining > 0 ? remaining : 0.0);
    _notifyChanged();
  }

  double _calculateAllocatedSum() {
    double total = 0.0;
    for (final row in _rowsNotifier.value) {
      total += row.appliedAmount;
    }
    return (total * 100).round() / 100.0;
  }

  double _calculateRemaining() {
    final diff = widget.totalDue - _calculateAllocatedSum();
    return (diff * 100).round() / 100.0;
  }

  void _confirm() {
    final rows = _rowsNotifier.value;
    final entries = <PaymentTenderEntry>[];
    for (final row in rows) {
      if (row.appliedAmount <= 0.001) continue;
      final method = row.methodNotifier.value;
      entries.add(
        PaymentTenderEntry(
          id: 'multi_${DateTime.now().microsecondsSinceEpoch}_${entries.length}',
          methodId: method.id,
          methodName: method.name,
          appliedAmount: (row.appliedAmount * 100).round() / 100.0,
          cashReceived: row.effectiveCashReceived,
          changeAmount: row.changeAmount,
        ),
      );
    }
    if (entries.isEmpty) return;

    final noteText = _noteController.text.trim();
    widget.onPaymentConfirmed((
      entries: entries,
      note: noteText.isEmpty ? null : noteText,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final enabledMethods = widget.availableMethods
        .where((m) => m.isEnabled)
        .toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.onBack != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            color: colorScheme.primary,
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
                  onPressed: widget.onBack,
                  tooltip:
                      context.tr(
                        shared.LocaleKeys.commonBack,
                        track: shared.TrackConstants.commonTrack,
                      ) ??
                      'Back',
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.titleOverride ??
                        (context.tr(
                              shared.LocaleKeys.checkoutMultiPayTab,
                              track: shared.TrackConstants.checkoutPageTrack,
                            ) ??
                            'Pay Multiple Ways'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Total Due Summary Header
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.tr(
                            shared.LocaleKeys.checkoutMultiPayTotalDue,
                            track: shared.TrackConstants.checkoutPageTrack,
                          ) ??
                          'Total Due',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      core.CurrencyFormatter.format(value: widget.totalDue),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Dynamic Payment Lines
              ValueListenableBuilder<List<_TenderRowController>>(
                valueListenable: _rowsNotifier,
                builder: (context, rows, _) {
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    addAutomaticKeepAlives: false,
                    addRepaintBoundaries: true,
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      return _buildTenderRowCard(
                        context,
                        index: index,
                        row: row,
                        canRemove: rows.length > 2,
                        enabledMethods: enabledMethods,
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: 10),

              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _addRow,
                  icon: const Icon(Icons.add_circle_outline),
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.checkoutMultiPayAddMethod,
                          track: shared.TrackConstants.checkoutPageTrack,
                        ) ??
                        'Add Payment Method',
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // Optional Note Field
              TextFormField(
                controller: _noteController,
                focusNode: _noteFocusNode,
                decoration: InputDecoration(
                  labelText:
                      context.tr(
                        shared.LocaleKeys.checkoutReceiptNoteOptional,
                        track: shared.TrackConstants.checkoutPageTrack,
                      ) ??
                      'Receipt Note (Optional)',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),

              const SizedBox(height: 14),

              // Validation Status & Confirm Button
              ValueListenableBuilder<int>(
                valueListenable: _recalcTickNotifier,
                builder: (context, _, _) {
                  final remaining = _calculateRemaining();
                  final isBalanced = remaining.abs() < 0.005;
                  final isUnder = remaining >= 0.005;
                  final positiveCount = _rowsNotifier.value
                      .where((r) => r.appliedAmount > 0.001)
                      .length;
                  final canConfirm = isBalanced && positiveCount >= 1;

                  final Color statusBg = isBalanced
                      ? colorScheme.primaryContainer.withValues(alpha: 0.45)
                      : colorScheme.errorContainer.withValues(alpha: 0.55);
                  final Color statusFg = isBalanced
                      ? colorScheme.primary
                      : colorScheme.error;

                  final String statusText;
                  if (isBalanced) {
                    statusText =
                        context.tr(
                          shared.LocaleKeys.checkoutMultiPayBalanced,
                          track: shared.TrackConstants.checkoutPageTrack,
                        ) ??
                        'Amounts match total due';
                  } else if (isUnder) {
                    final remFmt = core.CurrencyFormatter.format(
                      value: remaining,
                    );
                    statusText =
                        context.tr(
                          shared.LocaleKeys.checkoutMultiPayUnderWarning,
                          track: shared.TrackConstants.checkoutPageTrack,
                          params: {'amount': remFmt},
                        ) ??
                        'Please allocate the remaining $remFmt to continue.';
                  } else {
                    final overFmt = core.CurrencyFormatter.format(
                      value: remaining.abs(),
                    );
                    statusText =
                        context.tr(
                          shared.LocaleKeys.checkoutMultiPayOverWarning,
                          track: shared.TrackConstants.checkoutPageTrack,
                          params: {'amount': overFmt},
                        ) ??
                        'Total exceeds due amount by $overFmt. Adjust amounts or enter cash handed.';
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isBalanced
                                  ? Icons.check_circle_outline
                                  : Icons.info_outline,
                              size: 18,
                              color: statusFg,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                statusText,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: statusFg,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: canConfirm ? _confirm : null,
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.checkoutMultiPayConfirm,
                                track: shared.TrackConstants.checkoutPageTrack,
                                params: {
                                  'amount': core.CurrencyFormatter.format(
                                    value: widget.totalDue,
                                  ),
                                },
                              ) ??
                              'CONFIRM PAYMENT (${core.CurrencyFormatter.format(value: widget.totalDue)})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: canConfirm
                                ? colorScheme.onPrimary
                                : colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTenderRowCard(
    BuildContext context, {
    required int index,
    required _TenderRowController row,
    required bool canRemove,
    required List<PaymentMethod> enabledMethods,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    return ValueListenableBuilder<PaymentMethod>(
      valueListenable: row.methodNotifier,
      builder: (context, selectedMethod, _) {
        final methodField = DropdownButtonFormField<String>(
          initialValue: enabledMethods.any((m) => m.id == selectedMethod.id)
              ? selectedMethod.id
              : (enabledMethods.isNotEmpty ? enabledMethods.first.id : null),
          isExpanded: true,
          decoration: InputDecoration(
            labelText:
                context.tr(
                  shared.LocaleKeys.checkoutMultiPayMethodLabel,
                  track: shared.TrackConstants.checkoutPageTrack,
                ) ??
                'Method',
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          items: enabledMethods
              .map(
                (m) => DropdownMenuItem<String>(
                  value: m.id,
                  child: Row(
                    children: [
                      Icon(m.icon, size: 18, color: colorScheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(m.name, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
          onChanged: (newId) {
            if (newId == null) return;
            final match = enabledMethods.firstWhere(
              (m) => m.id == newId,
              orElse: () => selectedMethod,
            );
            row.methodNotifier.value = match;
            _notifyChanged();
          },
        );

        final amountField = Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: row.amountController,
                focusNode: row.amountFocusNode,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText:
                      context.tr(
                        shared.LocaleKeys.checkoutMultiPayAmountLabel,
                        track: shared.TrackConstants.checkoutPageTrack,
                      ) ??
                      'Amount',
                  prefixText: '${core.CurrencyFormatter.activeSymbol} ',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 6),
            TextButton(
              onPressed: () => _fillRemainingForRow(row),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                minimumSize: Size.zero,
                backgroundColor: colorScheme.secondaryContainer,
                foregroundColor: colorScheme.onSecondaryContainer,
              ),
              child: Text(
                context.tr(
                      shared.LocaleKeys.checkoutMultiPayFillRemaining,
                      track: shared.TrackConstants.checkoutPageTrack,
                    ) ??
                    'Fill',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.checkoutMultiPayPaymentLine,
                            track: shared.TrackConstants.checkoutPageTrack,
                            params: {'index': '${index + 1}'},
                          ) ??
                          'Payment ${index + 1}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  if (canRemove)
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        size: 18,
                        color: colorScheme.error,
                      ),
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                      onPressed: () => _removeRow(index),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (isMobile) ...[
                methodField,
                const SizedBox(height: 10),
                amountField,
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: methodField),
                    const SizedBox(width: 10),
                    Expanded(flex: 6, child: amountField),
                  ],
                ),
              if (selectedMethod.name.toLowerCase().contains('cash')) ...[
                const SizedBox(height: 10),
                ValueListenableBuilder<int>(
                  valueListenable: _recalcTickNotifier,
                  builder: (context, _, _) {
                    final change = row.changeAmount;
                    return Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: row.cashTenderedController,
                            focusNode: row.cashTenderedFocusNode,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d{0,2}'),
                              ),
                            ],
                            decoration: InputDecoration(
                              labelText:
                                  context.tr(
                                    shared
                                        .LocaleKeys
                                        .checkoutMultiPayCashTendered,
                                    track:
                                        shared.TrackConstants.checkoutPageTrack,
                                  ) ??
                                  'Cash Handed',
                              prefixText:
                                  '${core.CurrencyFormatter.activeSymbol} ',
                              border: const OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        if (change > 0) ...[
                          const SizedBox(width: 10),
                          Chip(
                            backgroundColor: colorScheme.primaryContainer,
                            label: Text(
                              context.tr(
                                    shared
                                        .LocaleKeys
                                        .checkoutMultiPayCashChange,
                                    track:
                                        shared.TrackConstants.checkoutPageTrack,
                                    params: {
                                      'amount': core.CurrencyFormatter.format(
                                        value: change,
                                      ),
                                    },
                                  ) ??
                                  'Change: ${core.CurrencyFormatter.format(value: change)}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
