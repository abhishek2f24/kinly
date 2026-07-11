import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/local_reminders.dart';
import '../../../core/supabase_client.dart';
import '../domain/bill.dart';

class BillsRepository {
  BillsRepository(this._client);

  final SupabaseClient _client;

  Stream<List<Bill>> watchBills(String familyId) {
    return _client
        .from('bills')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('due_date')
        .map((rows) => rows.map(Bill.fromMap).toList());
  }

  Stream<List<BillPayment>> watchPaymentHistory(String familyId) {
    return _client
        .from('bill_payments')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('paid_at')
        .map(
          (rows) =>
              rows.map(BillPayment.fromMap).toList().reversed.toList(),
        );
  }

  Future<void> createBill(Bill bill) async {
    await _client.from('bills').insert(bill.toInsertMap());
  }

  Future<void> updateBill(String id, Map<String, dynamic> changes) async {
    await _client.from('bills').update(changes).eq('id', id);
  }

  /// Marks a bill as paid: records a row in `bill_payments` for history,
  /// then either deletes the bill (non-recurring) or advances its due date
  /// (recurring).
  Future<void> markPaid(String id, {String? paidByMemberId}) async {
    final rows = await _client.from('bills').select().eq('id', id).limit(1);
    if (rows.isEmpty) return;
    final bill = Bill.fromMap(rows.first);

    await _client.from('bill_payments').insert({
      'bill_id': bill.id,
      'family_id': bill.familyId,
      'title': bill.title,
      'amount': bill.amount,
      'paid_by': paidByMemberId,
    });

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
    // Reschedule the reminder for the next occurrence (v1: only the next
    // occurrence is scheduled, not a full recurring chain).
    await LocalReminders.instance.scheduleReminder(
      id: LocalReminders.idFromUuid(id),
      title: 'Bill due',
      body: '${bill.title} is due — ₹${bill.amount.toStringAsFixed(2)}',
      scheduledDate: DateTime(next.year, next.month, next.day, 9),
    );
  }

  Future<void> deleteBill(String id) async {
    await _client.from('bills').delete().eq('id', id);
    await LocalReminders.instance.cancelReminder(LocalReminders.idFromUuid(id));
  }
}

final billsRepository = BillsRepository(supabase);

/// Convenience so callers don't need to import uuid separately.
String newBillId() => const Uuid().v4();
