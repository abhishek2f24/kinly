import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../data/calendar_repository.dart';
import '../domain/calendar_event.dart';

final calendarRepositoryProvider = Provider<CalendarRepository>(
  (ref) => calendarRepository,
);

final calendarEventsStreamProvider = StreamProvider<List<CalendarEvent>>((ref) {
  final membership = ref.watch(myMembershipProvider).valueOrNull;
  if (membership == null) return const Stream.empty();
  return ref.watch(calendarRepositoryProvider).watchEvents(membership.familyId);
});

final upcomingEventsProvider = Provider<List<CalendarEvent>>((ref) {
  final events = ref.watch(calendarEventsStreamProvider).valueOrNull ?? [];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final upcoming = events.where((e) => !e.date.isBefore(today)).toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  return upcoming.take(3).toList();
});
