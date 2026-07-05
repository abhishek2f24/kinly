import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../data/tasks_repository.dart';
import '../domain/task_item.dart';

final tasksRepositoryProvider = Provider<TasksRepository>(
  (ref) => tasksRepository,
);

final tasksStreamProvider = StreamProvider<List<TaskItem>>((ref) {
  final membership = ref.watch(myMembershipProvider).valueOrNull;
  if (membership == null) return const Stream.empty();
  return ref.watch(tasksRepositoryProvider).watchTasks(membership.familyId);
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
