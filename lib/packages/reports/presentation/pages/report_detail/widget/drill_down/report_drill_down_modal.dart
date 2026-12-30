import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../../domain/entities/report_category.dart';
import '../../../../../domain/entities/report_drill_down.dart';
import '../../../../bloc/report_drill_down_cubit/report_drill_down_cubit.dart';
import '../../report_detail_actions.dart';
import '../../report_drill_down_export_mapper.dart';
import '../../report_export_data_mapper.dart';
import 'drill_down_operations_sections.dart';
import 'drill_down_sales_sections.dart';
import 'drill_down_shared_widgets.dart';

class ReportDrillDownModal extends StatelessWidget {
  const ReportDrillDownModal({
    super.key,
    required this.range,
    required this.initialQuery,
    this.parentRouter,
  });

  final DateTimeRange? range;
  final ReportDrillDownQuery initialQuery;
  final GoRouter? parentRouter;

  static Future<void> show(
    BuildContext context, {
    required ReportDrillDownQuery query,
    DateTimeRange? range,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    final parentRouter = GoRouter.maybeOf(context);

    return shared.showResponsiveModal<void>(
      context: context,
      title: _initialTitle(context, query),
      maxWidth: 760,
      fullScreenOnMobile: true,
      child: BlocProvider<ReportDrillDownCubit>(
        create: (_) => GetIt.instance<ReportDrillDownCubit>()..load(query),
        child: ReportDrillDownModal(
          range: range,
          initialQuery: query,
          parentRouter: parentRouter,
        ),
      ),
    );
  }

  static String _initialTitle(
    BuildContext context,
    ReportDrillDownQuery query,
  ) => switch (query) {
    CategoryDrillDownQuery(:final categoryName) => categoryName,
    MenuItemDrillDownQuery(:final itemName) => itemName,
    PeriodSalesDrillDownQuery(
      :final displayLabel,
      :final paymentMethod,
      :final period,
    ) =>
      displayLabel ??
          paymentMethod ??
          period ??
          drillDownTr(
            context,
            shared.LocaleKeys.reportPageColumnInvoices,
            'Invoices',
          ),
    OrderChannelDrillDownQuery(:final orderType) => orderType,
    CustomerDrillDownQuery(:final customerName) => customerName,
    TableDrillDownQuery(:final tableName) => tableName,
    StaffShiftDrillDownQuery(:final employeeName) => employeeName,
    InventoryLedgerDrillDownQuery(:final itemName) => itemName,
    ExpenditureDrillDownQuery(:final categoryName) => categoryName,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rangeStr = ReportExportDataMapper.formatDateRange(context, range);

    return DrillDownDateContext(
      startIso: initialQuery.startIso,
      endIso: initialQuery.endIso,
      child: BlocBuilder<ReportDrillDownCubit, ReportDrillDownState>(
        builder: (context, state) {
          final cubit = context.read<ReportDrillDownCubit>();
          final currentQuery = switch (state) {
            ReportDrillDownInitial() => initialQuery,
            ReportDrillDownLoading(:final query) => query,
            ReportDrillDownLoaded(:final query) => query,
            ReportDrillDownError(:final query) => query,
          };
          final activeTitle = _initialTitle(context, currentQuery);

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (cubit.canGoBack)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: IconButton.filledTonal(
                          iconSize: 18,
                          tooltip: drillDownTr(
                            context,
                            shared.LocaleKeys.reportPageDrillDownBack,
                            'Back',
                          ),
                          onPressed: () => cubit.goBack(),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activeTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (rangeStr != null)
                            Text(
                              rangeStr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded),
                      tooltip: drillDownTr(
                        context,
                        shared.LocaleKeys.reportPageRefreshTooltip,
                        'Refresh Report',
                      ),
                      onPressed: () => cubit.retry(),
                    ),
                    if (state is ReportDrillDownLoaded)
                      IconButton(
                        icon: const Icon(Icons.ios_share_rounded),
                        tooltip: drillDownTr(
                          context,
                          shared.LocaleKeys.reportPageDrillDownExportTooltip,
                          'Export In-Depth Report',
                        ),
                        onPressed: () {
                          final exportData = ReportDrillDownExportMapper.map(
                            context,
                            result: state.result,
                            range: range,
                          );
                          ReportDetailActions.exportDataWithSheet(
                            context,
                            exportData: exportData,
                            fileSlug: activeTitle,
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                switch (state) {
                  ReportDrillDownInitial() ||
                  ReportDrillDownLoading() => const SizedBox(
                    height: 240,
                    child: shared.LoadingPage(isEmbedded: true),
                  ),
                  ReportDrillDownError(:final message) => shared.ErrorPage(
                    errorMsg: message,
                    onPressedRetryButton: () => cubit.retry(),
                  ),
                  ReportDrillDownLoaded(:final result) =>
                    result is CategoryDrillDownResult ||
                            result is MenuItemDrillDownResult ||
                            result is PeriodSalesDrillDownResult ||
                            result is OrderChannelDrillDownResult
                        ? DrillDownSalesSections(
                            result: result,
                            onDrillDeeper: (next) => cubit.load(next),
                            onOpenMenuItemHistory: (itemName) {
                              Navigator.of(context).pop();
                              final route = core.AppRoutePath.reportDetailRoute(
                                ReportType.menuItemSales.slug,
                                itemName: itemName,
                              );
                              if (parentRouter != null) {
                                parentRouter!.push(route, extra: range);
                              } else {
                                context.push(route, extra: range);
                              }
                            },
                          )
                        : DrillDownOperationsSections(
                            result: result,
                            onDrillDeeper: (next) => cubit.load(next),
                          ),
                },
              ],
            ),
          );
        },
      ),
    );
  }
}
