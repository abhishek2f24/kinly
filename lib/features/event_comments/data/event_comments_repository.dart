import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_client.dart';
import '../domain/event_comment.dart';

class EventCommentsRepository {
  EventCommentsRepository(this._client);

  final SupabaseClient _client;

  Stream<List<EventComment>> watchComments(String eventId) {
    return _client
        .from('event_comments')
        .stream(primaryKey: ['id'])
        .eq('event_id', eventId)
        .order('created_at')
        .map((rows) => rows.map(EventComment.fromMap).toList());
  }

  Future<void> addComment(EventComment comment) async {
    await _client
        .from('event_comments')
        .insert(comment.toInsertMap(familyId: comment.familyId));
  }

  Future<void> deleteComment(String id) async {
    await _client.from('event_comments').delete().eq('id', id);
  }
}

final eventCommentsRepository = EventCommentsRepository(supabase);
