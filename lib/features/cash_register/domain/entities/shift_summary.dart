import 'package:pvm/core/utils/formatters.dart';
import 'package:pvm/features/cash_register/domain/entities/expense.dart';

class ShiftSummary {
  const ShiftSummary({
    required this.openingCents,
    required this.salesCount,
    required this.salesCents,
    required this.expenses,
  });

  final int openingCents;
  final int salesCount;
  final int salesCents;
  final List<Expense> expenses;

  int get expensesCents =>
      expenses.fold<int>(0, (sum, expense) => sum + expense.amountCents);

  // Todas las ventas son en efectivo: lo que debe haber en caja es
  // saldo inicial + ventas - gastos.
  int get expectedCents => openingCents + salesCents - expensesCents;

  // Texto del corte; se guarda tal cual en shifts.closing_summary.
  String toText({
    required String cashierName,
    required DateTime openedAt,
    required DateTime closedAt,
    required int countedCents,
  }) {
    final difference = countedCents - expectedCents;
    final differenceLine = difference == 0
        ? 'Diferencia: ${_money(0)}'
        : difference > 0
            ? 'Sobrante: ${_money(difference)}'
            : 'Faltante: ${_money(-difference)}';

    final lines = <String>[
      'CORTE DE CAJA',
      'Cajero: $cashierName',
      'Apertura: ${Formatters.dateTime(openedAt)}',
      'Cierre: ${Formatters.dateTime(closedAt)}',
      '',
      'Saldo inicial: ${_money(openingCents)}',
      'Ventas ($salesCount): ${_money(salesCents)}',
      'Gastos (${expenses.length}): ${_money(expensesCents)}',
      'Efectivo esperado: ${_money(expectedCents)}',
      'Efectivo contado: ${_money(countedCents)}',
      differenceLine,
      '',
      'GASTOS',
      if (expenses.isEmpty)
        'Sin gastos'
      else
        for (final expense in expenses)
          '- ${expense.concept}: ${_money(expense.amountCents)}',
    ];

    return lines.join('\n');
  }
}

String _money(int cents) => Formatters.currency(cents / 100);