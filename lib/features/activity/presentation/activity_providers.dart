import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../data/activity_repository.dart';
import '../domain/activity_entry.dart';

final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) => activityRepository,
);

final recentActivityStreamProvider = StreamProvider<List<ActivityEntry>>((ref) {
  final membership = ref.watch(myMembershipProvider).valueOrNull;
  if (membership == null) return const Stream.empty();
  return ref.watch(activityRepositoryProvider).watchRecent(membership.familyId);
});

final fullActivityStreamProvider = StreamProvider<List<ActivityEntry>>((ref) {
  final membership = ref.watch(myMembershipProvider).valueOrNull;
  if (membership == null) return const Stream.empty();
  return ref
      .watch(activityRepositoryProvider)
      .watchRecent(membership.familyId, limit: 100);
});
