import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import 'today_date_navigator_header.dart';

class TodayInvoicesEmptyView extends StatelessWidget {
  const TodayInvoicesEmptyView({
    super.key,
    required this.anchorDayKey,
    required this.isTodayAnchor,
    required this.onViewPreviousDay,
    required this.onJumpToToday,
  });

  final String anchorDayKey;
  final bool isTodayAnchor;
  final VoidCallback onViewPreviousDay;
  final VoidCallback onJumpToToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dayShort = formatTodayTabShortDay(context, anchorDayKey);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer.withValues(alpha: 0.7),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.receipt_long_outlined,
                  size: 36,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.tr(
                      shared.LocaleKeys.todayTabEmptyTitle,
                      track: shared.TrackConstants.homePageTrack,
                      params: {'day': dayShort},
                    ) ??
                    'No invoices for $dayShort',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr(
                      shared.LocaleKeys.todayTabEmptySubtitle,
                      track: shared.TrackConstants.homePageTrack,
                    ) ??
                    'No invoices were recorded on this date yet. Check the previous day or return to Today.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: onViewPreviousDay,
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.todayTabViewPrevDay,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'View Previous Day',
                    ),
                  ),
                  if (!isTodayAnchor)
                    ElevatedButton(
                      onPressed: onJumpToToday,
                      child: Text(
                        context.tr(
                              shared.LocaleKeys.todayTabJumpToday,
                              track: shared.TrackConstants.homePageTrack,
                            ) ??
                            'Jump to Today',
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
