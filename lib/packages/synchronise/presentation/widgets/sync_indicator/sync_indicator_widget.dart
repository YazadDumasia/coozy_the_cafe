import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/sync_bloc.dart';

class SyncIndicatorWidget extends StatelessWidget {
  final VoidCallback? onTap;

  const SyncIndicatorWidget({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncBloc, SyncState>(
      builder: (context, state) {
        final status = state.status;
        final isOnline = status.isOnline;
        final isSyncing = status.isSyncing;
        final pending = status.pendingCount;

        Color badgeColor;
        IconData iconData;
        String tooltip;

        if (!isOnline) {
          badgeColor = Colors.red;
          iconData = Icons.cloud_off_rounded;
          tooltip = 'Offline (Pending: $pending)';
        } else if (isSyncing) {
          badgeColor = Colors.amber[800]!;
          iconData = Icons.sync_rounded;
          tooltip = 'Syncing...';
        } else if (pending > 0) {
          badgeColor = Colors.orange[800]!;
          iconData = Icons.cloud_queue_rounded;
          tooltip = 'Online ($pending pending to push)';
        } else {
          badgeColor = Colors.green;
          iconData = Icons.cloud_done_rounded;
          tooltip = 'All data synced';
        }

        return IconButton(
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(iconData, color: badgeColor, size: 22),
              if (pending > 0 && !isSyncing)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 14,
                      minHeight: 14,
                    ),
                    child: Text(
                      pending > 99 ? '99+' : '$pending',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          tooltip: tooltip,
          onPressed: onTap,
        );
      },
    );
  }
}
