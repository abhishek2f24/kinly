import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local_storage_service.dart';
import '../../monetization/presentation/monetization_providers.dart';
import '../domain/expense.dart';

class ExpensesRepository {
  ExpensesRepository(this._client, this._ref);

  final SupabaseClient _client;
  final Ref _ref;

  bool get _useCloud {
    final hasSession = _client.auth.currentUser != null;
    final isPremium = _ref.read(isPremiumProvider).valueOrNull ?? false;
    return hasSession && isPremium;
  }

  Stream<List<Expense>> watchExpenses(String familyId) {
    if (_useCloud) {
      return _client
          .from('expenses')
          .stream(primaryKey: ['id'])
          .eq('family_id', familyId)
          .order('created_at')
          .map((rows) => rows.map(Expense.fromMap).toList());
    } else {
      return LocalStorageService.instance.watch('expenses').map(
            (rows) => rows.map(Expense.fromMap).toList(),
          );
    }
  }

  Future<void> createExpense(Expense expense) async {
    if (_useCloud) {
      await _client.from('expenses').insert(expense.toInsertMap());
    } else {
      await LocalStorageService.instance.insert('expenses', {
        'id': expense.id,
        'family_id': expense.familyId,
        'description': expense.description,
        'amount': expense.amount,
        'paid_by': expense.paidBy,
        'split_type': expense.splitType.name,
        'shares': expense.shares,
        'created_at': expense.createdAt.toIso8601String(),
        'created_by': expense.createdBy,
      });
    }
  }

  Future<void> updateExpense(String id, Map<String, dynamic> changes) async {
    if (_useCloud) {
      await _client.from('expenses').update(changes).eq('id', id);
    } else {
      await LocalStorageService.instance.update('expenses', id, changes);
    }
  }

  Future<void> deleteExpense(String id) async {
    if (_useCloud) {
      await _client.from('expenses').delete().eq('id', id);
    } else {
      await LocalStorageService.instance.delete('expenses', id);
    }
  }
}
