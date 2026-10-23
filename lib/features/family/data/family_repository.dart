import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_client.dart';
import '../domain/family_member.dart';

/// Normalizes a user-entered invite code for lookup/comparison: trims
/// whitespace and uppercases. Extracted as a pure function so it's
/// unit-testable without Supabase.
String normalizeInviteCode(String rawCode) => rawCode.trim().toUpperCase();

class FamilyRepository {
  FamilyRepository(this._client);

  final SupabaseClient _client;

  static const _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  String _generateInviteCode({int length = 6}) {
    final random = Random.secure();
    return List.generate(
      length,
      (_) => _codeChars[random.nextInt(_codeChars.length)],
    ).join();
  }

  /// Returns the membership row (with embedded family) for the current user,
  /// or null if they belong to no family yet.
  Future<FamilyMember?> getMyMembership() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;
    final rows = await _client
        .from('family_members')
        .select()
        .eq('user_id', userId)
        .limit(1);
    if (rows.isEmpty) return null;
    return FamilyMember.fromMap(rows.first);
  }

  Future<Family> getFamily(String familyId) async {
    final row = await _client
        .from('families')
        .select()
        .eq('id', familyId)
        .single();
    return Family.fromMap(row);
  }

  Future<List<FamilyMember>> getMembers(String familyId) async {
    final rows = await _client
        .from('family_members')
        .select()
        .eq('family_id', familyId)
        .order('created_at');
    return rows.map(FamilyMember.fromMap).toList();
  }

  /// Realtime stream of a family's members, so newly-joined members appear
  /// live to existing members without an app restart.
  Stream<List<FamilyMember>> watchMembers(String familyId) {
    return _client
        .from('family_members')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('created_at')
        .map((rows) => rows.map(FamilyMember.fromMap).toList());
  }

  Future<FamilyMember> createFamily({
    required String familyName,
    required String displayName,
  }) async {
    final userId = _client.auth.currentUser!.id;
    // Retry on the rare invite_code collision.
    for (var attempt = 0; attempt < 5; attempt++) {
      try {
        final familyRow = await _client
            .from('families')
            .insert({'name': familyName, 'invite_code': _generateInviteCode()})
            .select()
            .single();
        final memberRow = await _client
            .from('family_members')
            .insert({
              'family_id': familyRow['id'],
              'user_id': userId,
              'display_name': displayName,
              'role': MemberRole.admin.name,
            })
            .select()
            .single();
        return FamilyMember.fromMap(memberRow);
      } on PostgrestException catch (e) {
        if (e.code == '23505' && attempt < 4) continue;
        rethrow;
      }
    }
    throw Exception('Could not create family after several attempts.');
  }

  Future<FamilyMember> joinFamilyWithCode({
    required String inviteCode,
    required String displayName,
  }) async {
    final userId = _client.auth.currentUser!.id;
    final familyRows = await _client
        .from('families')
        .select()
        .eq('invite_code', normalizeInviteCode(inviteCode))
        .limit(1);
    if (familyRows.isEmpty) {
      throw Exception('Invite code not found.');
    }
    final familyId = familyRows.first['id'] as String;
    final memberRow = await _client
        .from('family_members')
        .insert({
          'family_id': familyId,
          'user_id': userId,
          'display_name': displayName,
          'role': MemberRole.adult.name,
        })
        .select()
        .single();
    return FamilyMember.fromMap(memberRow);
  }

  /// Updates the current user's display name on their [FamilyMember] row.
  Future<void> updateMyDisplayName(String memberId, String displayName) async {
    await _client
        .from('family_members')
        .update({'display_name': displayName})
        .eq('id', memberId);
  }

  /// Updates the current user's profile photo URL on their [FamilyMember] row.
  Future<void> updateMyAvatarUrl(String memberId, String avatarUrl) async {
    await _client
        .from('family_members')
        .update({'avatar_url': avatarUrl})
        .eq('id', memberId);
  }

  /// Deletes the current user's membership row, i.e. leaves the family.
  Future<void> leaveFamily(String memberId) async {
    await _client.from('family_members').delete().eq('id', memberId);
  }

  /// Promotes another family member to admin. Only callable by an existing
  /// admin (enforced server-side by RLS, not just this client check).
  Future<void> promoteToAdmin(String memberId) async {
    await _client
        .from('family_members')
        .update({'role': MemberRole.admin.name})
        .eq('id', memberId);
  }
}

final familyRepository = FamilyRepository(supabase);
