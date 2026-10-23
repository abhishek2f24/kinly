import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase_client.dart';
import '../../family/presentation/family_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/calendar_repository.dart';
import '../domain/calendar_event.dart';

import '../../monetization/presentation/monetization_providers.dart';

final calendarRepositoryProvider = Provider<CalendarRepository>(
  (ref) => CalendarRepository(supabase, ref),
);

final calendarEventsStreamProvider = StreamProvider<List<CalendarEvent>>((ref) {
  final useLocally = ref.watch(useLocallyProvider);
  if (useLocally) {
    return ref.watch(calendarRepositoryProvider).watchEvents('');
  }

  final isPremium = ref.watch(isPremiumProvider.select((v) => v.valueOrNull)) ?? false;
  final membership = ref.watch(myMembershipProvider.select((v) => v.valueOrNull));

  if (isPremium) {
    if (membership == null) return const Stream.empty();
    return ref.watch(calendarRepositoryProvider).watchEvents(membership.familyId);
  } else {
    return ref.watch(calendarRepositoryProvider).watchEvents('');
  }
});

final upcomingEventsProvider = Provider<List<CalendarEvent>>((ref) {
  final events = ref.watch(calendarEventsStreamProvider).valueOrNull ?? [];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final upcoming = events.where((e) => !e.date.isBefore(today)).toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  return upcoming.take(3).toList();
});
