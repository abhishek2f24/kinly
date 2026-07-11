enum TaskPriority { low, medium, high }

TaskPriority taskPriorityFromString(String value) {
  return TaskPriority.values.firstWhere(
    (p) => p.name == value,
    orElse: () => TaskPriority.medium,
  );
}

enum RecurringType { none, daily, weekly, monthly }

RecurringType recurringTypeFromString(String value) {
  return RecurringType.values.firstWhere(
    (r) => r.name == value,
    orElse: () => RecurringType.none,
  );
}

/// Pure function: given a base date and a [RecurringType], returns the next
/// due date rolled forward by one recurrence period. Unit-testable.
DateTime nextDueDate(DateTime from, RecurringType recurring) {
  switch (recurring) {
    case RecurringType.none:
      return from;
    case RecurringType.daily:
      return from.add(const Duration(days: 1));
    case RecurringType.weekly:
      return from.add(const Duration(days: 7));
    case RecurringType.monthly:
      // Adds a calendar month, clamping to the last valid day if needed
      // (e.g. Jan 31 + 1 month -> Feb 28/29, not Mar 3).
      final year = from.month == 12 ? from.year + 1 : from.year;
      final month = from.month == 12 ? 1 : from.month + 1;
      final daysInTargetMonth = DateTime(year, month + 1, 0).day;
      final day = from.day > daysInTargetMonth ? daysInTargetMonth : from.day;
      return DateTime(year, month, day, from.hour, from.minute, from.second);
  }
}

class TaskItem {
  const TaskItem({
    required this.id,
    required this.familyId,
    required this.title,
    this.assigneeId,
    this.dueDate,
    required this.priority,
    required this.recurring,
    this.notes,
    required this.isComplete,
    required this.createdAt,
    this.createdBy,
  });

  final String id;
  final String familyId;
  final String title;
  final String? assigneeId;
  final DateTime? dueDate;
  final TaskPriority priority;
  final RecurringType recurring;
  final String? notes;
  final bool isComplete;
  final DateTime createdAt;

  /// Family-member id of whoever created this task, or null for rows
  /// created before this field existed (treated as deletable by anyone).
  final String? createdBy;

  factory TaskItem.fromMap(Map<String, dynamic> map) {
    return TaskItem(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      title: map['title'] as String,
      assigneeId: map['assignee_id'] as String?,
      dueDate: map['due_date'] == null
          ? null
          : DateTime.parse(map['due_date'] as String),
      priority: taskPriorityFromString(map['priority'] as String),
      recurring: recurringTypeFromString(map['recurring'] as String),
      notes: map['notes'] as String?,
      isComplete: map['is_complete'] as bool,
      createdAt: DateTime.parse(map['created_at'] as String),
      createdBy: map['created_by'] as String?,
    );
  }

  Map<String, dynamic> toInsertMap({required String familyId}) {
    return {
      'family_id': familyId,
      'title': title,
      'assignee_id': assigneeId,
      'due_date': dueDate?.toIso8601String(),
      'priority': priority.name,
      'recurring': recurring.name,
      'notes': notes,
      'is_complete': isComplete,
      'created_by': createdBy,
    };
  }
}
