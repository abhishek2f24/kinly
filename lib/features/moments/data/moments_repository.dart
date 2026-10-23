import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local_reminders.dart';
import '../../../core/local_storage_service.dart';
import '../../monetization/presentation/monetization_providers.dart';
import '../domain/moment.dart';

class MomentsRepository {
  MomentsRepository(this._client, this._ref);

  final SupabaseClient _client;
  final Ref _ref;

  bool get _useCloud {
    final hasSession = _client.auth.currentUser != null;
    final isPremium = _ref.read(isPremiumProvider).valueOrNull ?? false;
    return hasSession && isPremium;
  }

  Stream<List<Moment>> watchMoments(String familyId) {
    if (_useCloud) {
      return _client
          .from('moments')
          .stream(primaryKey: ['id'])
          .eq('family_id', familyId)
          .order('target_date')
          .map((rows) => rows.map(Moment.fromMap).toList());
    } else {
      return LocalStorageService.instance.watch('moments').map(
            (rows) => rows.map(Moment.fromMap).toList(),
          );
    }
  }

  Future<void> createMoment(Moment moment) async {
    if (_useCloud) {
      await _client
          .from('moments')
          .insert(moment.toInsertMap(familyId: moment.familyId));
    } else {
      await LocalStorageService.instance.insert('moments', {
        'id': moment.id,
        'family_id': moment.familyId,
        'title': moment.title,
        'icon': moment.icon,
        'target_date': moment.targetDate.toIso8601String(),
        'recurring': moment.recurring,
        'created_at': moment.createdAt.toIso8601String(),
        'created_by': moment.createdBy,
        'tagged_member_id': moment.taggedMemberId,
        'custom_message': moment.customMessage,
      });
    }
  }

  Future<void> updateMoment(String id, Map<String, dynamic> changes) async {
    if (_useCloud) {
      await _client.from('moments').update(changes).eq('id', id);
    } else {
      await LocalStorageService.instance.update('moments', id, changes);
    }
  }

  Future<void> deleteMoment(String id) async {
    if (_useCloud) {
      await _client.from('moments').delete().eq('id', id);
    } else {
      await LocalStorageService.instance.delete('moments', id);
    }
    await LocalReminders.instance.cancelReminder(LocalReminders.idFromUuid(id));
  }
}
