import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../data/moments_repository.dart';
import '../domain/moment.dart';

final momentsRepositoryProvider = Provider<MomentsRepository>(
  (ref) => momentsRepository,
);

final momentsStreamProvider = StreamProvider<List<Moment>>((ref) {
  final membership = ref.watch(myMembershipProvider).valueOrNull;
  if (membership == null) return const Stream.empty();
  return ref
      .watch(momentsRepositoryProvider)
      .watchMoments(membership.familyId);
});

/// Every moment whose next occurrence falls on today's calendar date.
/// Used to show a family-wide celebration popup on app open.
final todaysMomentsProvider = Provider<List<Moment>>((ref) {
  final moments = ref.watch(momentsStreamProvider).valueOrNull ?? [];
  final now = DateTime.now();
  return moments.where((m) {
    final next = nextOccurrence(m.targetDate, m.recurring, now);
    return next.year == now.year &&
        next.month == now.month &&
        next.day == now.day;
  }).toList();
});

/// The single soonest upcoming moment across all moments, or null if there
/// are none. Used by the dashboard teaser card.
final nextMomentProvider = Provider<Moment?>((ref) {
  final moments = ref.watch(momentsStreamProvider).valueOrNull ?? [];
  if (moments.isEmpty) return null;

  final now = DateTime.now();
  final withNextDate = moments.map((m) {
    final next = nextOccurrence(m.targetDate, m.recurring, now);
    return (moment: m, next: next);
  }).toList();

  final upcoming = withNextDate.where((e) => !e.next.isBefore(now)).toList();
  if (upcoming.isEmpty) return null;

  upcoming.sort((a, b) => a.next.compareTo(b.next));
  return upcoming.first.moment;
});
