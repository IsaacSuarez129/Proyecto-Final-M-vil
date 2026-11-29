import 'package:pvm/core/config/supabase_config.dart';

class ExpenseRepository {
  const ExpenseRepository();

  Future<void> createExpense({
    required String shiftId,
    required String profileId,
    required String concept,
    required double amount,
  }) async {
    await SupabaseConfig.client.from('expenses').insert({
      'shift_id': shiftId,
      'profile_id': profileId,
      'concept': concept,
      'amount': amount,
    });
  }
}