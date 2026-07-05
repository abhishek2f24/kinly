class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.familyId,
    required this.senderId,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String familyId;
  final String senderId;
  final String content;
  final DateTime createdAt;

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      senderId: map['sender_id'] as String,
      content: map['content'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertMap({required String familyId}) {
    return {
      'family_id': familyId,
      'sender_id': senderId,
      'content': content,
    };
  }
}
