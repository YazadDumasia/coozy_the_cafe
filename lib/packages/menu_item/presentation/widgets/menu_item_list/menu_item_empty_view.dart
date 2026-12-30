import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class MenuItemEmptyView extends StatelessWidget {
  const MenuItemEmptyView({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        primary: false,
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                shared.MenuSearchIcons.fillOrderAddBtn,
                color: Theme.of(context).colorScheme.primary,
                size: 150,
              ),
              const SizedBox(height: 12),
              Text(
                context.tr(
                      shared.LocaleKeys.menuItemPageNoMenuDishesFound,
                      track: shared.TrackConstants.menuItemPageTrack,
                    ) ??
                    'No menu dishes found.',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
