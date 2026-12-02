import 'package:pvm/features/cash_register/domain/entities/shift_summary.dart';

class ShiftReport {
  const ShiftReport({
    required this.cashierName,
    required this.openedAt,
    required this.closedAt,
    required this.summary,
    required this.countedCents,
  });

  final String cashierName;
  final DateTime openedAt;
  final DateTime closedAt;
  final ShiftSummary summary;
  final int countedCents;

  // Positivo = sobrante, negativo = faltante.
  int get differenceCents => countedCents - summary.expectedCents;

  // Nombre base de los archivos exportados, ej. corte_20261201_1830
  String get fileBaseName {
    final d = closedAt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'corte_${d.year}${two(d.month)}${two(d.day)}_${two(d.hour)}${two(d.minute)}';
  }
}