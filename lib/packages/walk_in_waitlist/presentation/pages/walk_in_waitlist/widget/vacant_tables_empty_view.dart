import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

class VacantTablesEmptyView extends StatelessWidget {
  const VacantTablesEmptyView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.error.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Icon(Icons.event_busy_outlined, size: 36, color: colorScheme.error),
          const SizedBox(height: 8),
          Text(
            context.tr(
                  shared.LocaleKeys.walkInWaitlistNoVacantTablesTitle,
                  track: shared.TrackConstants.walkInWaitlistPageTrack,
                ) ??
                'No Vacant Tables Right Now',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(
                  shared.LocaleKeys.walkInWaitlistNoVacantTablesSubtitle,
                  track: shared.TrackConstants.walkInWaitlistPageTrack,
                ) ??
                'All tables are currently occupied or reserved. Check back once a table clears.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
