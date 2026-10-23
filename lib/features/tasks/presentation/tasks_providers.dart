import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/tasks_repository.dart';
import '../domain/task_item.dart';

import '../../../core/supabase_client.dart';
import '../../monetization/presentation/monetization_providers.dart';

final tasksRepositoryProvider = Provider<TasksRepository>(
  (ref) => TasksRepository(supabase, ref),
);

final tasksStreamProvider = StreamProvider<List<TaskItem>>((ref) {
  final useLocally = ref.watch(useLocallyProvider);
  if (useLocally) {
    return ref.watch(tasksRepositoryProvider).watchTasks('');
  }

  final isPremium = ref.watch(isPremiumProvider.select((v) => v.valueOrNull)) ?? false;
  final membership = ref.watch(myMembershipProvider.select((v) => v.valueOrNull));

  if (isPremium) {
    if (membership == null) return const Stream.empty();
    return ref.watch(tasksRepositoryProvider).watchTasks(membership.familyId);
  } else {
    return ref.watch(tasksRepositoryProvider).watchTasks('');
  }
});

final incompleteTasksTodayProvider = Provider<List<TaskItem>>((ref) {
  final tasks = ref.watch(tasksStreamProvider).valueOrNull ?? [];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return tasks.where((t) {
    if (t.isComplete) return false;
    if (t.dueDate == null) return true;
    final due = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
    return !due.isAfter(today);
  }).toList();
});
