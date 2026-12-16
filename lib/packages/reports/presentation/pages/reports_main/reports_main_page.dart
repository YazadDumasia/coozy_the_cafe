import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../domain/entities/report_category.dart';
import '../../bloc/reports_cubit/reports_cubit.dart';
import '../../utils/report_category_catalog.dart';
import '../report_detail/widget/report_empty_view.dart';
import 'widget/business_pulse_banner.dart';
import 'widget/report_category_card.dart';

class ReportsMainPage extends StatefulWidget {
  const ReportsMainPage({super.key});

  @override
  State<ReportsMainPage> createState() => _ReportsMainPageState();
}

class _ReportsMainPageState extends State<ReportsMainPage> {
  late final ScrollController _scrollController;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  late final ValueNotifier<String> _searchQueryNotifier;
  Timer? _searchDebounceTimer;
  List<ReportCategory>? _cachedCategories;
  Locale? _cachedLocale;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    _searchQueryNotifier = ValueNotifier<String>('');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.maybeLocaleOf(context);
    if (_cachedCategories == null || _cachedLocale != locale) {
      _cachedLocale = locale;
      _cachedCategories = ReportCategoryCatalog.buildCategories(context);
    }
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _searchQueryNotifier.dispose();
    _cachedCategories = null;
    super.dispose();
  }

  void _openReport(BuildContext context, ReportCategory category) {
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.selectionClick();
    context.push(
      core.AppRoutePath.reportDetailRoute(
        category.type.slug,
        itemName: category.filterItemName,
      ),
      extra: category,
    );
  }

  void _onSearchChanged(String value) {
    _searchDebounceTimer?.cancel();
    if (value.isEmpty) {
      _searchQueryNotifier.value = '';
      return;
    }
    _searchDebounceTimer = Timer(const Duration(milliseconds: 180), () {
      if (mounted) {
        _searchQueryNotifier.value = value;
      }
    });
  }

  void _clearSearch() {
    _searchDebounceTimer?.cancel();
    _searchController.clear();
    _searchQueryNotifier.value = '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final categories =
        _cachedCategories ?? ReportCategoryCatalog.buildCategories(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPadding = bottomInset > 16 ? bottomInset : 16.0;

    final crossAxisCount = shared.ResponsiveLayout.isDesktop(context)
        ? 4
        : (shared.ResponsiveLayout.isTablet(context) ? 3 : 2);

    return PrimaryScrollController(
      controller: _scrollController,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            context.tr(
                  shared.LocaleKeys.reportPageReportsAndAnalytics,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Reports & Analytics',
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: Scrollbar(
            controller: _scrollController,
            child: ValueListenableBuilder<String>(
              valueListenable: _searchQueryNotifier,
              builder: (context, query, _) {
                final normalizedQuery = query.trim().toLowerCase();
                final filteredCategories = normalizedQuery.isEmpty
                    ? categories
                    : categories.where((c) {
                        final sectionLabel = ReportCategoryCatalog.sectionTitle(
                          context,
                          c.section,
                        ).toLowerCase();
                        return c.title.toLowerCase().contains(
                              normalizedQuery,
                            ) ||
                            c.subtitle.toLowerCase().contains(
                              normalizedQuery,
                            ) ||
                            sectionLabel.contains(normalizedQuery);
                      }).toList();

                return CustomScrollView(
                  controller: _scrollController,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: _ReportsHeroHeader(theme: theme, scheme: scheme),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: BlocBuilder<ReportsCubit, ReportsState>(
                          builder: (context, state) {
                            if (state is ReportsBusinessOverviewLoaded) {
                              DateTimeRange todayRange() {
                                final now = DateTime.now();
                                return DateTimeRange(
                                  start: core.DateUtil.startOfDay(now),
                                  end: core.DateUtil.endOfDay(now),
                                );
                              }

                              void openPulseType(
                                ReportType type, {
                                DateTimeRange? range,
                              }) {
                                FocusManager.instance.primaryFocus?.unfocus();
                                HapticFeedback.selectionClick();
                                context.push(
                                  core.AppRoutePath.reportDetailRoute(
                                    type.slug,
                                  ),
                                  extra: range,
                                );
                              }

                              return BusinessPulseBanner(
                                overview: state.overview,
                                onRevenueTap: () => openPulseType(
                                  ReportType.salesDashboard,
                                  range: todayRange(),
                                ),
                                onOrdersTap: () => openPulseType(
                                  ReportType.peakHours,
                                  range: todayRange(),
                                ),
                                onAovTap: () => openPulseType(
                                  ReportType.orderTypes,
                                  range: todayRange(),
                                ),
                                onNetProfitTap: () => openPulseType(
                                  ReportType.profitAndLoss,
                                  range: todayRange(),
                                ),
                                onStockAlertTap: () =>
                                    openPulseType(ReportType.inventoryStock),
                              );
                            }
                            if (state is ReportsError) {
                              return BusinessPulseErrorBanner(
                                message: state.message,
                                onRetry: () => context
                                    .read<ReportsCubit>()
                                    .loadBusinessOverview(),
                              );
                            }
                            return const BusinessPulseSkeleton();
                          },
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: _ReportsSearchBar(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          query: query,
                          onChanged: _onSearchChanged,
                          onClear: _clearSearch,
                        ),
                      ),
                    ),
                    if (filteredCategories.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: ReportEmptyView(
                          icon: Icons.search_off_rounded,
                          title:
                              context.tr(
                                shared.LocaleKeys.reportPageTableNoMatches,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {'query': query.trim()},
                              ) ??
                              'No records matching "${query.trim()}"',
                          subtitle:
                              context.tr(
                                shared.LocaleKeys.reportPageSearchEmptySubtitle,
                                track: shared.TrackConstants.reportPageTrack,
                              ) ??
                              'Try a different keyword or clear the search filter.',
                          actionLabel:
                              context.tr(
                                shared.LocaleKeys.commonClear,
                                track: shared.TrackConstants.commonTrack,
                              ) ??
                              'Clear',
                          onAction: _clearSearch,
                        ),
                      )
                    else
                      for (final section in ReportSection.values) ...[
                        () {
                          final sectionItems = filteredCategories
                              .where((c) => c.section == section)
                              .toList();
                          if (sectionItems.isEmpty) {
                            return const SliverToBoxAdapter(
                              child: SizedBox.shrink(),
                            );
                          }
                          return SliverMainAxisGroup(
                            slivers: [
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    12,
                                    16,
                                    10,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          ReportCategoryCatalog.sectionTitle(
                                            context,
                                            section,
                                          ),
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: scheme.onSurface,
                                              ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: scheme.surfaceContainerHighest,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Text(
                                          '${sectionItems.length}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: scheme.onSurfaceVariant,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              SliverPadding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                sliver: SliverAlignedGrid.count(
                                  crossAxisCount: crossAxisCount,
                                  mainAxisSpacing: 14,
                                  crossAxisSpacing: 14,
                                  itemCount: sectionItems.length,
                                  itemBuilder: (context, index) {
                                    final category = sectionItems[index];
                                    return ReportCategoryCard(
                                      category: category,
                                      onTap: () =>
                                          _openReport(context, category),
                                    );
                                  },
                                ),
                              ),
                            ],
                          );
                        }(),
                      ],
                    SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportsHeroHeader extends StatelessWidget {
  const _ReportsHeroHeader({required this.theme, required this.scheme});

  final ThemeData theme;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scheme.primary.withValues(alpha: 0.12),
            scheme.surfaceContainerLow,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.insights_rounded,
              color: scheme.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(
                        shared.LocaleKeys.reportPageReportsAndAnalytics,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Reports & Analytics',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr(
                        shared.LocaleKeys.reportPageChooseReportSubtitle,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Choose a report to view detailed charts, tabular data and export insights',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportsSearchBar extends StatelessWidget {
  const _ReportsSearchBar({
    required this.controller,
    required this.focusNode,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      autocorrect: false,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      onSubmitted: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        hintText:
            context.tr(
              shared.LocaleKeys.reportPageSearchHint,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Search reports...',
        hintStyle: theme.textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
        ),
        prefixIcon: Icon(Icons.search_rounded, color: scheme.primary),
        suffixIcon: query.isNotEmpty
            ? IconButton(
                tooltip:
                    context.tr(
                      shared.LocaleKeys.reportPageTableClearSearch,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Clear search',
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: onClear,
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}
