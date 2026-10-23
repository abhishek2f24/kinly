enum BillRecurrence { none, monthly, yearly }

BillRecurrence billRecurrenceFromString(String value) {
  return BillRecurrence.values.firstWhere(
    (r) => r.name == value,
    orElse: () => BillRecurrence.none,
  );
}

enum BillVisibility { private, family }

BillVisibility billVisibilityFromString(String value) {
  return BillVisibility.values.firstWhere(
    (v) => v.name == value,
    orElse: () => BillVisibility.family,
  );
}

/// Pure function: given a base due date and a [BillRecurrence], returns the
/// next due date rolled forward by one recurrence period. Unit-testable.
DateTime nextBillDueDate(DateTime from, BillRecurrence recurrence) {
  switch (recurrence) {
    case BillRecurrence.none:
      return from;
    case BillRecurrence.monthly:
      // Adds a calendar month, clamping to the last valid day if needed
      // (e.g. Jan 31 + 1 month -> Feb 28/29, not Mar 3).
      final year = from.month == 12 ? from.year + 1 : from.year;
      final month = from.month == 12 ? 1 : from.month + 1;
      final daysInTargetMonth = DateTime(year, month + 1, 0).day;
      final day = from.day > daysInTargetMonth ? daysInTargetMonth : from.day;
      return DateTime(year, month, day, from.hour, from.minute, from.second);
    case BillRecurrence.yearly:
      final daysInTargetMonth = DateTime(from.year + 1, from.month + 1, 0).day;
      final day = from.day > daysInTargetMonth ? daysInTargetMonth : from.day;
      return DateTime(
        from.year + 1,
        from.month,
        day,
        from.hour,
        from.minute,
        from.second,
      );
  }
}

class Bill {
  const Bill({
    required this.id,
    required this.familyId,
    this.userId,
    required this.title,
    required this.amount,
    required this.dueDate,
    required this.recurrence,
    required this.visibility,
    required this.createdAt,
  });

  final String id;
  final String familyId;
  final String? userId;
  final String title;
  final double amount;
  final DateTime dueDate;
  final BillRecurrence recurrence;
  final BillVisibility visibility;
  final DateTime createdAt;

  factory Bill.fromMap(Map<String, dynamic> map) {
    return Bill(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      userId: map['user_id'] as String?,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      dueDate: DateTime.parse(map['due_date'] as String),
      recurrence: billRecurrenceFromString(map['recurrence'] as String),
      visibility: billVisibilityFromString(map['visibility'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertMap() {
    return {
      'family_id': familyId,
      'user_id': userId,
      'title': title,
      'amount': amount,
      'due_date':
          '${dueDate.year.toString().padLeft(4, '0')}-'
          '${dueDate.month.toString().padLeft(2, '0')}-'
          '${dueDate.day.toString().padLeft(2, '0')}',
      'recurrence': recurrence.name,
      'visibility': visibility.name,
    };
  }
}

class BillPayment {
  const BillPayment({
    required this.id,
    required this.billId,
    required this.familyId,
    required this.title,
    required this.amount,
    this.paidBy,
    required this.paidAt,
  });

  final String id;
  final String? billId;
  final String familyId;
  final String title;
  final double amount;
  final String? paidBy;
  final DateTime paidAt;

  factory BillPayment.fromMap(Map<String, dynamic> map) {
    return BillPayment(
      id: map['id'] as String,
      billId: map['bill_id'] as String?,
      familyId: map['family_id'] as String,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      paidBy: map['paid_by'] as String?,
      paidAt: DateTime.parse(map['paid_at'] as String),
    );
  }
}
