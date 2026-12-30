import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/invoice_management/invoice_management.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

/// Formats a `YYYY-MM-DD` key into a localized heading such as
/// `Today · 27-12-2026`, `Yesterday · 26-12-2026`, or `Fri · 25-12-2026`.
String formatTodayTabDayHeading(BuildContext context, String dayKey) {
  final parsed = InvoiceDateKeys.parseDayKey(dayKey);
  if (parsed == null) return dayKey;

  final todayKey = InvoiceDateKeys.toLocalDayKey(DateTime.now());
  final yesterdayKey = InvoiceDateKeys.shiftDayKey(todayKey, -1);
  final fullDate =
      core.DateUtil.dateToString(parsed, core.DateUtil.dateFormat9) ?? dayKey;

  if (dayKey == todayKey) {
    final today =
        context.tr(
          shared.LocaleKeys.commonToday,
          track: shared.TrackConstants.commonTrack,
        ) ??
        'Today';
    return '$today · $fullDate';
  }
  if (dayKey == yesterdayKey) {
    final yesterday =
        context.tr(
          shared.LocaleKeys.commonYesterday,
          track: shared.TrackConstants.commonTrack,
        ) ??
        'Yesterday';
    return '$yesterday · $fullDate';
  }
  final weekday =
      core.DateUtil.dateToString(parsed, core.DateUtil.dateFormat13) ?? '';
  return weekday.isNotEmpty ? '$weekday · $fullDate' : fullDate;
}

/// Short label for compact hints (e.g. `Today`, `26-12-2026`).
String formatTodayTabShortDay(BuildContext context, String dayKey) {
  final todayKey = InvoiceDateKeys.toLocalDayKey(DateTime.now());
  if (dayKey == todayKey) {
    return context.tr(
          shared.LocaleKeys.commonToday,
          track: shared.TrackConstants.commonTrack,
        ) ??
        'Today';
  }
  final parsed = InvoiceDateKeys.parseDayKey(dayKey);
  if (parsed == null) return dayKey;
  return core.DateUtil.dateToString(parsed, core.DateUtil.dateFormat9) ??
      dayKey;
}

class TodayDateNavigatorHeaderDelegate extends SliverPersistentHeaderDelegate {
  TodayDateNavigatorHeaderDelegate({
    required this.anchorDayKey,
    required this.activeHeadingDayKey,
    required this.isTodayAnchor,
    required this.activeSummary,
    required this.isRolledOver,
    required this.onPrevDay,
    required this.onNextDay,
    required this.onPickDate,
    required this.onBackToAnchor,
  });

  final String anchorDayKey;
  final String activeHeadingDayKey;
  final bool isTodayAnchor;
  final DailyInvoiceSummaryEntity? activeSummary;
  final bool isRolledOver;
  final VoidCallback onPrevDay;
  final VoidCallback onNextDay;
  final VoidCallback onPickDate;
  final VoidCallback onBackToAnchor;

  static const double baseHeight = 76;
  static const double rolloverExtraHeight = 38;

  @override
  double get minExtent => baseHeight + (isRolledOver ? rolloverExtraHeight : 0);

  @override
  double get maxExtent => baseHeight + (isRolledOver ? rolloverExtraHeight : 0);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final heading = formatTodayTabDayHeading(context, activeHeadingDayKey);
    final count = activeSummary?.invoiceCount ?? 0;
    final received = activeSummary?.receivedTotal ?? 0.0;
    final formattedAmount = core.CurrencyFormatter.format(value: received);

    final subtitle = count == 0
        ? (context.tr(
                shared.LocaleKeys.todayTabLatestFirst,
                track: shared.TrackConstants.homePageTrack,
              ) ??
              'Latest first')
        : (count == 1
              ? (context.tr(
                      shared.LocaleKeys.todayTabSummaryReceivedSingle,
                      track: shared.TrackConstants.homePageTrack,
                      params: {'amount': formattedAmount},
                    ) ??
                    '1 invoice · $formattedAmount received')
              : (context.tr(
                      shared.LocaleKeys.todayTabSummaryReceived,
                      track: shared.TrackConstants.homePageTrack,
                      params: {'count': '$count', 'amount': formattedAmount},
                    ) ??
                    '$count invoices · $formattedAmount received'));

    final fromShort = formatTodayTabShortDay(context, anchorDayKey);
    final toShort = formatTodayTabShortDay(context, activeHeadingDayKey);

    return Material(
      color: colorScheme.surface,
      elevation: overlapsContent ? 1 : 0,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: onPrevDay,
                  icon: const Icon(Icons.chevron_left),
                  tooltip:
                      context.tr(
                        shared.LocaleKeys.todayTabPrevDayTooltip,
                        track: shared.TrackConstants.homePageTrack,
                      ) ??
                      'Previous day',
                  style: IconButton.styleFrom(
                    side: BorderSide(color: colorScheme.outlineVariant),
                    minimumSize: const Size(44, 44),
                    padding: EdgeInsets.zero,
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: onPickDate,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 15,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  heading,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: isTodayAnchor ? null : onNextDay,
                  icon: const Icon(Icons.chevron_right),
                  tooltip:
                      context.tr(
                        shared.LocaleKeys.todayTabNextDayTooltip,
                        track: shared.TrackConstants.homePageTrack,
                      ) ??
                      'Next day',
                  style: IconButton.styleFrom(
                    side: BorderSide(
                      color: colorScheme.outlineVariant.withValues(
                        alpha: isTodayAnchor ? 0.35 : 1.0,
                      ),
                    ),
                    minimumSize: const Size(44, 44),
                    padding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
            if (isRolledOver) ...[
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(
                              shared.LocaleKeys.todayTabRolledOverHint,
                              track: shared.TrackConstants.homePageTrack,
                              params: {'fromDay': fromShort, 'toDay': toShort},
                            ) ??
                            '$fromShort finished · showing $toShort',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSecondaryContainer,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onBackToAnchor,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.todayTabBackToToday,
                                track: shared.TrackConstants.homePageTrack,
                              ) ??
                              'Back to Today',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant TodayDateNavigatorHeaderDelegate oldDelegate) {
    return anchorDayKey != oldDelegate.anchorDayKey ||
        activeHeadingDayKey != oldDelegate.activeHeadingDayKey ||
        isTodayAnchor != oldDelegate.isTodayAnchor ||
        activeSummary != oldDelegate.activeSummary ||
        isRolledOver != oldDelegate.isRolledOver;
  }
}
