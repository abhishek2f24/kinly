class EventChecklistItem {
  const EventChecklistItem({
    required this.id,
    required this.familyId,
    required this.eventId,
    required this.title,
    this.assigneeId,
    required this.isComplete,
    required this.createdAt,
  });

  final String id;
  final String familyId;
  final String eventId;
  final String title;
  final String? assigneeId;
  final bool isComplete;
  final DateTime createdAt;

  factory EventChecklistItem.fromMap(Map<String, dynamic> map) {
    return EventChecklistItem(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      eventId: map['event_id'] as String,
      title: map['title'] as String,
      assigneeId: map['assignee_id'] as String?,
      isComplete: map['is_complete'] as bool? ?? false,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertMap() {
    return {
      'family_id': familyId,
      'event_id': eventId,
      'title': title,
      'assignee_id': assigneeId,
      'is_complete': isComplete,
    };
  }
}
