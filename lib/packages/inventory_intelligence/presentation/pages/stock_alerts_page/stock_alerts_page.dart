import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:get_it/get_it.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/inventory_intelligence/domain/entities/stock_alert.dart';
import 'package:coozy_the_cafe/packages/inventory_intelligence/domain/entities/auto_reorder_suggestion.dart';
import 'package:coozy_the_cafe/packages/inventory_intelligence/presentation/cubit/stock_alerts_cubit.dart';
import 'package:coozy_the_cafe/packages/inventory_intelligence/presentation/pages/stock_alerts_page/stock_alerts_page_actions.dart';
import 'package:coozy_the_cafe/packages/inventory_intelligence/presentation/pages/stock_alerts_page/widget/stock_alerts_empty_view.dart';
import 'package:coozy_the_cafe/packages/inventory_intelligence/presentation/pages/stock_alerts_page/widget/stock_alert_card.dart';

class StockAlertsPage extends StatefulWidget {
  const StockAlertsPage({super.key});

  @override
  State<StockAlertsPage> createState() => _StockAlertsPageState();
}

class _StockAlertsPageState extends State<StockAlertsPage> {
  late final StockAlertsCubit _cubit;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  late final ScrollController _scrollController;
  late final ValueNotifier<AlertSeverity?> _severityFilterNotifier;

  @override
  void initState() {
    super.initState();
    _cubit = GetIt.instance<StockAlertsCubit>();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    _scrollController = ScrollController();
    _severityFilterNotifier = ValueNotifier<AlertSeverity?>(null);

    // Initial scan on launch
    _cubit.scanDeficits();
  }

  @override
  void dispose() {
    _searchController.clear();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    _severityFilterNotifier.dispose();
    _cubit.close();
    super.dispose();
  }

