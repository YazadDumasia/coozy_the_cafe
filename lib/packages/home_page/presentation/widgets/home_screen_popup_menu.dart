import 'package:coozy_the_cafe/packages/ai_assistant/coozy_ai_assistant.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/home_page/presentation/widgets/database_backup_helper.dart';
import 'package:coozy_the_cafe/packages/shared/config/app_extensions.dart';
import 'package:coozy_the_cafe/packages/shared/l10n/locale_keys.dart';
import 'package:coozy_the_cafe/packages/shared/l10n/track_constants.dart';
import 'package:coozy_the_cafe/packages/shared/utils/components/local_manager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class HomeScreenPopupMenu extends StatelessWidget {
  const HomeScreenPopupMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context),
      child: PopupMenuButton<String>(
        onSelected: (value) async {
          switch (value) {
            case 'backup_db':
              await DatabaseBackupHelper.showBackupDialog(context);
              break;
            case 'export_db':
              await DatabaseBackupHelper.showExportDialog(context);
              break;
            case 'restore_db':
              await DatabaseBackupHelper.showRestoreOptionsDialog(context);
              break;
            case 'clear_data':
              if (core.sl.isRegistered<DisposeAiRuntimeUseCase>()) {
                await core.sl<DisposeAiRuntimeUseCase>()();
              }
              if (core.sl.isRegistered<ClearAiChatHistoryUseCase>()) {
                await core.sl<ClearAiChatHistoryUseCase>()();
              }
              await LocalManager.instance.clearAll();
              if (context.mounted) {
                context.go(core.AppRoutePath.loginRoute);
              }
              break;
            default:
              break;
          }
        },
        itemBuilder: (BuildContext bc) {
          return <PopupMenuItem<String>>[
            PopupMenuItem(
              value: 'backup_db',
              child: Text(
                context.tr(
                      LocaleKeys.homePageBackup,
                      track: TrackConstants.homePageTrack,
                    ) ??
                    'Backup',
              ),
            ),
            PopupMenuItem(
              value: 'export_db',
              child: Text(
                context.tr(
                      LocaleKeys.homePageExport,
                      track: TrackConstants.homePageTrack,
                    ) ??
                    'Export',
              ),
            ),
            PopupMenuItem(
              value: 'restore_db',
              child: Text(
                context.tr(
                      LocaleKeys.homePageRestore,
                      track: TrackConstants.homePageTrack,
                    ) ??
                    'Restore',
              ),
            ),
            PopupMenuItem(
              value: 'clear_data',
              child: Text(
                context.tr(
                      LocaleKeys.homePageClearData,
                      track: TrackConstants.homePageTrack,
                    ) ??
                    'Clear Data',
              ),
            ),
          ];
        },
        icon: Icon(
          Icons.more_vert_rounded,
          size: Theme.of(context).appBarTheme.iconTheme?.size,
          color: Theme.of(context).appBarTheme.iconTheme?.color,
        ),
      ),
    );
  }
}
