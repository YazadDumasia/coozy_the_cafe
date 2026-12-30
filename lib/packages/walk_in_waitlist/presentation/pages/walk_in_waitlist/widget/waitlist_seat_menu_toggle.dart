import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Quick toggle pill in the Walk-In Waitlist header controlling whether
/// seating a guest automatically navigates to the table menu selection screen.
class WaitlistSeatMenuToggle extends StatelessWidget {
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const WaitlistSeatMenuToggle({
    super.key,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final label =
        context.tr(
          shared.LocaleKeys.walkInWaitlistOpenMenuOnSeatLabel,
          track: shared.TrackConstants.walkInWaitlistPageTrack,
        ) ??
        'Open menu on seat';
    final tooltip =
        context.tr(
          shared.LocaleKeys.walkInWaitlistOpenMenuOnSeatTooltip,
          track: shared.TrackConstants.walkInWaitlistPageTrack,
        ) ??
        'When enabled, seating a guest opens the table menu selection screen. Turn off to seat guests and stay on the waitlist.';

    final bgColor = enabled
        ? colorScheme.primaryContainer.withValues(alpha: 0.65)
        : colorScheme.surface;
    final fgColor = enabled
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurfaceVariant;
    final borderColor = enabled
        ? colorScheme.primary.withValues(alpha: 0.45)
        : colorScheme.outlineVariant;

    void handleToggle(bool next) {
      HapticFeedback.selectionClick();
      onChanged(next);
    }

    return Tooltip(
      message: tooltip,
      child: Semantics(
        toggled: enabled,
        label: label,
        child: Material(
          color: bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => handleToggle(!enabled),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 2, 6, 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    enabled
                        ? Icons.restaurant_menu_rounded
                        : Icons.chair_alt_outlined,
                    size: 16,
                    color: fgColor,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: fgColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ExcludeSemantics(
                    child: Switch.adaptive(
                      value: enabled,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      activeThumbColor: colorScheme.primary,
                      onChanged: handleToggle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
