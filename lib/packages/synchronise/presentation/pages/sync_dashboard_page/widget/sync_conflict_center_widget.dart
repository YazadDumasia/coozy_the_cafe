import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../bloc/sync_bloc.dart';
import '../../../../data/models/sync_mutation_dto.dart';

enum SyncConflictKind { transient, validation, conflict, unsupported, unknown }

class SyncConflictCenterWidget extends StatelessWidget {
  final List<SyncMutationDto> conflicts;

  const SyncConflictCenterWidget({super.key, required this.conflicts});

  @override
  Widget build(BuildContext context) {
    if (conflicts.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Text(
                  context.tr(
                        shared.LocaleKeys.syncConflictCenterTitle,
                        track: shared.TrackConstants.syncPageTrack,
                      ) ??
                      'Sync Conflict Center',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text('${conflicts.length}', style: theme.textTheme.labelLarge),
              ],
            ),
            const SizedBox(height: 12),
            ...conflicts.map((conflict) => _ConflictTile(conflict: conflict)),
          ],
        ),
      ),
    );
  }
}

class _ConflictTile extends StatelessWidget {
  final SyncMutationDto conflict;

  const _ConflictTile({required this.conflict});

  SyncConflictKind get kind {
    final error = (conflict.lastError ?? '').toUpperCase();
    if (error.contains('OFFLINE') ||
        error.contains('CONNECTION') ||
        error.contains('TIMED OUT') ||
        error.contains('UNAVAILABLE')) {
      return SyncConflictKind.transient;
    }
    if (error.contains('VALIDATION') ||
        error.contains('REQUIRED') ||
        error.contains('INVALID')) {
      return SyncConflictKind.validation;
    }
    if (error.contains('CONFLICT') ||
        error.contains('IDEMPOTENCY') ||
        error.contains('INVOICE')) {
      return SyncConflictKind.conflict;
    }
    if (error.contains('UNSUPPORTED')) {
      return SyncConflictKind.unsupported;
    }
    return SyncConflictKind.unknown;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kindLabel = switch (kind) {
      SyncConflictKind.transient =>
        context.tr(
              shared.LocaleKeys.syncConflictKindTransient,
              track: shared.TrackConstants.syncPageTrack,
            ) ??
            'Transient',
      SyncConflictKind.validation =>
        context.tr(
              shared.LocaleKeys.syncConflictKindValidation,
              track: shared.TrackConstants.syncPageTrack,
            ) ??
            'Validation',
      SyncConflictKind.conflict =>
        context.tr(
              shared.LocaleKeys.syncConflictKindConflict,
              track: shared.TrackConstants.syncPageTrack,
            ) ??
            'Conflict',
      SyncConflictKind.unsupported =>
        context.tr(
              shared.LocaleKeys.syncConflictKindUnsupported,
              track: shared.TrackConstants.syncPageTrack,
            ) ??
            'Unsupported',
      SyncConflictKind.unknown =>
        context.tr(
              shared.LocaleKeys.syncConflictKindUnknown,
              track: shared.TrackConstants.syncPageTrack,
            ) ??
            'Unclassified',
    };
    final isFinancial = conflict.entityType == 'invoices';

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surfaceContainerHighest,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(
                label: Text(kindLabel),
                visualDensity: VisualDensity.compact,
              ),
              Chip(
                label: Text(
                  '${conflict.entityType} / ${conflict.operation.nameString}',
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            conflict.lastError ??
                context.tr(
                  shared.LocaleKeys.syncConflictRejected,
                  track: shared.TrackConstants.syncPageTrack,
                ) ??
                'Server rejected this mutation.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(
                  shared.LocaleKeys.syncConflictAttempts,
                  track: shared.TrackConstants.syncPageTrack,
                  params: {'count': '${conflict.retryCount}'},
                ) ??
                'Attempts: ${conflict.retryCount}',
            style: theme.textTheme.labelSmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              if (kind == SyncConflictKind.transient)
                FilledButton.tonalIcon(
                  onPressed: () {
                    context.read<SyncBloc>().add(
                      RetrySyncConflictEvent(conflict.id),
                    );
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.syncConflictRetry,
                          track: shared.TrackConstants.syncPageTrack,
                        ) ??
                        'Retry',
                  ),
                ),
              if (!isFinancial)
                OutlinedButton.icon(
                  onPressed: () => _confirmDiscard(context),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.syncConflictDiscard,
                          track: shared.TrackConstants.syncPageTrack,
                        ) ??
                        'Discard',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDiscard(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          context.tr(
                shared.LocaleKeys.syncConflictDiscardTitle,
                track: shared.TrackConstants.syncPageTrack,
              ) ??
              'Discard offline mutation?',
        ),
        content: Text(
          context.tr(
                shared.LocaleKeys.syncConflictDiscardContent,
                track: shared.TrackConstants.syncPageTrack,
              ) ??
              'This removes the local mutation and cannot be recovered.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              context.tr(
                    shared.LocaleKeys.syncConflictCancel,
                    track: shared.TrackConstants.syncPageTrack,
                  ) ??
                  'Cancel',
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              context.tr(
                    shared.LocaleKeys.syncConflictDiscard,
                    track: shared.TrackConstants.syncPageTrack,
                  ) ??
                  'Discard',
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<SyncBloc>().add(DiscardSyncConflictEvent(conflict.id));
    }
  }
}
