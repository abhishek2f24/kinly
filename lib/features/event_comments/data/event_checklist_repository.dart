import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_client.dart';
import '../domain/event_checklist_item.dart';

class EventChecklistRepository {
  EventChecklistRepository(this._client);

  final SupabaseClient _client;

  Stream<List<EventChecklistItem>> watchItems(String eventId) {
    return _client
        .from('event_checklist_items')
        .stream(primaryKey: ['id'])
        .eq('event_id', eventId)
        .order('created_at')
        .map((rows) => rows.map(EventChecklistItem.fromMap).toList());
  }

  Future<void> addItem(EventChecklistItem item) async {
    await _client.from('event_checklist_items').insert(item.toInsertMap());
  }

  Future<void> setComplete(String id, bool isComplete) async {
    await _client
        .from('event_checklist_items')
        .update({'is_complete': isComplete})
        .eq('id', id);
  }

  Future<void> deleteItem(String id) async {
    await _client.from('event_checklist_items').delete().eq('id', id);
  }
}

final eventChecklistRepository = EventChecklistRepository(supabase);
