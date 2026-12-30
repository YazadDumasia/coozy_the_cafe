import 'package:material_ui/material_ui.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:coozy_the_cafe/packages/invoice_management/invoice_management.dart';

import 'today_invoice_card.dart';

/// Shimmer placeholder built with `skeletonizer` (`SliverSkeletonizer`) so it
/// plugs directly inside a `CustomScrollView` on both initial load and pagination.
class TodayInvoicesSkeletonSliver extends StatelessWidget {
  const TodayInvoicesSkeletonSliver({
    super.key,
    required this.columns,
    this.isFooter = false,
  });

  final int columns;
  final bool isFooter;

  static final InvoiceEntity _placeholderInvoice = InvoiceEntity(
    id: 0,
    orderId: 412,
    hashId: 'INV-2026-1048',
    netPaymentAmount: 1240.0,
    recordAmountPaid: 1240.0,
    paymentMethodName: 'UPI',
    customerName: 'Placeholder Guest',
    phoneNumber: '+91 9876543210',
    createdDate: '2026-12-27T12:00:00',
  );

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final itemCount = isFooter ? columns : (columns == 1 ? 5 : columns * 3);

    return SliverSkeletonizer(
      enabled: true,
      effect: ShimmerEffect(
        baseColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
        highlightColor: colorScheme.surfaceContainerLow,
        duration: const Duration(milliseconds: 1600),
      ),
      child: SliverPadding(
        padding: EdgeInsets.fromLTRB(
          12,
          isFooter ? 6 : 12,
          12,
          isFooter ? 12 : 16,
        ),
        sliver: SliverMasonryGrid(
          gridDelegate: SliverSimpleGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
          ),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          delegate: SliverChildBuilderDelegate(
            (context, index) => TodayInvoiceCard(
              invoice: _placeholderInvoice,
              isSplitExpanded: false,
              onTap: () {},
              onToggleSplit: () {},
            ),
            childCount: itemCount,
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: true,
          ),
        ),
      ),
    );
  }
}
