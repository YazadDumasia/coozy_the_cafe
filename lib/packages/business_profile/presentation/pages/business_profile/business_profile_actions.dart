import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class BusinessProfileActions {
  static Future<void> launchMapsUrl(BuildContext context, String url) async {
    final uri = core.UrlLaunchValidator.parseSafeExternalHttpUri(url);
    if (uri == null) {
      if (context.mounted && url.trim().isNotEmpty) {
        shared.SnackBarUtils.showWarning(
          context,
          message: 'Unsupported or invalid URL.',
        );
      }
      return;
    }

    try {
      final canLaunch = await canLaunchUrl(uri);
      if (canLaunch) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (context.mounted) {
        shared.SnackBarUtils.showWarning(
          context,
          message: 'Could not open URL.',
        );
      }
    } catch (e) {
      if (context.mounted) {
        shared.SnackBarUtils.showError(
          context,
          message: 'Error launching link.',
        );
      }
    }
  }

  static Future<void> launchExternalUrl(
    BuildContext context,
    String url,
  ) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;

    var formattedUrl = trimmed;
    if (!formattedUrl.contains('://') &&
        !formattedUrl.toLowerCase().startsWith('http://') &&
        !formattedUrl.toLowerCase().startsWith('https://')) {
      formattedUrl = 'https://$formattedUrl';
    }

    final uri = core.UrlLaunchValidator.parseSafeExternalHttpUri(formattedUrl);
    if (uri == null) {
      if (context.mounted) {
        shared.SnackBarUtils.showWarning(
          context,
          message: 'Unsupported or invalid URL.',
        );
      }
      return;
    }

    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (context.mounted) {
        shared.SnackBarUtils.showError(
          context,
          message: 'Error opening webpage.',
        );
      }
    }
  }
}
