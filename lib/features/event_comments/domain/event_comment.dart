class EventComment {
  const EventComment({
    required this.id,
    required this.familyId,
    required this.eventId,
    required this.authorMemberId,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String familyId;
  final String eventId;
  final String authorMemberId;
  final String body;
  final DateTime createdAt;

  factory EventComment.fromMap(Map<String, dynamic> map) {
    return EventComment(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      eventId: map['event_id'] as String,
      authorMemberId: map['author_member_id'] as String,
      body: map['body'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertMap({required String familyId}) {
    return {
      'family_id': familyId,
      'event_id': eventId,
      'author_member_id': authorMemberId,
      'body': body,
    };
  }
}
