import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/local_storage_service.dart';
import '../../monetization/presentation/monetization_providers.dart';
import '../domain/task_item.dart';

class TasksRepository {
  TasksRepository(this._client, this._ref);

  final SupabaseClient _client;
  final Ref _ref;

  bool get _useCloud {
    final hasSession = _client.auth.currentUser != null;
    final isPremium = _ref.read(isPremiumProvider).valueOrNull ?? false;
    return hasSession && isPremium;
  }

  Stream<List<TaskItem>> watchTasks(String familyId) {
    if (_useCloud) {
      return _client
          .from('tasks')
          .stream(primaryKey: ['id'])
          .eq('family_id', familyId)
          .order('due_date')
          .map((rows) => rows.map(TaskItem.fromMap).toList());
    } else {
      return LocalStorageService.instance.watch('tasks').map(
            (rows) => rows.map(TaskItem.fromMap).toList(),
          );
    }
  }

  Future<void> createTask(TaskItem task) async {
    if (_useCloud) {
      await _client
          .from('tasks')
          .insert(task.toInsertMap(familyId: task.familyId));
    } else {
      await LocalStorageService.instance.insert('tasks', {
        'id': task.id,
        'family_id': task.familyId,
        'title': task.title,
        'assignee_id': task.assigneeId,
        'due_date': task.dueDate?.toIso8601String(),
        'priority': task.priority.name,
        'recurring': task.recurring.name,
        'notes': task.notes,
        'is_complete': task.isComplete,
        'created_at': task.createdAt.toIso8601String(),
        'created_by': task.createdBy,
      });
    }
  }

  Future<void> updateTask(String id, Map<String, dynamic> changes) async {
    if (_useCloud) {
      await _client.from('tasks').update(changes).eq('id', id);
    } else {
      await LocalStorageService.instance.update('tasks', id, changes);
    }
  }

  Future<void> setComplete(String id, bool isComplete) async {
    await updateTask(id, {'is_complete': isComplete});
    if (!isComplete) return;

    TaskItem? task;
    if (_useCloud) {
      final rows = await _client.from('tasks').select().eq('id', id).limit(1);
      if (rows.isEmpty) return;
      task = TaskItem.fromMap(rows.first);
    } else {
      final items = LocalStorageService.instance.getItems('tasks');
      final match = items.where((t) => t['id'] == id);
      if (match.isEmpty) return;
      task = TaskItem.fromMap(match.first);
    }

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
    if (_useCloud) {
      await _client.from('tasks').delete().eq('id', id);
    } else {
      await LocalStorageService.instance.delete('tasks', id);
    }
  }
}
