import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../bloc/checkout_bloc.dart';
import '../../../utils/responsive_modal.dart';

class TipSelectorCard extends StatelessWidget {
  const TipSelectorCard({super.key});

  static const List<double> _presetPercentages = [5.0, 10.0, 15.0];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return BlocBuilder<CheckoutBloc, CheckoutState>(
      builder: (context, state) {
        if (state.cartItems.isEmpty) {
          return const SizedBox.shrink();
        }

        final isLocked = state.hasPartialPayment;
        final currentTip = state.summary.tipAmount;
        final selectedPct = state.tipPercentage;
        final isNoTip = currentTip <= 0.001 && selectedPct == null;
        final isCustom =
            !isNoTip &&
            (selectedPct == null || !_presetPercentages.contains(selectedPct));

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.volunteer_activism_outlined,
                        size: 20,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.checkoutTipLabel,
                                track: shared.TrackConstants.checkoutPageTrack,
                              ) ??
                              'Tip (Optional)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (currentTip > 0)
                        Text(
                          '+ ${core.CurrencyFormatter.format(value: currentTip)}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(
                          context.tr(
                                shared.LocaleKeys.checkoutNoTip,
                                track: shared.TrackConstants.checkoutPageTrack,
                              ) ??
                              'No Tip',
                        ),
                        selected: isNoTip,
                        onSelected: isLocked
                            ? null
                            : (_) {
                                context.read<CheckoutBloc>().add(
                                  const CheckoutTipUpdated(clearTip: true),
                                );
                              },
                      ),
                      ..._presetPercentages.map((pct) {
                        final pctText = pct.toInt().toString();
                        final label =
                            context.tr(
                              shared.LocaleKeys.checkoutTipPercentLabel,
                              track: shared.TrackConstants.checkoutPageTrack,
                              params: {'percent': pctText},
                            ) ??
                            '$pctText%';
                        return ChoiceChip(
                          label: Text(label),
                          selected: selectedPct == pct,
                          onSelected: isLocked
                              ? null
                              : (_) {
                                  context.read<CheckoutBloc>().add(
                                    CheckoutTipUpdated(tipPercentage: pct),
                                  );
                                },
                        );
                      }),
                      ChoiceChip(
                        label: Text(
                          isCustom && currentTip > 0
                              ? (context.tr(
                                      shared
                                          .LocaleKeys
                                          .checkoutCustomTipWithAmount,
                                      track: shared
                                          .TrackConstants
                                          .checkoutPageTrack,
                                      params: {
                                        'amount': core.CurrencyFormatter.format(
                                          value: currentTip,
                                        ),
                                      },
                                    ) ??
                                    'Custom (${core.CurrencyFormatter.format(value: currentTip)})')
                              : (context.tr(
                                      shared.LocaleKeys.checkoutCustomTip,
                                      track: shared
                                          .TrackConstants
                                          .checkoutPageTrack,
                                    ) ??
                                    'Custom'),
                        ),
                        selected: isCustom,
                        onSelected: isLocked
                            ? null
                            : (_) => openCustomTipDialog(
                                context,
                                initialTip: state.customTipAmount > 0
                                    ? state.customTipAmount
                                    : currentTip,
                              ),
                      ),
                    ],
                  ),
                  if (isLocked) ...[
                    const SizedBox(height: 8),
                    Text(
                      context.tr(
                            shared.LocaleKeys.checkoutPartialPaymentLocked,
                            track: shared.TrackConstants.checkoutPageTrack,
                          ) ??
                          'Bill items & tip are locked after a partial payment is recorded.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static void openCustomTipDialog(
    BuildContext context, {
    double initialTip = 0.0,
  }) {
    final bloc = context.read<CheckoutBloc>();
    showResponsiveModal(
      context: context,
      title:
          context.tr(
            shared.LocaleKeys.checkoutCustomTipTitle,
            track: shared.TrackConstants.checkoutPageTrack,
          ) ??
          'Custom Tip Amount',
      child: CustomTipDialog(
        initialAmount: initialTip,
        onTipSaved: (amount) {
          if (amount <= 0) {
            bloc.add(const CheckoutTipUpdated(clearTip: true));
          } else {
            bloc.add(CheckoutTipUpdated(customTipAmount: amount));
          }
        },
      ),
    );
  }
}

class CustomTipDialog extends StatefulWidget {
  final double initialAmount;
  final ValueChanged<double> onTipSaved;

  const CustomTipDialog({
    super.key,
    required this.initialAmount,
    required this.onTipSaved,
  });

  @override
  State<CustomTipDialog> createState() => _CustomTipDialogState();
}

class _CustomTipDialogState extends State<CustomTipDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _tipController;
  late final FocusNode _tipFocusNode;

  @override
  void initState() {
    super.initState();
    final initialText = widget.initialAmount > 0
        ? (widget.initialAmount % 1 == 0
              ? widget.initialAmount.toInt().toString()
              : widget.initialAmount.toStringAsFixed(2))
        : '';
    _tipController = TextEditingController(text: initialText);
    _tipFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _tipController.clear();
    _tipController.dispose();
    _tipFocusNode.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final raw = _tipController.text.trim();
    final parsed = raw.isEmpty ? 0.0 : (double.tryParse(raw) ?? 0.0);
    widget.onTipSaved(parsed);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr(
                    shared.LocaleKeys.checkoutCustomTipTitle,
                    track: shared.TrackConstants.checkoutPageTrack,
                  ) ??
                  'Custom Tip Amount',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _tipController,
              focusNode: _tipFocusNode,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: InputDecoration(
                labelText:
                    context.tr(
                      shared.LocaleKeys.checkoutEnterTipAmount,
                      track: shared.TrackConstants.checkoutPageTrack,
                    ) ??
                    'Enter tip amount',
                prefixText: '${core.CurrencyFormatter.activeSymbol} ',
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return null;
                final val = double.tryParse(text);
                if (val == null || val < 0) {
                  return context.tr(
                        shared.LocaleKeys.checkoutTipValidationInvalid,
                        track: shared.TrackConstants.checkoutPageTrack,
                      ) ??
                      'Please enter a valid tip amount (0 or more)';
                }
                return null;
              },
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      widget.onTipSaved(0.0);
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.checkoutRemoveTip,
                            track: shared.TrackConstants.checkoutPageTrack,
                          ) ??
                          'Remove tip',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                    ),
                    onPressed: _submit,
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.commonSave,
                            track: shared.TrackConstants.commonTrack,
                          ) ??
                          'Save',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
