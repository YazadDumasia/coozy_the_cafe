import 'package:material_ui/material_ui.dart';

/// Theme-aware semantic colors for reports, charts, KPI badges, and status indicators.
/// Adapts contrast automatically between Light and Dark themes.
class ReportThemeColors {
  ReportThemeColors._();

  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color positive(BuildContext context) =>
      _isDark(context) ? const Color(0xFF66BB6A) : const Color(0xFF1B7A37);

  static Color warning(BuildContext context) =>
      _isDark(context) ? const Color(0xFFFFB74D) : const Color(0xFFD97706);

  static Color negative(BuildContext context) =>
      Theme.of(context).colorScheme.error;

  static Color info(BuildContext context) =>
      _isDark(context) ? const Color(0xFF64B5F6) : const Color(0xFF1565C0);

  static Color accentTeal(BuildContext context) =>
      _isDark(context) ? const Color(0xFF4DB6AC) : const Color(0xFF00796B);

  static Color accentPurple(BuildContext context) =>
      _isDark(context) ? const Color(0xFFCE93D8) : const Color(0xFF7B1FA2);

  static Color neutralBadge(BuildContext context) =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  /// Contrast-safe data label color for bars or charts rendered on surface backgrounds.
  static Color chartDataLabel(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;
}
