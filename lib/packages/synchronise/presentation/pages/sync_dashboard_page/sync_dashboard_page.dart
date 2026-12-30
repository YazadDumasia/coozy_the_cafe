import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../bloc/sync_bloc.dart';
import 'sync_dashboard_page_actions.dart';
import 'widget/sync_empty_queue_view.dart';
import 'widget/sync_pending_queue_widget.dart';
import 'widget/sync_status_card_widget.dart';
import 'widget/sync_conflict_center_widget.dart';

class SyncDashboardPage extends StatefulWidget {
  const SyncDashboardPage({super.key});

  @override
  State<SyncDashboardPage> createState() => _SyncDashboardPageState();
}

class _SyncDashboardPageState extends State<SyncDashboardPage>
    with SyncDashboardPageActions {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr(
                shared.LocaleKeys.syncDashboardTitle,
                track: shared.TrackConstants.syncPageTrack,
              ) ??
              'Cloud Synchronization',
        ),
        elevation: 0,
        actions: [
          IconButton(
            tooltip:
                context.tr(
                  shared.LocaleKeys.syncRefreshTooltip,
                  track: shared.TrackConstants.syncPageTrack,
                ) ??
                'Refresh Status',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              context.read<SyncBloc>().add(const SyncStartedEvent());
            },
          ),
        ],
      ),
      body: BlocConsumer<SyncBloc, SyncState>(
        listener: (context, state) {
          if (state.status.lastError != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.status.lastError!),
                backgroundColor: theme.colorScheme.error,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is SyncInitialState) {
            return const Center(child: shared.LoadingPage());
          }

          final status = state.status;
          final isDesktop = shared.ResponsiveLayout.isDesktop(context);

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 48.0 : 16.0,
              vertical: 20.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SyncStatusCardWidget(
                  status: status,
                  timerIntervalMinutes: state.timerIntervalMinutes,
                  onManualSync: () => handleManualFullSync(context),
                  onIntervalChanged: (val) =>
                      handleUpdateInterval(context, val),
                ),
                const SizedBox(height: 16),
                SyncPendingQueueWidget(
                  pendingCount: status.pendingCount,
                  onFlush: () => handleFlushQueue(context),
                  isSyncing: status.isSyncing,
                ),
                const SizedBox(height: 16),
                SyncConflictCenterWidget(conflicts: state.conflicts),
                const SizedBox(height: 24),
                if (status.pendingCount == 0 && !status.isSyncing)
                  SyncEmptyQueueView(
                    onRefresh: () {
                      context.read<SyncBloc>().add(const SyncStartedEvent());
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
