import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

bool hasMenuItemDuration({int? minutes, int? seconds}) {
  return (minutes ?? 0) > 0 || (seconds ?? 0) > 0;
}

String formatMenuItemDurationLabel(
  BuildContext context, {
  int? minutes,
  int? seconds,
  bool includeTotalMinutesWhenHours = false,
}) {
  final totalSeconds = (minutes ?? 0) * 60 + (seconds ?? 0);
  if (totalSeconds <= 0) return '';

  final hours = totalSeconds ~/ 3600;
  final mins = (totalSeconds % 3600) ~/ 60;
  final secs = totalSeconds % 60;
  final totalMinutes = totalSeconds ~/ 60;

  if (hours > 0) {
    if (secs > 0) {
      return context.tr(
            shared.LocaleKeys.menuItemPageDurationHoursMinutesSeconds,
            track: shared.TrackConstants.menuItemPageTrack,
            params: {'hours': '$hours', 'minutes': '$mins', 'seconds': '$secs'},
          ) ??
          '${hours}h ${mins}m ${secs}s';
    }
    return context.tr(
          shared.LocaleKeys.menuItemPageDurationHoursMinutes,
          track: shared.TrackConstants.menuItemPageTrack,
          params: {
            'hours': '$hours',
            'minutes': '$mins',
            'total': '$totalMinutes',
          },
        ) ??
        (includeTotalMinutesWhenHours
            ? '${hours}h ${mins}m ($totalMinutes mins)'
            : '${hours}h ${mins}m');
  }

  if (mins > 0) {
    if (secs > 0) {
      return context.tr(
            shared.LocaleKeys.menuItemPageDurationMinutesSeconds,
            track: shared.TrackConstants.menuItemPageTrack,
            params: {'minutes': '$mins', 'seconds': '$secs'},
          ) ??
          '${mins}m ${secs}s';
    }
    return context.tr(
          shared.LocaleKeys.menuItemPageDurationMinutesOnly,
          track: shared.TrackConstants.menuItemPageTrack,
          params: {'minutes': '$mins'},
        ) ??
        '$mins mins';
  }

  return context.tr(
        shared.LocaleKeys.menuItemPageDurationSecondsOnly,
        track: shared.TrackConstants.menuItemPageTrack,
        params: {'seconds': '$secs'},
      ) ??
      '${secs}s';
}
