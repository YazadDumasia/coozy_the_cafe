import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;

/// Helpers for normalizing invoice timestamps into local calendar day keys
/// (`DD-MM-YYYY`) and UTC epoch milliseconds using [core.DateUtil].
class InvoiceDateKeys {
  const InvoiceDateKeys._();

  /// Formats [dateTime] in local time as `DD-MM-YYYY` via [core.DateUtil].
  static String toLocalDayKey(DateTime dateTime) {
    return core.DateUtil.localFormatDateTime(
          dateTime,
          core.DateUtil.dateFormat9,
        ) ??
        core.DateUtil.formatDateLabel(dateTime.toLocal());
  }

  /// Parses an ISO-8601 string (UTC or local) into a local `DD-MM-YYYY` key
  /// via [core.DateUtil.localFormat].
  static String? dayKeyFromIso(String? iso) {
    if (iso == null) return null;
    final trimmed = iso.trim();
    if (trimmed.isEmpty) return null;
    return core.DateUtil.localFormat(trimmed, core.DateUtil.dateFormat9);
  }

  /// Parses an ISO-8601 string (UTC or local) into UTC epoch milliseconds.
  static int? epochMsFromIso(String? iso) {
    if (iso == null) return null;
    final trimmed = iso.trim();
    if (trimmed.isEmpty) return null;
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return null;
    return parsed.toUtc().millisecondsSinceEpoch;
  }

  /// Returns both local [dayKey] and UTC [createdAtMs] from [dateTime].
  static ({String dayKey, int createdAtMs}) fromDateTime(DateTime dateTime) {
    return (
      dayKey: toLocalDayKey(dateTime),
      createdAtMs: dateTime.toUtc().millisecondsSinceEpoch,
    );
  }

  /// Shifts a `DD-MM-YYYY` key by [deltaDays] calendar days.
  static String shiftDayKey(String dayKey, int deltaDays) {
    final parsed = parseDayKey(dayKey);
    if (parsed == null) return dayKey;
    return toLocalDayKey(
      DateTime(parsed.year, parsed.month, parsed.day + deltaDays),
    );
  }

  /// Parses a `DD-MM-YYYY` key into a local midnight [DateTime] via [core.DateUtil].
  static DateTime? parseDayKey(String dayKey) {
    final trimmed = dayKey.trim();
    if (trimmed.isEmpty) return null;
    return core.DateUtil.stringToDateTime(trimmed, core.DateUtil.dateFormat9);
  }
}
