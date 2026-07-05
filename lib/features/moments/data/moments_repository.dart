import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local_reminders.dart';
import '../../../core/supabase_client.dart';
import '../domain/moment.dart';

class MomentsRepository {
  MomentsRepository(this._client);

  final SupabaseClient _client;

  Stream<List<Moment>> watchMoments(String familyId) {
    return _client
        .from('moments')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('target_date')
        .map((rows) => rows.map(Moment.fromMap).toList());
  }

  Future<void> createMoment(Moment moment) async {
    await _client
        .from('moments')
        .insert(moment.toInsertMap(familyId: moment.familyId));
  }

  Future<void> updateMoment(String id, Map<String, dynamic> changes) async {
    await _client.from('moments').update(changes).eq('id', id);
  }

  Future<void> deleteMoment(String id) async {
    await _client.from('moments').delete().eq('id', id);
    await LocalReminders.instance.cancelReminder(LocalReminders.idFromUuid(id));
  }
}

final momentsRepository = MomentsRepository(supabase);
