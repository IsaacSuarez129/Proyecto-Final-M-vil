enum DashboardPeriod {
  today(1, 'Hoy'),
  week(7, '7 días'),
  month(30, '30 días');

  const DashboardPeriod(this.days, this.label);

  final int days;
  final String label;
}

class DailyIncome {
  const DailyIncome({
    required this.date,
    required this.cents,
    required this.salesCount,
  });

  final DateTime date;
  final int cents;
  final int salesCount;
}

class TopProduct {
  const TopProduct({
    required this.name,
    required this.quantity,
    required this.totalCents,
  });

  final String name;
  final int quantity;
  final int totalCents;
}

class DashboardStats {
  const DashboardStats({required this.days, required this.topProducts});

  // Un elemento por cada día del periodo (los días sin ventas valen 0).
  final List<DailyIncome> days;
  final List<TopProduct> topProducts;

  int get totalCents => days.fold<int>(0, (sum, day) => sum + day.cents);

  int get salesCount => days.fold<int>(0, (sum, day) => sum + day.salesCount);

  int get averageTicketCents =>
      salesCount == 0 ? 0 : (totalCents / salesCount).round();

  bool get hasSales => salesCount > 0;
}