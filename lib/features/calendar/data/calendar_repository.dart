import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local_storage_service.dart';
import '../../monetization/presentation/monetization_providers.dart';
import '../domain/calendar_event.dart';

class CalendarRepository {
  CalendarRepository(this._client, this._ref);

  final SupabaseClient _client;
  final Ref _ref;

  bool get _useCloud {
    final hasSession = _client.auth.currentUser != null;
    final isPremium = _ref.read(isPremiumProvider).valueOrNull ?? false;
    return hasSession && isPremium;
  }

  Stream<List<CalendarEvent>> watchEvents(String familyId) {
    if (_useCloud) {
      return _client
          .from('calendar_events')
          .stream(primaryKey: ['id'])
          .eq('family_id', familyId)
          .order('date')
          .map((rows) => rows.map(CalendarEvent.fromMap).toList());
    } else {
      return LocalStorageService.instance.watch('calendar_events').map(
            (rows) => rows.map(CalendarEvent.fromMap).toList(),
          );
    }
  }

  Future<void> createEvent(CalendarEvent event) async {
    if (_useCloud) {
      await _client
          .from('calendar_events')
          .insert(event.toInsertMap(familyId: event.familyId));
    } else {
      await LocalStorageService.instance.insert('calendar_events', {
        'id': event.id,
        'family_id': event.familyId,
        'title': event.title,
        'date': event.date.toIso8601String(),
        'time': event.time,
        'notes': event.notes,
        'member_ids': event.memberIds,
        'reminder_minutes_before': event.reminderMinutesBefore,
        'created_by': event.createdBy,
        'recurrence': event.recurrence.name,
        'all_day': event.allDay,
        'created_at': event.createdAt.toIso8601String(),
      });
    }
  }

  Future<void> updateEvent(String id, Map<String, dynamic> changes) async {
    if (_useCloud) {
      await _client.from('calendar_events').update(changes).eq('id', id);
    } else {
      await LocalStorageService.instance.update('calendar_events', id, changes);
    }
  }

  Future<void> deleteEvent(String id) async {
    if (_useCloud) {
      await _client.from('calendar_events').delete().eq('id', id);
    } else {
      await LocalStorageService.instance.delete('calendar_events', id);
    }
  }
}

