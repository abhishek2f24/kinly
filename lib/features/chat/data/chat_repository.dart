import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_client.dart';
import '../domain/chat_message.dart';

class ChatRepository {
  ChatRepository(this._client);

  final SupabaseClient _client;

  Stream<List<ChatMessage>> watchMessages(String familyId) {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('created_at')
        .map((rows) => rows.map(ChatMessage.fromMap).toList());
  }

  Future<void> sendMessage({
    required String familyId,
    required String senderId,
    required String content,
  }) async {
    final insertMap = ChatMessage(
      id: '',
      familyId: familyId,
      senderId: senderId,
      content: content,
      createdAt: DateTime.now(),
    ).toInsertMap(familyId: familyId);
    await _client.from('messages').insert(insertMap);
  }
}

final chatRepository = ChatRepository(supabase);
