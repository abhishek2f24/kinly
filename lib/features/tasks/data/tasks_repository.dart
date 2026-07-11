import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/supabase_client.dart';
import '../domain/task_item.dart';

class TasksRepository {
  TasksRepository(this._client);

  final SupabaseClient _client;

  Stream<List<TaskItem>> watchTasks(String familyId) {
    return _client
        .from('tasks')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('due_date')
        .map((rows) => rows.map(TaskItem.fromMap).toList());
  }

  Future<void> createTask(TaskItem task) async {
    await _client
        .from('tasks')
        .insert(task.toInsertMap(familyId: task.familyId));
  }

  Future<void> updateTask(String id, Map<String, dynamic> changes) async {
    await _client.from('tasks').update(changes).eq('id', id);
  }

  /// Marks the task complete/incomplete. If marking a recurring task
  /// complete, the completed row stays completed (for history) and a new
  /// row for the next occurrence is inserted, due date rolled forward by
  /// one recurrence period.
  Future<void> setComplete(String id, bool isComplete) async {
    await updateTask(id, {'is_complete': isComplete});
    if (!isComplete) return;

    final rows = await _client.from('tasks').select().eq('id', id).limit(1);
    if (rows.isEmpty) return;
    final task = TaskItem.fromMap(rows.first);
    if (task.recurring == RecurringType.none) return;

    final baseDate = task.dueDate ?? DateTime.now();
    final nextTask = TaskItem(
      id: const Uuid().v4(),
      familyId: task.familyId,
      title: task.title,
      assigneeId: task.assigneeId,
      dueDate: nextDueDate(baseDate, task.recurring),
      priority: task.priority,
      recurring: task.recurring,
      notes: task.notes,
      isComplete: false,
      createdAt: DateTime.now(),
      createdBy: task.createdBy,
    );
    await createTask(nextTask);
  }

  Future<void> deleteTask(String id) async {
    await _client.from('tasks').delete().eq('id', id);
  }
}

final tasksRepository = TasksRepository(supabase);