  void _showFeedback(BuildContext context, StockAlertsLoaded state) {
    final feedback = state.feedback;
    if (feedback == null) return;
    final String msg;
    switch (feedback) {
      case StockAlertsFeedback.dismissed:
        msg =
            context.tr(
              shared.LocaleKeys.stockAlertsDismissedSuccess,
              track: shared.TrackConstants.stockAlertsPageTrack,
            ) ??
            'Alert dismissed';
      case StockAlertsFeedback.thresholdUpdated:
        msg =
            context.tr(
              shared.LocaleKeys.stockAlertsThresholdUpdatedMsg,
              track: shared.TrackConstants.stockAlertsPageTrack,
            ) ??
            'Threshold updated successfully';
      case StockAlertsFeedback.reorderCreated:
        msg =
            context.tr(
              shared.LocaleKeys.stockAlertsReorderCreatedMsg,
              track: shared.TrackConstants.stockAlertsPageTrack,
              params: {'count': '${state.feedbackCount}'},
            ) ??
            'Generated ${state.feedbackCount} purchase orders successfully!';
    }
    shared.SnackBarUtils.showSuccess(context, message: msg);
    _cubit.clearFeedback();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = shared.ResponsiveLayout.isDesktop(context);
    final isTablet = shared.ResponsiveLayout.isTablet(context);
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    return BlocProvider.value(
      value: _cubit,
      child: BlocConsumer<StockAlertsCubit, StockAlertsState>(
        listener: (context, state) {
          if (state is StockAlertsLoaded && state.feedback != null) {
            _showFeedback(context, state);
          } else if (state is StockAlertsError) {
            shared.SnackBarUtils.showError(
              context,
              message: state.errorMessage,
            );
          }
        },
        builder: (context, state) {
          final reorderLabel =
              context.tr(
                shared.LocaleKeys.stockAlertsReorderBtn,
                track: shared.TrackConstants.stockAlertsPageTrack,
              ) ??
              '1-Click Reorder';
          return PrimaryScrollController(
            controller: _scrollController,
            child: Scaffold(
              appBar: AppBar(
                title: Text(
                  context.tr(
                        shared.LocaleKeys.stockAlertsAppbarTitle,
                        track: shared.TrackConstants.stockAlertsPageTrack,
                      ) ??
                      'Stock Deficit & Reorder Alerts',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                actions: [
                  IconButton(
                    tooltip:
                        context.tr(
                          shared.LocaleKeys.stockAlertsScanTooltip,
                          track: shared.TrackConstants.stockAlertsPageTrack,
                        ) ??
                        'Scan for Deficits',
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: () =>
                        StockAlertsPageActions.scanDeficits(context, _cubit),
                  ),
                  if (isMobile)
                    IconButton.filledTonal(
                      tooltip: reorderLabel,
                      icon: const Icon(Icons.flash_on_rounded, size: 20),
                      onPressed: () =>
                          StockAlertsPageActions.openReorderSummaryDialog(
                            context: context,
                            cubit: _cubit,
                          ),
                    )
                  else
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.flash_on_rounded, size: 18),
                      label: Text(reorderLabel),
                      onPressed: () =>
                          StockAlertsPageActions.openReorderSummaryDialog(
                            context: context,
                            cubit: _cubit,
                          ),
                    ),
                  const SizedBox(width: 8),
                ],
              ),
              body: Column(
                children: [
                  // Filter bar & Search
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 0 : 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      border: Border(
                        bottom: BorderSide(
                          color: theme.colorScheme.outlineVariant.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                    ),
                    child: ValueListenableBuilder<AlertSeverity?>(
                      valueListenable: _severityFilterNotifier,
                      builder: (context, activeSeverity, _) {
                        Widget buildChip({
                          required String label,
                          required bool selected,
                          required VoidCallback onTap,
                        }) {
                          return Builder(
                            builder: (chipCtx) => FilterChip(
                              label: Text(label),
                              selected: selected,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                Scrollable.ensureVisible(
                                  chipCtx,
                                  alignment: 0.5,
                                  duration: const Duration(milliseconds: 250),
                                );
                                onTap();
                              },
                            ),
                          );
                        }

                        final chips = [
                          buildChip(
                            label:
                                context.tr(
                                  shared.LocaleKeys.stockAlertsAllFilter,
                                  track: shared
                                      .TrackConstants
                                      .stockAlertsPageTrack,
                                ) ??
                                'All',
                            selected: activeSeverity == null,
                            onTap: () {
                              _severityFilterNotifier.value = null;
                              _cubit.applyFilter(
                                query: _searchController.text,
                                severity: null,
                              );
                            },
                          ),
                          buildChip(
                            label:
                                context.tr(
                                  shared.LocaleKeys.stockAlertsOutOfStockFilter,
                                  track: shared
                                      .TrackConstants
                                      .stockAlertsPageTrack,
                                ) ??
                                'Out of Stock',
                            selected:
                                activeSeverity == AlertSeverity.outOfStock,
                            onTap: () {
                              final sev =
                                  activeSeverity == AlertSeverity.outOfStock
                                  ? null
                                  : AlertSeverity.outOfStock;
                              _severityFilterNotifier.value = sev;
                              _cubit.applyFilter(
                                query: _searchController.text,
                                severity: sev,
                              );
                            },
                          ),
                          buildChip(
                            label:
                                context.tr(
                                  shared.LocaleKeys.stockAlertsCriticalFilter,
                                  track: shared
                                      .TrackConstants
                                      .stockAlertsPageTrack,
                                ) ??
                                'Critical',
                            selected: activeSeverity == AlertSeverity.critical,
                            onTap: () {
                              final sev =
                                  activeSeverity == AlertSeverity.critical
                                  ? null
                                  : AlertSeverity.critical;
                              _severityFilterNotifier.value = sev;
                              _cubit.applyFilter(
                                query: _searchController.text,
                                severity: sev,
                              );
                            },
                          ),
                          buildChip(
                            label:
                                context.tr(
                                  shared.LocaleKeys.stockAlertsLowStockFilter,
                                  track: shared
                                      .TrackConstants
                                      .stockAlertsPageTrack,
                                ) ??
                                'Low Stock',
                            selected: activeSeverity == AlertSeverity.warning,
                            onTap: () {
                              final sev =
                                  activeSeverity == AlertSeverity.warning
                                  ? null
                                  : AlertSeverity.warning;
                              _severityFilterNotifier.value = sev;
                              _cubit.applyFilter(
                                query: _searchController.text,
                                severity: sev,
                              );
                            },
                          ),
                        ];

                        final searchField = TextField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          autocorrect: false,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _searchFocusNode.unfocus(),
                          decoration: InputDecoration(
                            hintText:
                                context.tr(
                                  shared.LocaleKeys.stockAlertsSearchHint,
                                  track: shared
                                      .TrackConstants
                                      .stockAlertsPageTrack,
                                ) ??
                                'Search stock deficit by item...',
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 20,
                            ),
                            suffixIcon:
                                ValueListenableBuilder<TextEditingValue>(
                                  valueListenable: _searchController,
                                  builder: (context, val, _) {
                                    if (val.text.isEmpty) {
                                      return const SizedBox.shrink();
                                    }
                                    return IconButton(
                                      icon: const Icon(
                                        Icons.clear_rounded,
                                        size: 18,
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        _cubit.applyFilter(
                                          query: '',
                                          severity: activeSeverity,
                                        );
                                      },
                                    );
                                  },
                                ),
                            isDense: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onChanged: (val) {
                            _cubit.applyFilter(
                              query: val,
                              severity: activeSeverity,
                            );
                          },
                        );

                        if (isMobile) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: searchField,
                              ),
                              const SizedBox(height: 10),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Row(
                                  children: [
                                    for (var i = 0; i < chips.length; i++) ...[
                                      chips[i],
                                      if (i < chips.length - 1)
                                        const SizedBox(width: 6),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(child: searchField),
                            const SizedBox(width: 12),
                            Wrap(spacing: 6, children: chips),
                          ],
                        );
                      },
                    ),
                  ),

                  // Main Content
                  Expanded(
                    child: _buildBody(context, state, isDesktop, isTablet),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    StockAlertsState state,
    bool isDesktop,
    bool isTablet,
  ) {
    if (state is StockAlertsLoading || state is StockAlertsInitial) {
      return const shared.LoadingPage(isEmbedded: true);
    } else if (state is StockAlertsError) {
      return shared.ErrorPage(
        errorMsg: state.errorMessage,
        onPressedRetryButton: () => _cubit.scanDeficits(),
      );
    } else if (state is StockAlertsLoaded) {
      final alerts = state.filteredAlerts;

      if (alerts.isEmpty) {
        return StockAlertsEmptyView(onRefresh: () => _cubit.scanDeficits());
      }

      final bottomPadding = 16.0 + MediaQuery.viewPaddingOf(context).bottom;
      final crossAxisCount = isDesktop ? 3 : (isTablet ? 2 : 1);

      return Scrollbar(
        controller: _scrollController,
        interactive: true,
        child: crossAxisCount == 1
            ? ListView.builder(
                controller: _scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
                itemCount: alerts.length,
                addAutomaticKeepAlives: false,
                addRepaintBoundaries: true,
                itemBuilder: (context, index) =>
                    _buildAlertCard(context, alerts[index]),
              )
            : MasonryGridView.count(
                controller: _scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 16,
                mainAxisSpacing: 8,
                itemCount: alerts.length,
                itemBuilder: (context, index) =>
                    _buildAlertCard(context, alerts[index]),
              ),
      );
    }

    return const shared.LoadingPage(isEmbedded: true);
  }

  Widget _buildAlertCard(BuildContext context, StockAlert alert) {
    return StockAlertCard(
      alert: alert,
      onDismiss: () =>
          StockAlertsPageActions.dismissAlert(context, _cubit, alert),
      onReorder: () {
        _cubit.reorderBatch([
          AutoReorderSuggestion(
            inventoryId: alert.inventoryId,
            inventoryName: alert.inventoryName,
            currentStock: alert.currentStock,
            minThreshold: alert.minThreshold,
            suggestedReorderQty: alert.deficit > 0 ? alert.deficit : 10.0,
            purchaseUnit: alert.purchaseUnit,
          ),
        ]);
      },
      onConfigureThreshold: () {
        StockAlertsPageActions.openConfigureThresholdDialog(
          context: context,
          cubit: _cubit,
          inventoryId: alert.inventoryId,
          itemName: alert.inventoryName,
          currentMinThreshold: alert.minThreshold,
          currentReorderQuantity: alert.deficit > 0 ? alert.deficit : 10.0,
        );
      },
    );
  }
}
