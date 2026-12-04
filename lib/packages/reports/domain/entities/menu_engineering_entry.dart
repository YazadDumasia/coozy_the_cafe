enum MenuQuadrant { star, plowhorse, puzzle, dog }

class MenuEngineeringEntry {
  const MenuEngineeringEntry({
    required this.itemName,
    required this.quantitySold,
    required this.revenue,
    required this.cost,
    required this.profit,
    required this.profitMarginPct,
    required this.quadrant,
  });

  final String itemName;
  final int quantitySold;
  final double revenue;
  final double cost;
  final double profit;
  final double profitMarginPct;
  final MenuQuadrant quadrant;
}
