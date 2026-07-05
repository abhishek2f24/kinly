import 'package:flutter_riverpod/flutter_riverpod.dart' hide Family;

import '../../auth/presentation/auth_providers.dart';
import '../data/family_repository.dart';
import '../domain/family_member.dart';

final familyRepositoryProvider = Provider<FamilyRepository>(
  (ref) => familyRepository,
);

/// The current user's membership row, or null if not in a family. Depends on
/// auth state so it re-fetches on sign-in/out.
final myMembershipProvider = FutureProvider<FamilyMember?>((ref) async {
  ref.watch(authStateChangesProvider);
  return ref.watch(familyRepositoryProvider).getMyMembership();
});

final currentFamilyProvider = FutureProvider<Family?>((ref) async {
  final membership = await ref.watch(myMembershipProvider.future);
  if (membership == null) return null;
  return ref.watch(familyRepositoryProvider).getFamily(membership.familyId);
});

final familyMembersProvider = StreamProvider<List<FamilyMember>>((ref) async* {
  final membership = await ref.watch(myMembershipProvider.future);
  if (membership == null) {
    yield [];
    return;
  }
  yield* ref.watch(familyRepositoryProvider).watchMembers(membership.familyId);
});
