import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../bloc/walk_in_waitlist_cubit.dart';
import '../walk_in_waitlist_actions.dart';

/// App bar action buttons for the Walk-In Waitlist view (clear history and refresh).
class WalkInWaitlistAppBarActions extends StatelessWidget {
  const WalkInWaitlistAppBarActions({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WalkInWaitlistCubit, WalkInWaitlistState>(
      builder: (context, state) {
        if (state is! WalkInWaitlistLoaded) {
          return const SizedBox.shrink();
        }
        final hasHistory = state.historyEntries.isNotEmpty;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasHistory)
              IconButton(
                icon: const Icon(Icons.cleaning_services_outlined),
                tooltip:
                    context.tr(
                      shared.LocaleKeys.walkInWaitlistClearHistoryBtn,
                      track: shared.TrackConstants.walkInWaitlistPageTrack,
                    ) ??
                    'Clear History',
                onPressed: () =>
                    WalkInWaitlistActions.onClearPastEntries(context),
              ),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip:
                  context.tr(
                    shared.LocaleKeys.commonRefresh,
                    track: shared.TrackConstants.commonTrack,
                  ) ??
                  'Refresh',
              onPressed: () =>
                  context.read<WalkInWaitlistCubit>().startWatching(),
            ),
          ],
        );
      },
    );
  }
}
