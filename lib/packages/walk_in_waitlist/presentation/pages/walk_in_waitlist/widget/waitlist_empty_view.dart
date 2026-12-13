import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';

class WaitlistEmptyView extends StatelessWidget {
  final bool hasActiveFilters;
  final VoidCallback? onClearFilters;
  final VoidCallback onAddGuest;

  const WaitlistEmptyView({
    super.key,
    required this.hasActiveFilters,
    this.onClearFilters,
    required this.onAddGuest,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final title = hasActiveFilters
        ? (context.tr(
                shared.LocaleKeys.walkInWaitlistEmptyFilterTitle,
                track: shared.TrackConstants.walkInWaitlistPageTrack,
              ) ??
              'No Waitlist Entries Match')
        : (context.tr(
                shared.LocaleKeys.walkInWaitlistEmptyActiveTitle,
                track: shared.TrackConstants.walkInWaitlistPageTrack,
              ) ??
              'No Guests Waiting');

    final subtitle = hasActiveFilters
        ? (context.tr(
                shared.LocaleKeys.walkInWaitlistEmptyFilterSubtitle,
                track: shared.TrackConstants.walkInWaitlistPageTrack,
              ) ??
              'No walk-in entries match your current filter or search.')
        : (context.tr(
                shared.LocaleKeys.walkInWaitlistEmptyActiveSubtitle,
                track: shared.TrackConstants.walkInWaitlistPageTrack,
              ) ??
              'All tables are open or no walk-in guests are waiting right now. Tap Add Guest when someone arrives.');

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          isMobile ? 24.0 : 32.0,
          isMobile ? 24.0 : 32.0,
          isMobile ? 24.0 : 32.0,
          (isMobile ? 24.0 : 32.0) + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasActiveFilters
                      ? Icons.filter_list_off_outlined
                      : Icons.groups_outlined,
                  size: isMobile ? 48 : 56,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (hasActiveFilters && onClearFilters != null)
                    OutlinedButton.icon(
                      onPressed: onClearFilters,
                      icon: const Icon(Icons.clear_all),
                      label: Text(
                        context.tr(
                              shared.LocaleKeys.soldOutBoardClearFilters,
                              track:
                                  shared.TrackConstants.soldOutBoardPageTrack,
                            ) ??
                            'Clear Filters',
                      ),
                    ),
                  ElevatedButton.icon(
                    onPressed: onAddGuest,
                    icon: const Icon(Icons.person_add_alt_1),
                    label: Text(
                      context.tr(
                            shared.LocaleKeys.walkInWaitlistAddBtn,
                            track:
                                shared.TrackConstants.walkInWaitlistPageTrack,
                          ) ??
                          'Add Guest',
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
