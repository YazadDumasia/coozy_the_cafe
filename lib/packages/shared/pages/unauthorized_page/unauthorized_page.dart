import 'package:material_ui/material_ui.dart';

import '../../config/app_extensions.dart';
import '../../l10n/locale_keys.dart';
import '../../l10n/track_constants.dart';

/// Minimal, reusable access-denied view matching [ErrorPage]'s simplicity.
///
/// The optional Go Back button is controlled by [showGoBackButton] and
/// [onGoBack] so bottom-nav tabs can omit it while pushed routes can navigate
/// back cleanly.
class UnauthorizedPage extends StatelessWidget {
  const UnauthorizedPage({
    super.key,
    this.showGoBackButton = false,
    this.onGoBack,
    this.goBackLabel,
    this.title,
    this.subtitle,
  });

  final bool showGoBackButton;
  final VoidCallback? onGoBack;
  final String? goBackLabel;
  final String? title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final resolvedTitle =
        title ??
        context.tr(
          LocaleKeys.unauthorizedTitle,
          track: TrackConstants.commonTrack,
        ) ??
        "You don't have access";
    final resolvedSubtitle =
        subtitle ??
        context.tr(
          LocaleKeys.unauthorizedSubtitle,
          track: TrackConstants.commonTrack,
        ) ??
        'Ask your manager for permission to view this page.';
    final resolvedGoBackLabel =
        goBackLabel ??
        context.tr(
          LocaleKeys.unauthorizedGoBack,
          track: TrackConstants.commonTrack,
        ) ??
        'Go Back';

    return SafeArea(
      bottom: false,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.viewPaddingOf(context).bottom + 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.lock_outline,
                    size: 32,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  resolvedTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  resolvedSubtitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (showGoBackButton && onGoBack != null) ...<Widget>[
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: onGoBack,
                    child: Text(resolvedGoBackLabel),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
