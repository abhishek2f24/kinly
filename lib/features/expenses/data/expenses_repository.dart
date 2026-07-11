import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_client.dart';
import '../domain/expense.dart';

class ExpensesRepository {
  ExpensesRepository(this._client);

  final SupabaseClient _client;

  Stream<List<Expense>> watchExpenses(String familyId) {
    return _client
        .from('expenses')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('created_at')
        .map((rows) => rows.map(Expense.fromMap).toList());
  }

  Future<void> createExpense(Expense expense) async {
    await _client.from('expenses').insert(expense.toInsertMap());
  }

  Future<void> updateExpense(String id, Map<String, dynamic> changes) async {
    await _client.from('expenses').update(changes).eq('id', id);
  }

  Future<void> deleteExpense(String id) async {
    await _client.from('expenses').delete().eq('id', id);
  }
}

final expensesRepository = ExpensesRepository(supabase);
