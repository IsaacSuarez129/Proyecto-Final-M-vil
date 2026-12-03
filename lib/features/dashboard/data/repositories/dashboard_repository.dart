import 'package:pvm/core/config/supabase_config.dart';
import 'package:pvm/features/dashboard/domain/entities/dashboard_stats.dart';

class DashboardRepository {
  const DashboardRepository();

  Future<DashboardStats> fetchStats(DashboardPeriod period) async {
    final now = DateTime.now();

    // Inicio del periodo: medianoche local de hace (días - 1) días.
    final firstDay = DateTime(now.year, now.month, now.day - (period.days - 1));
    final from = firstDay.toUtc().toIso8601String();
    final offsetMinutes = now.timeZoneOffset.inMinutes;

    final client = SupabaseConfig.client;
    final results = await Future.wait([
      client.rpc(
        'dashboard_daily_income',
        params: {'p_from': from, 'p_utc_offset_minutes': offsetMinutes},
      ),
      client.rpc(
        'dashboard_top_products',
        params: {'p_from': from, 'p_limit': 5},
      ),
    ]);

    final dailyRows = (results[0] as List<dynamic>).cast<Map<String, dynamic>>();
    final topRows = (results[1] as List<dynamic>).cast<Map<String, dynamic>>();

    // La base solo devuelve los días con ventas; aquí se indexan por fecha.
    final byDay = <String, Map<String, dynamic>>{
      for (final row in dailyRows) (row['day'] as String): row,
    };

    final days = <DailyIncome>[
      for (var i = 0; i < period.days; i++)
        _dayFrom(
          DateTime(firstDay.year, firstDay.month, firstDay.day + i),
          byDay,
        ),
    ];

    final topProducts = [
      for (final row in topRows)
        TopProduct(
          name: row['product_name'] as String,
          quantity: (row['quantity'] as num).toInt(),
          totalCents: _toCents(row['total']),
        ),
    ];

    return DashboardStats(days: days, topProducts: topProducts);
  }

  DailyIncome _dayFrom(DateTime date, Map<String, Map<String, dynamic>> byDay) {
    final row = byDay[_key(date)];

    return DailyIncome(
      date: date,
      cents: row == null ? 0 : _toCents(row['total']),
      salesCount: row == null ? 0 : (row['sales_count'] as num).toInt(),
    );
  }

  // Misma forma que devuelve la base: AAAA-MM-DD.
  String _key(DateTime date) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)}';
  }

  static int _toCents(Object? value) => ((value as num) * 100).round();
}