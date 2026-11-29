import 'package:pvm/core/config/supabase_config.dart';
import 'package:pvm/core/errors/app_exception.dart';
import 'package:pvm/features/cash_register/domain/entities/expense.dart';
import 'package:pvm/features/cash_register/domain/entities/shift.dart';
import 'package:pvm/features/cash_register/domain/entities/shift_summary.dart';

class ShiftRepository {
  const ShiftRepository();

  static const String _table = 'shifts';
  static const String _columns =
      'id, opening_amount, opened_at, profiles(id, name, role, avatar_url)';

  // Devuelve el turno que no se ha cerrado, o null si no hay ninguno.
  Future<Shift?> fetchOpenShift() async {
    final rows = await SupabaseConfig.client
        .from(_table)
        .select(_columns)
        .isFilter('closed_at', null)
        .limit(1);
    return rows.isEmpty ? null : Shift.fromJson(rows.first);
  }

  Future<Shift> openShift({
    required String profileId,
    required double openingAmount,
  }) async {
    final row = await SupabaseConfig.client
        .from(_table)
        .insert({'profile_id': profileId, 'opening_amount': openingAmount})
        .select(_columns)
        .single();
    return Shift.fromJson(row);
  }

  // Reúne lo que pasó en el turno: ventas y gastos.
  Future<ShiftSummary> fetchSummary(Shift shift) async {
    final client = SupabaseConfig.client;

    final sales =
        await client.from('sales').select('total').eq('shift_id', shift.id);
    final expenses = await client
        .from('expenses')
        .select('id, concept, amount, created_at')
        .eq('shift_id', shift.id)
        .order('created_at');

    return ShiftSummary(
      openingCents: _toCents(shift.openingAmount),
      salesCount: sales.length,
      salesCents:
          sales.fold<int>(0, (sum, row) => sum + _toCents(row['total'])),
      expenses: expenses.map(Expense.fromJson).toList(),
    );
  }

  // Cierra el turno y guarda el resumen como texto.
  // Solo cierra si sigue abierto (closed_at is null).
  Future<void> closeShift({
    required String shiftId,
    required double countedAmount,
    required DateTime closedAt,
    required String summaryText,
  }) async {
    final rows = await SupabaseConfig.client
        .from(_table)
        .update({
          'closed_at': closedAt.toUtc().toIso8601String(),
          'closing_amount': countedAmount,
          'closing_summary': summaryText,
        })
        .eq('id', shiftId)
        .isFilter('closed_at', null)
        .select('id');

    if (rows.isEmpty) throw const AppException('El turno ya estaba cerrado.');
  }

  static int _toCents(Object? value) => ((value as num) * 100).round();
}