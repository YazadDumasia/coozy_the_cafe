import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/ai_device_capability.dart';
import '../../../../domain/services/ai_ram_catalog_service.dart';

/// Four-tile responsive telemetry grid showing Total RAM, Available RAM,
/// Safe Model Budget, and Free Storage with dedicated icons and tabular numbers.
class ModelManagerHardwareCard extends StatelessWidget {
  const ModelManagerHardwareCard({
    super.key,
    required this.capability,
    this.showDeviceDetails = false,
  });

  final AiDeviceCapability capability;
  final bool showDeviceDetails;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);
    final numberFormat = NumberFormat.decimalPattern();

    final totalRamLabel =
        context.tr(
          shared.LocaleKeys.aiAssistantTotalRamLabel,
          track: shared.TrackConstants.aiAssistantPageTrack,
        ) ??
        'Total RAM';
    final totalRamValue =
        context.tr(
          shared.LocaleKeys.aiAssistantTotalRamValue,
          track: shared.TrackConstants.aiAssistantPageTrack,
          params: {
            'tier': capability.detectedRamTier.label,
            'mb': numberFormat.format(capability.physicalRamMb),
          },
        ) ??
        '${capability.detectedRamTier.label} (${numberFormat.format(capability.physicalRamMb)} MB)';

    final availableRamLabel =
        context.tr(
          shared.LocaleKeys.aiAssistantAvailableRamLabel,
          track: shared.TrackConstants.aiAssistantPageTrack,
        ) ??
        'Available RAM';
    final availableRamValue = capability.availableRamMb != null
        ? (context.tr(
                shared.LocaleKeys.aiAssistantRamMbValue,
                track: shared.TrackConstants.aiAssistantPageTrack,
                params: {'mb': numberFormat.format(capability.availableRamMb!)},
              ) ??
              '${numberFormat.format(capability.availableRamMb!)} MB')
        : null;

    final safeBudgetMb = AiRamCatalogService.safeModelBudgetMb(
      capability.availableRamMb,
    );
    final safeBudgetLabel =
        context.tr(
          shared.LocaleKeys.aiAssistantSafeBudgetLabel,
          track: shared.TrackConstants.aiAssistantPageTrack,
        ) ??
        'Safe Budget';
    final safeBudgetValue = safeBudgetMb != null
        ? (context.tr(
                shared.LocaleKeys.aiAssistantRamMbValue,
                track: shared.TrackConstants.aiAssistantPageTrack,
                params: {'mb': numberFormat.format(safeBudgetMb)},
              ) ??
              '${numberFormat.format(safeBudgetMb)} MB')
        : null;

    final freeStorageLabel =
        context.tr(
          shared.LocaleKeys.aiAssistantFreeStorageLabel,
          track: shared.TrackConstants.aiAssistantPageTrack,
        ) ??
        'Free Storage';
    final freeStorageValue = _formatStorageValue(
      context,
      capability.freeDiskSpaceMb,
      numberFormat,
    );
    final isLowStorage =
        capability.freeDiskSpaceMb != null && capability.freeDiskSpaceMb! < 500;

    final tiles = [
      _TelemetryTileData(
        icon: Icons.memory_rounded,
        label: totalRamLabel,
        value: totalRamValue,
        accentColor: colorScheme.primary,
        isWarning: false,
      ),
      _TelemetryTileData(
        icon: Icons.speed_rounded,
        label: availableRamLabel,
        value: availableRamValue.orPlaceholder(),
        accentColor: capability.isLowMemoryNow
            ? colorScheme.error
            : colorScheme.primary,
        isWarning: capability.isLowMemoryNow,
      ),
      _TelemetryTileData(
        icon: Icons.shield_outlined,
        label: safeBudgetLabel,
        value: safeBudgetValue.orPlaceholder(),
        accentColor: safeBudgetMb == 0
            ? colorScheme.error
            : colorScheme.secondary,
        isWarning: safeBudgetMb == 0,
      ),
      _TelemetryTileData(
        icon: Icons.storage_rounded,
        label: freeStorageLabel,
        value: freeStorageValue.orPlaceholder(),
        accentColor: isLowStorage ? colorScheme.error : colorScheme.secondary,
        isWarning: isLowStorage,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isMobile) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _TelemetryTile(data: tiles[0])),
                const SizedBox(width: 8),
                Expanded(child: _TelemetryTile(data: tiles[1])),
              ],
            ),
          ),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _TelemetryTile(data: tiles[2])),
                const SizedBox(width: 8),
                Expanded(child: _TelemetryTile(data: tiles[3])),
              ],
            ),
          ),
        ] else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < tiles.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _TelemetryTile(data: tiles[i])),
                ],
              ],
            ),
          ),
        if (showDeviceDetails) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.developer_board_outlined,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    capability.deviceSummary.orPlaceholder(),
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                _GpuStatusBadge(supportsGpu: capability.supportsGpu),
              ],
            ),
          ),
        ],
        if (capability.isLowMemoryNow) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colorScheme.errorContainer.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.error.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr(
                          shared.LocaleKeys.aiAssistantLowRamWarningBanner,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                        ) ??
                        'Device memory is currently low. Close other apps or pick a smaller model tier.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onErrorContainer,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  String? _formatStorageValue(
    BuildContext context,
    int? freeDiskSpaceMb,
    NumberFormat numberFormat,
  ) {
    if (freeDiskSpaceMb == null) return null;
    if (freeDiskSpaceMb >= 1000) {
      final gb = NumberFormat('#,##0.0').format(freeDiskSpaceMb / 1000.0);
      return context.tr(
            shared.LocaleKeys.aiAssistantStorageGbValue,
            track: shared.TrackConstants.aiAssistantPageTrack,
            params: {'gb': gb},
          ) ??
          '$gb GB';
    }
    final mb = numberFormat.format(freeDiskSpaceMb);
    return context.tr(
          shared.LocaleKeys.aiAssistantStorageMbValue,
          track: shared.TrackConstants.aiAssistantPageTrack,
          params: {'mb': mb},
        ) ??
        '$mb MB';
  }
}

class _TelemetryTileData {
  const _TelemetryTileData({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.isWarning,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final bool isWarning;
}

class _TelemetryTile extends StatelessWidget {
  const _TelemetryTile({required this.data});

  final _TelemetryTileData data;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: data.isWarning
            ? colorScheme.errorContainer.withValues(alpha: 0.25)
            : colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: data.isWarning
              ? colorScheme.error.withValues(alpha: 0.45)
              : colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: data.accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(data.icon, size: 17, color: data.accentColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  data.label,
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  data.value,
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: data.isWarning
                        ? colorScheme.error
                        : colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GpuStatusBadge extends StatelessWidget {
  const _GpuStatusBadge({required this.supportsGpu});

  final bool supportsGpu;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final label = supportsGpu
        ? (context.tr(
                shared.LocaleKeys.aiAssistantGpuReadyLabel,
                track: shared.TrackConstants.aiAssistantPageTrack,
              ) ??
              'GPU Ready')
        : (context.tr(
                shared.LocaleKeys.aiAssistantCpuFallbackLabel,
                track: shared.TrackConstants.aiAssistantPageTrack,
              ) ??
              'CPU Inference');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: supportsGpu
            ? colorScheme.primaryContainer.withValues(alpha: 0.5)
            : colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            supportsGpu ? Icons.bolt_rounded : Icons.tune_rounded,
            size: 13,
            color: supportsGpu
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: supportsGpu
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
