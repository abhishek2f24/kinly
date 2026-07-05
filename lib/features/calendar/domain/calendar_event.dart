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
    required this.createdAt,
  });

  final String id;
  final String familyId;
  final String title;
  final DateTime date;

  /// Optional time-of-day stored as "HH:mm".
  final String? time;
  final String? notes;

  /// Ids of family members participating in / assigned to this event.
  final List<String> memberIds;

  /// How long before the event to remind, in minutes. Null means no reminder.
  final int? reminderMinutesBefore;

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
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertMap({required String familyId}) {
    return {
      'family_id': familyId,
      'title': title,
      'date': DateTime(date.year, date.month, date.day).toIso8601String(),
      'time': time,
      'notes': notes,
      'member_ids': memberIds,
      'reminder_minutes_before': reminderMinutesBefore,
    };
  }
}
