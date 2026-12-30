import 'package:material_ui/material_ui.dart';

Future<T?> showResponsiveModal<T>({
  required BuildContext context,
  required Widget child,
  String? title,
  double maxWidth = 600.0,
  bool fullScreenOnMobile = false,
  bool useAppBarStyleHeader = false,
}) {
  final width = MediaQuery.of(context).size.width;

  if (width < 550 && fullScreenOnMobile) {
    return showDialog<T>(
      context: context,
      useSafeArea: false,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final appBarTheme = theme.appBarTheme;
        final appBarFg =
            appBarTheme.foregroundColor ?? theme.colorScheme.onPrimary;
        final appBarBg =
            appBarTheme.backgroundColor ?? theme.colorScheme.primary;

        return Dialog.fullscreen(
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: appBarBg,
              foregroundColor: appBarFg,
              iconTheme: IconThemeData(color: appBarFg, size: 24.0),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
              title: title != null
                  ? Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          (appBarTheme.titleTextStyle ??
                                  theme.textTheme.titleMedium)
                              ?.copyWith(color: appBarFg),
                    )
                  : null,
              elevation: 0,
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(dialogContext).viewInsets.bottom + 16,
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }

  if (width <= maxWidth) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(sheetContext).colorScheme.onSurfaceVariant
                      .withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 8),
              child,
            ],
          ),
        ),
      ),
    );
  } else {
    return showDialog<T>(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Container(
          width: maxWidth,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(dialogContext).size.height * 0.85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (title != null) ...[
                Builder(
                  builder: (headerContext) {
                    final theme = Theme.of(headerContext);
                    final appBarTheme = theme.appBarTheme;
                    final appBarFg =
                        appBarTheme.foregroundColor ??
                        theme.colorScheme.onPrimary;
                    final appBarBg =
                        appBarTheme.backgroundColor ??
                        theme.colorScheme.primary;
                    final titleStyle = useAppBarStyleHeader
                        ? (appBarTheme.titleTextStyle ??
                                  theme.textTheme.titleMedium)
                              ?.copyWith(color: appBarFg)
                        : theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          );

                    return Container(
                      color: useAppBarStyleHeader ? appBarBg : null,
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: titleStyle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: Icon(
                              Icons.close,
                              color: useAppBarStyleHeader ? appBarFg : null,
                            ),
                            onPressed: () => Navigator.of(dialogContext).pop(),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (!useAppBarStyleHeader) const Divider(height: 1),
              ],
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
