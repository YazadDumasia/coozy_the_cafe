import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:world_countries/world_countries.dart';

import '../../../../auth/coozy_auth.dart';
import '../../../../auth/domain/repositories/ip_location_repository.dart';
import '../../../../database/coozy_database.dart';
import '../../../../kitchen_management/presentation/widgets/thermal_kitchen_slip_widget/thermal_kitchen_slip_widget.dart';
import 'widget/thermal_printer_config_dialog.dart';
import 'widget/invoice_share_config_dialog.dart';
import 'widget/local_p2p_sync_config_dialog.dart';
import 'widget/backend_mcp_config_dialog.dart';
import 'widget/loyalty_tier_setup_dialog.dart';
import '../../../../customer/domain/entities/loyalty_tier_config.dart';
import '../../../../home_page/presentation/widgets/database_backup_helper.dart';
import '../../../../synchronise/coozy_synchronise.dart';
import '../../../../core/coozy_core.dart' as core;
import '../../../../shared/coozy_shared.dart' as shared;

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _prefKeyFakeData = 'is_fake_data_enabled';

  final ValueNotifier<bool> _isFakeDataEnabledNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _autoPrintKitchenSlipNotifier = ValueNotifier(
    false,
  );
  final ValueNotifier<bool> _autoPrintCustomerReceiptNotifier = ValueNotifier(
    false,
  );
  final ValueNotifier<bool> _enableDetailedItemRemarksNotifier = ValueNotifier(
    true,
  );
  final ValueNotifier<bool> _enableQrScannerOrderPlacementNotifier =
      ValueNotifier(false);
  final ValueNotifier<bool> _enableCustomerLoyaltyNotifier = ValueNotifier(
    false,
  );
  final ValueNotifier<bool> _enableCheckoutTipNotifier = ValueNotifier(true);
  final ValueNotifier<bool> _enableMultiTenderPaymentNotifier = ValueNotifier(
    true,
  );
  final ValueNotifier<bool> _enableSplitBillNotifier = ValueNotifier(true);
  final ValueNotifier<double> _loyaltyExchangeRateNotifier = ValueNotifier(
    0.50,
  );
  late final TextEditingController _loyaltyExchangeRateController;
  late final FocusNode _loyaltyExchangeRateFocusNode;

  final ValueNotifier<bool> _enableLoyaltyTiersNotifier = ValueNotifier(true);
  final ValueNotifier<List<LoyaltyTierConfig>> _loyaltyTierConfigsNotifier =
      ValueNotifier(LoyaltyTierConfig.defaultPrebuiltList());
  final ValueNotifier<List<String>> _loyaltyTiersListNotifier = ValueNotifier([
    'Bronze',
    'Silver',
    'Gold',
    'VIP',
  ]);
  final ValueNotifier<String> _loyaltyDefaultTierNotifier = ValueNotifier(
    'Bronze',
  );
  final ValueNotifier<String> _selectedCurrencySymbolNotifier = ValueNotifier(
    '₹',
  );
  final ValueNotifier<String> _selectedSecondaryCurrencySymbolNotifier =
      ValueNotifier('€');
  final ValueNotifier<bool> _enableSecondaryCurrencyNotifier = ValueNotifier(
    false,
  );
  final ValueNotifier<bool> _isLoadingNotifier = ValueNotifier(false);
  final ValueNotifier<String> _statusMessageNotifier = ValueNotifier('');

  final ValueNotifier<String?> _activeStageKeyNotifier = ValueNotifier(null);
  final ValueNotifier<Set<String>> _completedStageKeysNotifier = ValueNotifier(
    {},
  );
  final ValueNotifier<int> _currentStepNotifier = ValueNotifier(0);
  final ValueNotifier<int> _totalStepsNotifier = ValueNotifier(7);
  final ValueNotifier<String> _currentStepDescNotifier = ValueNotifier('');
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _showScrollToTopNotifier = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _loyaltyExchangeRateController = TextEditingController(text: '0.50');
    _loyaltyExchangeRateFocusNode = FocusNode();
    _scrollController.addListener(_onScroll);
    core.CurrencyFormatter.activeSymbolNotifier.addListener(
      _syncCurrencyFromFormatter,
    );
    _loadSettings();
  }

  void _syncCurrencyFromFormatter() {
    if (!mounted) return;
    final primary = core.CurrencyFormatter.primarySymbol;
    if (primary.isNotEmpty &&
        _selectedCurrencySymbolNotifier.value != primary) {
      _selectedCurrencySymbolNotifier.value = primary;
    }
    final secondary = core.CurrencyFormatter.secondarySymbol;
    if (secondary != null &&
        secondary.isNotEmpty &&
        _selectedSecondaryCurrencySymbolNotifier.value != secondary) {
      _selectedSecondaryCurrencySymbolNotifier.value = secondary;
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final show = _scrollController.offset > 300;
    if (_showScrollToTopNotifier.value != show) {
      _showScrollToTopNotifier.value = show;
    }
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _loyaltyExchangeRateController.clear();
    _loyaltyExchangeRateController.dispose();
    _loyaltyExchangeRateFocusNode.dispose();
    core.CurrencyFormatter.activeSymbolNotifier.removeListener(
      _syncCurrencyFromFormatter,
    );
    _loyaltyExchangeRateNotifier.dispose();
    _enableLoyaltyTiersNotifier.dispose();
    _loyaltyTierConfigsNotifier.dispose();
    _loyaltyTiersListNotifier.dispose();
    _loyaltyDefaultTierNotifier.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _showScrollToTopNotifier.dispose();
    _isFakeDataEnabledNotifier.dispose();
    _autoPrintKitchenSlipNotifier.dispose();
    _autoPrintCustomerReceiptNotifier.dispose();
    _enableDetailedItemRemarksNotifier.dispose();
    _enableQrScannerOrderPlacementNotifier.dispose();
    _enableCustomerLoyaltyNotifier.dispose();
    _enableCheckoutTipNotifier.dispose();
    _enableMultiTenderPaymentNotifier.dispose();
    _enableSplitBillNotifier.dispose();
    _selectedCurrencySymbolNotifier.dispose();
    _selectedSecondaryCurrencySymbolNotifier.dispose();
    _enableSecondaryCurrencyNotifier.dispose();
    _isLoadingNotifier.dispose();
    _statusMessageNotifier.dispose();
    _activeStageKeyNotifier.dispose();
    _completedStageKeysNotifier.dispose();
    _currentStepNotifier.dispose();
    _totalStepsNotifier.dispose();
    _currentStepDescNotifier.dispose();
    super.dispose();
  }

  Widget _buildCheckoutFeatureSwitch({
    required BuildContext context,
    required ThemeData theme,
    required ValueNotifier<bool> notifier,
    required shared.PreferencesKeys prefKey,
    required String titleKey,
    required String titleFallback,
    required String subtitleKey,
    required String subtitleFallback,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _tr(context, titleKey, titleFallback),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                _tr(context, subtitleKey, subtitleFallback),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.textTheme.bodySmall?.color?.withValues(
                    alpha: 0.7,
                  ),
                ),
              ),
            ],
          ),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: notifier,
          builder: (context, isEnabled, _) {
            return Switch.adaptive(
              value: isEnabled,
              activeThumbColor: theme.primaryColor,
              onChanged: (value) async {
                notifier.value = value;
                await shared.LocalManager.instance.setBoolValue(
                  key: prefKey,
                  value: value,
                );
              },
            );
          },
        ),
      ],
    );
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final isEnabled = prefs.getBool(_prefKeyFakeData) ?? false;
    _isFakeDataEnabledNotifier.value = isEnabled;
    _autoPrintKitchenSlipNotifier.value = shared.LocalManager.instance
        .getBoolValue(key: shared.PreferencesKeys.autoPrintKitchenOrderSlip);
    _autoPrintCustomerReceiptNotifier.value = shared.LocalManager.instance
        .getBoolValue(key: shared.PreferencesKeys.autoPrintCustomerReceipt);
    _enableDetailedItemRemarksNotifier.value = shared.LocalManager.instance
        .getBoolValue(key: shared.PreferencesKeys.enableDetailedItemRemarks);
    _enableQrScannerOrderPlacementNotifier.value = shared.LocalManager.instance
        .getBoolValue(
          key: shared.PreferencesKeys.enableQrScannerOrderPlacement,
        );
    _enableCustomerLoyaltyNotifier.value = shared.LocalManager.instance
        .getBoolValue(key: shared.PreferencesKeys.enableCustomerLoyalty);
    _enableCheckoutTipNotifier.value = shared.LocalManager.instance
        .getBoolValue(
          key: shared.PreferencesKeys.enableCheckoutTip,
          defaultValue: true,
        );
    _enableMultiTenderPaymentNotifier.value = shared.LocalManager.instance
        .getBoolValue(
          key: shared.PreferencesKeys.enableMultiTenderPayment,
          defaultValue: true,
        );
    _enableSplitBillNotifier.value = shared.LocalManager.instance.getBoolValue(
      key: shared.PreferencesKeys.enableSplitBill,
      defaultValue: true,
    );
    final savedExchangeRate =
        shared.LocalManager.instance.getDoubleValue(
          key: shared.PreferencesKeys.loyaltyPointsExchangeRate,
        ) ??
        0.50;
    _loyaltyExchangeRateNotifier.value = savedExchangeRate;
    _loyaltyExchangeRateController.text = savedExchangeRate.toStringAsFixed(2);

    final tiersEnabled = shared.LocalManager.instance.getBoolValue(
      key: shared.PreferencesKeys.enableLoyaltyTiers,
    );
    _enableLoyaltyTiersNotifier.value = tiersEnabled;

    final savedConfigsJson = shared.LocalManager.instance.getLocaleKeys(
      key: shared.PreferencesKeys.loyaltyTierThresholds,
    );
    final loadedConfigs = LoyaltyTierConfig.decodeList(savedConfigsJson);
    _loyaltyTierConfigsNotifier.value = loadedConfigs;

    final savedTiers = shared.LocalManager.instance.getStringList(
      key: shared.PreferencesKeys.loyaltyTiersList,
    );
    if (savedTiers != null && savedTiers.isNotEmpty) {
      _loyaltyTiersListNotifier.value = savedTiers;
    } else {
      _loyaltyTiersListNotifier.value = loadedConfigs
          .map((e) => e.name)
          .toList();
    }

    final savedDefaultTier = shared.LocalManager.instance.getLocaleKeys(
      key: shared.PreferencesKeys.loyaltyDefaultTier,
    );
    _loyaltyDefaultTierNotifier.value =
        (savedDefaultTier != null && savedDefaultTier.isNotEmpty)
        ? savedDefaultTier
        : (loadedConfigs.firstOrNull?.name ?? 'Bronze');

    // Load saved currency preferences
    final savedPrimarySymbol = prefs.getString(
      shared.PreferencesKeys.appCurrencySymbol.name,
    );
    final savedSecondarySymbol = prefs.getString(
      shared.PreferencesKeys.appSecondaryCurrencySymbol.name,
    );
    final enableSecondary =
        prefs.getBool(shared.PreferencesKeys.enableSecondaryCurrency.name) ??
        false;

    _enableSecondaryCurrencyNotifier.value = enableSecondary;

    // Check if we need to call IP location API (only if primary is missing OR (secondary is enabled AND secondary is missing))
    final needsPrimaryFromIp =
        savedPrimarySymbol == null || savedPrimarySymbol.isEmpty;
    final needsSecondaryFromIp =
        enableSecondary &&
        (savedSecondarySymbol == null || savedSecondarySymbol.isEmpty);

    // Apply local/cached currency values immediately so Settings renders without network blocking.
    final cachedIpInfo = GetIt.instance.isRegistered<AuthDeviceInfoService>()
        ? GetIt.instance<AuthDeviceInfoService>().cachedIpInfo
        : null;
    final immediateFallback =
        core.CurrencyFormatter.currencySymbolFromIpInfo(cachedIpInfo) ??
        core.CurrencyFormatter.currencySymbolFromLocale() ??
        '₹';

    _selectedCurrencySymbolNotifier.value = needsPrimaryFromIp
        ? immediateFallback
        : savedPrimarySymbol;
    _selectedSecondaryCurrencySymbolNotifier.value = needsSecondaryFromIp
        ? immediateFallback
        : (savedSecondarySymbol ?? '₹');

    core.CurrencyFormatter.updateSymbols(
      primary: _selectedCurrencySymbolNotifier.value,
      secondary: _selectedSecondaryCurrencySymbolNotifier.value,
      enableSecondary: _enableSecondaryCurrencyNotifier.value,
    );

    if (cachedIpInfo != null && (needsPrimaryFromIp || needsSecondaryFromIp)) {
      await core.CurrencyFormatter.syncDefaultCurrencyFromIpInfo(
        cachedIpInfo,
        preferences: prefs,
      );
      _syncCurrencyFromFormatter();
    } else if (needsPrimaryFromIp || needsSecondaryFromIp) {
      // Reuse Home/Auth IP cache and request deduplication asynchronously in background.
      unawaited(_syncMissingCurrencyFromIpLocation(prefs: prefs));
    }

    final database = GetIt.instance<CoozyDatabase>();
    final counts = await FakeDataHelper.getDatasetCounts(database);
    if (!mounted) return;

    final completed = <String>{};
    for (final entry in counts.entries) {
      if (entry.value > 0) {
        completed.add(entry.key);
      }
    }
    _completedStageKeysNotifier.value = completed;
    final bool hasActiveFakeData = completed.isNotEmpty;
    _isFakeDataEnabledNotifier.value = hasActiveFakeData;
    await prefs.setBool(_prefKeyFakeData, hasActiveFakeData);
    if (!mounted) return;
    _statusMessageNotifier.value = hasActiveFakeData
        ? 'Fake data active (${completed.length} table datasets populated)'
        : 'Fake data inactive';
  }

  Future<void> _syncMissingCurrencyFromIpLocation({
    required SharedPreferences prefs,
  }) async {
    final ipInfo = await _fetchIpInfo();
    await core.CurrencyFormatter.syncDefaultCurrencyFromIpInfo(
      ipInfo,
      preferences: prefs,
    );
    _syncCurrencyFromFormatter();
  }

  Future<dynamic> _fetchIpInfo() async {
    try {
      if (GetIt.instance.isRegistered<AuthDeviceInfoService>()) {
        final service = GetIt.instance<AuthDeviceInfoService>();
        return service.cachedIpInfo ?? await service.getIpInfo();
      }
      if (GetIt.instance.isRegistered<IpLocationRepository>()) {
        return await GetIt.instance<IpLocationRepository>()
            .getCurrentUserIpInfo();
      }
    } catch (e) {
      core.PlatformUtils.debugLog(
        SettingsScreen,
        'Error auto-detecting currency from IP: $e',
      );
    }
    return null;
  }

  String _tr(
    BuildContext context,
    String key,
    String fallback, {
    Map<String, String>? params,
  }) {
    return context.tr(
          key,
          track: shared.TrackConstants.settingsPageTrack,
          params: params,
        ) ??
        fallback;
  }

  Future<void> _onToggleFakeData(bool enable) async {
    if (_isLoadingNotifier.value) return;

    if (enable) {
      _showSelectTablesDialog(context);
      return;
    }

    _isLoadingNotifier.value = true;
    _completedStageKeysNotifier.value = {};
    _activeStageKeyNotifier.value = null;
    _currentStepNotifier.value = 0;

    final database = GetIt.instance<CoozyDatabase>();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    try {
      await core.NotificationApi.init();
      await core.NotificationApi.requestNotificationPermission();
      if (!mounted) return;

      _statusMessageNotifier.value = _tr(
        context,
        shared.LocaleKeys.settingsRemovingFakeData,
        'Removing all fake records...',
      );

      String? lastStageKey;

      await FakeDataHelper.removeFakeData(
        database,
        onProgress: (stageKey, stageDesc, currentStep, totalSteps) {
          core.NotificationApi.showFakeDataProgressNotification(
            currentStep: currentStep,
            totalSteps: totalSteps,
            statusDesc: stageDesc,
          );

          if (!mounted) return;

          if (lastStageKey != null) {
            _completedStageKeysNotifier.value = {
              ..._completedStageKeysNotifier.value,
              lastStageKey!,
            };
          }
          lastStageKey = stageKey;
          _activeStageKeyNotifier.value = stageKey;
          _currentStepDescNotifier.value = stageDesc;
          _currentStepNotifier.value = currentStep;
          _totalStepsNotifier.value = totalSteps;
        },
      );

      if (!mounted) return;

      _activeStageKeyNotifier.value = null;
      _completedStageKeysNotifier.value = {};

      await prefs.setBool(_prefKeyFakeData, false);
      if (!mounted) return;
      _isFakeDataEnabledNotifier.value = false;
      _statusMessageNotifier.value = _tr(
        context,
        shared.LocaleKeys.settingsFakeDataRemoved,
        'All fake records cleanly removed.',
      );

      core.NotificationApi.showFakeDataRemovedNotification();

      shared.SnackBarUtils.showWarning(
        context,
        message:
            context.tr(
              shared.LocaleKeys.fakeDataSuccessfullyRemovedMsg,
              track: shared.TrackConstants.commonTrack,
            ) ??
            'Fake data successfully removed from database.',
      );
    } catch (e, stackTrace) {
      debugPrint('Error processing master fake data: $e\n$stackTrace');
      if (mounted) {
        _statusMessageNotifier.value = 'Error processing fake data: $e';
        shared.SnackBarUtils.showError(
          context,
          message:
              context.tr(
                shared.LocaleKeys.commonCustomErrorMsg,
                track: shared.TrackConstants.commonTrack,
                params: {"error": e.toString()},
              ) ??
              'Error: ${e.toString()}',
        );
      }
    } finally {
      if (mounted) {
        _isLoadingNotifier.value = false;
      }
    }
  }

  Future<void> _generateSelectedDatasetData(
    List<String> selectedStageKeys,
  ) async {
    if (selectedStageKeys.isEmpty) return;

    _isLoadingNotifier.value = true;
    _completedStageKeysNotifier.value = {};
    _activeStageKeyNotifier.value = null;
    _currentStepNotifier.value = 0;

    final database = GetIt.instance<CoozyDatabase>();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    try {
      await core.NotificationApi.init();
      await core.NotificationApi.requestNotificationPermission();
      if (!mounted) return;

      _statusMessageNotifier.value = _tr(
        context,
        shared.LocaleKeys.settingsGeneratingFakeData,
        'Generating fake records for ${selectedStageKeys.length} selected tables...',
        params: const {'count': '2,250', 'years': '1.5'},
      );

      String? lastStageKey;

      final count = await FakeDataHelper.generateDatasetData(
        database,
        selectedStageKeys,
        onProgress: (stageKey, stageDesc, currentStep, totalSteps) {
          core.NotificationApi.showFakeDataProgressNotification(
            currentStep: currentStep,
            totalSteps: totalSteps,
            statusDesc: stageDesc,
          );

          if (!mounted) return;

          if (lastStageKey != null) {
            _completedStageKeysNotifier.value = {
              ..._completedStageKeysNotifier.value,
              lastStageKey!,
            };
          }
          lastStageKey = stageKey;
          _activeStageKeyNotifier.value = stageKey;
          _currentStepDescNotifier.value = stageDesc;
          _currentStepNotifier.value = currentStep;
          _totalStepsNotifier.value = totalSteps;
        },
      );

      if (!mounted) return;

      _activeStageKeyNotifier.value = null;

      final counts = await FakeDataHelper.getDatasetCounts(database);
      final completed = <String>{};
      for (final entry in counts.entries) {
        if (entry.value > 0) {
          completed.add(entry.key);
        }
      }
      _completedStageKeysNotifier.value = completed;
      final bool hasActiveFakeData = completed.isNotEmpty;
      _isFakeDataEnabledNotifier.value = hasActiveFakeData;
      await prefs.setBool(_prefKeyFakeData, hasActiveFakeData);
      if (!mounted) return;
      _statusMessageNotifier.value =
          'Success! $count fake records added for ${selectedStageKeys.length} selected tables.';

      core.NotificationApi.showFakeDataCompletedNotification(count: count);

      shared.SnackBarUtils.showSuccess(
        context,
        message:
            context.tr(
              shared.LocaleKeys.fakedRecordsAddedSuccessfullyMsg,
              params: {'count': count.toString()},
              track: shared.TrackConstants.commonTrack,
            ) ??
            'Faked records of $count added successfully.',
      );
    } catch (e, stackTrace) {
      debugPrint('Error generating selected dataset: $e\n$stackTrace');
      if (mounted) {
        _statusMessageNotifier.value = 'Error generating fake data: $e';
      }
    } finally {
      if (mounted) {
        _isLoadingNotifier.value = false;
      }
    }
  }

  void _showSelectTablesDialog(BuildContext context) {
    final tables = [
      _TableSelectionItem(
        key: 'customers',
        title: 'Customers Table',
        subtitle: '250+ Fake Customers with contact info & phone numbers',
        icon: Icons.people_alt_outlined,
      ),
      _TableSelectionItem(
        key: 'employees',
        title: 'Employees / Staff Table',
        subtitle:
            '100 Staff Profiles (Managers, Chefs, Baristas, Waiters, Cashiers)',
        icon: Icons.badge_outlined,
      ),
      _TableSelectionItem(
        key: 'attendance',
        title: 'Staff Attendance Table',
        subtitle: 'Daily check-in / check-out logs and working durations',
        icon: Icons.co_present_outlined,
      ),
      _TableSelectionItem(
        key: 'leaves',
        title: 'Staff Leaves Table',
        subtitle: '200+ Full-Day & Half-Day leave requests with reasons',
        icon: Icons.event_busy_outlined,
      ),
      _TableSelectionItem(
        key: 'table_info',
        title: 'Dining Tables Table',
        subtitle: '12 Dining Tables with chair capacities & color themes',
        icon: Icons.table_restaurant_outlined,
      ),
      _TableSelectionItem(
        key: 'categories',
        title: 'Menu Categories Table',
        subtitle:
            '7 Main Menu Categories (Beverages, Main Course, Desserts, etc.)',
        icon: Icons.category_outlined,
      ),
      _TableSelectionItem(
        key: 'subcategories',
        title: 'Menu Subcategories Table',
        subtitle: '21 Menu Subcategories linked to main categories',
        icon: Icons.folder_open_outlined,
      ),
      _TableSelectionItem(
        key: 'menu_items',
        title: 'Menu Items & Variations Table',
        subtitle: '28 Menu Items with Portion Variations & Customer Reviews',
        icon: Icons.restaurant_menu_outlined,
      ),
      _TableSelectionItem(
        key: 'sold_out_board',
        title: _tr(
          context,
          shared.LocaleKeys.settingsSoldOutBoardSetTitle,
          "Sold-Out Board (86'd Items)",
        ),
        subtitle: _tr(
          context,
          shared.LocaleKeys.settingsSoldOutBoardSetSubtitle,
          'Curated sold-out dishes & individual variations for daily stock testing',
        ),
        icon: Icons.block_outlined,
      ),
      _TableSelectionItem(
        key: 'combos',
        title: 'Combos & Promotions Table',
        subtitle: '6 Curated Value & Signature Combos with 12-20% discounts',
        icon: Icons.local_offer_outlined,
      ),
      _TableSelectionItem(
        key: 'recipes',
        title: 'Recipes Table',
        subtitle:
            '8 Gourmet Cafe Recipes with prep time, ingredients & instructions',
        icon: Icons.menu_book_outlined,
      ),
      _TableSelectionItem(
        key: 'inventory',
        title: 'Inventory Raw Stock Table',
        subtitle: '10 Kitchen Raw Material Stock Items with live stock levels',
        icon: Icons.inventory_2_outlined,
      ),
      _TableSelectionItem(
        key: 'purchases',
        title: 'Stock Purchases Table',
        subtitle: '100+ Stock Purchase Receipts & supplier cost records',
        icon: Icons.shopping_cart_outlined,
      ),
      _TableSelectionItem(
        key: 'waste_and_shelf',
        title: _tr(
          context,
          shared.LocaleKeys.settingsWasteAndShelfSetTitle,
          'Waste Logs & Shelf Counts',
        ),
        subtitle: _tr(
          context,
          shared.LocaleKeys.settingsWasteAndShelfSetSubtitle,
          '40+ Food waste entries & end-of-day physical shelf count sessions',
        ),
        icon: Icons.fact_check_outlined,
      ),
      _TableSelectionItem(
        key: 'reservations',
        title: 'Table Reservations & Pre-Orders Table',
        subtitle:
            '215 Table Reservations with Pre-Ordered Items & seat details',
        icon: Icons.event_seat_outlined,
      ),
      _TableSelectionItem(
        key: 'walk_in_waitlist',
        title: _tr(
          context,
          shared.LocaleKeys.settingsWalkInWaitlistSetTitle,
          'Walk-In Guest Waitlist',
        ),
        subtitle: _tr(
          context,
          shared.LocaleKeys.settingsWalkInWaitlistSetSubtitle,
          '24 Walk-in parties (active queue, seated tables, cancelled & no-show)',
        ),
        icon: Icons.groups_outlined,
      ),
      _TableSelectionItem(
        key: 'orders',
        title: 'Orders & Kitchen Items Table',
        subtitle:
            '150+ Customer Orders (Dine-In, Takeaway, Delivery, Pre-Orders)',
        icon: Icons.receipt_long_outlined,
      ),
      _TableSelectionItem(
        key: 'invoices',
        title: 'Invoices & Payments Table',
        subtitle:
            '100+ Invoices with 5% GST calculation & Payment Transactions',
        icon: Icons.point_of_sale_outlined,
      ),
      _TableSelectionItem(
        key: 'void_refund_logs',
        title: _tr(
          context,
          shared.LocaleKeys.settingsVoidRefundLogsSetTitle,
          'Void & Refund Audit Logs',
        ),
        subtitle: _tr(
          context,
          shared.LocaleKeys.settingsVoidRefundLogsSetSubtitle,
          '32 Item voids, order cancels, bill edits, voided bills & refunds',
        ),
        icon: Icons.history_edu_outlined,
      ),
      _TableSelectionItem(
        key: 'expenditures',
        title: _tr(
          context,
          shared.LocaleKeys.settingsExpendituresSetTitle,
          'Expenditures & Cash Flow Table',
        ),
        subtitle: _tr(
          context,
          shared.LocaleKeys.settingsExpendituresSetSubtitle,
          '450+ Cash Flow records (25+ today, dense multi-date history, salaries, lease, supplies)',
        ),
        icon: Icons.account_balance_wallet_outlined,
      ),
    ];

    final enabledStatesNotifier = ValueNotifier<List<bool>>(
      tables.map((t) => t.enabled).toList(),
    );

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return ValueListenableBuilder<List<bool>>(
          valueListenable: enabledStatesNotifier,
          builder: (context, enabledStates, _) {
            final allSelected = enabledStates.every((enabled) => enabled);
            final selectedCount = enabledStates
                .where((enabled) => enabled)
                .length;

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
              contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.tune_rounded,
                      color: Colors.amber.shade800,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Tables for Fake Data',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Enable switches for tables to generate fake data',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$selectedCount of ${tables.length} Selected',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              final newValue = !allSelected;
                              enabledStatesNotifier.value = List<bool>.filled(
                                tables.length,
                                newValue,
                              );
                            },
                            icon: Icon(
                              allSelected
                                  ? Icons.deselect_rounded
                                  : Icons.select_all_rounded,
                              size: 16,
                            ),
                            label: Text(
                              allSelected ? 'Deselect All' : 'Select All',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: Container(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.48,
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: tables.length,
                          separatorBuilder: (context, index) =>
                              const Divider(height: 1, indent: 48),
                          itemBuilder: (context, index) {
                            final item = tables[index];
                            final isEnabled = enabledStates[index];
                            final isCurrentlyPopulated =
                                _completedStageKeysNotifier.value.contains(
                                  item.key,
                                );
                            final colorScheme = Theme.of(context).colorScheme;

                            return SwitchListTile.adaptive(
                              value: isEnabled,
                              activeThumbColor: Colors.amber.shade800,
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              secondary: Icon(
                                item.icon,
                                color: isEnabled
                                    ? Colors.amber.shade900
                                    : Colors.grey,
                                size: 22,
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: isEnabled
                                            ? colorScheme.onSurface
                                            : colorScheme.onSurface.withValues(
                                                alpha: 0.5,
                                              ),
                                      ),
                                    ),
                                  ),
                                  if (isCurrentlyPopulated)
                                    Container(
                                      margin: const EdgeInsets.only(left: 6),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.green.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Colors.green.shade200,
                                        ),
                                      ),
                                      child: Text(
                                        'Active',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.green.shade700,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              subtitle: Text(
                                item.subtitle,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isEnabled
                                      ? colorScheme.onSurfaceVariant
                                      : colorScheme.onSurfaceVariant.withValues(
                                          alpha: 0.6,
                                        ),
                                ),
                              ),
                              onChanged: (val) {
                                final updated = List<bool>.from(enabledStates);
                                updated[index] = val;
                                enabledStatesNotifier.value = updated;
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                OutlinedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber.shade800,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: selectedCount == 0
                      ? null
                      : () {
                          Navigator.of(dialogContext).pop();
                          final selectedKeys = <String>[
                            for (int i = 0; i < tables.length; i++)
                              if (enabledStates[i]) tables[i].key,
                          ];
                          _generateSelectedDatasetData(selectedKeys);
                        },
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text(
                    'Submit',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(enabledStatesNotifier.dispose);
  }

  Future<void> _onToggleDataset(
    List<String> stageKeys,
    bool enable, {
    String? datasetName,
  }) async {
    if (_isLoadingNotifier.value) return;

    final name = datasetName ?? 'Dataset';

    if (!enable) {
      final bool? confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            title: Text(
              _tr(
                context,
                shared.LocaleKeys.settingsRemoveFakeDataTitle,
                'Remove $name Fake Data?',
              ),
            ),
            content: Text(
              'Are you sure you want to remove fake records for $name?\n\n'
              'Note: If other datasets depend on this data, dependent fake records may also be cleaned up.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(
                  _tr(context, shared.LocaleKeys.commonCancel, 'Cancel'),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(
                  _tr(context, shared.LocaleKeys.commonDelete, 'Remove'),
                ),
              ),
            ],
          );
        },
      );

      if (confirm != true) return;
    }

    _isLoadingNotifier.value = true;
    final database = GetIt.instance<CoozyDatabase>();

    try {
      await core.NotificationApi.init();
      await core.NotificationApi.requestNotificationPermission();
      if (!mounted) return;

      if (enable) {
        _statusMessageNotifier.value = 'Generating fake data for $name...';
        final count = await FakeDataHelper.generateDatasetData(
          database,
          stageKeys,
          onProgress: (stageKey, stageDesc, currentStep, totalSteps) {
            core.NotificationApi.showFakeDataProgressNotification(
              currentStep: currentStep,
              totalSteps: totalSteps,
              statusDesc: stageDesc,
            );

            if (!mounted) return;

            _activeStageKeyNotifier.value = stageKey;
            _currentStepDescNotifier.value = stageDesc;
            _currentStepNotifier.value = currentStep;
            _totalStepsNotifier.value = totalSteps;
          },
        );

        if (!mounted) return;

        final counts = await FakeDataHelper.getDatasetCounts(database);
        final completed = <String>{};
        for (final entry in counts.entries) {
          if (entry.value > 0) {
            completed.add(entry.key);
          }
        }
        _completedStageKeysNotifier.value = completed;
        final bool hasActiveFakeData = completed.isNotEmpty;
        _isFakeDataEnabledNotifier.value = hasActiveFakeData;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_prefKeyFakeData, hasActiveFakeData);
        _statusMessageNotifier.value = '$name fake data added successfully!';

        core.NotificationApi.showFakeDataCompletedNotification(count: count);

        if (mounted) {
          shared.SnackBarUtils.showSuccess(
            context,
            message:
                context.tr(
                  shared.LocaleKeys.fakeDataActiveInDatabaseMsg,
                  params: {'name': name},
                  track: shared.TrackConstants.commonTrack,
                ) ??
                '$name fake data active in database!',
          );
        }
      } else {
        _statusMessageNotifier.value = 'Removing fake data for $name...';
        await FakeDataHelper.removeDatasetData(database, stageKeys);
        if (!mounted) return;

        final counts = await FakeDataHelper.getDatasetCounts(database);
        final completed = <String>{};
        for (final entry in counts.entries) {
          if (entry.value > 0) {
            completed.add(entry.key);
          }
        }
        _completedStageKeysNotifier.value = completed;
        final bool hasActiveFakeData = completed.isNotEmpty;
        _isFakeDataEnabledNotifier.value = hasActiveFakeData;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_prefKeyFakeData, hasActiveFakeData);
        _statusMessageNotifier.value = '$name fake data removed.';

        core.NotificationApi.showFakeDataRemovedNotification();

        if (mounted) {
          shared.SnackBarUtils.showWarning(
            context,
            message:
                context.tr(
                  shared.LocaleKeys.fakeDataRemovedFromDatabaseMsg,
                  params: {'name': name},
                  track: shared.TrackConstants.commonTrack,
                ) ??
                '$name fake data removed from database.',
          );
        }
      }
    } catch (e, stackTrace) {
      debugPrint('Error updating $name fake data: $e\n$stackTrace');
      if (mounted) {
        _statusMessageNotifier.value = 'Error updating $name fake data: $e';
        shared.SnackBarUtils.showError(
          context,
          message:
              context.tr(
                shared.LocaleKeys.commonCustomErrorMsg,
                track: shared.TrackConstants.commonTrack,
                params: {"error": e.toString()},
              ) ??
              'Error updating $name fake data: ${e.toString()}',
        );
      }
    } finally {
      if (mounted) {
        _activeStageKeyNotifier.value = null;
        _isLoadingNotifier.value = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Scaffold(
        resizeToAvoidBottomInset: true,

        appBar: AppBar(
          title: Text(
            _tr(context, shared.LocaleKeys.settingsTitle, 'Settings'),
          ),
        ),
        floatingActionButton: ValueListenableBuilder<bool>(
          valueListenable: _showScrollToTopNotifier,
          builder: (context, showScrollToTop, child) {
            if (!showScrollToTop) return const SizedBox.shrink();
            return FloatingActionButton.small(
              heroTag: 'settings_scroll_to_top_fab',
              onPressed: _scrollToTop,
              tooltip: 'Scroll to top',
              child: const Icon(Icons.arrow_upward_rounded),
            );
          },
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(
                left: 16.0,
                right: 16.0,
                top: 16.0,
                bottom: 80.0,
              ),
              children: [
                // Theme Section
                Text(
                  _tr(
                    context,
                    shared.LocaleKeys.settingsAppearanceSection,
                    'Appearance',
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: BlocBuilder<shared.ThemeBloc, shared.ThemeState>(
                      builder: (context, themeState) {
                        final currentTheme = Theme.of(context);
                        final colorScheme = currentTheme.colorScheme;
                        final isDark = themeState.themeMode == ThemeMode.dark;
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            context.read<shared.ThemeBloc>().add(
                              shared.ThemeToggleRequested(!isDark),
                            );
                          },
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.15,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isDark
                                      ? Icons.dark_mode_rounded
                                      : Icons.light_mode_rounded,
                                  color: colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _tr(
                                        context,
                                        shared
                                            .LocaleKeys
                                            .settingsDarkThemeLabel,
                                        'Dark Theme',
                                      ),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      isDark
                                          ? _tr(
                                              context,
                                              shared
                                                  .LocaleKeys
                                                  .settingsDarkThemeEnabled,
                                              'Dark theme enabled',
                                            )
                                          : _tr(
                                              context,
                                              shared
                                                  .LocaleKeys
                                                  .settingsDarkThemeDisabled,
                                              'Light theme enabled',
                                            ),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch.adaptive(
                                value: isDark,
                                activeThumbColor: colorScheme.primary,
                                activeTrackColor: colorScheme.primary
                                    .withValues(alpha: 0.38),
                                thumbIcon:
                                    WidgetStateProperty.resolveWith<Icon?>((
                                      states,
                                    ) {
                                      if (states.contains(
                                        WidgetState.selected,
                                      )) {
                                        return Icon(
                                          Icons.dark_mode_rounded,
                                          size: 16,
                                          color: colorScheme.onPrimary,
                                        );
                                      }
                                      return Icon(
                                        Icons.light_mode_rounded,
                                        size: 16,
                                        color: colorScheme.onSurfaceVariant,
                                      );
                                    }),
                                onChanged: (value) {
                                  context.read<shared.ThemeBloc>().add(
                                    shared.ThemeToggleRequested(value),
                                  );
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Kitchen & Printing Section
                Text(
                  _tr(
                    context,
                    shared.LocaleKeys.settingsKitchenPrintingSection,
                    'Kitchen & Printing',
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.primaryColor.withValues(
                                  alpha: 0.1,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.print_rounded,
                                color: theme.primaryColor,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .settingsAutoPrintKitchenSlipLabel,
                                      'Auto Print Kitchen Order Slip',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .settingsAutoPrintKitchenSlipSubtitle,
                                      'Automatically print kitchen order items slip when a new order is placed',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ValueListenableBuilder<bool>(
                              valueListenable: _autoPrintKitchenSlipNotifier,
                              builder: (context, autoPrint, child) {
                                return Tooltip(
                                  message: _tr(
                                    context,
                                    shared
                                        .LocaleKeys
                                        .settingsAutoPrintKitchenSlipTooltip,
                                    'Toggle automatic printing of kitchen order slips upon order placement',
                                  ),
                                  child: Switch.adaptive(
                                    value: autoPrint,
                                    activeThumbColor: theme.primaryColor,
                                    onChanged: (value) async {
                                      _autoPrintKitchenSlipNotifier.value =
                                          value;
                                      await shared.LocalManager.instance
                                          .setBoolValue(
                                            key: shared
                                                .PreferencesKeys
                                                .autoPrintKitchenOrderSlip,
                                            value: value,
                                          );
                                    },
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.primaryColor.withValues(
                                  alpha: 0.1,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.edit_note_rounded,
                                color: theme.primaryColor,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .settingsEnableDetailedItemRemarksLabel,
                                      'Detailed Item Remarks',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .settingsEnableDetailedItemRemarksSubtitle,
                                      'Enable individual item remark input fields & hashtag suggestions when placing orders',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ValueListenableBuilder<bool>(
                              valueListenable:
                                  _enableDetailedItemRemarksNotifier,
                              builder: (context, enabled, child) {
                                return Switch.adaptive(
                                  value: enabled,
                                  activeThumbColor: theme.primaryColor,
                                  onChanged: (value) async {
                                    _enableDetailedItemRemarksNotifier.value =
                                        value;
                                    final prefs =
                                        await SharedPreferences.getInstance();
                                    await prefs.setBool(
                                      shared
                                          .PreferencesKeys
                                          .enableDetailedItemRemarks
                                          .name,
                                      value,
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.primaryColor.withValues(
                                  alpha: 0.1,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.qr_code_scanner_rounded,
                                color: theme.primaryColor,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .settingsEnableQrScannerOrderPlacementLabel,
                                      'Direct Table QR Scanner for Orders',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .settingsEnableQrScannerOrderPlacementSubtitle,
                                      'Enable quick table QR scan to place orders directly (ideal for deaf or non-verbal staff)',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ValueListenableBuilder<bool>(
                              valueListenable:
                                  _enableQrScannerOrderPlacementNotifier,
                              builder: (context, enabled, child) {
                                return Switch.adaptive(
                                  value: enabled,
                                  activeThumbColor: theme.primaryColor,
                                  onChanged: (value) async {
                                    _enableQrScannerOrderPlacementNotifier
                                            .value =
                                        value;
                                    await shared.LocalManager.instance
                                        .setBoolValue(
                                          key: shared
                                              .PreferencesKeys
                                              .enableQrScannerOrderPlacement,
                                          value: value,
                                        );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.primaryColor.withValues(
                                  alpha: 0.1,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.stars_rounded,
                                color: theme.primaryColor,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .settingsEnableCustomerLoyaltyLabel,
                                      'Customer Loyalty & Rewards Program',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .settingsEnableCustomerLoyaltySubtitle,
                                      'Track customer visits, reward points on completed orders, and enable points redemption on checkout',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ValueListenableBuilder<bool>(
                              valueListenable: _enableCustomerLoyaltyNotifier,
                              builder: (context, enabled, child) {
                                return Switch.adaptive(
                                  value: enabled,
                                  activeThumbColor: theme.primaryColor,
                                  onChanged: (value) async {
                                    if (value) {
                                      final config =
                                          await LoyaltyTierSetupDialog.show(
                                            context,
                                            initialTiersEnabled:
                                                _enableLoyaltyTiersNotifier
                                                    .value,
                                            initialTierConfigs:
                                                _loyaltyTierConfigsNotifier
                                                    .value,
                                            initialDefaultTier:
                                                _loyaltyDefaultTierNotifier
                                                    .value,
                                          );

                                      if (config != null) {
                                        final tiersEnabled =
                                            config['tiersEnabled'] as bool? ??
                                            false;
                                        final tierConfigs =
                                            (config['tierConfigs'] as List?)
                                                ?.cast<LoyaltyTierConfig>() ??
                                            _loyaltyTierConfigsNotifier.value;
                                        final tiers =
                                            (config['tiers'] as List?)
                                                ?.cast<String>() ??
                                            tierConfigs
                                                .map((e) => e.name)
                                                .toList();
                                        final defaultTier =
                                            config['defaultTier'] as String? ??
                                            'Bronze';

                                        _enableLoyaltyTiersNotifier.value =
                                            tiersEnabled;
                                        _loyaltyTierConfigsNotifier.value =
                                            tierConfigs;
                                        _loyaltyTiersListNotifier.value = tiers;
                                        _loyaltyDefaultTierNotifier.value =
                                            defaultTier;

                                        await shared.LocalManager.instance
                                            .setBoolValue(
                                              key: shared
                                                  .PreferencesKeys
                                                  .enableLoyaltyTiers,
                                              value: tiersEnabled,
                                            );
                                        await shared.LocalManager.instance
                                            .setStringList(
                                              key: shared
                                                  .PreferencesKeys
                                                  .loyaltyTiersList,
                                              value: tiers,
                                            );
                                        await shared.LocalManager.instance
                                            .setLocaleKeys(
                                              key: shared
                                                  .PreferencesKeys
                                                  .loyaltyTierThresholds,
                                              value:
                                                  LoyaltyTierConfig.encodeList(
                                                    tierConfigs,
                                                  ),
                                            );
                                        await shared.LocalManager.instance
                                            .setLocaleKeys(
                                              key: shared
                                                  .PreferencesKeys
                                                  .loyaltyDefaultTier,
                                              value: defaultTier,
                                            );
                                      }
                                    }

                                    _enableCustomerLoyaltyNotifier.value =
                                        value;
                                    await shared.LocalManager.instance
                                        .setBoolValue(
                                          key: shared
                                              .PreferencesKeys
                                              .enableCustomerLoyalty,
                                          value: value,
                                        );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                        ValueListenableBuilder<bool>(
                          valueListenable: _enableCustomerLoyaltyNotifier,
                          builder: (context, isLoyaltyEnabled, _) {
                            if (!isLoyaltyEnabled) {
                              return const SizedBox.shrink();
                            }
                            return Column(
                              children: [
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: theme.primaryColor.withValues(
                                      alpha: 0.05,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: theme.primaryColor.withValues(
                                        alpha: 0.15,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.currency_exchange_rounded,
                                            size: 20,
                                            color: theme.primaryColor,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              _tr(
                                                context,
                                                shared
                                                    .LocaleKeys
                                                    .settingsLoyaltyExchangeRateLabel,
                                                'Points Exchange Rate (Value per 1 Point)',
                                              ),
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _tr(
                                          context,
                                          shared
                                              .LocaleKeys
                                              .settingsLoyaltyExchangeRateSubtitle,
                                          'Specify how much money each loyalty point is worth when redeemed during checkout',
                                        ),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: theme
                                              .textTheme
                                              .bodySmall
                                              ?.color
                                              ?.withValues(alpha: 0.7),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          SizedBox(
                                            width: 140,
                                            child: ValueListenableBuilder<String>(
                                              valueListenable:
                                                  _selectedCurrencySymbolNotifier,
                                              builder: (context, currencySymbol, _) {
                                                return TextFormField(
                                                  controller:
                                                      _loyaltyExchangeRateController,
                                                  focusNode:
                                                      _loyaltyExchangeRateFocusNode,
                                                  keyboardType:
                                                      const TextInputType.numberWithOptions(
                                                        decimal: true,
                                                      ),
                                                  decoration: InputDecoration(
                                                    prefixText:
                                                        '$currencySymbol ',
                                                    isDense: true,
                                                    contentPadding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 12,
                                                          vertical: 10,
                                                        ),
                                                    border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                  ),
                                                  onChanged: (text) async {
                                                    final val = double.tryParse(
                                                      text.trim(),
                                                    );
                                                    if (val != null &&
                                                        val >= 0) {
                                                      _loyaltyExchangeRateNotifier
                                                              .value =
                                                          val;
                                                      await shared
                                                          .LocalManager
                                                          .instance
                                                          .setDoubleValue(
                                                            key: shared
                                                                .PreferencesKeys
                                                                .loyaltyPointsExchangeRate,
                                                            value: val,
                                                          );
                                                    }
                                                  },
                                                );
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: ValueListenableBuilder<double>(
                                              valueListenable:
                                                  _loyaltyExchangeRateNotifier,
                                              builder: (context, rate, _) {
                                                return ValueListenableBuilder<
                                                  String
                                                >(
                                                  valueListenable:
                                                      _selectedCurrencySymbolNotifier,
                                                  builder: (context, symbol, _) {
                                                    return Text(
                                                      '1 pt = $symbol${rate.toStringAsFixed(2)}',
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color:
                                                            theme.primaryColor,
                                                        fontSize: 13,
                                                      ),
                                                    );
                                                  },
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: theme.primaryColor.withValues(
                                      alpha: 0.05,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: theme.primaryColor.withValues(
                                        alpha: 0.15,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.military_tech_rounded,
                                            size: 20,
                                            color: theme.primaryColor,
                                          ),
                                          const SizedBox(width: 8),
                                          const Expanded(
                                            child: Text(
                                              'Customer Loyalty Tiers',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          OutlinedButton.icon(
                                            onPressed: () async {
                                              final config =
                                                  await LoyaltyTierSetupDialog.show(
                                                    context,
                                                    initialTiersEnabled:
                                                        _enableLoyaltyTiersNotifier
                                                            .value,
                                                    initialTierConfigs:
                                                        _loyaltyTierConfigsNotifier
                                                            .value,
                                                    initialDefaultTier:
                                                        _loyaltyDefaultTierNotifier
                                                            .value,
                                                  );
                                              if (config != null) {
                                                final tiersEnabled =
                                                    config['tiersEnabled']
                                                        as bool? ??
                                                    false;
                                                final tierConfigs =
                                                    (config['tierConfigs']
                                                            as List?)
                                                        ?.cast<
                                                          LoyaltyTierConfig
                                                        >() ??
                                                    _loyaltyTierConfigsNotifier
                                                        .value;
                                                final tiers =
                                                    (config['tiers'] as List?)
                                                        ?.cast<String>() ??
                                                    tierConfigs
                                                        .map((e) => e.name)
                                                        .toList();
                                                final defaultTier =
                                                    config['defaultTier']
                                                        as String? ??
                                                    'Bronze';

                                                _enableLoyaltyTiersNotifier
                                                        .value =
                                                    tiersEnabled;
                                                _loyaltyTierConfigsNotifier
                                                        .value =
                                                    tierConfigs;
                                                _loyaltyTiersListNotifier
                                                        .value =
                                                    tiers;
                                                _loyaltyDefaultTierNotifier
                                                        .value =
                                                    defaultTier;

                                                await shared
                                                    .LocalManager
                                                    .instance
                                                    .setBoolValue(
                                                      key: shared
                                                          .PreferencesKeys
                                                          .enableLoyaltyTiers,
                                                      value: tiersEnabled,
                                                    );
                                                await shared
                                                    .LocalManager
                                                    .instance
                                                    .setStringList(
                                                      key: shared
                                                          .PreferencesKeys
                                                          .loyaltyTiersList,
                                                      value: tiers,
                                                    );
                                                await shared
                                                    .LocalManager
                                                    .instance
                                                    .setLocaleKeys(
                                                      key: shared
                                                          .PreferencesKeys
                                                          .loyaltyTierThresholds,
                                                      value:
                                                          LoyaltyTierConfig.encodeList(
                                                            tierConfigs,
                                                          ),
                                                    );
                                                await shared
                                                    .LocalManager
                                                    .instance
                                                    .setLocaleKeys(
                                                      key: shared
                                                          .PreferencesKeys
                                                          .loyaltyDefaultTier,
                                                      value: defaultTier,
                                                    );
                                              }
                                            },
                                            icon: const Icon(
                                              Icons.settings,
                                              size: 14,
                                            ),
                                            label: const Text(
                                              'Configure Tiers',
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ValueListenableBuilder<bool>(
                                        valueListenable:
                                            _enableLoyaltyTiersNotifier,
                                        builder: (context, tiersEnabled, _) {
                                          if (!tiersEnabled) {
                                            return Text(
                                              'Tiers are disabled. Customers earn & redeem points without status tiers.',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: theme
                                                    .textTheme
                                                    .bodySmall
                                                    ?.color
                                                    ?.withValues(alpha: 0.7),
                                              ),
                                            );
                                          }

                                          return ValueListenableBuilder<
                                            List<LoyaltyTierConfig>
                                          >(
                                            valueListenable:
                                                _loyaltyTierConfigsNotifier,
                                            builder: (context, configs, _) {
                                              return ValueListenableBuilder<
                                                String
                                              >(
                                                valueListenable:
                                                    _loyaltyDefaultTierNotifier,
                                                builder: (context, defaultTier, _) {
                                                  return Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        "Active tiers (${configs.length}): Starting tier is \"$defaultTier\"",
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: theme
                                                              .textTheme
                                                              .bodySmall
                                                              ?.color
                                                              ?.withValues(
                                                                alpha: 0.7,
                                                              ),
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Wrap(
                                                        spacing: 6,
                                                        runSpacing: 6,
                                                        children: configs.map((
                                                          tierConfig,
                                                        ) {
                                                          final isDefault =
                                                              tierConfig.name
                                                                  .toLowerCase() ==
                                                              defaultTier
                                                                  .toLowerCase();
                                                          final tierColor =
                                                              tierConfig.color;
                                                          return Chip(
                                                            avatar: Container(
                                                              width: 14,
                                                              height: 14,
                                                              decoration:
                                                                  BoxDecoration(
                                                                    color:
                                                                        tierColor,
                                                                    shape: BoxShape
                                                                        .circle,
                                                                  ),
                                                              child: Icon(
                                                                isDefault
                                                                    ? Icons.star
                                                                    : Icons
                                                                          .military_tech,
                                                                size: 10,
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                            label: Text(
                                                              isDefault
                                                                  ? "${tierConfig.name} (${tierConfig.minPoints}+ pts) [Default]"
                                                                  : "${tierConfig.name} (${tierConfig.minPoints}+ pts)",
                                                              style: TextStyle(
                                                                fontSize: 11,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color: isDefault
                                                                    ? theme
                                                                          .colorScheme
                                                                          .onPrimary
                                                                    : tierColor,
                                                              ),
                                                            ),
                                                            visualDensity:
                                                                VisualDensity
                                                                    .compact,
                                                            backgroundColor:
                                                                isDefault
                                                                ? theme
                                                                      .primaryColor
                                                                : tierColor
                                                                      .withValues(
                                                                        alpha:
                                                                            0.12,
                                                                      ),
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal: 6,
                                                                  vertical: 2,
                                                                ),
                                                          );
                                                        }).toList(),
                                                      ),
                                                    ],
                                                  );
                                                },
                                              );
                                            },
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const Divider(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.primaryColor.withValues(
                                  alpha: 0.1,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.receipt_long_rounded,
                                color: theme.primaryColor,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .settingsAutoPrintCustomerReceiptLabel,
                                      'Auto Print Customer Receipt',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .settingsAutoPrintCustomerReceiptSubtitle,
                                      'Automatically print invoice receipt when an order checkout is completed',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ValueListenableBuilder<bool>(
                              valueListenable:
                                  _autoPrintCustomerReceiptNotifier,
                              builder: (context, autoPrint, child) {
                                return Tooltip(
                                  message: _tr(
                                    context,
                                    shared
                                        .LocaleKeys
                                        .settingsAutoPrintCustomerReceiptTooltip,
                                    'Toggle automatic printing of customer receipts upon checkout completion',
                                  ),
                                  child: Switch.adaptive(
                                    value: autoPrint,
                                    activeThumbColor: theme.primaryColor,
                                    onChanged: (value) async {
                                      _autoPrintCustomerReceiptNotifier.value =
                                          value;
                                      await shared.LocalManager.instance
                                          .setBoolValue(
                                            key: shared
                                                .PreferencesKeys
                                                .autoPrintCustomerReceipt,
                                            value: value,
                                          );
                                    },
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        Text(
                          _tr(
                            context,
                            shared.LocaleKeys.settingsCheckoutFeaturesSection,
                            'Checkout Features',
                          ),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildCheckoutFeatureSwitch(
                          context: context,
                          theme: theme,
                          notifier: _enableCheckoutTipNotifier,
                          prefKey: shared.PreferencesKeys.enableCheckoutTip,
                          titleKey: shared.LocaleKeys.settingsCheckoutTipTitle,
                          titleFallback: 'Checkout Tip Box',
                          subtitleKey:
                              shared.LocaleKeys.settingsCheckoutTipSubtitle,
                          subtitleFallback: 'Show optional tip selector on the checkout screen',
                        ),
                        const SizedBox(height: 8),
                        _buildCheckoutFeatureSwitch(
                          context: context,
                          theme: theme,
                          notifier: _enableMultiTenderPaymentNotifier,
                          prefKey:
                              shared.PreferencesKeys.enableMultiTenderPayment,
                          titleKey: shared
                              .LocaleKeys
                              .settingsCheckoutMultiTenderTitle,
                          titleFallback: 'Pay Multiple Ways (Multi-Tender)',
                          subtitleKey: shared
                              .LocaleKeys
                              .settingsCheckoutMultiTenderSubtitle,
                          subtitleFallback: 'Allow paying one bill using multiple payment methods',
                        ),
                        const SizedBox(height: 8),
                        _buildCheckoutFeatureSwitch(
                          context: context,
                          theme: theme,
                          notifier: _enableSplitBillNotifier,
                          prefKey: shared.PreferencesKeys.enableSplitBill,
                          titleKey:
                              shared.LocaleKeys.settingsCheckoutSplitBillTitle,
                          titleFallback: 'Split Bill',
                          subtitleKey: shared
                              .LocaleKeys
                              .settingsCheckoutSplitBillSubtitle,
                          subtitleFallback: 'Allow splitting a bill evenly or by items across guests',
                        ),
                        const Divider(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            icon: const Icon(
                              Icons.settings_input_composite_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _tr(
                                context,
                                shared.LocaleKeys.settingsThermalPrintersBtn,
                                'Configure Thermal Printers (Receipt & KOT)',
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 20,
                              ),
                            ),
                            onPressed: () {
                              ThermalPrinterConfigDialog.show(context);
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            icon: const Icon(
                              Icons.receipt_long_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _tr(
                                context,
                                shared.LocaleKeys.settingsPreviewThermalSlipBtn,
                                'Preview Thermal Printer Slip (80mm/58mm)',
                              ),
                            ),
                            onPressed: () {
                              ThermalKitchenSlipWidget.showPreviewDialog(
                                context,
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.share_rounded, size: 18),
                            label: Text(
                              _tr(
                                context,
                                shared.LocaleKeys.settingsInvoiceShareBtn,
                                'Digital Receipt & Share Message (SMS / WhatsApp)',
                              ),
                            ),
                            onPressed: () async {
                              final saved = await InvoiceShareConfigDialog.show(
                                context,
                              );
                              if (saved == true && context.mounted) {
                                shared.SnackBarUtils.showSuccess(
                                  context,
                                  message: _tr(
                                    context,
                                    shared
                                        .LocaleKeys
                                        .settingsInvoiceShareSavedSuccess,
                                    'Share message template saved successfully!',
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            icon: const Icon(
                              Icons.wifi_tethering_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _tr(
                                context,
                                shared.LocaleKeys.settingsLocalP2pSyncBtn,
                                'Local Wi-Fi Multi-Device Sync (POS / Tablets)',
                              ),
                            ),
                            onPressed: () {
                              LocalP2pSyncConfigDialog.show(context);
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            icon: const Icon(
                              Icons.cloud_sync_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _tr(
                                context,
                                shared.LocaleKeys.settingsCloudSyncBtn,
                                'Cloud Synchronization & Auto-Sync Timer',
                              ),
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => BlocProvider.value(
                                    value: GetIt.I<SyncBloc>(),
                                    child: const SyncDashboardPage(),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.hub_outlined, size: 18),
                            label: Text(
                              _tr(
                                context,
                                shared.LocaleKeys.settingsBackendMcpBtn,
                                'Backend Sync & MCP Server',
                              ),
                            ),
                            onPressed: () {
                              BackendMcpConfigDialog.show(context);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Walk-In Waitlist Section
                Text(
                  _tr(
                    context,
                    shared.LocaleKeys.settingsWalkInWaitlistSection,
                    'Walk-In Waitlist',
                  ),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ValueListenableBuilder<bool>(
                    valueListenable: shared.LocalManager.instance
                        .listenableBool(
                          key: shared
                              .PreferencesKeys
                              .navigateToMenuOnWaitlistSeat,
                          defaultValue: true,
                        ),
                    builder: (context, navigateToMenu, _) {
                      final colorScheme = theme.colorScheme;
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          await shared.LocalManager.instance.setBoolValue(
                            key: shared
                                .PreferencesKeys
                                .navigateToMenuOnWaitlistSeat,
                            value: !navigateToMenu,
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.1,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.restaurant_menu_rounded,
                                  color: colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _tr(
                                        context,
                                        shared
                                            .LocaleKeys
                                            .settingsWalkInWaitlistSeatNavigateMenuLabel,
                                        'Open Table Menu on Seat Guests',
                                      ),
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.onSurface,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _tr(
                                        context,
                                        shared
                                            .LocaleKeys
                                            .settingsWalkInWaitlistSeatNavigateMenuSubtitle,
                                        'Navigate straight to the table menu selection screen after seating a waitlist guest',
                                      ),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Switch.adaptive(
                                value: navigateToMenu,
                                activeThumbColor: colorScheme.primary,
                                onChanged: (value) async {
                                  await shared.LocalManager.instance
                                      .setBoolValue(
                                        key: shared
                                            .PreferencesKeys
                                            .navigateToMenuOnWaitlistSeat,
                                        value: value,
                                      );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                // Language & Localization Section
                Text(
                  _tr(
                    context,
                    shared.LocaleKeys.settingsLanguageSection,
                    'Language & Localization',
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: FutureBuilder<List<shared.LanguageModel>>(
                      future: shared.LanguageModel.getSupportedLanguages(),
                      builder: (context, snapshot) {
                        final availableLanguages =
                            snapshot.data ??
                            shared.LanguageModel.getLanguages();

                        return BlocBuilder<shared.LocaleCubit, Locale>(
                          builder: (context, currentLocale) {
                            final selectedLanguage = availableLanguages
                                .firstWhere(
                                  (lang) =>
                                      lang.code == currentLocale.languageCode &&
                                      lang.countryCode ==
                                          currentLocale.countryCode,
                                  orElse: () => availableLanguages.firstWhere(
                                    (lang) =>
                                        lang.code == currentLocale.languageCode,
                                    orElse: () => availableLanguages.first,
                                  ),
                                );

                            return Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: theme.primaryColor.withValues(
                                      alpha: 0.1,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.language_rounded,
                                    color: theme.primaryColor,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _tr(
                                          context,
                                          shared
                                              .LocaleKeys
                                              .settingsAppLanguageLabel,
                                          'App Language',
                                        ),
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        selectedLanguage.name ?? 'English',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                DropdownButton<shared.LanguageModel>(
                                  value: selectedLanguage,
                                  menuMaxHeight: 400,
                                  underline: const SizedBox.shrink(),
                                  icon: const Icon(Icons.arrow_drop_down),
                                  items: availableLanguages.map((lang) {
                                    return DropdownMenuItem<
                                      shared.LanguageModel
                                    >(
                                      value: lang,
                                      child: Text(
                                        lang.name ?? lang.code ?? '',
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (newLang) {
                                    if (newLang != null) {
                                      context
                                          .read<shared.LocaleCubit>()
                                          .changeLocale(newLang);
                                    }
                                  },
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Currency Configuration Section
                const Text(
                  'Currency & Pricing',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),

                // Primary Currency Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: ValueListenableBuilder<String>(
                      valueListenable: _selectedCurrencySymbolNotifier,
                      builder: (context, selectedSymbol, child) {
                        final currenciesList = FiatCurrency.list
                            .where(
                              (fiat) =>
                                  fiat.symbol != null &&
                                  fiat.symbol!.isNotEmpty,
                            )
                            .toList();

                        FiatCurrency selectedFiat = currenciesList.firstWhere(
                          (fiat) =>
                              fiat.symbol == selectedSymbol ||
                              fiat.code == selectedSymbol,
                          orElse: () => FiatCurrency.list.firstWhere(
                            (f) => f.code == 'USD',
                          ),
                        );

                        final isDesktopWeb =
                            MediaQuery.of(context).size.width > 600;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: theme.primaryColor.withValues(
                                      alpha: 0.1,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.attach_money_rounded,
                                    color: theme.primaryColor,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Default Global Currency (Primary)',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${selectedFiat.name} (${selectedFiat.symbol ?? selectedFiat.code})',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: theme.primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: isDesktopWeb ? 500 : double.infinity,
                              ),
                              child: DropdownButtonFormField<FiatCurrency>(
                                initialValue: selectedFiat,
                                isExpanded: true,
                                menuMaxHeight: 350,
                                decoration: InputDecoration(
                                  labelText: 'Select Primary World Currency',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                ),
                                items: currenciesList.map((fiat) {
                                  return DropdownMenuItem<FiatCurrency>(
                                    value: fiat,
                                    child: Text(
                                      '${fiat.code} • ${fiat.name} (${fiat.symbol ?? ""})',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (newFiat) async {
                                  if (newFiat != null &&
                                      newFiat.symbol != null) {
                                    _selectedCurrencySymbolNotifier.value =
                                        newFiat.symbol!;
                                    final prefs =
                                        await SharedPreferences.getInstance();
                                    await prefs.setString(
                                      shared
                                          .PreferencesKeys
                                          .appCurrencySymbol
                                          .name,
                                      newFiat.symbol!,
                                    );
                                    core.CurrencyFormatter.updateSymbols(
                                      primary: newFiat.symbol!,
                                      secondary:
                                          _selectedSecondaryCurrencySymbolNotifier
                                              .value,
                                      enableSecondary:
                                          _enableSecondaryCurrencyNotifier
                                              .value,
                                    );
                                  }
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Secondary Viewing Currency Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ValueListenableBuilder<bool>(
                          valueListenable: _enableSecondaryCurrencyNotifier,
                          builder: (context, isEnabled, child) {
                            return SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                'Enable Secondary Viewing Currency',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: const Text(
                                'Display secondary currency alongside primary prices e.g. \$ 100.00 (€ 92.50)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                              value: isEnabled,
                              onChanged: (val) async {
                                _enableSecondaryCurrencyNotifier.value = val;
                                final prefs =
                                    await SharedPreferences.getInstance();
                                await prefs.setBool(
                                  shared
                                      .PreferencesKeys
                                      .enableSecondaryCurrency
                                      .name,
                                  val,
                                );
                                core.CurrencyFormatter.updateSymbols(
                                  primary:
                                      _selectedCurrencySymbolNotifier.value,
                                  secondary:
                                      _selectedSecondaryCurrencySymbolNotifier
                                          .value,
                                  enableSecondary: val,
                                );
                              },
                            );
                          },
                        ),
                        ValueListenableBuilder<bool>(
                          valueListenable: _enableSecondaryCurrencyNotifier,
                          builder: (context, isEnabled, child) {
                            if (!isEnabled) return const SizedBox.shrink();

                            return ValueListenableBuilder<String>(
                              valueListenable:
                                  _selectedSecondaryCurrencySymbolNotifier,
                              builder: (context, selectedSecSymbol, child) {
                                final currenciesList = FiatCurrency.list
                                    .where(
                                      (fiat) =>
                                          fiat.symbol != null &&
                                          fiat.symbol!.isNotEmpty,
                                    )
                                    .toList();

                                FiatCurrency selectedSecFiat = currenciesList
                                    .firstWhere(
                                      (fiat) =>
                                          fiat.symbol == selectedSecSymbol ||
                                          fiat.code == selectedSecSymbol,
                                      orElse: () => FiatCurrency.list
                                          .firstWhere((f) => f.code == 'EUR'),
                                    );

                                final isDesktopWeb =
                                    MediaQuery.of(context).size.width > 600;

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Divider(height: 20),
                                    Text(
                                      '${selectedSecFiat.name} (${selectedSecFiat.symbol ?? selectedSecFiat.code})',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: theme.primaryColor,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth: isDesktopWeb
                                            ? 500
                                            : double.infinity,
                                      ),
                                      child: DropdownButtonFormField<FiatCurrency>(
                                        initialValue: selectedSecFiat,
                                        isExpanded: true,
                                        menuMaxHeight: 350,
                                        decoration: InputDecoration(
                                          labelText:
                                              'Select Secondary World Currency',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                        ),
                                        items: currenciesList.map((fiat) {
                                          return DropdownMenuItem<FiatCurrency>(
                                            value: fiat,
                                            child: Text(
                                              '${fiat.code} • ${fiat.name} (${fiat.symbol ?? ""})',
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 14,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (newFiat) async {
                                          if (newFiat != null &&
                                              newFiat.symbol != null) {
                                            _selectedSecondaryCurrencySymbolNotifier
                                                    .value =
                                                newFiat.symbol!;
                                            final prefs =
                                                await SharedPreferences.getInstance();
                                            await prefs.setString(
                                              shared
                                                  .PreferencesKeys
                                                  .appSecondaryCurrencySymbol
                                                  .name,
                                              newFiat.symbol!,
                                            );
                                            core.CurrencyFormatter.updateSymbols(
                                              primary:
                                                  _selectedCurrencySymbolNotifier
                                                      .value,
                                              secondary: newFiat.symbol!,
                                              enableSecondary:
                                                  _enableSecondaryCurrencyNotifier
                                                      .value,
                                            );
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Currency Exchange Rates Navigation Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.currency_exchange_rounded,
                        color: theme.primaryColor,
                      ),
                    ),
                    title: const Text(
                      'Currency Exchange Rates',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: const Text(
                      'View live Fawaz Ahmed exchange rates, calculator & spread rates',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                    ),
                    onTap: () {
                      context.push(
                        core.AppRoutePath.currencyExchangeScreenRoute,
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                // Account & Security Section
                Text(
                  _tr(
                    context,
                    shared.LocaleKeys.settingsSecuritySection,
                    'Account & Security',
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),

                // Change Password Navigation Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.lock_reset_rounded,
                        color: theme.primaryColor,
                      ),
                    ),
                    title: Text(
                      _tr(
                        context,
                        shared.LocaleKeys.settingsChangePasswordLabel,
                        'Change Password',
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      _tr(
                        context,
                        shared.LocaleKeys.settingsChangePasswordSubtitle,
                        'Update your account security password',
                      ),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                    ),
                    onTap: () {
                      context.push(core.AppRoutePath.changePasswordRoute);
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // RBAC Users & Access Control Navigation Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.admin_panel_settings_outlined,
                        color: theme.primaryColor,
                      ),
                    ),
                    title: const Text(
                      'Users & Access Control',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: const Text(
                      'Create active logins, manage roles & review app permissions',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                    ),
                    onTap: () {
                      context.push(core.AppRoutePath.rbacManagementScreenRoute);
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // Cafe Profile & Branding Navigation Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: theme.primaryColor,
                      ),
                    ),
                    title: Text(
                      _tr(
                        context,
                        shared.LocaleKeys.settingsBusinessProfileBtn,
                        'Cafe Profile & Branding',
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      _tr(
                        context,
                        shared.LocaleKeys.settingsBusinessProfileDesc,
                        'Manage cafe name, logo, contact details, Google Maps location, and receipt notes',
                      ),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                    ),
                    onTap: () {
                      context.push(
                        core.AppRoutePath.businessProfileScreenRoute,
                      );
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // Developer & Contributors Navigation Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary.withValues(
                          alpha: 0.1,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.code_rounded,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                    title: Text(
                      _tr(
                        context,
                        shared.LocaleKeys.settingsDeveloperBtn,
                        'Developer & Contributors',
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      _tr(
                        context,
                        shared.LocaleKeys.settingsDeveloperDesc,
                        'Meet the creators, explore open-source contributions, repositories, and licenses',
                      ),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                    ),
                    onTap: () {
                      context.push(core.AppRoutePath.developerScreenRoute);
                    },
                  ),
                ),

                const SizedBox(height: 20),

                // Database Management Section
                Text(
                  _tr(
                    context,
                    shared.LocaleKeys.settingsDatabaseSection,
                    'Database Management',
                  ),
                  style:
                      theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurfaceVariant,
                      ) ??
                      TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 8),

                // Backup Database Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.backup_rounded,
                        color: theme.primaryColor,
                      ),
                    ),
                    title: Text(
                      _tr(
                        context,
                        shared.LocaleKeys.settingsDatabaseBackupLabel,
                        'Backup Database',
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      _tr(
                        context,
                        shared.LocaleKeys.settingsDatabaseBackupSubtitle,
                        'Create an offline backup file of the SQLite database',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                    ),
                    onTap: () => DatabaseBackupHelper.showBackupDialog(context),
                  ),
                ),
                const SizedBox(height: 8),

                // Restore Database Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.settings_backup_restore_rounded,
                        color: theme.primaryColor,
                      ),
                    ),
                    title: Text(
                      _tr(
                        context,
                        shared.LocaleKeys.settingsDatabaseRestoreLabel,
                        'Restore Database',
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      _tr(
                        context,
                        shared.LocaleKeys.settingsDatabaseRestoreSubtitle,
                        'Restore local application data from a previous database backup',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                    ),
                    onTap: () =>
                        DatabaseBackupHelper.showRestoreOptionsDialog(context),
                  ),
                ),

                const SizedBox(height: 20),

                // Demo & Testing Section
                Text(
                  _tr(
                    context,
                    shared.LocaleKeys.settingsDemoTestingSection,
                    'Demo & Testing',
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<bool>(
                  valueListenable: _isLoadingNotifier,
                  builder: (context, isLoading, child) {
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: isLoading
                            ? null
                            : () {
                                _showFakeDataBottomSheet(context: context);
                              },
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.amber.withValues(
                                        alpha: 0.15,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.data_array_rounded,
                                      color: Colors.amber,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _tr(
                                            context,
                                            shared
                                                .LocaleKeys
                                                .settingsFakeDataModeLabel,
                                            'Fake / Sample Data Mode',
                                          ),
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _tr(
                                            context,
                                            shared
                                                .LocaleKeys
                                                .settingsFakeDataModeSubtitle,
                                            'Generates 2,250+ realistic records spanning 1.5 years back across Customers, Orders, Staff, Inventory, Purchases, Reservations, & Expenditures.',
                                            params: const {
                                              'count': '2,250',
                                              'years': '1.5',
                                            },
                                          ),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isLoading)
                                    const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  else
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.tune_rounded,
                                            size: 20,
                                          ),
                                          tooltip:
                                              'Select Tables for Fake Data',
                                          onPressed: isLoading
                                              ? null
                                              : () => _showSelectTablesDialog(
                                                  context,
                                                ),
                                        ),
                                        ValueListenableBuilder<bool>(
                                          valueListenable:
                                              _isFakeDataEnabledNotifier,
                                          builder: (context, isEnabled, child) {
                                            return Switch.adaptive(
                                              value: isEnabled,
                                              activeThumbColor: Colors.amber,
                                              onChanged: isLoading
                                                  ? null
                                                  : _onToggleFakeData,
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ValueListenableBuilder<String>(
                                valueListenable: _statusMessageNotifier,
                                builder: (context, statusMsg, child) {
                                  if (statusMsg.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.primaryColor.withValues(
                                        alpha: 0.08,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      statusMsg,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: theme.primaryColor,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 16),

                // Live Progress Banner (during fake data generation/removal)
                ValueListenableBuilder<bool>(
                  valueListenable: _isLoadingNotifier,
                  builder: (context, isLoading, child) {
                    if (!isLoading) return const SizedBox.shrink();
                    return ValueListenableBuilder<int>(
                      valueListenable: _currentStepNotifier,
                      builder: (context, currentStep, child) {
                        return ValueListenableBuilder<int>(
                          valueListenable: _totalStepsNotifier,
                          builder: (context, totalSteps, child) {
                            return ValueListenableBuilder<String>(
                              valueListenable: _currentStepDescNotifier,
                              builder: (context, stepDesc, child) {
                                final double progress = totalSteps > 0
                                    ? (currentStep / totalSteps).clamp(0.0, 1.0)
                                    : 0.0;
                                final int percentage = (progress * 100).round();

                                return Card(
                                  color: Colors.amber.shade50,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: Colors.amber.shade300,
                                      width: 1,
                                    ),
                                  ),
                                  margin: const EdgeInsets.only(bottom: 16),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                const SizedBox(
                                                  width: 14,
                                                  height: 14,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: Colors.amber,
                                                      ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  'Processing ($currentStep / $totalSteps)',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color:
                                                        Colors.amber.shade900,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Text(
                                              '$percentage%',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.amber.shade900,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          child: LinearProgressIndicator(
                                            value: progress,
                                            backgroundColor:
                                                Colors.amber.shade100,
                                            color: Colors.amber.shade700,
                                            minHeight: 6,
                                          ),
                                        ),
                                        if (stepDesc.isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            stepDesc,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.amber.shade900,
                                              fontStyle: FontStyle.italic,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        );
                      },
                    );
                  },
                ),

                // Quick Setup Section: Tables, Categories, Subcategories, Menu Items & Combos
                ValueListenableBuilder<bool>(
                  valueListenable: _isLoadingNotifier,
                  builder: (context, isLoading, child) {
                    final stageKeys = [
                      'table_info',
                      'categories',
                      'subcategories',
                      'menu_items',
                      'combos',
                    ];
                    return ValueListenableBuilder<Set<String>>(
                      valueListenable: _completedStageKeysNotifier,
                      builder: (context, completedStageKeys, child) {
                        final bool isMenuSetupActive = stageKeys.every(
                          (k) => completedStageKeys.contains(k),
                        );
                        return Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isMenuSetupActive
                                  ? Colors.green.shade300
                                  : theme.colorScheme.primary.withValues(
                                      alpha: 0.3,
                                    ),
                              width: 1.5,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary
                                            .withValues(alpha: 0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.restaurant_menu_rounded,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Menu & Tables Setup (Fast Populate)',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color:
                                                  theme.colorScheme.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Populates Dining Tables, Menu Categories, Subcategories, 28 Menu Items, and 6 Curated Combos with 12-20% discounts.',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: theme.colorScheme.onSurface
                                                  .withValues(alpha: 0.7),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Switch.adaptive(
                                      value: isMenuSetupActive,
                                      activeThumbColor: Colors.green,
                                      onChanged: isLoading
                                          ? null
                                          : (val) {
                                              _onToggleDataset(
                                                stageKeys,
                                                val,
                                                datasetName:
                                                    'Tables, Menu & Combos',
                                              );
                                            },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    _buildFeaturePill(
                                      context,
                                      icon: Icons.table_restaurant_outlined,
                                      label: '12 Dining Tables',
                                      isActive: completedStageKeys.contains(
                                        'table_info',
                                      ),
                                    ),
                                    _buildFeaturePill(
                                      context,
                                      icon: Icons.category_outlined,
                                      label: '7 Categories',
                                      isActive: completedStageKeys.contains(
                                        'categories',
                                      ),
                                    ),
                                    _buildFeaturePill(
                                      context,
                                      icon: Icons.folder_open_outlined,
                                      label: '21 Subcategories',
                                      isActive: completedStageKeys.contains(
                                        'subcategories',
                                      ),
                                    ),
                                    _buildFeaturePill(
                                      context,
                                      icon: Icons.fastfood_outlined,
                                      label: '28 Menu Items',
                                      isActive: completedStageKeys.contains(
                                        'menu_items',
                                      ),
                                    ),
                                    _buildFeaturePill(
                                      context,
                                      icon: Icons.local_offer_outlined,
                                      label: '6 Combos (12-20% OFF)',
                                      isActive: completedStageKeys.contains(
                                        'combos',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),

                const SizedBox(height: 16),

                // Included Sample Data Sets Header
                Text(
                  _tr(
                    context,
                    shared.LocaleKeys.settingsIncludedDataSetsTitle,
                    'Included Sample Data Sets:',
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),

                _buildDataSetTile(
                  icon: Icons.people_alt_outlined,
                  stageKeys: ['customers'],
                  title: 'Customers Table',
                  subtitle: _tr(
                    context,
                    shared.LocaleKeys.settingsCustomersSetSubtitle,
                    '120+ Fake Customers with names & phone numbers',
                    params: const {'count': '120'},
                  ),
                ),
                _buildDataSetTile(
                  icon: Icons.badge_outlined,
                  stageKeys: ['employees'],
                  title: 'Employees / Staff Table',
                  subtitle: _tr(
                    context,
                    shared.LocaleKeys.settingsStaffSetSubtitle,
                    '20 Employees, 300+ Attendance & 60+ Leave records',
                    params: const {
                      'employees': '20',
                      'attendance': '300',
                      'leaves': '60',
                    },
                  ),
                ),
                _buildDataSetTile(
                  icon: Icons.co_present_outlined,
                  stageKeys: ['attendance'],
                  title: 'Staff Attendance Table',
                  subtitle:
                      'Daily check-in / check-out logs and working durations',
                ),
                _buildDataSetTile(
                  icon: Icons.event_busy_outlined,
                  stageKeys: ['leaves'],
                  title: 'Staff Leaves Table',
                  subtitle:
                      '200+ Full-Day & Half-Day leave requests with reasons',
                ),
                _buildDataSetTile(
                  icon: Icons.table_restaurant_outlined,
                  stageKeys: ['table_info'],
                  title: 'Dining Tables Table',
                  subtitle:
                      '12 Dining Tables with chair capacities & color themes',
                ),
                _buildDataSetTile(
                  icon: Icons.category_outlined,
                  stageKeys: ['categories'],
                  title: 'Menu Categories Table',
                  subtitle: '7 Main Menu Categories (Beverages, Main Course, Desserts, etc.)',
                ),
                _buildDataSetTile(
                  icon: Icons.folder_open_outlined,
                  stageKeys: ['subcategories'],
                  title: 'Menu Subcategories Table',
                  subtitle: '21 Menu Subcategories linked to main categories',
                ),
                _buildDataSetTile(
                  icon: Icons.restaurant_menu_outlined,
                  stageKeys: ['menu_items'],
                  title: 'Menu Items & Variations Table',
                  subtitle: '28 Menu Items with Portion Variations & Customer Reviews',
                ),
                _buildDataSetTile(
                  icon: Icons.block_outlined,
                  stageKeys: ['sold_out_board'],
                  title: _tr(
                    context,
                    shared.LocaleKeys.settingsSoldOutBoardSetTitle,
                    "Sold-Out Board (86'd Items)",
                  ),
                  subtitle: _tr(
                    context,
                    shared.LocaleKeys.settingsSoldOutBoardSetSubtitle,
                    'Curated sold-out dishes & individual variations for daily stock testing',
                  ),
                ),
                _buildDataSetTile(
                  icon: Icons.local_offer_outlined,
                  stageKeys: ['combos'],
                  title: 'Combos & Promotions Table',
                  subtitle: '6 Curated Value & Signature Combos with 12-20% discounts',
                ),
                _buildDataSetTile(
                  icon: Icons.menu_book_outlined,
                  stageKeys: ['recipes'],
                  title: 'Recipes Table',
                  subtitle: '8 Gourmet Cafe Recipes with prep time, ingredients & instructions',
                ),
                _buildDataSetTile(
                  icon: Icons.inventory_2_outlined,
                  stageKeys: ['inventory'],
                  title: 'Inventory Raw Stock Table',
                  subtitle: _tr(
                    context,
                    shared.LocaleKeys.settingsInventorySetSubtitle,
                    '20 Inventory Items & 150+ Purchase records',
                    params: const {'items': '20', 'purchases': '150'},
                  ),
                ),
                _buildDataSetTile(
                  icon: Icons.shopping_cart_outlined,
                  stageKeys: ['purchases'],
                  title: 'Stock Purchases Table',
                  subtitle:
                      '100+ Stock Purchase Receipts & supplier cost records',
                ),
                _buildDataSetTile(
                  icon: Icons.fact_check_outlined,
                  stageKeys: ['waste_and_shelf'],
                  title: _tr(
                    context,
                    shared.LocaleKeys.settingsWasteAndShelfSetTitle,
                    'Waste Logs & Shelf Counts',
                  ),
                  subtitle: _tr(
                    context,
                    shared.LocaleKeys.settingsWasteAndShelfSetSubtitle,
                    '40+ Food waste entries & end-of-day physical shelf count sessions',
                  ),
                ),
                _buildDataSetTile(
                  icon: Icons.event_seat_outlined,
                  stageKeys: ['reservations'],
                  title: 'Table Reservations Table',
                  subtitle: _tr(
                    context,
                    shared.LocaleKeys.settingsReservationsSetSubtitle,
                    '80+ Booked Table Reservations',
                    params: const {'count': '80'},
                  ),
                ),
                _buildDataSetTile(
                  icon: Icons.groups_outlined,
                  stageKeys: ['walk_in_waitlist'],
                  title: _tr(
                    context,
                    shared.LocaleKeys.settingsWalkInWaitlistSetTitle,
                    'Walk-In Guest Waitlist',
                  ),
                  subtitle: _tr(
                    context,
                    shared.LocaleKeys.settingsWalkInWaitlistSetSubtitle,
                    '24 Walk-in parties (active queue, seated tables, cancelled & no-show)',
                  ),
                ),
                _buildDataSetTile(
                  icon: Icons.receipt_long_outlined,
                  stageKeys: ['orders'],
                  title: 'Orders & Kitchen Items Table',
                  subtitle: _tr(
                    context,
                    shared.LocaleKeys.settingsOrdersSetSubtitle,
                    '250+ Orders & Invoices (1.5 Years history)',
                    params: const {'orders': '250', 'years': '1.5'},
                  ),
                ),
                _buildDataSetTile(
                  icon: Icons.point_of_sale_outlined,
                  stageKeys: ['invoices'],
                  title: 'Invoices & Payments Table',
                  subtitle: '100+ Invoices with 5% GST calculation & Payment Transactions',
                ),
                _buildDataSetTile(
                  icon: Icons.history_edu_outlined,
                  stageKeys: ['void_refund_logs'],
                  title: _tr(
                    context,
                    shared.LocaleKeys.settingsVoidRefundLogsSetTitle,
                    'Void & Refund Audit Logs',
                  ),
                  subtitle: _tr(
                    context,
                    shared.LocaleKeys.settingsVoidRefundLogsSetSubtitle,
                    '32 Item voids, order cancels, bill edits, voided bills & refunds',
                  ),
                ),
                _buildDataSetTile(
                  icon: Icons.account_balance_wallet_outlined,
                  stageKeys: ['expenditures'],
                  title: _tr(
                    context,
                    shared.LocaleKeys.settingsExpendituresSetTitle,
                    'Expenditures & Cash Flow Table',
                  ),
                  subtitle: _tr(
                    context,
                    shared.LocaleKeys.settingsExpendituresSetSubtitle,
                    '450+ Cash Flow records (25+ today, dense multi-date history, salaries, lease, supplies)',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturePill(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool isActive,
  }) {
    final theme = Theme.of(context);
    final activeBg = Colors.green.withValues(alpha: 0.12);
    final inactiveBg = theme.colorScheme.onSurface.withValues(alpha: 0.06);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isActive ? activeBg : inactiveBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive
              ? Colors.green.shade400
              : theme.colorScheme.onSurface.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isActive ? Icons.check_circle_rounded : icon,
            size: 14,
            color: isActive
                ? Colors.green.shade700
                : theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              color: isActive
                  ? Colors.green.shade800
                  : theme.colorScheme.onSurface.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataSetTile({
    required IconData icon,
    required List<String> stageKeys,
    required String title,
    required String subtitle,
  }) {
    return ValueListenableBuilder<String?>(
      valueListenable: _activeStageKeyNotifier,
      builder: (context, activeStageKey, child) {
        return ValueListenableBuilder<Set<String>>(
          valueListenable: _completedStageKeysNotifier,
          builder: (context, completedStageKeys, child) {
            return ValueListenableBuilder<bool>(
              valueListenable: _isLoadingNotifier,
              builder: (context, isLoading, child) {
                final bool isInProgress = stageKeys.any(
                  (key) => key == activeStageKey,
                );
                final bool isDone = stageKeys.every(
                  (key) => completedStageKeys.contains(key),
                );

                Widget trailingWidget;
                if (isInProgress) {
                  trailingWidget = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: const Text(
                          'In Progress',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                    ],
                  );
                } else if (isDone) {
                  trailingWidget = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.green,
                        size: 20,
                      ),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: const Text(
                          'Done',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ),
                    ],
                  );
                } else if (isLoading) {
                  trailingWidget = Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: const Text(
                      'Pending',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                  );
                } else {
                  trailingWidget = const SizedBox.shrink();
                }

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  elevation: 0.5,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: isInProgress
                          ? Colors.blue.shade300
                          : (isDone
                                ? Colors.green.shade200
                                : Colors.grey.shade300),
                      width: 1,
                    ),
                  ),
                  child: Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      leading: Icon(
                        icon,
                        color: isDone
                            ? Colors.green
                            : (isInProgress ? Colors.blue : Colors.blueAccent),
                      ),
                      title: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        subtitle,
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          trailingWidget,
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                            ),
                            tooltip: _tr(
                              context,
                              shared.LocaleKeys.showDialogTooltip,
                              'Show Dialog',
                            ),

                            onPressed: () {
                              _showFakeDataDialog(
                                context: context,
                                selectedTitle: title,
                                selectedSubtitle: subtitle,
                                selectedIcon: icon,
                                stageKeys: stageKeys,
                              );
                            },
                          ),
                        ],
                      ),
                      childrenPadding: const EdgeInsets.all(16),
                      children: [
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        Text(
                          _getDatasetOverviewText(context, stageKeys),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isDone
                                      ? Icons.check_circle_outline_rounded
                                      : Icons.info_outline_rounded,
                                  size: 18,
                                  color: isDone
                                      ? Colors.green
                                      : Colors.amber.shade900,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isDone
                                      ? 'Dataset Active'
                                      : 'Dataset Inactive',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: isDone
                                        ? Colors.green.shade800
                                        : Colors.amber.shade900,
                                  ),
                                ),
                              ],
                            ),
                            Switch.adaptive(
                              value: isDone,
                              activeThumbColor: Colors.green,
                              onChanged: isLoading
                                  ? null
                                  : (val) {
                                      _onToggleDataset(
                                        stageKeys,
                                        val,
                                        datasetName: title,
                                      );
                                    },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  String _getDatasetOverviewText(BuildContext context, List<String> stageKeys) {
    final key = stageKeys.first;
    switch (key) {
      case 'customers':
        return 'Generates 250+ fake customers with names, Indian phone numbers (+91), ISO codes, and registration timestamps.';
      case 'employees':
        return 'Generates 100 staff profiles (Managers, Head Chefs, Baristas, Waiters, Cashiers) with contact & salary details.';
      case 'attendance':
        return 'Generates daily attendance logs (Full-Day, Half-Day, Absent) for staff members.';
      case 'leaves':
        return 'Generates 200+ Full-Day & Half-Day staff leave applications with status & leave reasons.';
      case 'table_info':
        return 'Generates 12 Dining Tables with chair numbers and color coding.';
      case 'categories':
        return 'Generates 7 main Menu Categories (Beverages, Main Course, Desserts, Starters, Snacks, Bakery, Breakfast).';
      case 'subcategories':
        return 'Generates 21 Menu Subcategories linked to categories.';
      case 'menu_items':
        return 'Generates 28 Menu Items with Small/Medium/Large Portion Variations & Customer Reviews.';
      case 'sold_out_board':
        return _tr(
          context,
          shared.LocaleKeys.settingsSoldOutBoardSetOverview,
          'Marks curated menu items (aligned with out-of-stock Biscoff & Caramel stock) and partial drink/snack variations as sold out today.',
        );
      case 'combos':
        return 'Generates 6 Curated Value and Signature Combos with bundle items and 12-20% discounts.';
      case 'recipes':
        return 'Generates 8 Gourmet Cafe Recipes with preparation & cooking times, ingredients, and instructions.';
      case 'inventory':
        return 'Generates 10 Kitchen Raw Stock Items (Espresso Beans, Milk, Flour, Sugar, Cheese) with current stock levels.';
      case 'purchases':
        return 'Generates 100+ Stock Purchase logs with quantities and purchase prices.';
      case 'waste_and_shelf':
        return _tr(
          context,
          shared.LocaleKeys.settingsWasteAndShelfSetOverview,
          'Generates canonical food waste logs across all waste reasons and batched physical shelf count audits across the past 28 days.',
        );
      case 'reservations':
        return 'Generates 215 Table Reservations: 15 Current records for Today and 200 Upcoming records spanning the next day to 2 weeks ahead.';
      case 'walk_in_waitlist':
        return _tr(
          context,
          shared.LocaleKeys.settingsWalkInWaitlistSetOverview,
          'Generates 8 active waiting walk-in parties (including >20 min wait alerts), 10 seated guests linked to dining tables, and 6 cancelled/no-show history records.',
        );
      case 'orders':
        return 'Generates 150+ Customer Orders with Order Items, status, and order type (Dine-In, Takeaway).';
      case 'invoices':
        return 'Generates 100+ Invoices with 5% GST tax calculation, item breakdowns, and Payment Transactions.';
      case 'void_refund_logs':
        return _tr(
          context,
          shared.LocaleKeys.settingsVoidRefundLogsSetOverview,
          'Generates 32 audit entries across item voids, cancelled orders, edited invoices, voided bills, and refunds linked to staff & recent transactions.',
        );
      case 'expenditures':
        return 'Generates 450+ realistic cash flow records with big data for single day (25+ transactions/day) and multi-record date clusters across recent days, weeks, and 1.5 years.';
      default:
        return 'Generates realistic demo records for this database table.';
    }
  }

  void _showFakeDataDialog({
    required BuildContext context,
    String? selectedTitle,
    String? selectedSubtitle,
    IconData? selectedIcon,
    List<String>? stageKeys,
  }) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(context);
        final isSpecificDataset = stageKeys != null && stageKeys.isNotEmpty;

        return ValueListenableBuilder<Set<String>>(
          valueListenable: _completedStageKeysNotifier,
          builder: (context, completedKeys, child) {
            return ValueListenableBuilder<bool>(
              valueListenable: _isFakeDataEnabledNotifier,
              builder: (context, isGlobalEnabled, child) {
                return ValueListenableBuilder<bool>(
                  valueListenable: _isLoadingNotifier,
                  builder: (context, isLoading, child) {
                    final bool isActive = isSpecificDataset
                        ? completedKeys.contains(stageKeys.first)
                        : (isGlobalEnabled || completedKeys.isNotEmpty);

                    final titleText =
                        selectedTitle ??
                        _tr(
                          context,
                          shared.LocaleKeys.settingsFakeDataModeLabel,
                          'Fake / Sample Data Mode',
                        );

                    return AlertDialog(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      title: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              selectedIcon ?? Icons.data_array_rounded,
                              color: Colors.amber.shade800,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  titleText,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isActive
                                      ? _tr(
                                          context,
                                          shared.LocaleKeys.dialogStatusActive,
                                          'Status: Active',
                                        )
                                      : _tr(
                                          context,
                                          shared
                                              .LocaleKeys
                                              .dialogStatusInactive,
                                          'Status: Inactive',
                                        ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isActive
                                        ? Colors.green.shade800
                                        : Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      content: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedSubtitle ?? 'Generates 2,250+ realistic demo records spanning 1.5 years back across all cafe modules including cash flow & expenditures.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(height: 14),

                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? Colors.green.shade50
                                    : Colors.amber.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isActive
                                      ? Colors.green.shade300
                                      : Colors.amber.shade300,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isActive
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.info_outline_rounded,
                                    color: isActive
                                        ? Colors.green.shade800
                                        : Colors.amber.shade900,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      isActive
                                          ? _tr(
                                              context,
                                              shared
                                                  .LocaleKeys
                                                  .dialogDemoDataActive,
                                              'Demo data active in database',
                                            )
                                          : _tr(
                                              context,
                                              shared
                                                  .LocaleKeys
                                                  .dialogToggleSwitchToEnable,
                                              'Toggle switch to enable data',
                                            ),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isActive
                                            ? Colors.green.shade900
                                            : Colors.amber.shade900,
                                      ),
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: isActive,
                                    activeThumbColor: Colors.green,
                                    onChanged: isLoading
                                        ? null
                                        : (val) {
                                            if (isSpecificDataset) {
                                              _onToggleDataset(
                                                stageKeys,
                                                val,
                                                datasetName: selectedTitle,
                                              );
                                            } else {
                                              _onToggleFakeData(val);
                                            }
                                          },
                                  ),
                                ],
                              ),
                            ),

                            if (isLoading) ...[
                              const SizedBox(height: 14),
                              ValueListenableBuilder<int>(
                                valueListenable: _currentStepNotifier,
                                builder: (context, currentStep, child) {
                                  return ValueListenableBuilder<int>(
                                    valueListenable: _totalStepsNotifier,
                                    builder: (context, totalSteps, child) {
                                      return ValueListenableBuilder<String>(
                                        valueListenable:
                                            _currentStepDescNotifier,
                                        builder: (context, stepDesc, child) {
                                          final double progress = totalSteps > 0
                                              ? (currentStep / totalSteps)
                                                    .clamp(0.0, 1.0)
                                              : 0.0;
                                          final int percentage =
                                              (progress * 100).round();

                                          return Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Text(
                                                    'Progress ($currentStep/$totalSteps)',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color:
                                                          Colors.blue.shade900,
                                                    ),
                                                  ),
                                                  Text(
                                                    '$percentage%',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color:
                                                          Colors.blue.shade900,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              LinearProgressIndicator(
                                                value: progress,
                                                backgroundColor:
                                                    Colors.blue.shade100,
                                                color: Colors.blue.shade700,
                                              ),
                                              if (stepDesc.isNotEmpty) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  stepDesc,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.blue.shade900,
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      actions: [
                        if (!isSpecificDataset)
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: isLoading
                                ? null
                                : () {
                                    Navigator.pop(dialogContext);
                                    _showSelectTablesDialog(context);
                                  },
                            icon: const Icon(Icons.tune_rounded, size: 16),
                            label: const Text('Select Tables'),
                          ),
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: Text(
                            _tr(
                              context,
                              shared.LocaleKeys.commonClose,
                              'Close',
                            ),
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isActive
                                ? Colors.red.shade600
                                : theme.primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: isLoading
                              ? null
                              : () {
                                  if (isSpecificDataset) {
                                    _onToggleDataset(
                                      stageKeys,
                                      !isActive,
                                      datasetName: selectedTitle,
                                    );
                                  } else {
                                    _onToggleFakeData(!isActive);
                                  }
                                },
                          icon: Icon(
                            isActive ? Icons.delete_outline : Icons.add_rounded,
                            size: 18,
                          ),
                          label: Text(
                            isActive
                                ? _tr(
                                    context,
                                    shared.LocaleKeys.removeDataButton,
                                    'Remove Data',
                                  )
                                : _tr(
                                    context,
                                    shared.LocaleKeys.populateDataButton,
                                    'Populate Data',
                                  ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  void _showFakeDataBottomSheet({
    required BuildContext context,
    String? selectedTitle,
    String? selectedSubtitle,
    IconData? selectedIcon,
    List<String>? stageKeys,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final theme = Theme.of(context);
        final isSpecificDataset = stageKeys != null && stageKeys.isNotEmpty;

        return Container(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          padding: EdgeInsets.only(
            top: 16,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(sheetContext).padding.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      selectedIcon ?? Icons.data_array_rounded,
                      color: Colors.amber.shade800,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedTitle ??
                              _tr(
                                context,
                                shared.LocaleKeys.settingsFakeDataModeLabel,
                                'Fake / Sample Data Mode',
                              ),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          selectedSubtitle ??
                              _tr(
                                context,
                                shared.LocaleKeys.settingsFakeDataModeSubtitle,
                                'Generates realistic demo records spanning 1.5 years back across all cafe modules.',
                                params: const {
                                  'count': '2,250',
                                  'years': '1.5',
                                },
                              ),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(sheetContext),
                  ),
                ],
              ),
              const Divider(height: 24),
              ValueListenableBuilder<Set<String>>(
                valueListenable: _completedStageKeysNotifier,
                builder: (context, completedKeys, child) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: _isFakeDataEnabledNotifier,
                    builder: (context, isGlobalEnabled, child) {
                      final bool isActive = isSpecificDataset
                          ? completedKeys.contains(stageKeys.first)
                          : (isGlobalEnabled || completedKeys.isNotEmpty);

                      final titleText = isSpecificDataset
                          ? (isActive
                                ? '${selectedTitle ?? 'Dataset'} Active'
                                : '${selectedTitle ?? 'Dataset'} Inactive')
                          : (isActive
                                ? 'All Sample Data Active'
                                : 'All Sample Data Inactive');

                      final subText = isSpecificDataset
                          ? (isActive
                                ? 'Fake records for ${selectedTitle ?? 'dataset'} are active in database.'
                                : 'Toggle switch ON to generate fake records for ${selectedTitle ?? 'dataset'}.')
                          : (isActive
                                ? '2,250+ realistic demo records active across all modules.'
                                : 'Toggle switch ON to generate 2,250+ demo records.');

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.green.shade50
                              : Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isActive
                                ? Colors.green.shade300
                                : Colors.amber.shade300,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isActive
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.info_outline_rounded,
                              color: isActive
                                  ? Colors.green.shade800
                                  : Colors.amber.shade900,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    titleText,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: isActive
                                          ? Colors.green.shade900
                                          : Colors.amber.shade900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    subText,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isActive
                                          ? Colors.green.shade800
                                          : Colors.amber.shade900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ValueListenableBuilder<bool>(
                              valueListenable: _isLoadingNotifier,
                              builder: (context, isLoading, child) {
                                if (isLoading) {
                                  return const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.amber,
                                    ),
                                  );
                                }
                                return Switch.adaptive(
                                  value: isActive,
                                  activeThumbColor: Colors.green,
                                  onChanged: (val) {
                                    if (isSpecificDataset) {
                                      _onToggleDataset(
                                        stageKeys,
                                        val,
                                        datasetName: selectedTitle,
                                      );
                                    } else {
                                      _onToggleFakeData(val);
                                    }
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<bool>(
                valueListenable: _isLoadingNotifier,
                builder: (context, isLoading, child) {
                  if (!isLoading) return const SizedBox.shrink();
                  return ValueListenableBuilder<int>(
                    valueListenable: _currentStepNotifier,
                    builder: (context, currentStep, child) {
                      return ValueListenableBuilder<int>(
                        valueListenable: _totalStepsNotifier,
                        builder: (context, totalSteps, child) {
                          return ValueListenableBuilder<String>(
                            valueListenable: _currentStepDescNotifier,
                            builder: (context, stepDesc, child) {
                              final double progress = totalSteps > 0
                                  ? (currentStep / totalSteps).clamp(0.0, 1.0)
                                  : 0.0;
                              final int percentage = (progress * 100).round();

                              return Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.blue.shade200,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Processing Stage ($currentStep / $totalSteps)',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue.shade900,
                                          ),
                                        ),
                                        Text(
                                          '$percentage%',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue.shade900,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        backgroundColor: Colors.blue.shade100,
                                        color: Colors.blue.shade700,
                                        minHeight: 6,
                                      ),
                                    ),
                                    if (stepDesc.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        stepDesc,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.blue.shade900,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
              const Text(
                'Dataset Overview:',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const _DatasetDetailRow(
                icon: Icons.people_outline,
                label: '200 Customers with full profiles and phones',
              ),
              const _DatasetDetailRow(
                icon: Icons.badge_outlined,
                label: '200 Staff members, 600 Attendance logs & 300 Leaves',
              ),
              const _DatasetDetailRow(
                icon: Icons.receipt_long_outlined,
                label: '250 Orders & Invoices with itemized sales breakdown',
              ),
              const _DatasetDetailRow(
                icon: Icons.kitchen_outlined,
                label: '20 Active live kitchen orders ready for testing',
              ),
              const _DatasetDetailRow(
                icon: Icons.inventory_2_outlined,
                label: '20 Inventory items & 150 Stock purchase logs',
              ),
              const _DatasetDetailRow(
                icon: Icons.event_seat_outlined,
                label: '80 Booked Table reservations & 12 Dining tables',
              ),
              const _DatasetDetailRow(
                icon: Icons.account_balance_wallet_outlined,
                label: '450+ Cash Flow records (income, expenses, salaries, lease, supplies)',
              ),
              _DatasetDetailRow(
                icon: Icons.auto_awesome_outlined,
                label: _tr(
                  context,
                  shared.LocaleKeys.settingsOperationalFeaturesSetOverview,
                  "Sold-Out Board (86'd), Waste & Shelf Counts, Walk-In Waitlist, Void/Refund Logs & Split Bills",
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => Navigator.pop(sheetContext),
                      child: Text(
                        context.tr(
                              shared.LocaleKeys.commonClose,
                              track: shared.TrackConstants.commonTrack,
                            ) ??
                            'Close',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ValueListenableBuilder<Set<String>>(
                      valueListenable: _completedStageKeysNotifier,
                      builder: (context, completedKeys, child) {
                        return ValueListenableBuilder<bool>(
                          valueListenable: _isFakeDataEnabledNotifier,
                          builder: (context, isGlobalEnabled, child) {
                            return ValueListenableBuilder<bool>(
                              valueListenable: _isLoadingNotifier,
                              builder: (context, isLoading, child) {
                                final bool isActive = isSpecificDataset
                                    ? completedKeys.contains(stageKeys.first)
                                    : (isGlobalEnabled ||
                                          completedKeys.isNotEmpty);

                                return ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isActive
                                        ? Colors.red.shade600
                                        : theme.primaryColor,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  onPressed: isLoading
                                      ? null
                                      : () {
                                          if (isSpecificDataset) {
                                            _onToggleDataset(
                                              stageKeys,
                                              !isActive,
                                              datasetName: selectedTitle,
                                            );
                                          } else {
                                            _onToggleFakeData(!isActive);
                                          }
                                        },
                                  icon: Icon(
                                    isActive
                                        ? Icons.delete_outline
                                        : Icons.add_rounded,
                                  ),
                                  label: Text(
                                    isActive
                                        ? _tr(
                                            context,
                                            shared.LocaleKeys.removeDataButton,
                                            'Remove Data',
                                          )
                                        : _tr(
                                            context,
                                            shared
                                                .LocaleKeys
                                                .populateDataButton,
                                            'Populate Data',
                                          ),
                                  ),
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
              if (!isSpecificDataset) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _showSelectTablesDialog(context);
                    },
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text(
                      'Select Specific Tables for Fake Data',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DatasetDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _DatasetDetailRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableSelectionItem {
  final String key;
  final String title;
  final String subtitle;
  final IconData icon;
  bool enabled;

  _TableSelectionItem({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    bool initialEnabled = true,
  }) : enabled = initialEnabled;
}
