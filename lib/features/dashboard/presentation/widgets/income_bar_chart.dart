import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:pvm/core/theme/app_theme.dart';
import 'package:pvm/core/utils/formatters.dart';
import 'package:pvm/features/dashboard/domain/entities/dashboard_stats.dart';

class IncomeBarChart extends StatelessWidget {
  const IncomeBarChart({super.key, required this.days});

  final List<DailyIncome> days;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    const labelStyle = TextStyle(fontSize: 11, color: PosColors.fieldLabel);

    final maxValue = days.fold<double>(
      0,
      (max, day) => math.max(max, day.cents / 100),
    );
    final interval = _niceInterval(maxValue);
    final maxY = (maxValue / interval).ceil() * interval;
    final manyDays = days.length > 7;

    return BarChart(
      BarChartData(
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: interval,
          getDrawingHorizontalLine: (value) =>
              const FlLine(color: Colors.black12, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              interval: interval,
              getTitlesWidget: (value, meta) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  _axisLabel(value),
                  textAlign: TextAlign.right,
                  style: labelStyle,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= days.length) {
                  return const SizedBox.shrink();
                }
                // Con muchos días solo se rotula uno de cada 5 (y el último).
                if (manyDays && index % 5 != 0 && index != days.length - 1) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_dayLabel(days[index].date), style: labelStyle),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final day = days[groupIndex];
              final sales = day.salesCount == 1 ? 'venta' : 'ventas';

              return BarTooltipItem(
                '${_dayLabel(day.date)}\n'
                '${Formatters.currency(day.cents / 100)}\n'
                '${day.salesCount} $sales',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < days.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: days[i].cents / 100,
                  width: manyDays ? 8 : 24,
                  color: color,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

String _dayLabel(DateTime date) => '${date.day}/${date.month}';

// "$1.2k" en vez de "$1200" para que el eje no ocupe tanto espacio.
String _axisLabel(double value) {
  if (value >= 1000) {
    final thousands = value / 1000;
    final isWhole = thousands == thousands.roundToDouble();
    return '\$${thousands.toStringAsFixed(isWhole ? 0 : 1)}k';
  }
  return '\$${value.toStringAsFixed(0)}';
}

// Intervalo "redondo" (1, 2, 5 x 10^n) para unas 4 marcas en el eje.
double _niceInterval(double maxValue) {
  if (maxValue <= 0) return 1;

  final rough = maxValue / 4;
  final magnitude = math.pow(10, (math.log(rough) / math.ln10).floor()).toDouble();
  final residual = rough / magnitude;

  final nice = residual <= 1
      ? 1
      : residual <= 2
          ? 2
          : residual <= 5
              ? 5
              : 10;
  return nice * magnitude;
}