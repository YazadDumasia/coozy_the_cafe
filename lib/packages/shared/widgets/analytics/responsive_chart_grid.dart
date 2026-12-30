import 'package:material_ui/material_ui.dart';

import '../responsive_layout/responsive_layout.dart';

/// Dual-theme (Light & Dark) semantic palette for analytics charts across packages.
class AnalyticsChartPalette {
  AnalyticsChartPalette._();

  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color positive(BuildContext context) =>
      _isDark(context) ? const Color(0xFF66BB6A) : const Color(0xFF1B7A37);

  static Color warning(BuildContext context) =>
      _isDark(context) ? const Color(0xFFFFB74D) : const Color(0xFFD97706);

  static Color negative(BuildContext context) =>
      Theme.of(context).colorScheme.error;

  static Color info(BuildContext context) =>
      _isDark(context) ? const Color(0xFF64B5F6) : const Color(0xFF1565C0);

  static Color teal(BuildContext context) =>
      _isDark(context) ? const Color(0xFF4DB6AC) : const Color(0xFF00796B);

  static Color purple(BuildContext context) =>
      _isDark(context) ? const Color(0xFFCE93D8) : const Color(0xFF7B1FA2);

  static List<Color> colors(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return <Color>[
      scheme.primary,
      teal(context),
      scheme.tertiary,
      info(context),
      warning(context),
      purple(context),
      scheme.secondary,
      positive(context),
    ];
  }
}

/// Scrollable analytics page container that pairs [Scrollbar], dynamic bottom
/// safe-area padding, and centered [maxWidth] constraint on large Web/Desktop screens.
class AnalyticsPageShell extends StatelessWidget {
  const AnalyticsPageShell({
    super.key,
    this.scrollController,
    this.physics,
    this.maxWidth = 1440,
    this.padding,
    required this.children,
  });

  final ScrollController? scrollController;
  final ScrollPhysics? physics;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final effectiveController =
        scrollController ?? PrimaryScrollController.maybeOf(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad = bottomInset > 24 ? bottomInset : 24.0;
    final effectivePadding =
        padding ?? EdgeInsets.fromLTRB(16, 16, 16, bottomPad);

    return Scrollbar(
      controller: effectiveController,
      child: SingleChildScrollView(
        controller: effectiveController,
        physics: physics,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: effectivePadding,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

/// Lays out chart cards vertically on Mobile (`< 550px`) and in responsive
/// 2-column rows on Tablet & Web (`>= 550px`). When [leadFullWidthFirst] is true
/// and there are 3+ widgets, the first chart spans full width above paired rows.
class ResponsiveChartGrid extends StatelessWidget {
  const ResponsiveChartGrid({
    super.key,
    required this.children,
    this.spacing = 16,
    this.leadFullWidthFirst = false,
  });

  final List<Widget> children;
  final double spacing;
  final bool leadFullWidthFirst;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    final isMobile = ResponsiveLayout.isMobile(context);
    if (isMobile || children.length == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: spacing),
            children[i],
          ],
        ],
      );
    }

    final rows = <Widget>[];
    int startIndex = 0;

    if (leadFullWidthFirst && children.length.isOdd) {
      rows.add(children.first);
      startIndex = 1;
    }

    for (int i = startIndex; i < children.length; i += 2) {
      if (rows.isNotEmpty) {
        rows.add(SizedBox(height: spacing));
      }
      if (i + 1 < children.length) {
        rows.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: children[i]),
              SizedBox(width: spacing),
              Expanded(child: children[i + 1]),
            ],
          ),
        );
      } else {
        rows.add(children[i]);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}
