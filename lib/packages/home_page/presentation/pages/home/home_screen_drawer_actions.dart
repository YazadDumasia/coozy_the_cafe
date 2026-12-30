import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:coozy_the_cafe/packages/shared/gen/assets.gen.dart'
    as assets_gen;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class HomeScreenDrawerActions {
  static Future<PackageInfo> initPackageInfo() async {
    return await PackageInfo.fromPlatform();
  }

  static void showComingSoon(BuildContext context, String message) {
    Navigator.pop(context);
    shared.DialogUtils.showAutoDismissDialog(
      context: context,
      title:
          context.tr(
            shared.LocaleKeys.commonInfo,
            track: shared.TrackConstants.commonTrack,
          ) ??
          'Info',
      descriptions:
          context.tr(
            shared.LocaleKeys.commonComingSoon,
            track: shared.TrackConstants.commonTrack,
          ) ??
          message,
      titleIcon: Icon(
        Icons.info,
        color: Theme.of(context).colorScheme.primary,
        size: 50,
      ),
    );
  }

  static void onLicenseTap(BuildContext context) {
    final theme = Theme.of(context);
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    PackageInfo.fromPlatform().then((PackageInfo packageInfo) {
      final String version = packageInfo.version;

      if (!rootContext.mounted) return;

      showLicensePage(
        context: rootContext,
        applicationName: shared.AppConfig.appName,
        applicationIcon: CircleAvatar(
          radius: 52,
          backgroundColor: theme.colorScheme.primary,
          child: CircleAvatar(
            radius: 50,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            backgroundImage: AssetImage(
              assets_gen.Assets.images.appLogoClearBg.path,
            ),
          ),
        ),
        applicationLegalese: '© ${DateTime.now().year} Coozy The Cafe',
        applicationVersion: version,
        useRootNavigator: true,
      );
    });
  }
}
