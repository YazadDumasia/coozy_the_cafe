import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/sync_bloc.dart';

mixin SyncDashboardPageActions {
  void handleManualFullSync(BuildContext context) {
    context.read<SyncBloc>().add(const TriggerFullSyncEvent());
  }

  void handleFlushQueue(BuildContext context) {
    context.read<SyncBloc>().add(const TriggerFlushQueueEvent());
  }

  void handleUpdateInterval(BuildContext context, int minutes) {
    context.read<SyncBloc>().add(UpdateSyncTimerIntervalEvent(minutes));
  }
}
