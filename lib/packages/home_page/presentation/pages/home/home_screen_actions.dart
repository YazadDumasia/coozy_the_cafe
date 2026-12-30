import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../../../../shared/coozy_shared.dart' as shared;
import 'home_tab.dart';

class HomeScreenActions {
  static Future<bool> handleBackPress(
    BuildContext context,
    GlobalKey<ScaffoldState> scaffoldKey,
    TabController tabController,
    DateTime? currentBackPressTime,
    void Function(DateTime) onUpdateBackPressTime,
  ) async {
    // If drawer is open, close it
    if (scaffoldKey.currentState?.isDrawerOpen ?? false) {
      scaffoldKey.currentState?.closeDrawer();
      return false;
    }

    // If not on the default Waiter tab, go to Waiter tab
    if (tabController.index != HomeTab.waiter.index) {
      tabController.animateTo(HomeTab.waiter.index);
      return false;
    } else {
      if (kIsWeb) {
        return await onBackPressDialog(context) ?? false;
      }

      final DateTime now = DateTime.now();
      if (currentBackPressTime == null ||
          now.difference(currentBackPressTime) > const Duration(seconds: 2)) {
        onUpdateBackPressTime(now);
        Fluttertoast.showToast(
          msg:
              context.tr(
                shared.LocaleKeys.homepagePressBackAgainToExitMsg,
                track: shared.TrackConstants.homePageTrack,
              ) ??
              'Press back again to exit.',
          toastLength: Toast.LENGTH_SHORT,
          timeInSecForIosWeb: 3,
        );
        return false;
      } else {
        return await onBackPressDialog(context) ?? false;
      }
    }
  }

  static Future<bool?> onBackPressDialog(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.0),
        ),
        backgroundColor: colorScheme.surfaceContainerHigh,
        insetPadding: EdgeInsets.symmetric(
          horizontal: isMobile ? 28.0 : 40.0,
          vertical: 24.0,
        ),
        iconPadding: const EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 12.0),
        titlePadding: const EdgeInsets.symmetric(horizontal: 24.0),
        contentPadding: const EdgeInsets.fromLTRB(24.0, 12.0, 24.0, 20.0),
        actionsPadding: const EdgeInsets.fromLTRB(24.0, 0.0, 24.0, 20.0),
        icon: CircleAvatar(
          radius: 26,
          backgroundColor: colorScheme.primaryContainer,
          child: Icon(
            Icons.exit_to_app_rounded,
            color: colorScheme.onPrimaryContainer,
            size: 28,
          ),
        ),
        title: Text(
          dialogContext.tr(
                shared.LocaleKeys.homePageAreYouSureExitTitle,
                track: shared.TrackConstants.homePageTrack,
              ) ??
              'Are you sure?',
          textAlign: TextAlign.center,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Text(
            dialogContext.tr(
                  shared.LocaleKeys.homePageDoYouWantToExitTheApp,
                  track: shared.TrackConstants.homePageTrack,
                ) ??
                'Do you want to exit the app?',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        actionsAlignment: MainAxisAlignment.end,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              dialogContext.tr(
                    shared.LocaleKeys.commonNo,
                    track: shared.TrackConstants.commonTrack,
                  ) ??
                  'No',
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              dialogContext.tr(
                    shared.LocaleKeys.commonYes,
                    track: shared.TrackConstants.commonTrack,
                  ) ??
                  'Yes',
            ),
          ),
        ],
      ),
    );
  }
}
