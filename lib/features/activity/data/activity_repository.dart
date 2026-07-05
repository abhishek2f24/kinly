import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_client.dart';
import '../domain/activity_entry.dart';

class ActivityRepository {
  ActivityRepository(this._client);

  final SupabaseClient _client;

  Stream<List<ActivityEntry>> watchRecent(String familyId, {int limit = 30}) {
    return _client
        .from('activity_log')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('created_at')
        .map(
          (rows) => rows
              .map(ActivityEntry.fromMap)
              .toList()
              .reversed
              .take(limit)
              .toList(),
        );
  }

  /// Single write path for every feature's activity-log insert. Called from
  /// the provider/screen layer right after the originating mutation succeeds
  /// (repositories are plain classes without ref access to the current
  /// member's identity, so this stays a lightweight, explicitly-invoked
  /// helper rather than being threaded into each repository's constructor).
  Future<void> logActivity({
    required String familyId,
    required String? actorMemberId,
    required ActivityActionType actionType,
    required String summary,
  }) async {
    final entry = ActivityEntry(
      id: '',
      familyId: familyId,
      actorMemberId: actorMemberId,
      actionType: actionType,
      summary: summary,
      createdAt: DateTime.now(),
    );
    await _client
        .from('activity_log')
        .insert(entry.toInsertMap(familyId: familyId));
  }
}

final activityRepository = ActivityRepository(supabase);
