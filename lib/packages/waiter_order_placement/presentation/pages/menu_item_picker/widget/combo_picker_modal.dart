import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/combo_engine/domain/entities/combo.dart';
import 'package:coozy_the_cafe/packages/combo_engine/domain/usecases/combo_usecases.dart';
import 'package:material_ui/material_ui.dart';

class ComboPickerModal extends StatefulWidget {
  final ValueChanged<Combo> onAddCombo;

  const ComboPickerModal({super.key, required this.onAddCombo});

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<Combo> onAddCombo,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    final modalTitle =
        context.tr(
          shared.LocaleKeys.comboPickerModalTitle,
          track: shared.TrackConstants.comboPageTrack,
        ) ??
        'Promotions & Combo Deals';
    return shared.showResponsiveModal(
      context: context,
      maxWidth: 620,
      title: modalTitle,
      child: ComboPickerModal(onAddCombo: onAddCombo),
    );
  }

  @override
  State<ComboPickerModal> createState() => _ComboPickerModalState();
}

class _ComboPickerModalState extends State<ComboPickerModal> {
  final ValueNotifier<List<Combo>> _combosNotifier = ValueNotifier<List<Combo>>(
    [],
  );
  final ValueNotifier<bool> _isLoadingNotifier = ValueNotifier<bool>(true);
  final ValueNotifier<String?> _errorNotifier = ValueNotifier<String?>(null);
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadCombos();
  }

  @override
  void dispose() {
    _combosNotifier.dispose();
    _isLoadingNotifier.dispose();
    _errorNotifier.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCombos() async {
    try {
      final getCombosUseCase = core.sl<GetCombosUseCase>();
      final result = await getCombosUseCase(onlyActive: true);
      result.fold(
        (failure) {
          if (mounted) {
            _errorNotifier.value = failure.message;
            _isLoadingNotifier.value = false;
          }
        },
        (combos) {
          if (mounted) {
            _combosNotifier.value = combos;
            _isLoadingNotifier.value = false;
          }
        },
      );
    } catch (e) {
      if (mounted) {
        _errorNotifier.value = e.toString();
        _isLoadingNotifier.value = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final showCompactHeader = MediaQuery.sizeOf(context).width <= 620;
    final bottomPadding = 16.0 + MediaQuery.viewPaddingOf(context).bottom;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showCompactHeader) ...[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.local_offer_rounded,
                  color: colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr(
                          shared.LocaleKeys.comboPickerModalTitle,
                          track: shared.TrackConstants.comboPageTrack,
                        ) ??
                        'Promotions & Combo Deals',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip:
                      context.tr(
                        shared.LocaleKeys.commonClose,
                        track: shared.TrackConstants.commonTrack,
                      ) ??
                      'Close',
                ),
              ],
            ),
          ),
          const Divider(height: 1),
        ],
        ListenableBuilder(
          listenable: Listenable.merge([
            _isLoadingNotifier,
            _errorNotifier,
            _combosNotifier,
          ]),
          builder: (context, _) {
            if (_isLoadingNotifier.value) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: shared.LoadingPage(isEmbedded: true),
              );
            }
            final errorMessage = _errorNotifier.value;
            if (errorMessage != null) {
              return Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  context.tr(
                        shared.LocaleKeys.comboPickerLoadFailed,
                        track: shared.TrackConstants.comboPageTrack,
                        params: {'error': errorMessage},
                      ) ??
                      'Failed to load combos: $errorMessage',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.error,
                  ),
                ),
              );
            }
            final combos = _combosNotifier.value;
            if (combos.isEmpty) {
              return Padding(
                padding: EdgeInsets.fromLTRB(24, 32, 24, 32 + bottomPadding),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.fastfood_outlined,
                      size: 48,
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr(
                            shared.LocaleKeys.comboPickerEmptyMsg,
                            track: shared.TrackConstants.comboPageTrack,
                          ) ??
                          'No active combos available right now.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            }

            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.65,
              ),
              child: Scrollbar(
                controller: _scrollController,
                interactive: true,
                child: ListView.separated(
                  controller: _scrollController,
                  shrinkWrap: true,
                  addAutomaticKeepAlives: false,
                  addRepaintBoundaries: true,
                  padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
                  itemCount: combos.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final combo = combos[index];
                    final discountPct = combo.discountPercentage;
                    final originalPrice = combo.originalPrice;
                    final sellingPrice = combo.sellingPrice;

                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        combo.name,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ).inExpandedRow(),
                                      if (combo.description != null &&
                                          combo.description!
                                              .trim()
                                              .isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          combo.description!,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                      if (combo.items.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: combo.items.map((it) {
                                            final itemName =
                                                it.menuItem?.name ??
                                                context.tr(
                                                  shared
                                                      .LocaleKeys
                                                      .comboListCardFallbackItemName,
                                                  track: shared
                                                      .TrackConstants
                                                      .comboPageTrack,
                                                  params: {
                                                    'id': '${it.menuItemId}',
                                                  },
                                                ) ??
                                                'Item #${it.menuItemId}';
                                            final varName = it.variation?.name;
                                            final title = varName != null
                                                ? '$itemName ($varName)'
                                                : itemName;
                                            return Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: colorScheme
                                                    .surfaceContainerHighest
                                                    .withValues(alpha: 0.6),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                '${it.quantity}x $title',
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color: colorScheme
                                                          .onSurfaceVariant,
                                                    ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (discountPct > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      context.tr(
                                            shared
                                                .LocaleKeys
                                                .comboListCardBadgeOff,
                                            track: shared
                                                .TrackConstants
                                                .comboPageTrack,
                                            params: {
                                              'percent': discountPct
                                                  .toStringAsFixed(0),
                                            },
                                          ) ??
                                          '${discountPct.toStringAsFixed(0)}% OFF',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color:
                                                colorScheme.onPrimaryContainer,
                                            fontWeight: FontWeight.bold,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        core.CurrencyFormatter.format(
                                          value: sellingPrice,
                                        ),
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: colorScheme.primary,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                      if (originalPrice > sellingPrice)
                                        Text(
                                          core.CurrencyFormatter.format(
                                            value: originalPrice,
                                          ),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                decoration:
                                                    TextDecoration.lineThrough,
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton.icon(
                                  icon: const Icon(Icons.add, size: 18),
                                  label: Text(
                                    context.tr(
                                          shared
                                              .LocaleKeys
                                              .comboPickerAddBundleBtn,
                                          track: shared
                                              .TrackConstants
                                              .comboPageTrack,
                                        ) ??
                                        'Add Bundle',
                                  ),
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    widget.onAddCombo(combo);
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
