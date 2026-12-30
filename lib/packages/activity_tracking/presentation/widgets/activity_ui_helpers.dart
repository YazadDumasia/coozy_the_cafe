import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/activity_tracking_models.dart';

class ActivityUiHelpers {
  const ActivityUiHelpers._();

  /// Formats a timestamp in 12-hour AM/PM (`02:14 PM`) via [core.DateUtil].
  static String formatTimeAmPm(DateTime dt) {
    return core.DateUtil.localFormatDateTime(
          dt.toUtc(),
          core.DateUtil.timeFormat2,
        ) ??
        DateFormat(core.DateUtil.timeFormat2).format(dt.toLocal());
  }

  /// Formats date + 12-hour AM/PM (`29-12-2026 02:14 PM`) via [core.DateUtil].
  static String formatDateTimeAmPm(DateTime dt) {
    return core.DateUtil.localFormatDateTime(
          dt.toUtc(),
          core.DateUtil.dateFormat16,
        ) ??
        DateFormat(core.DateUtil.dateFormat16).format(dt.toLocal());
  }

  static String formatDayHeader(
    BuildContext context,
    String dayKey,
    DateTime sampleCreatedAt,
  ) {
    final nowLocal = DateTime.now();
    final fmt = DateFormat(core.DateUtil.dateFormat7);
    final todayKey = fmt.format(nowLocal);
    final yesterdayKey = fmt.format(nowLocal.subtract(const Duration(days: 1)));
    final localDt = sampleCreatedAt.toLocal();
    final formattedDate = DateFormat('EEE, dd MMM yyyy').format(localDt);

    if (dayKey == todayKey) {
      final todayLabel =
          context.tr(
            shared.LocaleKeys.activityTrackingDateToday,
            track: shared.TrackConstants.activityTrackingPageTrack,
          ) ??
          'Today';
      return '$todayLabel • $formattedDate';
    }
    if (dayKey == yesterdayKey) {
      final yesterdayLabel =
          context.tr(
            shared.LocaleKeys.activityTrackingDateYesterday,
            track: shared.TrackConstants.activityTrackingPageTrack,
          ) ??
          'Yesterday';
      return '$yesterdayLabel • $formattedDate';
    }
    return formattedDate;
  }

  static String operationLabel(BuildContext context, ActivityOperationType op) {
    return switch (op) {
      ActivityOperationType.all =>
        context.tr(
              shared.LocaleKeys.activityTrackingOpAll,
              track: shared.TrackConstants.activityTrackingPageTrack,
            ) ??
            'All Actions',
      ActivityOperationType.create =>
        context.tr(
              shared.LocaleKeys.activityTrackingOpCreate,
              track: shared.TrackConstants.activityTrackingPageTrack,
            ) ??
            'Create',
      ActivityOperationType.update =>
        context.tr(
              shared.LocaleKeys.activityTrackingOpUpdate,
              track: shared.TrackConstants.activityTrackingPageTrack,
            ) ??
            'Update / Edit',
      ActivityOperationType.delete =>
        context.tr(
              shared.LocaleKeys.activityTrackingOpDelete,
              track: shared.TrackConstants.activityTrackingPageTrack,
            ) ??
            'Delete',
      ActivityOperationType.voidRefund =>
        context.tr(
              shared.LocaleKeys.activityTrackingOpVoidRefund,
              track: shared.TrackConstants.activityTrackingPageTrack,
            ) ??
            'Void / Refund',
      ActivityOperationType.rbac =>
        context.tr(
              shared.LocaleKeys.activityTrackingOpRbac,
              track: shared.TrackConstants.activityTrackingPageTrack,
            ) ??
            'User / Role / Perm',
      ActivityOperationType.auth =>
        context.tr(
              shared.LocaleKeys.activityTrackingOpAuth,
              track: shared.TrackConstants.activityTrackingPageTrack,
            ) ??
            'Auth',
    };
  }

  static IconData operationIcon(ActivityOperationType op) {
    return switch (op) {
      ActivityOperationType.all => Icons.timeline_rounded,
      ActivityOperationType.create => Icons.add_circle_outline_rounded,
      ActivityOperationType.update => Icons.edit_note_rounded,
      ActivityOperationType.delete => Icons.delete_outline_rounded,
      ActivityOperationType.voidRefund => Icons.receipt_long_outlined,
      ActivityOperationType.rbac => Icons.admin_panel_settings_outlined,
      ActivityOperationType.auth => Icons.verified_user_outlined,
    };
  }

