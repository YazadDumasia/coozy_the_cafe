import 'package:material_ui/material_ui.dart';

/// Coozy-standard adaptive switch displaying a green check when enabled and a
/// red cross when disabled, matching [MenuItemListItem] and [MenuCategoryListItem].
class RbacSwitch extends StatelessWidget {
  const RbacSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.isLockedOn = false,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool isLockedOn;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final effectiveOnChanged = isLockedOn ? null : onChanged;

    return Semantics(
      label: semanticLabel,
      toggled: value,
      enabled: effectiveOnChanged != null,
      child: Switch.adaptive(
        value: value,
        onChanged: effectiveOnChanged,
        thumbIcon: WidgetStateProperty.resolveWith<Icon>((states) {
          if (states.contains(WidgetState.selected)) {
            return const Icon(Icons.check, color: Colors.green);
          }
          return const Icon(Icons.close, color: Colors.red);
        }),
      ),
    );
  }
}
