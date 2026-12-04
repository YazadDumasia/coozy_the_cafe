class PeakHourEntry {
  const PeakHourEntry({
    required this.hour,
    required this.orderCount,
    required this.totalRevenue,
    required this.averageOrderValue,
  });

  final int hour;
  final int orderCount;
  final double totalRevenue;
  final double averageOrderValue;
}