  static ({Color fg, Color bg}) operationColors(
    ColorScheme colorScheme,
    ActivityOperationType op,
  ) {
    return switch (op) {
      ActivityOperationType.create => (
        fg: colorScheme.primary,
        bg: colorScheme.primaryContainer.withValues(alpha: 0.65),
      ),
      ActivityOperationType.update => (
        fg: colorScheme.secondary,
        bg: colorScheme.secondaryContainer.withValues(alpha: 0.7),
      ),
      ActivityOperationType.delete || ActivityOperationType.voidRefund => (
        fg: colorScheme.error,
        bg: colorScheme.errorContainer.withValues(alpha: 0.75),
      ),
      ActivityOperationType.rbac => (
        fg: colorScheme.tertiary,
        bg: colorScheme.tertiaryContainer.withValues(alpha: 0.7),
      ),
      ActivityOperationType.auth || ActivityOperationType.all => (
        fg: colorScheme.onSurfaceVariant,
        bg: colorScheme.surfaceContainerHighest,
      ),
    };
  }

  static String moduleLabel(BuildContext context, ActivityModule module) {
    const t = shared.TrackConstants.activityTrackingPageTrack;
    return switch (module) {
      ActivityModule.all =>
        context.tr(shared.LocaleKeys.activityTrackingAllModules, track: t) ??
            'All Modules',
      ActivityModule.auth =>
        context.tr(shared.LocaleKeys.activityTrackingModuleAuth, track: t) ??
            'Sign-In & Auth',
      ActivityModule.rbac =>
        context.tr(shared.LocaleKeys.activityTrackingModuleRbac, track: t) ??
            'Users & Access',
      ActivityModule.orders =>
        context.tr(shared.LocaleKeys.activityTrackingModuleOrders, track: t) ??
            'Orders & Kitchen',
      ActivityModule.checkout =>
        context.tr(
              shared.LocaleKeys.activityTrackingModuleCheckout,
              track: t,
            ) ??
            'Checkout',
      ActivityModule.invoices =>
        context.tr(
              shared.LocaleKeys.activityTrackingModuleInvoices,
              track: t,
            ) ??
            'Invoices',
      ActivityModule.voidRefund =>
        context.tr(
              shared.LocaleKeys.activityTrackingModuleVoidRefund,
              track: t,
            ) ??
            'Voids & Refunds',
      ActivityModule.tables =>
        context.tr(shared.LocaleKeys.activityTrackingModuleTables, track: t) ??
            'Tables',
      ActivityModule.reservation =>
        context.tr(
              shared.LocaleKeys.activityTrackingModuleReservation,
              track: t,
            ) ??
            'Reservations',
      ActivityModule.waitlist =>
        context.tr(
              shared.LocaleKeys.activityTrackingModuleWaitlist,
              track: t,
            ) ??
            'Waitlist',
      ActivityModule.menu =>
        context.tr(shared.LocaleKeys.activityTrackingModuleMenu, track: t) ??
            'Menu',
      ActivityModule.combos =>
        context.tr(shared.LocaleKeys.activityTrackingModuleCombos, track: t) ??
            'Combos',
      ActivityModule.recipes =>
        context.tr(shared.LocaleKeys.activityTrackingModuleRecipes, track: t) ??
            'Recipes',
      ActivityModule.inventory =>
        context.tr(
              shared.LocaleKeys.activityTrackingModuleInventory,
              track: t,
            ) ??
            'Inventory',
      ActivityModule.purchase =>
        context.tr(
              shared.LocaleKeys.activityTrackingModulePurchase,
              track: t,
            ) ??
            'Purchases',
      ActivityModule.waste =>
        context.tr(shared.LocaleKeys.activityTrackingModuleWaste, track: t) ??
            'Waste & Shelf',
      ActivityModule.staff =>
        context.tr(shared.LocaleKeys.activityTrackingModuleStaff, track: t) ??
            'Staff',
      ActivityModule.expenditure =>
        context.tr(
              shared.LocaleKeys.activityTrackingModuleExpenditure,
              track: t,
            ) ??
            'Expenditure',
      ActivityModule.customer =>
        context.tr(
              shared.LocaleKeys.activityTrackingModuleCustomer,
              track: t,
            ) ??
            'Customers',
      ActivityModule.settings =>
        context.tr(
              shared.LocaleKeys.activityTrackingModuleSettings,
              track: t,
            ) ??
            'Settings',
    };
  }

  static String tierBadgeLabel(BuildContext context, int tier) {
    const t = shared.TrackConstants.activityTrackingPageTrack;
    return switch (tier) {
      1 =>
        context.tr(shared.LocaleKeys.activityTrackingTierOwner, track: t) ??
            'Owner Tier',
      2 =>
        context.tr(
              shared.LocaleKeys.activityTrackingTierBelowOwner,
              track: t,
            ) ??
            'Below Owner',
      _ =>
        context.tr(shared.LocaleKeys.activityTrackingTierStaff, track: t) ??
            'Staff Tier',
    };
  }

  static String titleCaseRole(String role) {
    if (role.trim().isEmpty) return 'Staff';
    return role
        .trim()
        .split(RegExp(r'[\s_]+'))
        .where((s) => s.isNotEmpty)
        .map((s) => '${s[0].toUpperCase()}${s.substring(1)}')
        .join(' ');
  }

  static String initials(String displayName) {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }
}
