import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_client.dart';

/// Reads ad-free entitlement from the `subscriptions` table (see
/// supabase/migrations for the schema). A user is ad-free if either their
/// own personal subscription or their family's subscription is active.
class SubscriptionRepository {
  SubscriptionRepository(this._client);

  final SupabaseClient _client;

  Future<bool> isAdFree({required String userId, required String? familyId}) async {
    final now = DateTime.now().toIso8601String();
    final filter = familyId != null
        ? 'user_id.eq.$userId,family_id.eq.$familyId'
        : 'user_id.eq.$userId';
    final rows = await _client
        .from('subscriptions')
        .select()
        .or(filter)
        .eq('status', 'active')
        .gte('expires_at', now);
    return rows.isNotEmpty;
  }
}

final subscriptionRepository = SubscriptionRepository(supabase);
