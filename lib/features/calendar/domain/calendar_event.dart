enum EventRecurrence { none, daily, weekly, monthly, yearly }

EventRecurrence eventRecurrenceFromString(String value) {
  return EventRecurrence.values.firstWhere(
    (r) => r.name == value,
    orElse: () => EventRecurrence.none,
  );
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Whether a recurring [event] has an occurrence on [date]. Pure function,
/// unit-testable — the calendar never stores one row per occurrence; it
/// virtually expands recurring events against whatever date range is on
/// screen.
bool eventOccursOn(CalendarEvent event, DateTime date) {
  final day = _dateOnly(date);
  final start = _dateOnly(event.date);
  if (day.isBefore(start)) return false;

  switch (event.recurrence) {
    case EventRecurrence.none:
      return day.isAtSameMomentAs(start);
    case EventRecurrence.daily:
      return true;
    case EventRecurrence.weekly:
      return day.weekday == start.weekday;
    case EventRecurrence.monthly:
      // Clamp to the last valid day of shorter months (e.g. 31st -> 28/29/30).
      final daysInMonth = DateTime(day.year, day.month + 1, 0).day;
      final targetDay = start.day > daysInMonth ? daysInMonth : start.day;
      return day.day == targetDay;
    case EventRecurrence.yearly:
      return day.month == start.month && day.day == start.day;
  }
}

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.familyId,
    required this.title,
    required this.date,
    this.time,
    this.notes,
    this.memberIds = const [],
    this.reminderMinutesBefore,
    this.createdBy,
    this.recurrence = EventRecurrence.none,
    this.allDay = false,
    required this.createdAt,
  });

  final String id;
  final String familyId;
  final String title;
  final DateTime date;

  /// Optional time-of-day stored as "HH:mm". Null when [allDay] is true.
  final String? time;
  final String? notes;

  /// Ids of family members participating in / assigned to this event.
  final List<String> memberIds;

  /// How long before the event to remind, in minutes. Null means no reminder.
  final int? reminderMinutesBefore;

  /// Family member id who created this event. Null for events created
  /// before this field existed — treated as deletable by anyone.
  final String? createdBy;

  /// How this event repeats. `none` means a one-off event on [date] only.
  final EventRecurrence recurrence;

  /// Whether this is an all-day event (no specific [time]).
  final bool allDay;

  final DateTime createdAt;

  factory CalendarEvent.fromMap(Map<String, dynamic> map) {
    return CalendarEvent(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      title: map['title'] as String,
      date: DateTime.parse(map['date'] as String),
      time: map['time'] as String?,
      notes: map['notes'] as String?,
      memberIds: map['member_ids'] == null
          ? const []
          : (map['member_ids'] as List).cast<String>(),
      reminderMinutesBefore: map['reminder_minutes_before'] as int?,
      createdBy: map['created_by'] as String?,
      recurrence: eventRecurrenceFromString(
        map['recurrence'] as String? ?? 'none',
      ),
      allDay: map['all_day'] as bool? ?? false,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertMap({required String familyId}) {
    return {
      'family_id': familyId,
      'title': title,
      'date': DateTime(date.year, date.month, date.day).toIso8601String(),
      'time': allDay ? null : time,
      'notes': notes,
      'member_ids': memberIds,
      'reminder_minutes_before': reminderMinutesBefore,
      'created_by': createdBy,
      'recurrence': recurrence.name,
      'all_day': allDay,
    };
  }
}
