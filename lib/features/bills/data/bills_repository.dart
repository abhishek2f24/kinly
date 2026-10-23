import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/local_reminders.dart';
import '../../../core/local_storage_service.dart';
import '../../monetization/presentation/monetization_providers.dart';
import '../domain/bill.dart';

class BillsRepository {
  BillsRepository(this._client, this._ref);

  final SupabaseClient _client;
  final Ref _ref;

  bool get _useCloud {
    final hasSession = _client.auth.currentUser != null;
    final isPremium = _ref.read(isPremiumProvider).valueOrNull ?? false;
    return hasSession && isPremium;
  }

  Stream<List<Bill>> watchBills(String familyId) {
    if (_useCloud) {
      return _client
          .from('bills')
          .stream(primaryKey: ['id'])
          .eq('family_id', familyId)
          .order('due_date')
          .map((rows) => rows.map(Bill.fromMap).toList());
    } else {
      return LocalStorageService.instance.watch('bills').map(
            (rows) => rows.map(Bill.fromMap).toList(),
          );
    }
  }

  Stream<List<BillPayment>> watchPaymentHistory(String familyId) {
    if (_useCloud) {
      return _client
          .from('bill_payments')
          .stream(primaryKey: ['id'])
          .eq('family_id', familyId)
          .order('paid_at')
          .map(
            (rows) =>
                rows.map(BillPayment.fromMap).toList().reversed.toList(),
          );
    } else {
      return LocalStorageService.instance.watch('bill_payments').map(
            (rows) => rows.map(BillPayment.fromMap).toList().reversed.toList(),
          );
    }
  }

  Future<void> createBill(Bill bill) async {
    if (_useCloud) {
      await _client.from('bills').insert(bill.toInsertMap());
    } else {
      await LocalStorageService.instance.insert('bills', {
        'id': bill.id,
        'family_id': bill.familyId,
        'user_id': bill.userId,
        'title': bill.title,
        'amount': bill.amount,
        'due_date': bill.dueDate.toIso8601String(),
        'recurrence': bill.recurrence.name,
        'visibility': bill.visibility.name,
        'created_at': bill.createdAt.toIso8601String(),
      });
    }
  }

  Future<void> updateBill(String id, Map<String, dynamic> changes) async {
    if (_useCloud) {
      await _client.from('bills').update(changes).eq('id', id);
    } else {
      await LocalStorageService.instance.update('bills', id, changes);
    }
  }

  Future<void> markPaid(String id, {String? paidByMemberId}) async {
    Bill? bill;
    if (_useCloud) {
      final rows = await _client.from('bills').select().eq('id', id).limit(1);
      if (rows.isEmpty) return;
      bill = Bill.fromMap(rows.first);
    } else {
      final items = LocalStorageService.instance.getItems('bills');
      final match = items.where((b) => b['id'] == id);
      if (match.isEmpty) return;
      bill = Bill.fromMap(match.first);
    }

    if (_useCloud) {
      await _client.from('bill_payments').insert({
        'bill_id': bill.id,
        'family_id': bill.familyId,
        'title': bill.title,
        'amount': bill.amount,
        'paid_by': paidByMemberId,
      });
    } else {
      await LocalStorageService.instance.insert('bill_payments', {
        'id': const Uuid().v4(),
        'bill_id': bill.id,
        'family_id': bill.familyId,
        'title': bill.title,
        'amount': bill.amount,
        'paid_by': paidByMemberId,
        'paid_at': DateTime.now().toIso8601String(),
      });
    }

    if (bill.recurrence == BillRecurrence.none) {
      await deleteBill(id);
      return;
    }

    final next = nextBillDueDate(bill.dueDate, bill.recurrence);
    await updateBill(id, {
      'due_date':
          '${next.year.toString().padLeft(4, '0')}-'
          '${next.month.toString().padLeft(2, '0')}-'
          '${next.day.toString().padLeft(2, '0')}',
    });

    await LocalReminders.instance.scheduleReminder(
      id: LocalReminders.idFromUuid(id),
      title: 'Bill due',
      body: '${bill.title} is due — ₹${bill.amount.toStringAsFixed(2)}',
      scheduledDate: DateTime(next.year, next.month, next.day, 9),
    );
  }

  Future<void> deleteBill(String id) async {
    if (_useCloud) {
      await _client.from('bills').delete().eq('id', id);
    } else {
      await LocalStorageService.instance.delete('bills', id);
    }
    await LocalReminders.instance.cancelReminder(LocalReminders.idFromUuid(id));
  }
}

/// Convenience so callers don't need to import uuid separately.
String newBillId() => const Uuid().v4();
