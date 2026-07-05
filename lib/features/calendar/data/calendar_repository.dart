import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_client.dart';
import '../domain/calendar_event.dart';

class CalendarRepository {
  CalendarRepository(this._client);

  final SupabaseClient _client;

  Stream<List<CalendarEvent>> watchEvents(String familyId) {
    return _client
        .from('calendar_events')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('date')
        .map((rows) => rows.map(CalendarEvent.fromMap).toList());
  }

  Future<void> createEvent(CalendarEvent event) async {
    await _client
        .from('calendar_events')
        .insert(event.toInsertMap(familyId: event.familyId));
  }

  Future<void> updateEvent(String id, Map<String, dynamic> changes) async {
    await _client.from('calendar_events').update(changes).eq('id', id);
  }

  Future<void> deleteEvent(String id) async {
    await _client.from('calendar_events').delete().eq('id', id);
  }
}

final calendarRepository = CalendarRepository(supabase);
