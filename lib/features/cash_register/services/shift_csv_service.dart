import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:pvm/core/utils/formatters.dart';
import 'package:pvm/features/cash_register/domain/entities/shift_report.dart';

class ShiftCsvService {
  const ShiftCsvService();

  Uint8List generateCsv(ShiftReport report) {
    final summary = report.summary;
    const blank = <Object?>['', ''];

    final rows = <List<Object?>>[
      ['Corte de caja'],
      ['Cajero', _safe(report.cashierName)],
      ['Apertura', Formatters.dateTime(report.openedAt)],
      ['Cierre', Formatters.dateTime(report.closedAt)],
      blank,
      ['Concepto', 'Monto'],
      ['Saldo inicial', _amount(summary.openingCents)],
      ['Ventas (${summary.salesCount})', _amount(summary.salesCents)],
      ['Gastos (${summary.expenses.length})', _amount(summary.expensesCents)],
      ['Efectivo esperado', _amount(summary.expectedCents)],
      ['Efectivo contado', _amount(report.countedCents)],
      ['Diferencia (contado - esperado)', _amount(report.differenceCents)],
      blank,
      ['Gastos del turno'],
      ['Concepto', 'Fecha', 'Monto'],
      for (final expense in summary.expenses)
        [
          _safe(expense.concept),
          Formatters.dateTime(expense.createdAt),
          _amount(expense.amountCents),
        ],
    ];

    final text = csv.encode(rows);

    // El BOM de UTF-8 al inicio hace que Excel muestre bien acentos y la ñ.
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(text)]);
  }

  // Centavos enteros -> "1234.50" sin pasar por double.
  String _amount(int cents) {
    final sign = cents < 0 ? '-' : '';
    final abs = cents.abs();
    return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
  }

  // Si el texto empieza con = + - @, Excel lo podría tomar como fórmula.
  // Un apóstrofo al inicio lo deja como texto normal.
  String _safe(String text) {
    const risky = ['=', '+', '-', '@'];
    return risky.any(text.startsWith) ? "'$text" : text;
  }
}