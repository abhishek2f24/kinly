import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_client.dart';

class NotificationPreferencesRepository {
  NotificationPreferencesRepository(this._client);

  final SupabaseClient _client;

  Future<Map<String, bool>> fetchPreferences(String userId) async {
    final rows = await _client
        .from('notification_preferences')
        .select()
        .eq('user_id', userId);
    return {
      for (final row in rows) row['activity_type'] as String: row['enabled'] as bool,
    };
  }

  Future<void> setPreference(
    String userId,
    String activityType,
    bool enabled,
  ) async {
    await _client.from('notification_preferences').upsert({
      'user_id': userId,
      'activity_type': activityType,
      'enabled': enabled,
    }, onConflict: 'user_id,activity_type');
  }
}

final notificationPreferencesRepository = NotificationPreferencesRepository(
  supabase,
);
