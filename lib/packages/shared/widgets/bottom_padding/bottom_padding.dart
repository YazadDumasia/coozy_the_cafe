import 'package:flutter/widgets.dart';

/// Appends bottom inset padding inside scrollable lists so content can
/// scroll behind the system navigation bar instead of clipping at `SafeArea`.
class BottomPadding extends StatelessWidget {
  const BottomPadding({super.key, this.minimum = 16});

  final double minimum;

  /// Returns the larger of `MediaQuery.viewPaddingOf(context).bottom` and [minimum].
  static double of(BuildContext context, {double minimum = 16}) {
    final double viewPadding = MediaQuery.viewPaddingOf(context).bottom;
    return viewPadding > minimum ? viewPadding : minimum;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: of(context, minimum: minimum));
  }
}
