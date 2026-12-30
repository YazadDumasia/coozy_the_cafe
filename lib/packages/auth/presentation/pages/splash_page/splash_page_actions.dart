import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart' as db;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/shared/gen/assets.gen.dart' as asts;
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;

class SplashPageActions {
  static Future<void> preloadImages(BuildContext context) async {
    final List<String> allAssets = asts.Assets.images.values
        .map((asset) => asset.path)
        .toList();
    // On Web, only precache lightweight startup/login images to avoid blocking
    // splash navigation on ~23 MB of multi-megapixel asset HTTP fetches/decodes.
    final List<String> assetList = kIsWeb
        ? allAssets
              .where(
                (path) =>
                    path.endsWith('/app_logo_clear_bg.png') ||
                    path.endsWith('/app_logo.png') ||
                    path.endsWith('/welcome.jpg') ||
                    path.endsWith('/image_placeholder.png') ||
                    path.endsWith('/profile_user.png'),
              )
              .toList()
        : allAssets;

    const int batchSize = 4;
    for (int i = 0; i < assetList.length; i += batchSize) {
      if (!context.mounted) return;
      final int end = (i + batchSize < assetList.length)
          ? i + batchSize
          : assetList.length;
      final List<String> batch = assetList.sublist(i, end);
      await Future.wait(
        batch.map((asset) async {
          try {
            await precacheImage(
              AssetImage(asset),
              context,
            ).timeout(const Duration(seconds: 2));
          } catch (e) {
            core.PlatformUtils.debugLog(
              SplashPageActions,
              'Error loading image:$asset',
            );
          }
        }),
      );
    }
    core.PlatformUtils.debugLog(SplashPageActions, 'preloadImages:Done');
  }

  static Future<void> _warmUpDatabase() async {
    try {
      if (core.sl.isRegistered<db.CoozyDatabase>()) {
        await core.sl<db.CoozyDatabase>().warmUp();
      }
    } catch (e) {
      core.PlatformUtils.debugLog(SplashPageActions, 'warmUpDatabase:error:$e');
    }
  }

  static Future<void> checkFirstTime(BuildContext context) async {
    final bool isUserLogin = shared.LocalManager.instance.isLoggedIn;
    await Future.wait<void>(<Future<void>>[
      Future<void>.delayed(const Duration(milliseconds: 1500)),
      preloadImages(context)
          .timeout(const Duration(seconds: 2), onTimeout: () {}),
      _warmUpDatabase().timeout(
        const Duration(milliseconds: 1800),
        onTimeout: () {},
      ),
    ]);
    if (!context.mounted) return;

    if (isUserLogin == false) {
      bool isloginFirstTime = false;
      try {
        isloginFirstTime = shared.LocalManager.instance.getBoolValue(
          key: shared.PreferencesKeys.isAppLoginForFirstTime,
        );
        if (isloginFirstTime) {
          await shared.LocalManager.instance.setBoolValue(
            key: shared.PreferencesKeys.isAppLoginForFirstTime,
            value: false,
          );
        }
      } catch (e) {
        core.PlatformUtils.debugLog(
          SplashPageActions,
          'checkFirstTime:prefsError:$e',
        );
      }
      if (context.mounted) {
        context.navigateToLogin(isFirstTime: isloginFirstTime);
      }
    } else {
      if (context.mounted) {
        context.navigateToHome();
      }
    }
  }
}
